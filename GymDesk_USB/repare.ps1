# ========================================================================
#  repare.ps1 - REPARASYON ULTIME PEMANAN SECERGYM (DOCK + W2 + AGENT + WEB)
#  Egzekite nan PowerShell sou laptop gym nan:
#  irm https://raw.githubusercontent.com/deviatiht-ctrl/Gymdesk/main/repare.ps1 | iex
# ========================================================================

$ErrorActionPreference = 'SilentlyContinue'

# 1. Asire dwa Administrate
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[INFO] Demann dwa Administrate..." -ForegroundColor Yellow
    Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm https://raw.githubusercontent.com/deviatiht-ctrl/Gymdesk/main/repare.ps1 | iex`"" -Verb RunAs
    exit
}

Clear-Host
Write-Host "========================================================================" -ForegroundColor Cyan
Write-Host "  REPARASYON ULTIME PEMANAN SECERGYM (ETHERNET/DOCK + W2 + AGENT + WEB)" -ForegroundColor Cyan
Write-Host "========================================================================" -ForegroundColor Cyan
Write-Host ""

# 2. Femen ansyen pwosesis background ak tach (epi retire ansyen WhatsApp lokal ki pran retret)
Write-Host "[1/7] Femen ansyen pwosesis ak tach pou fichye yo libere net..." -ForegroundColor Yellow
foreach ($tn in @('SecurGYM_Gadyen', 'SecurGYM_AccessAgent', 'SecurGYM_WhatsApp')) {
    Stop-ScheduledTask -TaskName $tn -ErrorAction SilentlyContinue
}
Unregister-ScheduledTask -TaskName 'SecurGYM_WhatsApp' -Confirm:$false -ErrorAction SilentlyContinue
Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'SecurGYM_WhatsApp' -ErrorAction SilentlyContinue

Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -match 'Gadyen_Ultime\.ps1' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

Get-CimInstance Win32_Process -Filter "Name = 'wscript.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'Demarrer_Agent_Silencieux|Demarrer_WhatsApp_Silencieux' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

Get-CimInstance Win32_Process -Filter "Name = 'node.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'whatsapp_service|server\.js' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

Stop-Process -Name access_agent, biostar_tool -Force -ErrorAction SilentlyContinue
taskkill /f /im access_agent.exe /im biostar_tool.exe >nul 2>&1
Start-Sleep -Milliseconds 900
Write-Host "      -> Ansyen pwosesis yo femen pwop." -ForegroundColor Green

# 3. Jwenn dosye GymDesk_USB reyel la sou machin nan
Write-Host "[2/7] Ap chache enstalasyon GymDesk_USB sou laptop la..." -ForegroundColor Yellow
$searchPaths = @()
try {
    foreach ($regName in @('SecurGYM_AccessAgent', 'SecurGYM_WhatsApp')) {
        $runVal = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name $regName -ErrorAction SilentlyContinue).$regName
        if ($runVal -and $runVal -match '([A-Za-z]:\\[^"]*GymDesk_USB)') {
            $searchPaths += $matches[1]
        } elseif ($runVal -and $runVal -match '([A-Za-z]:\\[^"]+)\\Demarrer_(Agent|WhatsApp)_Silencieux\.vbs') {
            $searchPaths += $matches[1]
        }
    }
} catch {}

if ($PSScriptRoot) { $searchPaths += $PSScriptRoot }
$desktopDir = [Environment]::GetFolderPath('Desktop')
$docsDir = [Environment]::GetFolderPath('MyDocuments')
$searchPaths += @(
    'C:\GymDesk_USB',
    "$env:USERPROFILE\Documents\GYM\GymDesk_USB",
    "$docsDir\GYM\GymDesk_USB",
    "$docsDir\GymDesk_USB",
    "$desktopDir\GymDesk_USB",
    "$env:USERPROFILE\OneDrive\Desktop\GymDesk_USB",
    "$env:USERPROFILE\OneDrive\Documents\GymDesk_USB",
    "$env:USERPROFILE\Downloads\GymDesk_USB"
)
foreach ($drv in [System.IO.DriveInfo]::GetDrives()) {
    if ($drv.IsReady -and ($drv.DriveType -eq 'Fixed' -or $drv.DriveType -eq 'Removable')) {
        $searchPaths += "$($drv.Name)GymDesk_USB"
    }
}
$searchPaths = @($searchPaths | Where-Object { $_ } | Select-Object -Unique)

