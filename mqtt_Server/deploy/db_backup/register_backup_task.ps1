<#
  Đăng ký tác vụ Windows tự sao lưu mỗi ngày (mặc định 02:00). Chạy bằng PowerShell quyền Administrator.
    Đăng ký:  powershell -ExecutionPolicy Bypass -File register_backup_task.ps1
    Giờ khác: ... -At 03:30        Gỡ:  ... -Remove        Chạy thử ngay:  Start-ScheduledTask -TaskName 'AGV DB Backup'
  Chạy bằng tài khoản SYSTEM nên backup_config.psd1, khóa SSH và thư mục LocalDir phải truy cập được bởi SYSTEM.
#>
param([string]$At = '02:00', [switch]$Remove)
$name = 'AGV DB Backup'
if ($Remove) { Unregister-ScheduledTask -TaskName $name -Confirm:$false; Write-Host "Đã gỡ tác vụ '$name'."; exit 0 }
$script = Join-Path $PSScriptRoot 'backup_factory.ps1'
if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'backup_config.psd1'))) { Write-Host 'Chưa có backup_config.psd1 (sao chép từ backup_config.example.psd1 và điền).' -ForegroundColor Red; exit 1 }
$action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$script`"" -WorkingDirectory $PSScriptRoot
$trigger = New-ScheduledTaskTrigger -Daily -At $At
$principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 10) -ExecutionTimeLimit (New-TimeSpan -Hours 2)
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
Write-Host "Đã đăng ký '$name' chạy mỗi ngày lúc $At (bỏ lỡ do tắt máy thì chạy bù khi bật lại). Chạy thử ngay: Start-ScheduledTask -TaskName '$name'; xem kết quả trong <LocalDir>\backup.log"
