# Catelier

![The Catelier bar: launcher, workspaces and window pills on the left, the time in the center, and media, metrics, controls, status and power pills on the right](images/catelier.png)

Catelier is a [Catppuccin](https://catppuccin.com/) bar for the [YASB](https://github.com/amnweb/yasb) 3 status bar on Windows: a theme, a layout and the widgets to fill it. It's compact, shows a lot at a glance, and stays out of your way while you work. It works with [komorebi](https://github.com/LGUG2Z/komorebi), [GlazeWM](https://github.com/glzr-io/glazewm), or neither.

It comes in all four flavors (Latte, Frappé, Macchiato and Mocha) with your choice of accent, and you can set its translucency, corners and spacing.

For YASB 2, use the [yasb2 branch](https://github.com/avodahrwx/catelier/tree/yasb2). YASB 3 can't read YASB 2 configs.

To see how the pieces fit together (config.yaml, the theme, the layout, widget addons and copies of YASB's own widgets, and where each file lives), read [How Catelier fits together](docs/how-it-fits-together.md). It's also the place to start if you're coming from YASB 2.

![A desktop with Catelier's bar along the top, a code editor and a terminal tiled below it, and the media popup open](images/desktop.png)

The name is Catppuccin plus *atelier*, French for an artist's studio. The parts are named for the studio too: the Taboret layout is the stand that holds the tools, and the Purrlescence theme is the finish. This is not an official Catppuccin port.

## Design

Important information is brighter and heavier so it catches your eye, and everything else is quieter. Related information and controls sit together, so the bar is quick to scan.

The bar floats at the top of the screen, 40 px thick, and doesn't stay on top of other windows. Widgets are grouped into rounded pills: launcher, window manager, active window, time, media, system metrics, controls, status and power. A pill with nothing to show disappears.

There are three levels of emphasis. The time, focused workspace and active window title use the brightest text. Media, controls and status icons are a step dimmer. Metrics are dimmest, and you read them only when you look for them.

Color carries state. The accent marks focus, peach marks something waiting for you (GitHub notifications, waiting updates, a binding mode), and red marks a critical reading or the power button. Everything else is neutral.

Nothing on the bar changes width as values tick. Numbers use tabular figures, and details open in popups that share one look. Every widget except the audio visualizer has a tooltip, and everything that opens a popup or menu lights up under the pointer.

The mouse buttons follow the rule YASB's own widgets mostly follow:

- **Left click** opens the widget's popup, or runs its main action when it has no popup.
- **Right click** runs the widget's one quick action, such as muting the volume or opening a drive. A widget without one switches to its alternate label instead.
- **The scroll wheel** changes the widget's value, such as the volume or the workspace.
- **Middle click** runs a second action, on the few widgets that have one.

Two widgets differ: the clock, as in YASB, switches its format on a right click and its time zone on a middle click, and the komorebi layout icon switches monocle on a middle click.

<p>
  <img src="images/drives.png" height="200" alt="The Drives popup: each disk with its health, temperature and wear, and a usage bar for each of its volumes">
  <img src="images/komorebi.png" height="200" alt="The komorebi layout menu: a small drawing and the name of each layout, the current one checked">
  <img src="images/calendar.png" height="200" alt="The calendar popup">
  <img src="images/controls.png" height="200" alt="The control center: quick settings, volume and brightness sliders, and the power plan">
</p>

On the primary monitor you get the full bar. Other monitors get a slim bar with the launcher, workspaces, active window and time.

## Requirements

- [YASB](https://github.com/amnweb/yasb) 3.0 or later.
- Optional: [komorebi](https://github.com/LGUG2Z/komorebi) or [GlazeWM](https://github.com/glzr-io/glazewm). See [Window managers](#window-managers).
- Optional: [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor), for drive temperatures and wear. See [Drives](#drives).
- Optional: [Inter](https://rsms.me/inter/). Text uses it when it's installed, and Segoe UI Variable otherwise. Icons are Segoe Fluent Icons, which come with Windows 11.

## Install

Open **YASB Addons** from YASB's tray menu, then **Browse**, **Configs**, **Catelier**, and **Install**. Or run:

```powershell
yasbc addons install avodahrwx.catelier
```

This replaces your config folder. YASB saves your current one first, as a ZIP in `%USERPROFILE%\.config\yasb-backups`.

To use only part of Catelier with your own bar, install that part instead:

| Part | Install | Then |
| --- | --- | --- |
| The theme | `yasbc addons install avodahrwx.purrlescence` | Make a settings file as in [Settings](#settings) |
| The layout | `yasbc addons install avodahrwx.taboret` | `layout: avodahrwx.taboret`, and your widgets under its [slots](#the-pills) |
| The komorebi widget | `yasbc addons install avodahrwx.komorebi` | Add `avodahrwx.komorebi` to a bar |
| The GlazeWM widget | `yasbc addons install avodahrwx.glazewm` | Add `avodahrwx.glazewm` to a bar |
| The drives widget | `yasbc addons install avodahrwx.drives` | Add `avodahrwx.drives` to a bar |
| The tasks widget | `yasbc addons install https://github.com/avodahrwx/yasb-addons-tasks` | Add `avodahrwx.tasks` to a bar |
| The Prefs widget | `yasbc addons install https://github.com/avodahrwx/yasb-addons-prefs` | Make a settings copy that lists your entries, as in [Prefs](#prefs) |

## Settings

Change your settings in the panel that opens from the dots button at the right end of the bar. Pick what you like and press **Apply** to see it at once; closing the panel with changes you haven't applied asks whether to keep them. The panel saves them in `%LOCALAPPDATA%\YASB\data\avodahrwx.prefs\avodahrwx.catelier.json`, named after Catelier's id in `manifest.json`, and you can also edit that file yourself. The theme's settings are in a section named after it, `avodahrwx.purrlescence`; an addon of another author that you add to the bar keeps its settings in a section of its own in the same file. The panel makes the file and its folder the first time you apply a change. A file you make yourself must hold a JSON object such as `{}`. The panel leaves an empty or unreadable file alone and says so. The file sits outside your config folder, so updating Catelier, Purrlescence or any widget never touches it, and it isn't part of this repository. Put in only the settings you want to change; anything you leave out keeps its default. After editing the file by hand, run `yasbc reload` to see the change.

```json
{
  "avodahrwx.purrlescence": {
    "accent": "blue",
    "barBorder": "accent"
  }
}
```

The defaults:

```json
{
  "avodahrwx.purrlescence": {
    "flavor": "auto",
    "darkFlavor": "mocha",
    "accent": "mauve",
    "translucency": "off",
    "radius": 8,
    "density": "relaxed",
    "barBorder": "muted"
  }
}
```

If the file isn't valid JSON, or the theme's section isn't an object, every setting keeps its default and YASB's log says why. A setting with the wrong type, such as a number in quotes, keeps its default too. You can also set any of these in QML, in a theme of your own that wraps Purrlescence the way `themes\catelier.qml` does. A setting made there wins over the file. Updating the Catelier config replaces the whole config folder, `themes\catelier.qml` included, so the JSON file is the better place for them.

- `flavor`: `latte`, `frappe`, `macchiato` or `mocha`, or `auto`, which follows Windows: `darkFlavor` in dark mode, Latte in light mode.
- `accent`: any of the 14 Catppuccin accents: `rosewater`, `flamingo`, `pink`, `mauve`, `red`, `maroon`, `peach`, `yellow`, `green`, `teal`, `sky`, `sapphire`, `blue` or `lavender`. In Latte, lavender is too pale to read well.
- `translucency`: `off`, `subtle`, `medium` or `strong`, which sets how much of the blurred desktop shows through. It needs **Transparency effects** on in Windows **Settings → Personalization → Colors**. The pills keep more of their color than the bar, so their text stays readable, and popups stay nearly solid.
- `radius`: corners in pixels. 0 is square, 8 is the default, and 16 or more makes the pills capsules. Corners inside YASB's own popups are fixed in its widgets for now.
- `density`: `relaxed` or `compact`, the space between and inside pills.
- `barBorder`: a 1 px line around the bar. `muted` (the default) draws it in surface1, `accent` in your accent color, and `none` leaves it off.

Latte is adjusted for contrast. Catppuccin's dim grays are too faint on a light background, so in Latte the bar and popups use the lightest shades and each text level is one step darker. Colors still come only from the Catppuccin palette.

### The launcher hotkey

YASB's Launchpad has a default hotkey of alt+l, which clashes with the alt+h/j/k/l focus keys many tiling setups use. Catelier's copy has no hotkey. To set one, edit `hotkey` in `widgets\Launchpad\Launchpad.qml`, for example `"win+a"`.

### The pills

`config.yaml` lists each pill's widgets under its name: `launcher`, `wm`, `window`, `time`, `media`, `metrics`, `controls`, `status`, `power` and `end`, which holds one last icon, such as the Prefs button. Move a widget between pills, or remove it, by editing those lists.

A widget that opens a popup or menu when you click it shows a soft highlight while the pointer is over it, the same as a tray icon's. A widget asks for it with `readonly property bool hoverHighlight: true` on its root, as Catelier's copies of YASB's widgets do. To add the highlight to another widget, add that line to your copy of it; to remove it, delete the line.

### Changing a widget's options

The copies of YASB's widgets that Catelier styles are in `widgets\<Name>\<Name>.qml`; change any option there. For any other YASB widget, `yasbc addons install <Name>` gives you a copy to change. [How Catelier fits together](docs/how-it-fits-together.md#where-a-change-goes) has a table of where each kind of change goes.

An addon widget's options are in its own file, which an update replaces. To keep yours, make a widget of your own that wraps it, the way `widgets\CatelierControls` wraps amnweb's Control Center. For the drives widget, save this as `widgets\MyDrives\MyDrives.qml` and put `MyDrives` in config.yaml in place of `CatelierDrives`. Keep the `textColor` line so the drive stays as dim as the other metrics:

```qml
import "../avodahrwx.drives" as Addon

Addon.Drives {
    settings {
        textColor: theme.colors.textTertiary
        barVolume: "D"
        usedWarn: 85
    }
}
```

## Window managers

The `wm` pill holds one widget. Change it on both bars in `config.yaml`:

| You use | Put in `wm` | It shows |
| --- | --- | --- |
| komorebi (the default) | `avodahrwx.komorebi` | Workspaces, a drawing of the layout (click for a menu of layouts, middle-click for monocle), and komorebi's state while it's stopped or paused (click for start, stop, reload and pause) |
| GlazeWM | `avodahrwx.glazewm` | Workspaces, the direction new windows open in (click to switch), and the binding mode while one is on |
| Neither | `WindowsDesktops` | Windows' virtual desktops |

The komorebi and GlazeWM widgets hide themselves on a PC without that window manager, so the rest of the bar still works. The komorebi layout menu acts on the workspace shown on that bar's own monitor.

### Window manager settings

Change these as in [Changing a widget's options](#changing-a-widgets-options): wrap the widget in one of your own, for example `widgets\MyKomorebi\MyKomorebi.qml` with `import "../avodahrwx.komorebi" as Addon` and `Addon.Komorebi { settings { ... } }`, then put `MyKomorebi` in the `wm` slot. The GlazeWM widget works the same way with `Addon.Glazewm`.

Komorebi:

| Setting | Default | What it does |
| --- | --- | --- |
| `showControl` | `"always"` | The state icon, which opens Start or Stop, Reload and Pause. `"auto"` shows it only while komorebi is stopped or paused, and `"never"` hides it |
| `showLayout` | `"auto"` | The layout drawing: only while komorebi runs, isn't paused and the workspace tiles, or `"always"` or `"never"` |
| `layouts` | bsp, columns, rows, grid, scrolling, vertical-stack, horizontal-stack, ultrawide-vertical-stack, right-main-vertical-stack | The layouts in the menu, as komorebic names them |
| `komorebic` | `"komorebic"` | The program, or its full path |
| `startArgs`, `stopArgs`, `reloadArgs`, `pauseArgs` | `["start"]`, `["stop"]`, `["reload-configuration"]`, `["toggle-pause"]` | What each popup button passes to komorebic |
| `hideEmptyWorkspaces` | `false` | Hide workspaces with no windows |
| `emptyLabel`, `populatedLabel`, `activeLabel` | `"{name}"` | Workspace labels. `{name}` is the name in komorebi.json, or the number when a workspace has none; `{index}` counts from 1 on each monitor |
| `enableScrollSwitching` | `true` | Scroll over the workspaces to switch |
| `emptyOpacity` | `0.55` | How faint empty workspaces are |

GlazeWM:

| Setting | Default | What it does |
| --- | --- | --- |
| `serverUri` | `"ws://localhost:6123"` | GlazeWM's IPC server |
| `showBindingMode` | `"auto"` | The binding mode: only while one is on, or `"always"` or `"never"` |
| `showDirection` | `"auto"` | The tiling direction: while GlazeWM runs, or `"always"` or `"never"` |
| `monitorExclusive` | `true` | Show only the workspaces of this bar's monitor |
| `enableScrollSwitching` | `true` | Scroll over the workspaces to switch |

Both widgets also have options for colors, spacing and popup sizes; they are in the `Settings` component at the top of `Komorebi.qml` and `Glazewm.qml`.

The GlazeWM widget hasn't been tested with GlazeWM running, because I use komorebi. It hides itself while GlazeWM isn't running. If you try it, expect rough edges. With GlazeWM, turn off its own bar: in GlazeWM's `config.yaml`, remove the `zebar` entry from `general.startup_commands`.

## Drives

The drives widget shows how full C: is, and its popup lists every disk with its health and every volume with a usage bar. Removable drives such as USB sticks and SD cards aren't listed. It reads Windows with no admin rights, and refreshes every 60 seconds, or every 5 seconds while its popup is open. The icon turns peach or red when a disk is too hot, wearing out or reported unhealthy, or a volume is nearly full.

For temperatures, life left, spare area, hours on and data written, run [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) as administrator and turn on **Options → Remote Web Server → Run**. The widget reads its web server on `localhost:8085` and finds each drive on its own, so there are no sensor IDs to set. Without LibreHardwareMonitor, you still get space and Windows' health status.

| Check | Warning | Critical |
| --- | --- | --- |
| Windows' health status | Warning | Unhealthy |
| NVMe temperature | At or above the drive's own warning temperature, or 70 °C | At or above the drive's own critical temperature, or 80 °C |
| SATA SSD temperature | At or above 60 °C | At or above 70 °C |
| Hard drive temperature | At or above 50 °C | At or above 55 °C |
| Life left | Below 20% | Below 10% |
| NVMe spare area | Less than 10 points above the drive's threshold | At or below it |
| Volume used | At or above 90% | At or above 95% |

Hours on and data written are shown but never warn, since age alone doesn't mean a drive is failing. Each limit is an option you can change, as in [Changing a widget's options](#changing-a-widgets-options). Drives is its own addon, made in [yasb-addons-drives](https://github.com/avodahrwx/yasb-addons-drives).

## Tasks

The tasks widget shows what's due from TickTick or Todoist: a badge on the checklist counts what's overdue or due today, and its popup lists your tasks to tick off under a field for jotting new ones. New tasks go to your Inbox with no date, to sort later. It needs your service's API token in YASB's `.env` file, as `TICKTICK_TOKEN` or `TODOIST_TOKEN`; the [Tasks README](https://github.com/avodahrwx/yasb-addons-tasks#add-your-token) says where to find it. Choose the service, a project and the rest in Prefs. Tasks is its own addon, made in [yasb-addons-tasks](https://github.com/avodahrwx/yasb-addons-tasks).

## Prefs

Prefs is the dots button at the right end of the bar. It opens a short list of settings for your theme, layout and widgets together, all kept in one file for the whole config, `%LOCALAPPDATA%\YASB\data\avodahrwx.prefs\avodahrwx.catelier.json`, which updates never touch. **Apply** saves the file and has the addons on each bar read their settings again; closing with changes not applied asks whether to apply or discard them.

The entries come from the addons themselves: Purrlescence brings its own, and so does any addon you add to a bar that supports Prefs, with nothing to set up. `widgets\CatelierPrefs\CatelierPrefs.qml` sets the panel's title, and can list entries of your own to show first. Prefs is its own addon, made in [yasb-addons-prefs](https://github.com/avodahrwx/yasb-addons-prefs), where [DEVELOPERS.md](https://github.com/avodahrwx/yasb-addons-prefs/blob/main/DEVELOPERS.md) explains how to list entries for your own config and how to make your own theme, layout or widget read its settings.

## Displays

The monitor icon to the left of the volume switches the display layout: Extended, Mirrored, or one monitor alone, as Win+P does. Its popup also has each monitor's brightness and contrast and its display settings (resolution, refresh rate, HDR, orientation and main display), and with three or more monitors a switch to turn each one on or off. A right click swaps between two layouts, Extended and the main display alone until you pick others in Prefs. Displays is its own addon, made in [yasb-addons-displays](https://github.com/avodahrwx/yasb-addons-displays).

## More for YASB

- [YASB](https://github.com/amnweb/yasb): the status bar for Windows that these addons run on.
- [yasb-addons](https://github.com/amnweb/yasb-addons): the official collection of YASB addons.

### My other YASB projects

- [Prefs](https://github.com/avodahrwx/yasb-addons-prefs): one settings panel for your theme, layout and widgets, kept in a file that updates never touch.
- [Displays](https://github.com/avodahrwx/yasb-addons-displays): switch between Extended, Mirrored and one monitor alone, and set each monitor's brightness, contrast, resolution, refresh rate, HDR, orientation and main display.
- [Drives](https://github.com/avodahrwx/yasb-addons-drives): how full your drives are and how healthy each disk is.
- [Tasks](https://github.com/avodahrwx/yasb-addons-tasks): your TickTick or Todoist tasks on the bar.
- [yasb-uxlint](https://github.com/avodahrwx/yasb-uxlint): renders an addon in other themes, in light and dark mode, on every bar edge and at every display scale, and flags what its users would run into, such as faint text or a popup off the screen.

## Related

Catelier is the bar in my own desktop setup. These are the projects around it:

- [dotfiles-windows](https://github.com/avodahrwx/dotfiles-windows): My whole Windows setup, managed with chezmoi: `~/.config`, the PowerShell profile, apps, keys and secrets. The other projects here are either used by it or published from it.
- [w11dwm-config](https://github.com/avodahrwx/w11dwm-config): The keyboard-driven tiling desktop (komorebi, AutoHotkey, yasb, Flow Launcher, wpm), copied out of dotfiles-windows to share and discuss. Its key bindings, app launcher and window switcher are built on Legend.ahk.
- [Legend.ahk](https://github.com/avodahrwx/Legend.ahk): An AutoHotkey v2 library: an Alt+/ overlay of the shortcuts for the app you're in, which-key style chord menus, pickers and a window switcher. It runs the keys in w11dwm-config and dotfiles-windows.
- [DotForge](https://github.com/avodahrwx/DotForge): A PowerShell module that installs and configures command-line tools: XDG paths, fzf pickers, completions, shell hooks. The PowerShell profile in dotfiles-windows loads it, and it sets up Starship to read the starship-p9cat config.
- [starship-p9cat](https://github.com/avodahrwx/starship-p9cat): A Starship prompt in the powerlevel9k style, in Catppuccin colors. It's the prompt in dotfiles-windows, and a port of the CatPow theme from poshcat.omp.
- [poshcat.omp](https://github.com/avodahrwx/poshcat.omp): Catppuccin themes for Oh My Posh, including CatPow, a powerlevel10k-style theme. It was my prompt before Starship; starship-p9cat carries CatPow over.
- [zenppuccin](https://github.com/avodahrwx/zenppuccin): A Catppuccin theme for Zen Browser, in all four flavors with your choice of accent and optional translucency.

My other projects are on [my GitHub profile](https://github.com/avodahrwx).

## Credits

Colors are from [Catppuccin](https://github.com/catppuccin/catppuccin), which is MIT-licensed. The control center is amnweb's [Control Center](https://github.com/amnweb/yasb-addons) addon, MIT-licensed; its license is in `catelier\widgets\amnweb.controlcenter`. See [LICENSE](LICENSE).
