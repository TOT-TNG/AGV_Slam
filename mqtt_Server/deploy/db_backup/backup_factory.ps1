<#
  Sao lưu CƠ SỞ DỮ LIỆU CỦA NHÀ MÁY NÀY (một database duy nhất) rồi chép lên VPS vào thư mục riêng của nhà máy.
  Chạy tay:  powershell -ExecutionPolicy Bypass -File backup_factory.ps1
  Chạy theo lịch: register_backup_task.ps1
  Không dùng pg_dumpall; không chạm vào database nào khác. Mã thoát: 0 = xong, 2 = đã sao lưu trên máy nhưng CHƯA chép được lên VPS, 1 = lỗi.
#>
param([string]$ConfigPath = (Join-Path $PSScriptRoot 'backup_config.psd1'), [switch]$SkipUpload)

$script:Log = $null
function Write-Log([string]$msg) {
    $line = '{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $msg
    Write-Host $line
    if ($script:Log) { Add-Content -LiteralPath $script:Log -Value $line -Encoding UTF8 }
}
function Fail([string]$msg, [int]$code = 1) { Write-Log "LỖI: $msg"; exit $code }

if (-not (Test-Path -LiteralPath $ConfigPath)) { Write-Host "Không thấy $ConfigPath. Sao chép backup_config.example.psd1 thành backup_config.psd1 và điền thông tin."; exit 1 }
$cfg = Import-PowerShellDataFile -LiteralPath $ConfigPath

# ── kiểm tra cấu hình: tên chỉ gồm ký tự an toàn, không thể trỏ sang nhà máy/dự án khác ──
$slug = [string]$cfg.FactorySlug; $db = [string]$cfg.DatabaseName
if ($slug -notmatch '^[a-z0-9_]{3,32}$') { Fail "FactorySlug '$slug' không hợp lệ (chữ thường/số/gạch dưới, 3-32 ký tự)." }
if ($db -notmatch '^[A-Za-z0-9_]{1,63}$') { Fail "DatabaseName '$db' không hợp lệ." }
$doUpload = (-not $SkipUpload) -and ([string]$cfg.VpsHost).Trim() -ne ''
if ($doUpload -and [string]$cfg.VpsUser -ne "bk_$slug") { Fail "VpsUser phải là 'bk_$slug' (mỗi nhà máy một tài khoản riêng trên VPS) nhưng đang là '$($cfg.VpsUser)'." }

$local = [string]$cfg.LocalDir
New-Item -ItemType Directory -Force -Path $local | Out-Null
$script:Log = Join-Path $local 'backup.log'
$pgdump = Join-Path $cfg.PgBin 'pg_dump.exe'; $pgrestore = Join-Path $cfg.PgBin 'pg_restore.exe'
foreach ($e in @($pgdump, $pgrestore)) { if (-not (Test-Path -LiteralPath $e)) { Fail "Không thấy $e (kiểm tra PgBin)." } }
if ($cfg.PgPassword) { $env:PGPASSWORD = [string]$cfg.PgPassword }

# ── 1. sao lưu ──
$stamp = Get-Date -Format 'yyyy-MM-dd_HHmm'
$base = "${slug}_${db}_$stamp"
$dump = Join-Path $local "$base.dump"
Write-Log "Sao lưu database '$db' của nhà máy '$slug' -> $dump"
& $pgdump -Fc --no-owner --no-privileges -h $cfg.PgHost -p $cfg.PgPort -U $cfg.PgUser -d $db -f $dump
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $dump)) { Remove-Item -LiteralPath $dump -Force -ErrorAction SilentlyContinue; Fail "pg_dump thất bại (mã $LASTEXITCODE)." }

# ── 2. kiểm tra bản sao lưu đọc lại được (không phải file hỏng/rỗng) ──
$size = (Get-Item -LiteralPath $dump).Length
$toc = & $pgrestore -l $dump
if ($LASTEXITCODE -ne 0 -or $size -lt 20KB) { Remove-Item -LiteralPath $dump -Force; Fail "Bản sao lưu không đọc lại được hoặc quá nhỏ ($size byte); đã xóa." }
$tables = @($toc | Where-Object { $_ -match ' TABLE DATA ' }).Count
$sha = (Get-FileHash -LiteralPath $dump -Algorithm SHA256).Hash.ToLower()
$man = [ordered]@{ factory = $slug; database = $db; created_utc = (Get-Date).ToUniversalTime().ToString('s') + 'Z'; computer = $env:COMPUTERNAME;
                   pg_dump = (& $pgdump --version); size = $size; sha256 = $sha; table_data_entries = $tables; format = 'pg_dump custom (-Fc)' }
