Catelier is a floating bar of pills in Catppuccin colors. The launcher, window manager and active window sit on the left, the time in the middle, and media, system metrics, controls, status and power on the right. Important things are brightest, metrics are dimmest, and color is kept for focus and for things waiting for you. A pill disappears when it has nothing to show.

It comes with the Purrlescence theme, the Taboret layout, and widgets for komorebi, GlazeWM, drives, displays and settings. It also includes amnweb's Control Center (MIT), with its tiles rounded to match.

Your settings are in a panel that opens from the dots button at the right end of the bar: the flavor (or `auto`, which follows Windows' dark and light mode), the accent, translucency, corners, spacing and border, and the drives and displays widgets' own settings. They're saved in `%LOCALAPPDATA%\YASB\data\avodahrwx.prefs`, outside the config folder, so updates keep them.

It's set up for komorebi. For GlazeWM, put `avodahrwx.glazewm` in the `wm` slot of both bars in `config.yaml`. With neither, use `WindowsDesktops`. The GlazeWM widget hasn't been tested with GlazeWM running, because the developer uses komorebi.

The drives and displays widgets run small PowerShell scripts that read your disks and monitors from Windows, with no admin rights. If LibreHardwareMonitor's web server runs on `localhost:8085`, the drives widget also reads temperatures and wear from it. Nothing is sent anywhere.

Text uses Inter when it's installed and Segoe UI Variable otherwise.
