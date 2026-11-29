# THE VOID // Tiling — points komorebi at this folder and starts it.
# Requires: winget install LGUG2Z.komorebi LGUG2Z.whkd
param([switch]$Autostart)

$here = $PSScriptRoot

# komorebi reads komorebi.json, komorebi.bar.json and applications.json from here
[Environment]::SetEnvironmentVariable('KOMOREBI_CONFIG_HOME', $here, 'User')
$env:KOMOREBI_CONFIG_HOME = $here

# whkd always reads ~/.config/whkdrc
$whkdDir = Join-Path $env:USERPROFILE '.config'
New-Item -ItemType Directory -Force $whkdDir | Out-Null
Copy-Item (Join-Path $here 'whkdrc') (Join-Path $whkdDir 'whkdrc') -Force

$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')

komorebic stop --whkd --bar 2>$null
komorebic start --whkd --bar

if ($Autostart) { komorebic enable-autostart --whkd --bar }