$gymDir = $null
foreach ($p in $searchPaths) {
    if (Test-Path "$p\Lib\Window\lib\x64\BS_SDK_V2.dll") { $gymDir = $p; break }
}
if (-not $gymDir) {
    foreach ($p in $searchPaths) {
        if ((Test-Path "$p\DEMARE_TOUT_ULTIME.bat") -or (Test-Path "$p\access_agent.exe")) { $gymDir = $p; break }
    }
}
if (-not $gymDir) {
    $gymDir = 'C:\GymDesk_USB'
    New-Item -ItemType Directory -Force -Path $gymDir | Out-Null
    Write-Host "      -> Kreye nouvo dosye nan $gymDir" -ForegroundColor Cyan
} else {
    Write-Host "      -> Dosye jwenn: $gymDir" -ForegroundColor Green
}

# 4. Telechaje denye fichye yo sou GitHub (Ajan v3.6.3, biostar_tool, Gadyen Ultime, Web)
Write-Host "[3/7] Telechaje denye mizajou yo (Ajan v3.6.3, W2 AutoLock, Gadyen Ultime, Web)..." -ForegroundColor Yellow
$baseUrl = 'https://raw.githubusercontent.com/deviatiht-ctrl/Gymdesk/main/GymDesk_USB'
$stamp = Get-Date -Format 'yyyyMMddHHmmss'

New-Item -ItemType Directory -Force -Path "$gymDir\web" | Out-Null

$filesToUpdate = @(
    @{ Url = "$baseUrl/Gadyen_Ultime.ps1?v=$stamp";                  Out = "$gymDir\Gadyen_Ultime.ps1";                  MinSize = 1000 },
    @{ Url = "$baseUrl/DEMARE_TOUT_ULTIME.bat?v=$stamp";              Out = "$gymDir\DEMARE_TOUT_ULTIME.bat";              MinSize = 500 },
    @{ Url = "$baseUrl/Lancer_SecurGYM.bat?v=$stamp";                 Out = "$gymDir\Lancer_SecurGYM.bat";                 MinSize = 500 },
    @{ Url = "$baseUrl/Demarrer_Agent_Silencieux.vbs?v=$stamp";       Out = "$gymDir\Demarrer_Agent_Silencieux.vbs";       MinSize = 200 },
    @{ Url = "$baseUrl/access_agent.exe?v=$stamp";                    Out = "$gymDir\access_agent.exe";                    MinSize = 1000000 },
    @{ Url = "$baseUrl/biostar_tool.exe?v=$stamp";                    Out = "$gymDir\biostar_tool.exe";                    MinSize = 20000 },
    @{ Url = "$baseUrl/web/version.json?v=$stamp";                    Out = "$gymDir\web\version.json";                    MinSize = 10 },
    @{ Url = "$baseUrl/web/index.html?v=$stamp";                      Out = "$gymDir\web\index.html";                      MinSize = 1000 },
    @{ Url = "$baseUrl/web/flutter.js?v=$stamp";                      Out = "$gymDir\web\flutter.js";                      MinSize = 500 },
    @{ Url = "$baseUrl/web/flutter_bootstrap.js?v=$stamp";            Out = "$gymDir\web\flutter_bootstrap.js";            MinSize = 1000 },
    @{ Url = "$baseUrl/web/main.dart.js?v=$stamp";                    Out = "$gymDir\web\main.dart.js";                    MinSize = 1000000 }
)

if (-not (Test-Path "$gymDir\Lib\Window\lib\x64\BS_SDK_V2.dll")) {
    New-Item -ItemType Directory -Force -Path "$gymDir\Lib\Window\lib\x64" | Out-Null
    $filesToUpdate += @(
        @{ Url = "$baseUrl/Lib/Window/lib/x64/BS_SDK_V2.dll";         Out = "$gymDir\Lib\Window\lib\x64\BS_SDK_V2.dll";         MinSize = 100000 },
        @{ Url = "$baseUrl/Lib/Window/lib/x64/libcrypto-1_1-x64.dll"; Out = "$gymDir\Lib\Window\lib\x64\libcrypto-1_1-x64.dll"; MinSize = 100000 },
        @{ Url = "$baseUrl/Lib/Window/lib/x64/libssl-1_1-x64.dll";    Out = "$gymDir\Lib\Window\lib\x64\libssl-1_1-x64.dll";    MinSize = 100000 }
    )
}

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

