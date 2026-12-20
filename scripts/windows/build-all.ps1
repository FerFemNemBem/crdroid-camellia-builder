# build-all.ps1 - everything in one go on Windows 10/11: from a fresh PC to a finished crDroid build.
# Start it with a double-click on build-all.bat in the repository folder. It
#   1. installs WSL if it is missing (one administrator prompt, then restart Windows and start build-all.bat again)
#   2. suggests WSL memory/swap settings in %USERPROFILE%\.wslconfig and applies them if you agree
#   3. creates its own WSL distribution (Ubuntu 24.04) in a folder you choose (needs DISK_GB from lib.sh)
#   4. creates config.env (results go to a Windows folder next to this repository) if it does not exist
#   5. sets up Ubuntu (scripts/01-setup-host.sh, no questions)
#   6. runs scripts/build-all.sh: check, downloads, sources, keys, prepare, build (several hours, inside tmux)
# Safe to start again at any time: finished parts are detected and skipped; a running build is shown again.
#   powershell -ExecutionPolicy Bypass -File scripts\windows\build-all.ps1 [-Restart] [-Distro <name>] [-Location <folder>]
param([switch]$Restart, [string]$Distro, [string]$Location)
$ErrorActionPreference = 'Continue'
$env:WSL_UTF8 = '1'
$Root   = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$UbuntuBase = 'https://releases.ubuntu.com/noble'   # newest Ubuntu 24.04 WSL image + SHA256SUMS
function Finish($code) { Read-Host 'Press Enter to close this window'; exit $code }
function Distros { (& wsl.exe -l -q 2>$null) -replace "`0", '' | ForEach-Object { $_.Trim() } | Where-Object { $_ } }
function Step($t) { Write-Host ''; Write-Host "=== $t ===" -ForegroundColor Green }
function CfgValue($name, $default) {
    foreach ($f in (Join-Path $Root 'config.env'), (Join-Path $Root 'config.env.example')) {
        if (Test-Path $f) {
            $line = Get-Content $f | Where-Object { $_ -match "^\s*$name\s*=" } | Select-Object -Last 1
            if ($line) { return ($line -replace "^\s*$name\s*=\s*", '' -replace '#.*$', '').Trim().Trim('"').Trim("'") }
        }
    }
    return $default
}
function LibValue($name) {
    $line = Get-Content (Join-Path $Root 'scripts\lib.sh') | Where-Object { $_ -match "^$name=" } | Select-Object -First 1
    return ($line -replace "^$name=", '' -replace '\s*#.*$', '').Trim().Trim('"')
}
$Android = LibValue 'ANDROID_VERSION'
$SwapGB  = [int](LibValue 'MIN_SWAP_GB')
$DiskGB  = [int](LibValue 'DISK_GB')
if (-not $Distro) { $Distro = CfgValue 'WSL_DISTRO' "crdroid-camellia-$Android" }
Write-Host "crdroid-camellia-builder - Android $Android - WSL distribution '$Distro'" -ForegroundColor Cyan
Write-Host "Repository: $Root"

# ---------- 1) WSL ----------
Step 'WSL'
& wsl.exe --status *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host 'WSL is not installed yet. An administrator prompt follows - please confirm it.' -ForegroundColor Yellow
    Start-Process -Verb RunAs -Wait -FilePath 'wsl.exe' -ArgumentList '--install', '--no-distribution'
    Write-Host 'WSL is installed. Please RESTART Windows, then start build-all.bat again.' -ForegroundColor Yellow
    Finish 0
}
& wsl.exe --update *> $null
Write-Host 'installed'

