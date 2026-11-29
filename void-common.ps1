# THE VOID // Tiling — shared on/off/stream logic, dot-sourced by the tray, dashboard and stream-mode.ps1.
$VoidHome = $PSScriptRoot
$Komorebic = 'C:\Program Files\komorebi\bin\komorebic.exe'
$VoidStateDir = Join-Path $env:LOCALAPPDATA 'void-tiling'
$VoidStreamFlag = Join-Path $VoidStateDir 'stream.flag'
New-Item -ItemType Directory -Force $VoidStateDir | Out-Null

$env:KOMOREBI_CONFIG_HOME = $VoidHome
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')

function Test-Tiling { [bool](Get-Process komorebi -ErrorAction SilentlyContinue) }
function Test-StreamMode { Test-Path $VoidStreamFlag }

function Get-TilingState {
    if (Test-Tiling) { 'ON' } elseif (Test-StreamMode) { 'STREAM' } else { 'OFF' }
}

function Copy-Hotkeys {
    $dir = Join-Path $env:USERPROFILE '.config'
    New-Item -ItemType Directory -Force $dir | Out-Null
    Copy-Item (Join-Path $VoidHome 'whkdrc') (Join-Path $dir 'whkdrc') -Force
}

function Start-Tiling {
    Remove-Item $VoidStreamFlag -ErrorAction SilentlyContinue
    Copy-Hotkeys
    Start-Process $Komorebic -ArgumentList 'start', '--whkd', '--bar' -WindowStyle Hidden -Wait
}

function Stop-Tiling {
    # komorebic stop restores every managed window to a normal, untiled state
    Start-Process $Komorebic -ArgumentList 'stop', '--whkd', '--bar' -WindowStyle Hidden -Wait
    Start-Sleep -Milliseconds 500
    Stop-Process -Name komorebi-bar, whkd, komorebi -Force -ErrorAction SilentlyContinue
}

function Enter-StreamMode {
    New-Item -ItemType File -Force $VoidStreamFlag | Out-Null
    if (Test-Tiling) { Stop-Tiling }
}

function Invoke-ReloadConfig {
    if (Test-Tiling) { Start-Process $Komorebic -ArgumentList 'reload-configuration' -WindowStyle Hidden -Wait }
}

function Restart-Hotkeys {
    Copy-Hotkeys
    if (Get-Process whkd -ErrorAction SilentlyContinue) {
        Stop-Process -Name whkd -Force -ErrorAction SilentlyContinue
        Start-Process whkd -WindowStyle Hidden
    }
}

function Start-Dashboard {
    Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile -STA -ExecutionPolicy Bypass -File `"$VoidHome\VOID-Dashboard.ps1`""
}
