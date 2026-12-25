# cai_dat.ps1 - CAI DAT TRON GOI AGVmqtt tren Windows bang 1 lenh (double-click CAI_DAT.bat).
#
# Lam lan luot (buoc nao da co san thi tu bo qua, chay lai nhieu lan van an toan):
#   1. Cai Python, PostgreSQL, Mosquitto (qua winget) + cau hinh Mosquitto
#   2. Tao moi truong Python, cai thu vien, tao database, nap du lieu mau (ban do, mau quy trinh)
#   3. Ghi dia chi may nay vao cau hinh broker (neu may chua cau hinh)
#   4. Dang ky 2 dich vu chay nen tu khoi dong cung Windows (server 8000 + giao dien web 8050)
#   5. Mo firewall 1883/8000/8050 va tu kiem tra ket qua
#
# Tuy chon (nguoi ky thuat): -DryRun (chi hien thi, khong thay doi may)  -NoServices  -NoFirewall  -BrokerIp <ip>
# Mat khau PostgreSQL: bien moi truong PGPASSWORD neu da dat, khong thi dung mat khau mac dinh cua he thong.

param([switch]$DryRun, [switch]$NoServices, [switch]$NoFirewall, [string]$BrokerIp = "")

$ErrorActionPreference = "Continue"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RootDir   = Split-Path -Parent $ScriptDir          # mqtt_Server/
$Results   = New-Object System.Collections.ArrayList