# ---------- 2) .wslconfig ----------
Step 'WSL memory (.wslconfig)'
$ramGB = [math]::Floor((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
# leave Windows at least 16 GB (and never give WSL more than 80 %): otherwise Windows runs out of
# memory during the build, becomes unusable and may kill the WSL VM (lost writes, damaged disk).
# Smaller PCs (less than 48 GB, e.g. a 32 GB laptop): Windows keeps 8 GB - the PC is then busy with
# the build only - and a bigger swap makes up for the missing RAM.
if ($ramGB -ge 48) { $memGB = [math]::Min([math]::Floor($ramGB * 0.8), $ramGB - 16) }
else { $memGB = $ramGB - 8; $SwapGB = [math]::Max($SwapGB, 32) }
$want = [ordered]@{ memory = "${memGB}GB"; processors = "$([Environment]::ProcessorCount)"; swap = "${SwapGB}GB" }
$cfg  = Join-Path $env:USERPROFILE '.wslconfig'
$old  = if (Test-Path $cfg) { @(Get-Content $cfg) } else { @() }
$new  = [System.Collections.Generic.List[string]]::new()
$inSec = $false; $done = @{}
foreach ($z in $old) {
    if ($z -match '^\s*\[(.+)\]\s*$') {
        if ($inSec) { foreach ($k in $want.Keys) { if (-not $done[$k]) { $new.Add("$k=$($want[$k])"); $done[$k] = $true } } }
        $inSec = ($Matches[1] -eq 'wsl2')
    } elseif ($inSec -and $z -match '^\s*([A-Za-z]+)\s*=') {
        $k = $Matches[1]
        if ($want.Contains($k)) {
            # never lower an existing swap value
            if ($k -eq 'swap' -and $z -match '=\s*(\d+)\s*GB' -and [int]$Matches[1] -ge $SwapGB) { $new.Add($z.Trim()) } else { $new.Add("$k=$($want[$k])") }
            $done[$k] = $true; continue
        }
    }
    $new.Add($z)
}
if ($inSec) { foreach ($k in $want.Keys) { if (-not $done[$k]) { $new.Add("$k=$($want[$k])"); $done[$k] = $true } } }
if (-not ($old -match '^\s*\[wsl2\]\s*$')) { $new.Add('[wsl2]'); foreach ($k in $want.Keys) { $new.Add("$k=$($want[$k])") } }
if ((($old -join "`n").Trim()) -ne (($new -join "`n").Trim())) {
    Write-Host "Your PC has $ramGB GB RAM. Recommended for building (applies to ALL WSL distributions):" -ForegroundColor Cyan
    $want.GetEnumerator() | ForEach-Object { Write-Host "  $($_.Key)=$($_.Value)" }
    $a = Read-Host "Write these values to $cfg ? (Y/n)"
    if ($a -ne 'n') {
        if (Test-Path $cfg) { Copy-Item $cfg "$cfg.backup" -Force; Write-Host "old file saved as $cfg.backup" }
        Set-Content -Path $cfg -Value $new -Encoding ascii
        Write-Host 'They take effect after "wsl --shutdown" - this stops ALL running WSL distributions.' -ForegroundColor Yellow
        $a = Read-Host 'Run "wsl --shutdown" now? (y/N)'
        if ($a -eq 'y') { & wsl.exe --shutdown }
    }
} else { Write-Host 'already fine' }
if ($ramGB -lt 30) { Write-Host "WARNING: only $ramGB GB RAM - the build will be very slow or fail (docs/requirements.md)." -ForegroundColor Yellow }
elseif ($ramGB -lt 48) { Write-Host "NOTE: $ramGB GB RAM - the build works but takes longer; do not use the PC for anything else while it runs." -ForegroundColor Yellow }

# ---------- 3) distribution ----------
Step "WSL distribution '$Distro'"
if ((Distros) -contains $Distro) { Write-Host 'exists' }
else {
    if (-not $Location) {
        $def = Join-Path ((Split-Path $Root -Qualifier) + '\') "WSL\$Distro"
        Write-Host "The distribution needs about $DiskGB GB, preferably on an SSD."
        $Location = Read-Host "Folder for its virtual disk [$def]"
        if (-not $Location) { $Location = $def }
    }
    New-Item -ItemType Directory -Force -Path $Location | Out-Null
    $free = [math]::Floor((Get-PSDrive -Name (Split-Path $Location -Qualifier).TrimEnd(':')).Free / 1GB)
    if ($free -lt $DiskGB) {
        $a = Read-Host "Only $free GB free on $(Split-Path $Location -Qualifier) (about $DiskGB GB needed). Continue anyway? (y/N)"
        if ($a -ne 'y') { Finish 1 }
    }
    # the newest Ubuntu 24.04 WSL image (ubuntu-24.04.x-wsl-amd64.wsl, a tar archive), checked against SHA256SUMS
    $ProgressPreference = 'SilentlyContinue'
    $img = $null
    try {
        $sums = (Invoke-WebRequest -Uri "$UbuntuBase/SHA256SUMS" -UseBasicParsing).Content
        if ($sums -is [byte[]]) { $sums = [Text.Encoding]::ASCII.GetString($sums) }
        $img = ($sums -split "`r?`n") | ForEach-Object {
            if ($_ -match '^([0-9a-f]{64}) \*?(ubuntu-(24\.04(\.\d+)?)-wsl-amd64\.wsl)\s*$') {
                [pscustomobject]@{ Hash = $Matches[1]; Name = $Matches[2]; Ver = [version]$Matches[3] }
            }
        } | Sort-Object Ver -Descending | Select-Object -First 1
    } catch { Write-Host $_.Exception.Message -ForegroundColor Red }
    if (-not $img) { Write-Host "Could not find the Ubuntu 24.04 WSL image on $UbuntuBase" -ForegroundColor Red; Finish 1 }
    $tar = Join-Path $Location $img.Name
    if (-not ((Test-Path $tar) -and (Get-FileHash $tar -Algorithm SHA256).Hash -eq $img.Hash)) {
        Write-Host "Downloading $($img.Name) (about 400 MB) ..."
        Invoke-WebRequest -Uri "$UbuntuBase/$($img.Name)" -OutFile $tar -UseBasicParsing
        if (-not ((Test-Path $tar) -and (Get-FileHash $tar -Algorithm SHA256).Hash -eq $img.Hash)) {
            Write-Host 'The Ubuntu image is incomplete or damaged - start build-all.bat again.' -ForegroundColor Red
            Remove-Item $tar -ErrorAction SilentlyContinue; Finish 1
        }
    }
    & wsl.exe --import $Distro $Location $tar --version 2
    if (-not ((Distros) -contains $Distro)) { Write-Host 'Creating the distribution failed.' -ForegroundColor Red; Finish 1 }
    Remove-Item $tar -ErrorAction SilentlyContinue
    & wsl.exe --terminate $Distro
    # no sparse disk on purpose: it lost data on my machine after a hard WSL stop (docs/troubleshooting.md)
    & wsl.exe --manage $Distro --set-sparse false
    Write-Host "created in $Location"
}
$Repo = (& wsl.exe -d $Distro -u root --exec wslpath -a $Root | Select-Object -First 1)
if (-not $Repo) { Write-Host "Could not translate $Root into a WSL path." -ForegroundColor Red; Finish 1 }

# ---------- 4) config.env ----------
Step 'config.env'
$conf = Join-Path $Root 'config.env'
if (Test-Path $conf) { Write-Host 'exists - your settings are used' }
else {
    $out = Join-Path (Split-Path $Root -Parent) "crdroid$Android-out"
    New-Item -ItemType Directory -Force -Path $out | Out-Null
    $outWsl = (& wsl.exe -d $Distro -u root --exec wslpath -a $out | Select-Object -First 1)
    (Get-Content (Join-Path $Root 'config.env.example')) `
        -replace '^OUTPUT_DIR=.*$', "OUTPUT_DIR=`"$outWsl`"" `
        -replace '^WSL_DISTRO=.*$', "WSL_DISTRO=`"$Distro`"" | Set-Content -Path $conf -Encoding ascii
    Write-Host "created - finished builds will be in $out"
}

# ---------- 5) Ubuntu ----------
Step 'Ubuntu setup (scripts/01-setup-host.sh)'
$user = (($env:USERNAME).ToLower() -replace '[^a-z0-9]', '')
if ($user -notmatch '^[a-z]') { $user = 'builder' }
& wsl.exe -d $Distro -u root --exec test -f /var/lib/crdroid-camellia-builder.setup
if ($LASTEXITCODE -eq 0) { Write-Host 'already done' }
else {
    & wsl.exe -d $Distro -u root --exec bash "$Repo/scripts/01-setup-host.sh" --create-user $user
    if ($LASTEXITCODE -ne 0) { Write-Host 'Setup failed - see the messages above.' -ForegroundColor Red; Finish 1 }
    & wsl.exe --terminate $Distro      # makes the new default user and systemd effective
}

# ---------- 6) build ----------
Step 'Build (scripts/build-all.sh)'
Write-Host 'The first build takes several hours. You can close the window - the build keeps running;' -ForegroundColor Cyan
Write-Host 'start build-all.bat again to see it.' -ForegroundColor Cyan
$opt = if ($Restart) { '--restart' } else { '' }
if ($opt) { & wsl.exe -d $Distro --cd ~ --exec bash "$Repo/scripts/build-all.sh" $opt }
else { & wsl.exe -d $Distro --cd ~ --exec bash "$Repo/scripts/build-all.sh" }
Finish 0