$manFile = Join-Path $local "$base.json"
($man | ConvertTo-Json) | Set-Content -LiteralPath $manFile -Encoding UTF8
Write-Log ("Đã sao lưu: {0:N1} MB, {1} bảng có dữ liệu, sha256 {2}" -f ($size / 1MB), $tables, $sha.Substring(0, 12))

# ── 3. chép lên VPS (vào thư mục riêng của nhà máy này; thử lại cả các bản trước chưa chép được) ──
$exit = 0
if ($doUpload) {
    $ssh = @('-i', [string]$cfg.SshKey, '-P', [string]$cfg.VpsPort, '-o', 'BatchMode=yes', '-o', 'StrictHostKeyChecking=accept-new', '-o', 'ConnectTimeout=20')
    $target = "$($cfg.VpsUser)@$($cfg.VpsHost)"
    $pending = Get-ChildItem -LiteralPath $local -Filter "${slug}_${db}_*.dump" | Where-Object { -not (Test-Path -LiteralPath "$($_.FullName).uploaded") } | Sort-Object LastWriteTime | Select-Object -Last 5
    foreach ($f in $pending) {
        $n = $f.BaseName; $mf = Join-Path $local "$n.json"
        $batch = Join-Path $env:TEMP "agv_sftp_$PID.txt"
        @("cd incoming", "put `"$($f.FullName)`" $n.dump.part", "rename $n.dump.part $n.dump", "put `"$mf`" $n.json") | Set-Content -LiteralPath $batch -Encoding ASCII
        & sftp @ssh -b $batch $target | Out-Null
        $putOk = ($LASTEXITCODE -eq 0)
        Remove-Item -LiteralPath $batch -Force -ErrorAction SilentlyContinue
        if (-not $putOk) { Write-Log "Chưa chép được $n lên VPS (mạng/khóa SSH?). Sẽ thử lại ở lần chạy sau."; $exit = 2; continue }
        # kiểm tra kích thước phía VPS đúng bằng bản gốc
        $lsb = Join-Path $env:TEMP "agv_sftp_ls_$PID.txt"; "cd incoming`nls -l $n.dump" | Set-Content -LiteralPath $lsb -Encoding ASCII
        $ls = (& sftp @ssh -b $lsb $target) -join "`n"; Remove-Item -LiteralPath $lsb -Force -ErrorAction SilentlyContinue
        if ($ls -match "\s$($f.Length)\s") { New-Item -ItemType File -Path "$($f.FullName).uploaded" -Force | Out-Null; Write-Log "Đã chép lên VPS ($($cfg.VpsUser)/incoming): $n.dump" }
        else { Write-Log "Chép lên VPS nhưng kích thước không khớp cho $n; sẽ thử lại lần sau."; $exit = 2 }
    }
} else { Write-Log 'Bỏ qua bước chép lên VPS (VpsHost trống hoặc -SkipUpload).' }

# ── 4. dọn bản cũ trên máy nhà máy ──
$cut = (Get-Date).AddDays(-[int]$cfg.KeepLocalDays)
Get-ChildItem -LiteralPath $local -File | Where-Object { $_.Name -like "${slug}_${db}_*" -and $_.LastWriteTime -lt $cut } | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force; Write-Log "Đã xóa bản cũ $($_.Name)" }

[ordered]@{ factory = $slug; last_run = (Get-Date).ToString('s'); file = "$base.dump"; size = $size; uploaded = ($exit -eq 0 -and $doUpload); exit = $exit } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $local 'last_backup.json') -Encoding UTF8
Write-Log ('Xong' + $(if ($exit -eq 2) { ' (chưa chép lên VPS)' } else { '' }))
exit $exit