# -- Tu nang quyen Administrator (bam Yes khi Windows hoi) ----------------------
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin -and -not $DryRun) {
    Write-Host "Can quyen Administrator - se mo lai cua so moi, hay bam YES khi Windows hoi..." -ForegroundColor Yellow
    $argList = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$PSCommandPath`"")
    if ($NoServices) { $argList += "-NoServices" }
    if ($NoFirewall) { $argList += "-NoFirewall" }
    if ($BrokerIp)   { $argList += @("-BrokerIp", $BrokerIp) }
    Start-Process powershell -Verb RunAs -ArgumentList $argList
    exit 0
}

function Say($msg, $color = "White") { Write-Host $msg -ForegroundColor $color }
function Add-Result($name, $ok, $detail = "") { [void]$Results.Add([pscustomobject]@{ Name = $name; Ok = $ok; Detail = $detail }) }
function Test-Cmd($name) { return [bool](Get-Command $name -ErrorAction SilentlyContinue) }
function Refresh-Path {
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
}
function Test-RealPython {
    $c = Get-Command python -ErrorAction SilentlyContinue
    if (-not $c -or $c.Source -like "*\WindowsApps\*") { return $false }
    try { $v = & python --version 2>&1; return ($LASTEXITCODE -eq 0 -and "$v" -match "Python 3") } catch { return $false }
}
function Winget-Install($id, $override = $null) {
    $wargs = @("install", "-e", "--id", $id, "--silent", "--accept-source-agreements", "--accept-package-agreements")
    if ($override) { $wargs += @("--override", $override) }
    if ($DryRun) { Say "   [dry-run] winget $($wargs -join ' ')" DarkGray; return $true }
    & winget @wargs
    return ($LASTEXITCODE -eq 0)
}
function Find-PgBin {
    $c = Get-Command psql -ErrorAction SilentlyContinue
    if ($c) { return (Split-Path $c.Source) }
    $hit = Get-ChildItem "C:\Program Files\PostgreSQL\*\bin\psql.exe" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
    if ($hit) { return (Split-Path $hit.FullName) }
    return $null
}
function Get-LocalIps {
    # IPv4 rieng (LAN) cua cac card dang hoat dong, bo loopback/APIPA/card ao thuong gap
    $list = @()
    Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | ForEach-Object {
        $ip = $_.IPAddress
        if ($ip -match '^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)' -and $_.InterfaceAlias -notmatch 'vEthernet|VMware|VirtualBox|Loopback|Bluetooth') { $list += $ip }
    }
    return $list
}

Say ""
Say "=============== CAI DAT AGVmqtt ===============" Cyan
if ($DryRun) { Say "(Che do DRY-RUN: chi kiem tra, KHONG thay doi may)" Yellow }
Say "Thoi gian khoang 10-20 phut tuy toc do mang. Dung dong cua so nay." Gray
Say ""

# -- 1. Phan mem nen: Python, PostgreSQL, Mosquitto -----------------------------
Say "[1/5] Kiem tra / cai Python, PostgreSQL, Mosquitto..." Cyan
$DefaultPw = ""
$m = Select-String -Path "$ScriptDir\setup.py" -Pattern 'PGPASSWORD",\s*"([^"]*)"' | Select-Object -First 1
if ($m) { $DefaultPw = $m.Matches[0].Groups[1].Value }
$PgPw = if ($env:PGPASSWORD) { $env:PGPASSWORD } else { $DefaultPw }

$hasWinget = Test-Cmd "winget"
if (-not $hasWinget) { Say "   Khong thay 'winget' - bo qua buoc tu tai (xem danh sach phan mem tai muc 1 INSTALL_GUIDE.md)" Yellow }

if (Test-RealPython) { Say "   Python: da co" Green; Add-Result "Python" $true "da co san" }
elseif ($hasWinget) {
    Say "   Python: dang cai..." ; $ok = Winget-Install "Python.Python.3.12"; Refresh-Path
    if ($ok -and ((Test-RealPython) -or $DryRun)) { Add-Result "Python" $true "vua cai" } else { Add-Result "Python" $false "cai that bai - tai tay tai https://www.python.org/downloads/ (nho tick Add python.exe to PATH)" }
} else { Add-Result "Python" $false "chua co va khong co winget - tai tay tai https://www.python.org/downloads/" }

$pgSvc = Get-Service | Where-Object { $_.Name -like "postgresql*" } | Select-Object -First 1
$pgJustInstalled = $false
if ($pgSvc) { Say "   PostgreSQL: da co ($($pgSvc.Name))" Green; Add-Result "PostgreSQL" $true "da co san" }
elseif ($hasWinget) {
    Say "   PostgreSQL: dang cai (cai im lang, dat san mat khau he thong)..."
    $ok = Winget-Install "PostgreSQL.PostgreSQL.16" "--mode unattended --unattendedmodeui none --superpassword $PgPw"
    Refresh-Path; $pgJustInstalled = $ok
    $pgSvc = Get-Service | Where-Object { $_.Name -like "postgresql*" } | Select-Object -First 1
    if ($ok -and ($pgSvc -or $DryRun)) { Add-Result "PostgreSQL" $true "vua cai" } else { Add-Result "PostgreSQL" $false "cai that bai - tai tay tai https://www.postgresql.org/download/windows/ (dat mat khau cho user postgres)" }
} else { Add-Result "PostgreSQL" $false "chua co va khong co winget - tai tay tai https://www.postgresql.org/download/windows/" }

$mosqSvc = Get-Service | Where-Object { $_.Name -like "mosquitto*" } | Select-Object -First 1
if ($mosqSvc) { Say "   Mosquitto: da co" Green; Add-Result "Mosquitto" $true "da co san" }
elseif ($hasWinget) {
    Say "   Mosquitto: dang cai..."; $ok = Winget-Install "EclipseFoundation.Mosquitto"; Refresh-Path
    if ($ok) { Add-Result "Mosquitto" $true "vua cai" } else { Add-Result "Mosquitto" $false "cai that bai - tai tay tai https://mosquitto.org/download/" }
} else { Add-Result "Mosquitto" $false "chua co va khong co winget - tai tay tai https://mosquitto.org/download/" }

# Cau hinh Mosquitto (cong 1883, cho phep xe ket noi) - chi ghi de neu may CHUA co cau hinh tuy chinh
$mosqConf = "C:\Program Files\mosquitto\mosquitto.conf"
if ((Test-Path (Split-Path $mosqConf)) -and -not $DryRun) {
    $cur = if (Test-Path $mosqConf) { Get-Content $mosqConf -Raw } else { "" }
    if ($cur -notmatch "(?m)^\s*listener\s+1883") {
        Copy-Item "$ScriptDir\mosquitto.conf.template" $mosqConf -Force
        Say "   Mosquitto: da ghi cau hinh cong 1883" Green
    } else { Say "   Mosquitto: giu cau hinh san co (da co listener 1883)" Green }
    try { Restart-Service mosquitto -ErrorAction Stop; Say "   Mosquitto: da khoi dong lai" Green }
    catch { Add-Result "Mosquitto cau hinh" $false "khong tu khoi dong lai duoc - mo services.msc, chon Mosquitto Broker, bam Restart" }
}

# Kiem tra mat khau PostgreSQL (may co san PostgreSQL co the dung mat khau khac mat khau he thong)
$pgBin = Find-PgBin
if ($pgBin) { $env:Path = "$pgBin;$env:Path" }
if ($pgBin -and -not $DryRun) {
    $env:PGPASSWORD = $PgPw
    for ($i = 0; $i -lt 12; $i++) { & "$pgBin\psql.exe" -h localhost -U postgres -d postgres -Atc "select 1" *> $null; if ($LASTEXITCODE -eq 0) { break }; if ($pgJustInstalled) { Start-Sleep 5 } else { break } }
    if ($LASTEXITCODE -ne 0) {
        Say "   Mat khau PostgreSQL mac dinh khong dung cho may nay." Yellow
        $typed = Read-Host "   Nhap mat khau user 'postgres' cua may nay (mat khau da dat luc cai PostgreSQL)"
        $env:PGPASSWORD = $typed
        & "$pgBin\psql.exe" -h localhost -U postgres -d postgres -Atc "select 1" *> $null
        if ($LASTEXITCODE -ne 0) { Add-Result "Ket noi PostgreSQL" $false "mat khau khong dung - chay lai CAI_DAT.bat va nhap dung mat khau" }
        else {
            $PgPw = $typed
            # Server doc mat khau qua bien moi truong -> luu cap may (dich vu doc duoc sau khi khoi dong lai)
            [Environment]::SetEnvironmentVariable("PGPASSWORD", $PgPw, "Machine")
            [Environment]::SetEnvironmentVariable("DATABASE_URL", "postgresql://postgres:$PgPw@localhost:5432/TOT_AGV", "Machine")
            Say "   Da luu mat khau cho server (bien moi truong may)" Green
        }
    }
}

# -- 2. Moi truong Python + database + du lieu mau -----------------------------
Say ""; Say "[2/5] Cai thu vien Python, tao database, nap du lieu mau (ban do)..." Cyan
if ($DryRun) { Say "   [dry-run] python deploy\setup.py" DarkGray }
elseif (Test-RealPython) {
    $env:PGPASSWORD = $PgPw
    & python "$ScriptDir\setup.py"
    if ($LASTEXITCODE -eq 0) { Add-Result "Thu vien + database + du lieu mau" $true } else { Add-Result "Thu vien + database + du lieu mau" $false "setup.py bao loi - xem thong bao phia tren" }
} else { Add-Result "Thu vien + database + du lieu mau" $false "can Python truoc" }

# -- 3. Dia chi broker cua may nay ------------------------------------------------
Say ""; Say "[3/5] Cau hinh dia chi broker MQTT..." Cyan
$modeFile = Join-Path $RootDir "mqtt_mode.json"
$haveHost = $false
if (Test-Path $modeFile) { try { $j = Get-Content $modeFile -Raw | ConvertFrom-Json; $haveHost = [bool]($j.local -and $j.local.host) } catch { } }
if ($haveHost) { Say "   Da co dia chi broker trong mqtt_mode.json - giu nguyen" Green; Add-Result "Dia chi broker" $true "giu cau hinh san co" }
else {
    $ips = @(Get-LocalIps)
    $chosen = $BrokerIp
    if (-not $chosen) {
        if ($ips.Count -eq 1) { $chosen = $ips[0] }
        elseif ($ips.Count -gt 1 -and -not $DryRun) {
            Say "   May co nhieu dia chi mang. Chon dia chi cua card noi voi xe (mang LAN cua xe):" Yellow
            for ($i = 0; $i -lt $ips.Count; $i++) { Say "     [$($i+1)] $($ips[$i])" }
            $pick = Read-Host "   Nhap so (1-$($ips.Count))"
            if ($pick -match '^\d+$' -and [int]$pick -ge 1 -and [int]$pick -le $ips.Count) { $chosen = $ips[[int]$pick - 1] }
        }
    }
    if ($chosen -and -not $DryRun) {
        $obj = if (Test-Path $modeFile) { try { Get-Content $modeFile -Raw | ConvertFrom-Json } catch { $null } } else { $null }
        if (-not $obj) { $obj = [pscustomobject]@{ mode = "local" } }
        $local = [pscustomobject]@{ host = $chosen; port = 1883; user = ""; password = "" }
        if ($obj.PSObject.Properties.Name -contains "local") { $obj.local = $local } else { $obj | Add-Member -NotePropertyName local -NotePropertyValue $local }
        # Ghi UTF-8 KHONG BOM (server doc bang json.load, gap BOM se bo qua toan bo cau hinh)
        [System.IO.File]::WriteAllText($modeFile, ($obj | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding $false))
        Say "   Dia chi broker: $chosen (xe va thang may phai tro toi dia chi nay, cong 1883)" Green
        Add-Result "Dia chi broker" $true $chosen
    } elseif ($DryRun) { Say "   [dry-run] se dung dia chi: $(if($chosen){$chosen}else{'(hoi nguoi dung)'})  | IP phat hien: $($ips -join ', ')" DarkGray }
    else { Add-Result "Dia chi broker" $false "khong tu xac dinh duoc - sua tay muc local.host trong mqtt_Server\mqtt_mode.json" }
}

# -- 4. Dich vu chay nen --------------------------------------------------------
Say ""; Say "[4/5] Dang ky dich vu chay nen (tu khoi dong cung Windows)..." Cyan
if ($NoServices) { Say "   Bo qua (-NoServices)" Yellow }
elseif ($DryRun) { Say "   [dry-run] install_service_windows.ps1 + install_service_webui_windows.ps1" DarkGray }
elseif (Test-Path (Join-Path $RootDir ".venv\Scripts\python.exe")) {
    foreach ($svc in @(@("Server (8000)", "install_service_windows.ps1"), @("Giao dien web (8050)", "install_service_webui_windows.ps1"))) {
        & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $ScriptDir $svc[1])
        if ($LASTEXITCODE -eq 0) { Add-Result "Dich vu $($svc[0])" $true } else { Add-Result "Dich vu $($svc[0])" $false "xem thong bao phia tren; tai NSSM tay: https://nssm.cc/release/nssm-2.24.zip -> copy nssm.exe vao thu muc deploy roi chay lai" }
    }
} else { Add-Result "Dich vu chay nen" $false "chua co moi truong Python (.venv) - buoc 2 that bai" }

# -- 5. Firewall + kiem tra ket qua ---------------------------------------------
Say ""; Say "[5/5] Mo firewall va kiem tra..." Cyan
if (-not $NoFirewall -and -not $DryRun) {
    foreach ($p in @(@(1883, "AGVmqtt MQTT"), @(8000, "AGVmqtt Web API"), @(8050, "AGVmqtt Web UI"))) {
        if (-not (Get-NetFirewallRule -DisplayName $p[1] -ErrorAction SilentlyContinue)) {
            New-NetFirewallRule -DisplayName $p[1] -Direction Inbound -Protocol TCP -LocalPort $p[0] -Action Allow | Out-Null
        }
    }
    Add-Result "Firewall (1883, 8000, 8050)" $true
} elseif ($DryRun) { Say "   [dry-run] mo firewall cong 1883, 8000, 8050" DarkGray }

if (-not $DryRun -and -not $NoServices) {
    Say "   Cho server khoi dong (toi da 60 giay)..." Gray
    $up = @{ 8000 = $false; 8050 = $false }
    for ($i = 0; $i -lt 30; $i++) {
        foreach ($p in 8000, 8050) { if (-not $up[$p]) { $up[$p] = [bool](Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue) } }
        if ($up[8000] -and $up[8050]) { break }; Start-Sleep 2
    }
    Add-Result "Server dang chay (cong 8000)" $up[8000] $(if (-not $up[8000]) { "xem log: mqtt_Server\deploy\service_stderr.log" })
    Add-Result "Giao dien web dang chay (cong 8050)" $up[8050] $(if (-not $up[8050]) { "xem log: mqtt_Server\deploy\service_webui_stderr.log" })
    if ($pgBin) {
        $env:PGPASSWORD = $PgPw
        $n = & "$pgBin\psql.exe" -h localhost -U postgres -d TOT_AGV -Atc "select count(*) from agv_maps" 2>$null
        if ($LASTEXITCODE -eq 0) { Add-Result "Du lieu ban do trong database" ($n -as [int] -gt 0) "$n ban do" }
    }
}

# -- Tong ket --------------------------------------------------------------------
Say ""; Say "=============== KET QUA ===============" Cyan
foreach ($r in $Results) {
    if ($r.Ok) { Say ("  [OK]   " + $r.Name + $(if ($r.Detail) { "  (" + $r.Detail + ")" })) Green }
    else { Say ("  [LOI]  " + $r.Name + "  -> " + $r.Detail) Red }
}
$fail = @($Results | Where-Object { -not $_.Ok }).Count
$addr = @(Get-LocalIps | Select-Object -First 1)[0]
Say ""
if ($DryRun) { Say "Dry-run xong (khong thay doi gi)." Yellow }
elseif ($fail -eq 0) {
    Say "CAI DAT XONG." Green
    Say "Mo trinh duyet:  http://localhost:8050   (may khac trong mang: http://$addr`:8050)" Green
} else {
    Say "CO $fail MUC LOI (xem dong [LOI] o tren). Sua xong chi can chay lai CAI_DAT.bat - phan da xong se tu bo qua." Red
    Say "Danh sach phan mem tai tay: INSTALL_GUIDE.md, muc 1." Yellow
}
Say ""
if (-not $DryRun) { Read-Host "Nhan Enter de dong cua so" | Out-Null }