foreach ($f in $filesToUpdate) {
    $leaf = Split-Path $f.Out -Leaf
    $tmp = "$($f.Out).new"
    try {
        Write-Host "      -> $leaf..." -NoNewline
        Invoke-WebRequest -Uri $f.Url -OutFile $tmp -UseBasicParsing -TimeoutSec 90 -ErrorAction Stop
        $len = if (Test-Path $tmp) { (Get-Item $tmp).Length } else { 0 }
        if ($len -lt $f.MinSize) {
            throw "Fichye two piti ($len bytes)"
        }
        if (Test-Path $f.Out) {
            Remove-Item $f.Out -Force -ErrorAction SilentlyContinue
            if (Test-Path $f.Out) {
                $oldBak = "$($f.Out).old"
                Remove-Item $oldBak -Force -ErrorAction SilentlyContinue
                Move-Item -Path $f.Out -Destination $oldBak -Force -ErrorAction SilentlyContinue
            }
        }
        Move-Item -Path $tmp -Destination $f.Out -Force -ErrorAction Stop
        Write-Host " [OK]" -ForegroundColor Green
    } catch {
        Remove-Item $tmp -Force -ErrorAction SilentlyContinue
        Write-Host " [SOTE: $($_.Exception.Message)]" -ForegroundColor DarkYellow
    }
}

# Kenbe dosye app\ senkronize si li egziste
if (Test-Path "$gymDir\app") {
    if (Test-Path "$gymDir\access_agent.exe") { Copy-Item "$gymDir\access_agent.exe" "$gymDir\app\access_agent.exe" -Force -ErrorAction SilentlyContinue }
    if (Test-Path "$gymDir\biostar_tool.exe") { Copy-Item "$gymDir\biostar_tool.exe" "$gymDir\app\biostar_tool.exe" -Force -ErrorAction SilentlyContinue }
}

# 4b. Verifye epi repare terminal.json ak gadyen.json (konseve yon IP pesonalize si l reponn :51211, sinon remete 192.168.1.41)
$w2Ip = '192.168.1.41'
$w2Port = 51211
$oldTermIp = $null
$oldTermPort = 51211
if (Test-Path "$gymDir\terminal.json") {
    try {
        $tjOld = Get-Content "$gymDir\terminal.json" -Raw | ConvertFrom-Json
        if ($tjOld.ip) { $oldTermIp = ([string]$tjOld.ip).Trim() }
        if ($tjOld.port) { $oldTermPort = [int]$tjOld.port }
    } catch {}
}
if ($oldTermIp -and $oldTermIp -ne $w2Ip -and $oldTermIp -match '^\d{1,3}(\.\d{1,3}){3}$' -and $oldTermIp -ne '192.168.1.50' -and $oldTermIp -ne '192.168.1.16') {
    $customOk = $false
    $tcpCheck = $null
    try {
        $tcpCheck = New-Object System.Net.Sockets.TcpClient
        $arCheck = $tcpCheck.BeginConnect($oldTermIp, $oldTermPort, $null, $null)
        if ($arCheck.AsyncWaitHandle.WaitOne(700, $false) -and $tcpCheck.Connected) {
            $tcpCheck.EndConnect($arCheck)
            $customOk = $true
        }
    } catch {}
    finally { if ($tcpCheck) { try { $tcpCheck.Close() } catch {} } }

    if ($customOk) {
        $w2Ip = $oldTermIp
        $w2Port = $oldTermPort
        Write-Host "      -> IP teminal aktif detekte nan terminal.json (${w2Ip}:${w2Port}) -- konseve!" -ForegroundColor Green
    } else {
        Write-Host "      -> [ATANSYON] terminal.json te gen move IP ki pa reponn ($oldTermIp) -- remete l fiks sou $w2Ip!" -ForegroundColor Yellow
    }
}
$termJson = "{`"ip`":`"$w2Ip`",`"port`":$w2Port}"
$termJson | Set-Content -Path "$gymDir\terminal.json" -Encoding ASCII
if (Test-Path "$gymDir\app") {
    $termJson | Set-Content -Path "$gymDir\app\terminal.json" -Encoding ASCII
}
New-Item -ItemType Directory -Force -Path 'C:\ProgramData\SecurGYM' | Out-Null
$termJson | Set-Content -Path 'C:\ProgramData\SecurGYM\gadyen.json' -Encoding ASCII

