# THE VOID // Tiling tray — on/off toggle and Stream Mode in the taskbar notification area.
# Left-click toggles tiling. Right-click for the menu.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
. (Join-Path $PSScriptRoot 'void-common.ps1')

# One tray only
$mutex = New-Object System.Threading.Mutex($false, 'Local\VOID-Tiling-Tray')
if (-not $mutex.WaitOne(0)) { exit }

function New-VoidIcon([System.Drawing.Color]$ring) {
    $bmp = New-Object System.Drawing.Bitmap 32, 32
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(5, 5, 5))), 1, 1, 30, 30)
    $pen = New-Object System.Drawing.Pen $ring, 3.5
    $g.DrawEllipse($pen, 7, 7, 18, 18)
    $g.DrawLine($pen, 16, 2, 16, 30)
    $g.Dispose()
    [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
}

$iconOn = New-VoidIcon ([System.Drawing.Color]::FromArgb(255, 26, 26))      # Neon Crimson
$iconOff = New-VoidIcon ([System.Drawing.Color]::FromArgb(96, 96, 96))      # Ash Gray
$iconStream = New-VoidIcon ([System.Drawing.Color]::FromArgb(139, 0, 0))    # Blood Red

$tray = New-Object System.Windows.Forms.NotifyIcon
$menu = New-Object System.Windows.Forms.ContextMenuStrip
$miDashboard = $menu.Items.Add('Open Dashboard')
$miDashboard.Font = New-Object System.Drawing.Font($miDashboard.Font, [System.Drawing.FontStyle]::Bold)
[void]$menu.Items.Add('-')
$miToggle = $menu.Items.Add('Turn tiling OFF')
$miStream = $menu.Items.Add('Stream Mode (stop tiling)')
[void]$menu.Items.Add('-')
$miReload = $menu.Items.Add('Reload config')
$miFolder = $menu.Items.Add('Open config folder')
$miAuto = New-Object System.Windows.Forms.ToolStripMenuItem 'Start tray at login'
$miAuto.CheckOnClick = $true
[void]$menu.Items.Add($miAuto)
[void]$menu.Items.Add('-')
$miExit = $menu.Items.Add('Exit tray')
$tray.ContextMenuStrip = $menu

$startupLnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'THE VOID Tiling.lnk'
$miAuto.Checked = Test-Path $startupLnk

function Update-Tray {
    switch (Get-TilingState) {
        'ON' {
            $tray.Icon = $iconOn; $tray.Text = 'THE VOID // Tiling: ON'
            $miToggle.Text = 'Turn tiling OFF'; $miStream.Text = 'Stream Mode (stop tiling)'; $miStream.Enabled = $true
        }
        'STREAM' {
            $tray.Icon = $iconStream; $tray.Text = 'THE VOID // STREAM MODE'
            $miToggle.Text = 'Exit Stream Mode (tiling ON)'; $miStream.Text = 'Stream Mode is active'; $miStream.Enabled = $false
        }
        'OFF' {
            $tray.Icon = $iconOff; $tray.Text = 'THE VOID // Tiling: OFF'
            $miToggle.Text = 'Turn tiling ON'; $miStream.Text = 'Stream Mode (stop tiling)'; $miStream.Enabled = $true
        }
    }
}

function Switch-Tiling {
    if (Test-Tiling) { Stop-Tiling } else { Start-Tiling }
    Update-Tray
}

$tray.add_MouseClick({ param($s, $e) if ($e.Button -eq 'Left') { Switch-Tiling } })
$miDashboard.add_Click({ Start-Dashboard })
$miToggle.add_Click({ Switch-Tiling })
$miStream.add_Click({
    Enter-StreamMode; Update-Tray
    $tray.ShowBalloonTip(2500, 'STREAM MODE', 'Tiling stopped. Windows are back to normal.', 'None')
})
$miReload.add_Click({ Invoke-ReloadConfig })
$miFolder.add_Click({ Start-Process explorer $VoidHome })
$miAuto.add_Click({
    if ($miAuto.Checked) {
        Copy-Item (Join-Path $VoidHome 'THE VOID Tiling.lnk') $startupLnk -Force
    } else {
        Remove-Item $startupLnk -ErrorAction SilentlyContinue
    }
})
$miExit.add_Click({ $tray.Visible = $false; [System.Windows.Forms.Application]::Exit() })

# Picks up changes made elsewhere (hotkeys, dashboard, komorebic in a terminal)
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 2000
$timer.add_Tick({ Update-Tray })
$timer.Start()

Update-Tray
$tray.Visible = $true
[System.Windows.Forms.Application]::Run()
$tray.Dispose()
$mutex.ReleaseMutex()
