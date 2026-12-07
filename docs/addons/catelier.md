Catelier is a floating bar of pills in Catppuccin colors. The launcher, window manager and active window sit on the left, the time in the middle, and media, system metrics, controls, status and power on the right. A pill disappears when it has nothing to show. The bars are 40 px thick and don't stay on top of other windows.

It comes with the Purrlescence theme, the Taboret layout and four widgets of its own: Komorebi, GlazeWM, Drives and Prefs. It also includes amnweb's Control Center (MIT), with its tiles rounded to match.

Your settings are in a panel that opens from the dots button at the right end of the bar: the flavor (or `auto`, which follows Windows' dark and light mode), the accent, translucency, corner radius, spacing and the bar's border. They're saved in `%LOCALAPPDATA%\YASB\data\avodahrwx.prefs\avodahrwx.catelier.json`, outside the config folder, so updating Catelier or any of its addons keeps them. An addon you add to the bar that supports Prefs shows its settings in the same panel.

It's set up for komorebi. For GlazeWM, put `avodahrwx.glazewm` in the `wm` slot of both bars in `config.yaml`. With neither, use `WindowsDesktops`. The GlazeWM widget hasn't been tested with GlazeWM running, because the developer uses komorebi.

YASB's Launchpad copy has no hotkey by default, since its alt+l clashes with the alt+h/j/k/l focus keys of many tiling setups. To set one, edit `hotkey` in `widgets\Launchpad\Launchpad.qml`.

The Drives widget runs a small PowerShell script that reads your disks and volumes from Windows, with no admin rights. If LibreHardwareMonitor's web server runs on `localhost:8085`, the widget also reads temperatures and wear from it. Nothing is sent anywhere.

Text uses Inter when it's installed and Segoe UI Variable otherwise.