# 5. Netwayaj kach Chrome ak Microsoft Edge SAN FASE Cookies / Favoris / Modpas
Write-Host "[4/7] Netwaye kach Chrome ak Edge (san efase cookies, favoris, ni modpas)..." -ForegroundColor Yellow
foreach ($bName in @('msedge', 'chrome')) {
    $procs = @(Get-Process -Name $bName -ErrorAction SilentlyContinue)
    if ($procs.Count -gt 0) {
        $procs | ForEach-Object { try { $_.CloseMainWindow() | Out-Null } catch {} }
        Start-Sleep -Milliseconds 900
        Stop-Process -Name $bName -Force -ErrorAction SilentlyContinue
    }
}
Start-Sleep -Milliseconds 400

$browserUserDataRoots = @(
    "$gymDir\data\profile",
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data",
    "$env:LOCALAPPDATA\Google\Chrome\User Data"
)
$cleanedProfiles = 0
foreach ($rootPath in $browserUserDataRoots) {
    if (-not (Test-Path $rootPath)) { continue }
    $profileDirs = @()
    if (Test-Path "$rootPath\Default") { $profileDirs += "$rootPath\Default" }
    Get-ChildItem -Path $rootPath -Directory -Filter 'Profile *' -ErrorAction SilentlyContinue | ForEach-Object { $profileDirs += $_.FullName }
    foreach ($profDir in $profileDirs) {
        foreach ($sub in @(
            'Cache',
            'Code Cache',
            'GPUCache',
            'ShaderCache',
            'Service Worker\CacheStorage',
            'Service Worker\ScriptCache',
            'Service Worker\Database'
        )) {
            $target = Join-Path $profDir $sub
            if (Test-Path $target) {
                Remove-Item -Path $target -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
        $cleanedProfiles++
    }
}
Write-Host "      -> Kach Chrome/Edge netwaye pwop ($cleanedProfiles pwofil). Cookies/Modpas entak!" -ForegroundColor Green

# 6. Fose rezo Ethernet/Dock + Gadyen SYSTEM (150ms, 0ms DAD, pa JANM touche Wi-Fi)
Write-Host "[5/7] Fose rezo Ethernet/Dock (192.168.1.50) + koupe domi USB/PCIe + Gadyen SYSTEM..." -ForegroundColor Yellow
$skipNicRegex = 'Wi-?Fi|Wireless|WLAN|802\.11|Bluetooth|Virtual|VPN|Loopback|Hyper-V|VMware|TAP|WSL|vEthernet|Docker|WAN Miniport|Npcap|Tailscale|ZeroTier|WireGuard|OpenVPN|Radmin|Hamachi|Remote NDIS|iPhone|Android|Cellular|WWAN|Mobile|Teredo|ISATAP|6to4|Fortinet|Cisco|AnyConnect|NordLynx|Proton|Cloudflare|WARP'

# Reaktive kat Ethernet/Dock fizik ki Disabled SELMAN si okenn kat kab pa deja Up
$upWiredNow = @(Get-NetAdapter | Where-Object {
    $_.Status -eq 'Up' -and $_.Virtual -ne $true -and $_.InterfaceDescription -notmatch $skipNicRegex
})
if ($upWiredNow.Count -eq 0) {
    $disabledWired = @(Get-NetAdapter | Where-Object {
        $_.Status -eq 'Disabled' -and $_.Virtual -ne $true -and $_.InterfaceDescription -notmatch $skipNicRegex
    })
    foreach ($da in $disabledWired) {
        Write-Host "      -> Kat '$($da.Name)' te Disabled, ap reaktive l..." -ForegroundColor Cyan
        Enable-NetAdapter -Name $da.Name -Confirm:$false -ErrorAction SilentlyContinue
    }
    if ($disabledWired.Count -gt 0) { Start-Sleep -Seconds 2 }
}

$gadyenPath = "$gymDir\Gadyen_Ultime.ps1"
if (Test-Path $gadyenPath) {
    $gadyenOut = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $gadyenPath -Enstale -ForceReset 2>&1
    foreach ($line in $gadyenOut) {
        if ($line) { Write-Host "      $line" -ForegroundColor Gray }
    }
}

function Get-WiredAdaptersNow {
    return @(Get-NetAdapter | Where-Object {
        $_.Virtual -ne $true -and $_.InterfaceDescription -notmatch $skipNicRegex
    })
}

$wiredAdapters = @(Get-WiredAdaptersNow)
$activeW2Adapter = $wiredAdapters | Where-Object {
    $null -ne (Get-NetIPAddress -InterfaceIndex $_.ifIndex -IPAddress '192.168.1.50' -AddressFamily IPv4 -ErrorAction SilentlyContinue)
} | Select-Object -First 1

if ($wiredAdapters.Count -eq 0) {
    Write-Host "      -> [ATANSYON] Windows pa detekte OKENN kat Ethernet/USB-Dock! Verifye USB Dock la." -ForegroundColor Red
} else {
    foreach ($wa in $wiredAdapters) {
        $ips = @((Get-NetIPAddress -InterfaceIndex $wa.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue).IPAddress) -join ', '
        if (-not $ips) { $ips = 'Okenn IP' }
        $col = if ($wa.Status -eq 'Up') { 'Green' } else { 'DarkYellow' }
        Write-Host "      -> Kat kab: $($wa.Name) | Eta=$($wa.Status) | Vites=$($wa.LinkSpeed) | IP=[$ips] | $($wa.InterfaceDescription)" -ForegroundColor $col
    }
}

$taskObj = Get-ScheduledTask -TaskName 'SecurGYM_Gadyen' -ErrorAction SilentlyContinue
$mediaVal = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'DisableDHCPMediaSense' -ErrorAction SilentlyContinue).DisableDHCPMediaSense
Write-Host "      -> Tach SYSTEM  : $(if ($taskObj) { $taskObj.State } else { 'Pa jwenn' }) | DisableDHCPMediaSense=$mediaVal" -ForegroundColor Cyan

# 7. Tcheke + Rekipere teminal BioEntry W2 (Ping + TCP 51211 + Restart NIC + UDP Search)
Write-Host "[6/7] Tcheke ak rekipere teminal BioEntry W2 (${w2Ip}:${w2Port})..." -ForegroundColor Yellow

function Test-FastPing([string]$ipAddr) {
    try {
        $p = New-Object System.Net.NetworkInformation.Ping
        $rep = $p.Send($ipAddr, 300)
        $p.Dispose()
        return ($rep -and $rep.Status -eq 'Success')
    } catch { return $false }
}

function Test-W2Tcp([string]$ipAddr, [int]$port = 51211) {
    $tcp = $null
    try {
        $tcp = New-Object System.Net.Sockets.TcpClient
        $ar = $tcp.BeginConnect($ipAddr, $port, $null, $null)
        $ok = $ar.AsyncWaitHandle.WaitOne(600, $false)
        if ($ok -and $tcp.Connected) {
            $tcp.EndConnect($ar)
            return $true
        }
        return $false
    } catch { return $false }
    finally { if ($tcp) { try { $tcp.Close() } catch {} } }
}

function Test-W2Reachable([string]$ipAddr, [int]$port = 51211) {
    if (Test-FastPing $ipAddr) { return $true }
    if (Test-W2Tcp $ipAddr $port) { return $true }
    return $false
}

$w2Online = $false
for ($attempt = 1; $attempt -le 5; $attempt++) {
    if (Test-W2Reachable $w2Ip $w2Port) { $w2Online = $true; break }
    Start-Sleep -Milliseconds 250
}

# Si W2 poko reponn epi gen yon kat kab prezan, fe yon reset pwop sou kat kab la (san touche Wi-Fi)
if (-not $w2Online -and $activeW2Adapter) {
    Write-Host "      -> W2 poko reponn $w2Ip, ap redemare kat Ethernet/Dock '$($activeW2Adapter.Name)' + netwaye ARP..." -ForegroundColor DarkYellow
    arp -d $w2Ip 2>$null | Out-Null
    Remove-NetNeighbor -InterfaceIndex $activeW2Adapter.ifIndex -IPAddress $w2Ip -Confirm:$false -ErrorAction SilentlyContinue
    Restart-NetAdapter -Name $activeW2Adapter.Name -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
    if (Test-Path $gadyenPath) {
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $gadyenPath -Enstale -ForceReset | Out-Null
    }
    Start-Sleep -Milliseconds 700
    for ($attempt = 1; $attempt -le 6; $attempt++) {
        if (Test-W2Reachable $w2Ip $w2Port) { $w2Online = $true; break }
        Start-Sleep -Milliseconds 300
    }
}

# Si W2 toujou poko reponn, fe UDP broadcast search sou kat kab la (menm si Wi-Fi a sou 192.168.1.x!)
$toolExe = "$gymDir\biostar_tool.exe"
$dllDir = "$gymDir\Lib\Window\lib\x64"
if (-not $w2Online -and (Test-Path $toolExe) -and (Test-Path "$dllDir\BS_SDK_V2.dll")) {
    Write-Host "      -> Ap chache teminal W2 sou kab la pa UDP broadcast..." -ForegroundColor DarkYellow
    $activeW2Adapter = @(Get-WiredAdaptersNow) | Where-Object {
        $null -ne (Get-NetIPAddress -InterfaceIndex $_.ifIndex -IPAddress '192.168.1.50' -AddressFamily IPv4 -ErrorAction SilentlyContinue)
    } | Select-Object -First 1

    try {
        # Bese metric kat Ethernet la a 5 pandan search la pou UDP broadcast pase pa kab la (pa Wi-Fi)
        if ($activeW2Adapter) {
            Set-NetIPInterface -InterfaceIndex $activeW2Adapter.ifIndex -AddressFamily IPv4 -InterfaceMetric 5 -ErrorAction SilentlyContinue
        }
        Push-Location $dllDir
        $found = @(& $toolExe $dllDir search 2>$null | Where-Object { $_ -like "device`t*" })
        foreach ($d in $found) {
            $parts = $d -split "`t"
            if ($parts.Length -ge 4 -and $parts[3]) {
                Write-Host "      -> Jwenn W2: id=$($parts[1]) sou IP=$($parts[3])" -ForegroundColor Cyan
                if ($parts[3] -ne $w2Ip) {
                    Write-Host "      -> Ap remete IP fiks W2 a sou $w2Ip (san DHCP)..." -ForegroundColor Yellow
                    & $toolExe $dllDir setip $parts[1] $w2Ip 255.255.255.0 0.0.0.0 | Out-Null
                    Start-Sleep -Seconds 4
                }
            }
        }
        Pop-Location
    } finally {
        if ($activeW2Adapter) {
            Set-NetIPInterface -InterfaceIndex $activeW2Adapter.ifIndex -AddressFamily IPv4 -InterfaceMetric 500 -ErrorAction SilentlyContinue
        }
    }

    arp -d $w2Ip 2>$null | Out-Null
    for ($attempt = 1; $attempt -le 6; $attempt++) {
        if (Test-W2Reachable $w2Ip $w2Port) { $w2Online = $true; break }
        Start-Sleep -Milliseconds 300
    }
}

if ($w2Online) {
    Write-Host "      -> W2 AN LIY (${w2Ip}:${w2Port} [ONLINE])!" -ForegroundColor Green
    if ((Test-Path $toolExe) -and (Test-Path "$dllDir\BS_SDK_V2.dll")) {
        Push-Location $dllDir
        & $toolExe $dllDir fpfix $w2Ip $w2Port | Out-Null
        Pop-Location
    }
} else {
    Write-Host "      -> [ATANSYON] W2 poko reponn ${w2Ip}:${w2Port}." -ForegroundColor Red
    if ($activeW2Adapter -and $activeW2Adapter.Status -ne 'Up') {
        Write-Host "         KAZ POSIB: Kat '$($activeW2Adapter.Name)' montre Eta=$($activeW2Adapter.Status) (pa gen siyal elektrik sou kab RJ45/kouran W2)." -ForegroundColor Yellow
    } else {
        Write-Host "         KAZ POSIB: Verifye kouran 12V W2 a, kab RJ45 la, oswa reboot teminal W2 a (dekonekte/rekonekte kouran li)." -ForegroundColor Yellow
    }
}

# 8. Anrejistre demaraj otomatik PEMANAN pou SecurGYM AccessAgent (:47811)
Write-Host "[7/7] Anrejistre demaraj otomatik Windows + Watchdog pou Ajan (:47811)..." -ForegroundColor Yellow
$vbsAgent = "$gymDir\Demarrer_Agent_Silencieux.vbs"

Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'SecurGYM_AccessAgent' -Value "wscript.exe `"$vbsAgent`"" -Type String -Force -ErrorAction SilentlyContinue

$currentUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
$userPr = New-ScheduledTaskPrincipal -UserId $currentUser -LogonType Interactive -RunLevel Limited
$userSet = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable `
    -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) -MultipleInstances IgnoreNew

