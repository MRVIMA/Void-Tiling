# THE VOID // Tiling

Niri-style scrolling tiling for Windows 11, built on [komorebi](https://github.com/LGUG2Z/komorebi) + whkd and themed with THE VOID brand palette.

Niri itself (`../niri-extract/niri-main`) is a Linux Wayland compositor and cannot run natively on Windows; this is the Windows equivalent.

## Files

| File | Purpose |
|---|---|
| `komorebi.json` | Window manager: VOID palette borders, Scrolling layout workspaces, animations |
| `komorebi.bar.json` | Status bar, lower monitor (index 0) |
| `komorebi.bar.top.json` | Status bar, top monitor (index 1) |
| `whkdrc` | Hotkeys (copied to `~/.config/whkdrc` by the installer) |
| `applications.json` | Upstream per-app rules (floating dialogs, tray apps, etc.) |
| `VOID-Dashboard.ps1` | Dashboard app: control tiling and edit theme, layout, workspaces, bar and hotkeys |
| `VOID-Tray.ps1` | Taskbar tray icon: on/off toggle, Stream Mode, autostart, opens the dashboard |
| `void-common.ps1` | Shared start/stop/Stream Mode logic used by the tray, dashboard and stream-mode.ps1 |
| `stream-mode.ps1` | Stops tiling and restores windows (Alt+Shift+Esc) |
| `THE VOID Tiling.lnk` / `THE VOID Dashboard.lnk` | Shortcuts that launch the tray / dashboard without a console window |
| `backups/` | Copy of every config file, taken each time the dashboard saves |
| `install.ps1` | Sets `KOMOREBI_CONFIG_HOME` to this folder, copies whkdrc, (re)starts everything. `-Autostart` adds it to startup |

## Palette

| Role | Colour |
|---|---|
| Focused window | Neon Crimson `#FF1A1A` |
| Stacked column | Blood Red `#8B0000` |
| Monocle | Glitch Red `#FF2D2D` |
| Floating | Light Ash `#A0A0A0` |
| Unfocused | Charcoal `#151515` |
| Background / bar | Void Black `#050505` |
| Text | Metallic Silver `#C8C8C8` |

## Keys (Mod = Alt)

- `Alt+H/J/K/L` focus · `Alt+Shift+H/J/K/L` move · `Alt+Arrows` stack into column · `Alt+;` unstack
- `Alt+Ctrl+1/2/3` visible columns in Scrolling layout
- `Alt+S` scrolling · `Alt+B` BSP · `Alt+G` grid · `Alt+F` monocle · `Alt+T` float
- `Alt+1..7` workspaces · `Alt+Shift+1..7` send window · `Alt+,` / `Alt+.` cycle
- `Alt+Return` Windows Terminal · `Alt+Q` close · `Alt+P` pause tiling · `Alt+I` shortcut cheat-sheet
- `Alt+Shift+O` reload config · `Alt+O` reload hotkeys

## Dashboard

Start menu → **THE VOID Dashboard**, or tray icon → right-click → **Open Dashboard**.

| Page | What you can change |
|---|---|
| Status | Turn tiling on/off, Stream Mode, reload, open config/backups |
| Theme | The 16 palette colours (click a swatch for a colour picker) and which colour each border/bar role uses, with a live preview |
| Layout & Borders | Border width/offset/style, gaps, focus behaviour, animation, transparency |
| Workspaces | Per monitor: add/remove/reorder workspaces, layout, scrolling columns |
| Status Bar | Font, size, height, opacity and right-side widgets (both bars) |
| Hotkeys | Edit whkdrc directly |

- **Save**: writes the files (after a backup) and reloads komorebi; theme and gaps apply live
- **Save & Restart**: also restarts tiling, needed for workspace and bar layout changes (skipped while in Stream Mode)
- **Revert**: throws away unsaved edits and reloads from disk

## Taskbar tray + Stream Mode

`VOID-Tray.ps1` puts a VOID icon in the taskbar notification area. Launch it from Start menu → **THE VOID Tiling** (right-click → Pin to taskbar if you want a button too).

| Icon | State |
|---|---|
| Neon crimson | Tiling ON |
| Ash gray | Tiling OFF |
| Blood red | STREAM MODE (tiling stopped, windows restored) |

- **Left-click**: turn tiling on or off
- **Right-click**: Turn ON/OFF · Stream Mode · Reload config · Open config folder · Start tray at login · Exit
- **Alt+Shift+Esc**: enter Stream Mode instantly (`stream-mode.ps1`). Turn tiling back on from the tray.

## Run / stop

```powershell
& .\install.ps1            # start (or restart) with this config
& .\install.ps1 -Autostart # also start at login
komorebic stop --whkd --bar
```

Run these from a normal PowerShell window. Started from a sandboxed tool, komorebi's socket isn't reachable and `komorebic`/the bar fail with os error 10022.
