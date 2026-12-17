<#
  Tạo khóa SSH riêng cho việc sao lưu (chạy một lần, bằng PowerShell quyền Administrator) và in khóa CÔNG KHAI để gửi cho người quản trị VPS.
  Khóa riêng chỉ dùng để chép file vào thư mục sao lưu của nhà máy này trên VPS, không đăng nhập được vào VPS.
#>
param([string]$KeyDir = 'C:\agv_backup')
New-Item -ItemType Directory -Force -Path $KeyDir | Out-Null
$key = Join-Path $KeyDir 'id_ed25519'
if (-not (Test-Path -LiteralPath $key)) { & ssh-keygen -t ed25519 -N '""' -C "agv-backup-$env:COMPUTERNAME" -f $key | Out-Null }
# OpenSSH trên Windows từ chối khóa nếu quyền truy cập quá rộng; tác vụ lịch chạy bằng SYSTEM nên cấp cho SYSTEM + Administrators
& icacls $KeyDir /inheritance:r /grant 'SYSTEM:(OI)(CI)F' /grant 'Administrators:(OI)(CI)F' | Out-Null
Write-Host "`nKhóa công khai (gửi dòng dưới cho người quản trị VPS để chạy: sudo bash vps_setup_backup.sh add <mã_nhà_máy> '<dòng này>'):`n"
Get-Content -LiteralPath "$key.pub"