if (Test-Path $vbsAgent) {
    $act = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument "`"$vbsAgent`"" -WorkingDirectory $gymDir
    $t1 = New-ScheduledTaskTrigger -AtLogOn -User $currentUser
    $t2 = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 2) -RepetitionDuration (New-TimeSpan -Days 3650)
    Register-ScheduledTask -TaskName 'SecurGYM_AccessAgent' -Action $act -Trigger @($t1, $t2) -Settings $userSet -Principal $userPr -Force | Out-Null
    Start-Process wscript.exe -ArgumentList "`"$vbsAgent`"" -WorkingDirectory $gymDir -WindowStyle Hidden
}

# Verifye si Ajan an reponn + fose l siveye 192.168.1.41
$agentLive = $false
$agentVer = '?'
$doorLive = $false
for ($i = 1; $i -le 18; $i++) {
    try {
        $h = Invoke-RestMethod -Uri 'http://127.0.0.1:47811/health' -TimeoutSec 2 -ErrorAction Stop
        if ($h -and $h.version) {
            $agentVer = [string]$h.version
            $agentLive = $true
            $doorLive = [bool]$h.door_connected
            break
        }
    } catch {}
    Start-Sleep -Milliseconds 500
}

if ($agentLive) {
    try {
        $watchResp = Invoke-RestMethod -Uri 'http://127.0.0.1:47811/api/terminals/watch' -Method Post -ContentType 'application/json' -Body $termJson -TimeoutSec 4 -ErrorAction Stop
        if ($watchResp -and $watchResp.online) { $doorLive = $true }
    } catch {}
    if (-not $doorLive -and $w2Online) {
        Start-Sleep -Seconds 2
        try {
            $h2 = Invoke-RestMethod -Uri 'http://127.0.0.1:47811/health' -TimeoutSec 2 -ErrorAction Stop
            if ($h2) { $doorLive = [bool]$h2.door_connected }
        } catch {}
    }
}

