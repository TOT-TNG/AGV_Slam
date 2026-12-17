<#
  Phục hồi một bản sao lưu. MẶC ĐỊNH chỉ phục hồi vào một database THỬ (<tên>_restore_test), không đụng database đang chạy,
  để kiểm tra bản sao dùng được. Phục hồi đè lên database thật phải thêm -Live và gõ lại xác nhận.
    Thử:    powershell -ExecutionPolicy Bypass -File restore_factory.ps1 -DumpFile D:\agv_backups\songcong3_TOT_AGV_2026-12-17_0200.dump
    Thật:   (DỪNG mqtt_Server và Web_UI trước)  ... -DumpFile <file> -Live
  Từ chối nếu bản sao thuộc nhà máy khác hoặc database khác với cấu hình của máy này.
#>
param([Parameter(Mandatory = $true)][string]$DumpFile, [string]$ConfigPath = (Join-Path $PSScriptRoot 'backup_config.psd1'), [string]$TargetDatabase = '', [switch]$Live)

function Fail([string]$m) { Write-Host "LỖI: $m" -ForegroundColor Red; exit 1 }
if (-not (Test-Path -LiteralPath $DumpFile)) { Fail "Không thấy file $DumpFile" }
if (-not (Test-Path -LiteralPath $ConfigPath)) { Fail "Không thấy $ConfigPath" }
$cfg = Import-PowerShellDataFile -LiteralPath $ConfigPath
$slug = [string]$cfg.FactorySlug; $db = [string]$cfg.DatabaseName
$pgrestore = Join-Path $cfg.PgBin 'pg_restore.exe'; $psql = Join-Path $cfg.PgBin 'psql.exe'
if ($cfg.PgPassword) { $env:PGPASSWORD = [string]$cfg.PgPassword }
$conn = @('-h', $cfg.PgHost, '-p', $cfg.PgPort, '-U', $cfg.PgUser)

# 1. bản sao phải đúng nhà máy + đúng database (đọc từ file .json đi kèm và từ tên file)
$name = [IO.Path]::GetFileNameWithoutExtension($DumpFile)
if ($name -notlike "${slug}_${db}_*") { Fail "Tên file '$name' không phải bản sao lưu của nhà máy '$slug' / database '$db'. Dừng để không lẫn sang nhà máy hoặc dự án khác." }
$manFile = [IO.Path]::ChangeExtension($DumpFile, '.json')
if (Test-Path -LiteralPath $manFile) {
    $m = Get-Content -LiteralPath $manFile -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($m.factory -ne $slug -or $m.database -ne $db) { Fail "File manifest ghi nhà máy '$($m.factory)' / database '$($m.database)', khác cấu hình máy này ($slug / $db). Dừng." }
    $sha = (Get-FileHash -LiteralPath $DumpFile -Algorithm SHA256).Hash.ToLower()
    if ($sha -ne $m.sha256) { Fail 'Mã kiểm tra (sha256) không khớp: file sao lưu bị hỏng hoặc bị sửa. Dừng.' }
    Write-Host "Đã kiểm tra: đúng nhà máy '$slug', database '$db', tạo lúc $($m.created_utc), mã kiểm tra khớp." -ForegroundColor Green
} else { Write-Host 'Cảnh báo: không có file .json đi kèm, bỏ qua bước kiểm tra mã.' -ForegroundColor Yellow }

if ($Live) {
    $target = $db
    Write-Host "SẮP PHỤC HỒI ĐÈ LÊN DATABASE THẬT '$db'. Dữ liệu hiện tại sẽ bị thay bằng bản sao này. Hãy chắc chắn đã dừng mqtt_Server và Web_UI." -ForegroundColor Yellow
    $typed = Read-Host "Gõ lại mã nhà máy ($slug) để xác nhận"
    if ($typed -ne $slug) { Fail 'Không khớp, đã hủy.' }
    & $pgrestore @conn -d $target --clean --if-exists --no-owner --no-privileges $DumpFile
} else {
    $target = if ($TargetDatabase) { $TargetDatabase } else { "$($db.ToLower())_restore_test" }
    if ($target -cnotmatch '^[a-z][a-z0-9_]{0,62}$') { Fail 'Tên database thử chỉ gồm chữ thường, số, gạch dưới (PostgreSQL tự đổi chữ hoa thành chữ thường khi tạo).' }
    if ($target -eq $db) { Fail "Database thử không được trùng database thật ($db). Muốn phục hồi thật dùng -Live." }
    $exists = & $psql @conn -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$target'"
    if ($exists -match '1') { Fail "Database '$target' đã tồn tại; xóa nó (DROP DATABASE $target) hoặc chọn -TargetDatabase khác." }
    & $psql @conn -d postgres -c "CREATE DATABASE $target" | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail 'Không tạo được database thử.' }
    & $pgrestore @conn -d $target --no-owner --no-privileges $DumpFile
}
if ($LASTEXITCODE -ne 0) { Write-Host "pg_restore báo mã $LASTEXITCODE (có thể chỉ là cảnh báo; hãy xem các dòng phía trên và số liệu dưới đây)." -ForegroundColor Yellow }

Write-Host "`nSố dòng một số bảng chính trong '$target':"
foreach ($t in 'agv_devices', 'agv_maps', 'agv_task_executions', 'goods_receipts') {
    $n = & $psql @conn -d $target -tAc "SELECT COUNT(*) FROM $t" 2>$null
    if ($LASTEXITCODE -eq 0) { '  {0,-22} {1}' -f $t, $n.Trim() } else { '  {0,-22} (chưa có bảng này)' -f $t }
}
if (-not $Live) { Write-Host "`nXong phục hồi thử. Xóa database thử khi không cần nữa:  psql -U $($cfg.PgUser) -d postgres -c `"DROP DATABASE $target`"" }