Write-Host ""
Write-Host "========================================================================" -ForegroundColor $(if ($w2Online -or $doorLive) { 'Green' } else { 'Yellow' })
Write-Host "  REZYME REPARASYON ULTIME SECERGYM" -ForegroundColor $(if ($w2Online -or $doorLive) { 'Green' } else { 'Yellow' })
Write-Host "  - Dosye USB/SSD : $gymDir" -ForegroundColor Green
Write-Host "  - Ajan SecurGYM : v$agentVer $(if ($agentLive) { '[AKTIF - :47811]' } else { '[Ap demare :47811]' })" -ForegroundColor $(if ($agentLive) { 'Green' } else { 'Yellow' })
Write-Host "  - Gadyen SYSTEM : Tach SecurGYM_Gadyen (150ms, 0ms DAD, san domi USB/PCIe)" -ForegroundColor Green
Write-Host "  - Kat Dock/W2   : $(if ($activeW2Adapter) { "$($activeW2Adapter.Name) ($($activeW2Adapter.Status)) -> 192.168.1.50 [FIKS PEMANAN]" } else { 'Okenn kat kab detekte (verifye USB/RJ45)' })" -ForegroundColor $(if ($activeW2Adapter -and $activeW2Adapter.Status -eq 'Up') { 'Green' } else { 'Yellow' })
Write-Host "  - Teminal W2    : $w2Ip $(if ($w2Online -or $doorLive) { '[KONEKTE / ONLINE]' } else { '[PA REPONN - verifye kab/kouran W2]' })" -ForegroundColor $(if ($w2Online -or $doorLive) { 'Green' } else { 'Red' })
Write-Host "  - Kach Edge/Chrome : Netwaye pwop (Web Vercel + Local pare)" -ForegroundColor Green
Write-Host "========================================================================" -ForegroundColor $(if ($w2Online -or $doorLive) { 'Green' } else { 'Yellow' })
Write-Host ""
Write-Host "ENPOTAN NAN APP WEB LA: Nan Paramet -> Biyometri, asire IP Teminal la se 192.168.1.41 epi klike Anrejistre." -ForegroundColor Cyan
Write-Host "Ou met ouvri Chrome / Edge sou https://gymdesk.vercel.app kounye a!" -ForegroundColor Cyan
Start-Sleep -Seconds 4
