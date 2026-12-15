# Catelier for YASB 3: design spec

Status: approved 2026-12-02. Implementation plan: [docs/plans/2026-12-02-yasb3-implementation.md](../plans/2026-12-02-yasb3-implementation.md)

YASB 3 replaces YASB 2's Python widgets and CSS with QML. It can't read a YASB 2 config, so Catelier needs a new version.
This spec covers the settings, the theme, the layout, the config, the widget copies, and three widgets of our own:
Komorebi, GlazeWM and Drives.
The implementation plan comes after this is approved.

## Goals

- The same bar people know: a floating top bar of pills, three levels of text emphasis, color only for state, nothing
  changing width as values tick, and one look for every popup.
- All four Catppuccin flavors and all 14 accents, plus translucency, corner rounding and spacing, chosen by editing one
  line each in a settings file that updates never overwrite.
- Installed from YASB's Addons window or `yasbc`, with no font to install and no script to run.
- Works with komorebi, GlazeWM, or plain Windows, by changing one line in `config.yaml`.
- A Drives widget that finds every drive by itself, with no sensor IDs to edit.
- Komorebi and GlazeWM widgets whose parts show only when they're useful.

Not in scope: vertical bars, and anything for YASB 2 beyond keeping its last version on a branch.

## What changes from YASB 2

| YASB 2 | YASB 3 |
| --- | --- |
| `styles.css` and `flavors/*.css` | A QML theme: colors and fonts |
| Pills built with `GrouperWidget` and CSS | A QML layout: one slot per pill, drawn by the layout |
| Widget options in `config.yaml` | Each widget's options in its own QML file, a "copy" in `widgets\<Name>` |
| JetBrainsMono Nerd Font icons | Segoe Fluent Icons, which ship with Windows |
| `install.ps1` rewrites hex values | Flavor, accent, translucency, rounding and spacing are settings in one small file |
| LibreHardwareMonitor widget with sensor IDs | Drives widget that discovers drives |
| Four komorebi widgets | One Komorebi widget |
| Three GlazeWM widgets, set up from `docs/glazewm.md` | One GlazeWM widget |

## Repository and distribution

### Branches

- Tag the current `main` as `yasb2-final` and push it to a `yasb2` branch. The README there stays as it is, plus a line
  pointing YASB 3 users to `main`.
- `main` becomes the YASB 3 version. Its README starts with a line pointing YASB 2 users to the `yasb2` branch.
- `build-gallery.ps1` (Catelier Lite for the YASB 2 gallery) and `flavors/` stay only on `yasb2`.

### Layout of `main`

The `catelier\` folder is a complete YASB config folder. It's what the config addon ships and what the live bar runs.

```text
catelier/
  manifest.json            config addon manifest
  config.yaml
  lib/CatelierTooltip.qml  the tooltip; each custom widget folder has a copy
  themes/
    catelier.qml             wraps Purrlescence; the settings are in %LOCALAPPDATA%\YASB\settings
    avodahrwx.purrlescence/  Purrlescence.qml, manifest.json
  layouts/
    avodahrwx.taboret/       Taboret.qml, manifest.json
  widgets/
    avodahrwx.komorebi/      Komorebi.qml, its parts, manifest.json
    avodahrwx.glazewm/       Glazewm.qml, its parts, manifest.json
    avodahrwx.drives/        Drives.qml, drives.ps1, its parts, manifest.json
    Cpu/Cpu.qml              copies of built-in widgets with Catelier's options
    Memory/Memory.qml
    ...
docs/
images/
tests/                       node --test: QML compiles, the theme's values, the widgets' logic
tools/build-addons.ps1       ZIPs for yasb-addons
README.md
```

Theme, layout and the custom widgets sit in addon-shaped folders, so `config.yaml` names them by id
(`layout: avodahrwx.taboret`). That works the same in the repo, in the config addon, and for someone who installs only
one of them.

### Addons

All published to yasb-addons under the `avodahrwx` login.

| Name | Id | Type | What it is |
| --- | --- | --- | --- |
| Catelier | `avodahrwx.catelier` | config | The whole bar: everything in `catelier\` |
| Purrlescence | `avodahrwx.purrlescence` | theme | The theme alone, for people with their own bar |
| Taboret | `avodahrwx.taboret` | layout | The pill layout alone |
| Komorebi | `avodahrwx.komorebi` | widget | The Komorebi widget |
| GlazeWM | `avodahrwx.glazewm` | widget | The GlazeWM widget |
| Drives | `avodahrwx.drives` | widget | The Drives widget |

The names follow the studio idea: Catelier is the atelier, Taboret the artist's stand that holds the tools, and
Purrlescence a pearlescent finish. Purrlescence's name doesn't say Catppuccin, so its title does, for people searching
the Addons window: "Purrlescence: Catppuccin, every flavor". Taboret is a layout and is found by what it does: its
title is "Taboret: a bar of pills".

The theme alone already changes every popup, because built-in widgets take their colors from the theme. The emphasis
levels and the fixes for hard-coded colors (see [Widget copies](#widget-copies)) need the widget copies, so the full
look comes with the config addon.

`build-addons.ps1` builds a ZIP for each, checks each manifest, and runs the skill's `check.py`. Each submission needs a
square screenshot of at least 800×800 and an About text. The Drives About text says that it runs PowerShell and reads
LibreHardwareMonitor's local web server.

### Live development setup

The live bar should run straight from the clone, as it did for YASB 2. YASB 2 needed a separate live `config.yaml`
because drive sensor IDs and volume letters were machine-specific. Drives now discovers both, so the public config can
be the live one.

Decided: `~/.config/yasb` becomes a junction to `~/projects/catelier/catelier`, and `yasb.log` and `.env` are
gitignored. The old `wm_slim` group, the only other difference, is gone in YASB 3.

## Settings

### Where they live

YASB 3 has no place for user settings of our own. `config.yaml` is validated strictly, so an unknown key is an error,
and widget options can't be set there. The theme is the natural home: it's the one file every bar, layout and widget
reads, and its popup and menu corners already reach every built-in widget.

Settings at the top of `Purrlescence.qml` would be lost each time the addon updates, because an update replaces the
addon's folder. A small theme of the user's own in the config folder (YASB 3's first plan here) is lost too, when the
Catelier config updates: that replaces the whole config folder, keeping only `.env`, `.git` and the logs. It's also
tracked in this repository, so a personal change shows up as one.

So the settings live outside the config folder, in `%LOCALAPPDATA%\YASB\settings\avodahrwx.purrlescence.json`, one
file per addon id. The file holds only what the user changes:

```json
{ "accent": "blue", "barBorder": "accent" }
```

Purrlescence reads it with FileStore once, when the theme loads, and again in `reloadSettings()`, which the
Preferences widget calls after saving. A hand edit applies at the next `yasbc reload`. Each read checks
`FileStore.exists` first, because `FileStore.read` logs a missing file. Each option is `setting(name, default)`:

- A file that isn't a JSON object counts as empty, with a warning in the log.
- A value whose JSON type differs from the default's (`"8"` for `radius`) keeps the default.
- What a wrapping theme sets in QML replaces the binding, so it wins over the file.

`themes\catelier.qml` is an empty `Purrlescence {}` with a comment pointing to the file; `config.yaml` names it with
`theme: catelier`. People who install only the theme wrap it the same way, or use `theme: avodahrwx.purrlescence`.

The file format is meant to outlive Catelier: a settings widget could edit any addon's file, from a schema the addon
ships, while the theme keeps reading it without depending on the widget.

`dark` in a Theme tracks Windows' mode, so `auto` switches by itself.

### Radius

One number sets every corner, scaled so the shapes stay in proportion:

| Shape | At `radius: 8` | Rule |
| --- | --- | --- |
| Bar, popups, menus | 8 | `radius` |
| Pills | 6 | `radius × 0.75`, at most half the pill's height |
| Items inside pills and popups (workspace buttons, rows) | 4 | `radius ÷ 2` |
| Cards in the Drives popup, and the Control Center's tiles and cards | 8 | `radius`, in full |

At 16 or more, pills become capsules. At 0 everything is square.

`popup.radius` and `menu.radius` reach every built-in popup and menu. Corners inside built-in popups (cards, buttons,
list rows) are fixed numbers in YASB's widgets, so they keep YASB's shape. Our own widgets, the layout and the
workspace buttons follow the setting fully.

### Density

| Value | Relaxed (YASB 2's spacing) | Compact |
| --- | --- | --- |
| Space between pills | 8 | 6 |
| Space inside a pill's ends | 6 | 4 |
| Space between widgets in a pill | 12 | 8 |
| Workspace buttons: padding across and down, gap | 8, 4, 4 | 6, 2, 2 |
| Popup rows and padding in our widgets | 8, 12 | 4, 8 |

Density reaches the layout, our widgets, and built-in widgets that have spacing settings (the workspace widgets,
Launchpad's tiles). The spacing inside other built-in popups, and between system tray icons, is fixed in YASB's widgets.

Both limits could be lifted upstream: see [Upstream](#upstream).

## Theme: Purrlescence (`avodahrwx.purrlescence`)

### Properties

`flavor`, `darkFlavor`, `accent`, `translucency`, `radius`, `density` and `barBorder`, read from the settings file
above, with the defaults the README lists. `settingsFile` names the file, and `reloadSettings()` reads it again.

### Palettes

All four flavors in full, from catppuccin/palette, as one object in `Purrlescence.qml`: yasb-addons accepts a theme
only as one QML file and its manifest. The theme picks one from `flavor` and `dark`.

### Role mapping

Frappé and Macchiato map like Mocha. Latte trades shades for contrast, as it does in YASB 2.

| Theme value | Mocha (dark flavors) | Latte | Used for |
| --- | --- | --- | --- |
| `colors.text` | text | text | Level 1: time, focused workspace, window title |
| `colors.textSecondary` | subtext0 | subtext1 | Level 2: media, controls, status icons |
| `colors.textTertiary` | overlay1 | subtext0 | Level 3: metrics |
| `colors.textDisabled` | overlay0 | overlay2 | Disabled items |
| `colors.textOnAccent` | crust | base | Text on accent fills |
| `colors.background` | mantle | base | Popups |
| `bar.background` | crust | crust | The bar |
| `purrlescence.pill` | surface0 at 45% over crust | base | Pills (see below) |
| `colors.border`, `popup.border`, `menu.border` | surface0 | surface0 | Outlines |
| `bar.border` | surface1, or the accent with `barBorder: "accent"` | the same | The bar's outline. YASB 2 used surface0 (`border_color: "#313244"`), which barely shows against crust |
| `colors.accent` | the chosen accent | the chosen accent | Focus |
| `colors.warning` | peach | peach | Something waiting for you, or a warning reading |
| `colors.critical` | red | red | Critical readings, the power button |
| `colors.success` | green | green | |

The remaining fills (`card`, `cardBorder`, `divider`, `hover`, `pressed`, `selected`, `control*`, `smoke`) come from
surface0 to surface2 and crust with alpha, starting from amnweb's Catppuccin theme, then tuned on screen in both Mocha
and Latte.

Warning is peach, not Catppuccin's yellow, so "waiting for you" and "needs a look" share one color, and peach reads well
in Latte where yellow is weak.

### Values outside Theme's API

The layout and widgets need a few values that Theme has no slot for. The theme adds one group, worked out from the
settings:

```qml
readonly property QtObject purrlescence: QtObject {
    property string flavor      // the flavor in use, after "auto" is resolved
    property var palette        // the active flavor, for widget copies that need a named color
    property color pill
    property real radius        // bar, popups, menus
    property real pillRadius
    property real itemRadius
    property bool compact       // density
    property int pillInset
    property int pillGap
    property int pillPadding
    property int iconPillPadding
    property int widgetSpacing
    property int rowSpacing
    property int popupPadding
    property int workspacePaddingX
    property int workspacePaddingY
    property int workspaceSpacing
    property int barBorderWidth   // 1, or 0 with barBorder: "none"
}
```

Readers fall back when it's missing, such as `theme.purrlescence?.pill ?? theme.colors.card`, so the layout and our
widgets still work with another theme, at the default radius and density.

### Translucency

| Level | Bar alpha | Pill alpha | Popup alpha |
| --- | --- | --- | --- |
| off | 1 | 1 | 1 |
| subtle | 0.6 | 0.8 | 0.95 |
| medium | 0.4 | 0.7 | 0.95 |
| strong | 0.2 | 0.6 | 0.95 |

The pill color is stored as one solid color (surface0 already blended over crust), so it fades on its own, as in
YASB 2.

### Fonts

- `bar.font`: Inter if installed, else Segoe UI Variable Text, chosen with `Qt.fontFamilies()`. 13 px, weight 500.
- `popup.font`: the same family.
- `bar.iconFont` and `popup.iconFont`: Segoe Fluent Icons, the default.
- Numbers on the bar: tabular figures (`font.features: { "tnum": 1 }`) so they keep a fixed width without a monospace
  font. If tabular figures don't work in YASB's Qt, widget copies use Cascadia Mono for numeric labels instead.

### Shape

`popup.radius` and `menu.radius` follow `radius`, as in [Radius](#radius).

## Layout: Taboret (`avodahrwx.taboret`)

A `BarBase` with one `WidgetSlot` per pill, so `config.yaml` decides what goes in each pill.

```text
[launcher][wm][window]            [time]            [media][metrics][controls][status][power]
```

| Slot | Contents in Catelier's config |
| --- | --- |
| `launcher` | Launchpad |
| `wm` | Komorebi, GlazeWM or WindowsDesktops: see [Window managers](#window-managers) |
| `window` | ActiveWindow |
| `time` | Clock, ClockDate |
| `media` | Media, AudioVisualizer |
| `metrics` | Memory, Cpu, Gpu, Drives, NetworkTraffic |
| `controls` | Systray, Network, Bluetooth, Volume, amnweb.controlcenter |
| `status` | Updates, Github, Notifications |
| `power` | PowerMenu |

Sizes below are at the defaults, `radius: 8` and `density: "relaxed"`. Both settings change them as their tables show.

- Each slot sits on a pill: a rectangle in `purrlescence.pill`, radius 6, inset 4 px from the bar's top and bottom, with 6
  px inside each end (10 px for the single-icon `launcher` and `power` pills).
- A pill whose slot has no visible widgets disappears, along with its gap. A `wm` pill with nothing to show goes the
  same way.
- Pills are 8 px apart, and the bar has 4 px of padding at each end.
- `time` is centered on the bar. The `window` slot gets at most the space left before the time pill, and ActiveWindow
  elides its title to fit.

### The bar

```yaml
backdrop: true
edge: top
thickness: 40
margin: { top: 4, left: 8, right: 8, bottom: 4 }   # bottom: a gap between the bar and windows below it
reserve_space: true
always_on_top: false
animation: { type: fade, duration: 200 }
```

Bar radius from `radius`, 8 by default (Windows 11's normal corner). Taboret draws the outline with BarBase's `border`:
`barBorderWidth` wide in `bar.border`, and none with another theme. Thickness and insets are tuned on screen so the
pills match YASB 2.

`backdrop: true` is always on; with translucency `off` the fill is opaque and the blur doesn't show.

## config.yaml

Two bars, as in YASB 2:

- `primary-bar` on `primary`: every slot above.
- `secondary-bar` on `"*"`: `launcher`, `wm`, `window` and `time` only.

Both use `theme: catelier` (the settings file, which is Purrlescence) and `layout: avodahrwx.taboret`.

### Window managers

The `wm` slot holds one widget, on both bars. Changing that one line in `config.yaml` switches window managers:

| You use | `wm` slot | What it shows |
| --- | --- | --- |
| komorebi (the default) | `avodahrwx.komorebi` | Workspaces, layout, and komorebi's state |
| GlazeWM | `avodahrwx.glazewm` | Workspaces, tiling direction, binding mode |
| Neither | `WindowsDesktops` | Windows' virtual desktops |

Each shows every workspace label in the same text color, with the focused one on an accent tint. The workspace widgets
have no text color for each state, so empty workspaces are dimmed with `emptyOpacity` (0.55) where the widget has it
(KomorebiWorkspaces and WindowsDesktops; GlazewmWorkspaces doesn't dim them).

A Komorebi or GlazeWM widget left in place on a PC without that window manager hides itself, so the bar still works.
The README's "Window managers" section replaces `docs/glazewm.md`.

## Widget copies

Each built-in widget gets a copy in `widgets\<Name>\<Name>.qml` that sets only what Catelier changes. Copies refer to
theme values, never hex colors, so they follow the flavor and accent.

| Widget | Level | Catelier's changes |
| --- | --- | --- |
| Launchpad | 2 | Icon ❖ (U+2756) in `textSecondary`, from Segoe UI Symbol, since Segoe Fluent Icons has no such glyph |
| ActiveWindow | 1 | `maxLength` tuned, app icon on, `monitorExclusive: true` (the window on this bar's monitor) |
| Clock | 1 | Time only, tabular figures, 14 px bold |
| ClockDate (a second Clock) | 2 | `format: "yyyy-MM-dd"`, `alternateFormat: "ddd d MMM"` (right click), 12 px; opens the same calendar |
| Media | 2 | `activeColor` (hard-coded green) → accent |
| AudioVisualizer | 3 | `color` → `textTertiary` |
| Memory, Cpu | 3 | Label and icon in `textTertiary`, tabular figures, graphs in accent; a one-digit number is padded with a figure space (`lib/FigurePadding.qml`), so the widgets after it don't shift |
| Gpu | 3 | As above; `temperatureColor` (hard-coded orange) → warning |
| NetworkTraffic | 3 | `downColor`, `upColor`, `internetColor` (hard-coded) → sky, mauve, green; `tabColor`, `tabBorderColor`, `detailColor`, `detailBorderColor` (hard-coded) → `card`, `cardBorder` |
| Systray, Network, Bluetooth, Volume | 2 | Icons in `textSecondary`; a hairline (overlay0 at 35%) between the tray and Network, as in YASB 2 |
| Bluetooth | 2 | Also `connectedColor` (accent) → `textSecondary`, so it doesn't change color with its state, as the other controls don't. Segoe Fluent Icons has no connected glyph |
| Drives (`CatelierDrives`) | 3 | Wraps `avodahrwx.drives` with `textColor` → `textTertiary`; warning and critical readings keep their colors |
| Displays (`CatelierDisplays`) | 2 | Wraps `avodahrwx.displays` with `textColor` (`text` in the addon) → `textSecondary` |
| amnweb.controlcenter | 2 | Sliders icon (U+E9E9) in `textSecondary`; check its popup for hard-coded colors |
| Github | 2 | `hideEmpty: false`, always shown; `badgeColor` (hard-coded) → warning, the same dot as Notifications; `unreadColor` (hard-coded) → accent |
| Updates | 2 | `hideWhenNone: true`; a warning-colored dot on the icon while updates wait, placed as Notifications places its dot |
| Notifications | 2 | `badgeColor` (hard-coded red) → warning |
| WindowsDesktops | 1 | Only when it's in the `wm` slot; colors as the workspace widgets |
| PowerMenu | | Icon in `critical`. Its full-screen menu stays white over the darkened screen, as YASB intends |

New compared to YASB 2: Updates in the status pill. Do not disturb isn't on the bar: the Notifications popup has it. The control center moves from our own config to amnweb's
addon, which covers the same controls.

Several built-in widgets hard-code colors, as the table notes, so a theme alone can't make them match. See
[Upstream](#upstream).

### Tooltips

Every widget on the bar gets a tooltip that says what it is and adds what the label leaves out, such as "CPU 12% ·
3.8 GHz" or "C: 949 GB free of 1.8 TB". In YASB 3.0.0, 16 of the 33 built-in widgets have no tooltip, including
ActiveWindow, Clock, Cpu, Memory, Gpu, Launchpad, PowerMenu and both workspace widgets. The others each have their own.

- Our widgets (Komorebi, GlazeWM, Drives) have them built in.
- Widget copies without one add a `HoverHandler` and a `ToolTip` beside their settings.
- All of them share one look and delay from a small `CatelierTooltip.qml`, styled from the theme like a popup.

## Komorebi widget: `avodahrwx.komorebi`

One widget for the `wm` pill, with three parts, in this order:

```text
[control] [layout] [workspaces]
```

### Parts

- **Control:** an icon showing komorebi's state. Click opens a popup with the state, komorebi's version, and Start or
  Stop, Reload, and Pause or Resume buttons.
- **Layout:** a small drawing of the active workspace's layout, made of rectangles, since Segoe Fluent Icons has no
  layout glyphs. Click opens a menu of layouts, each with its drawing and name, the current one marked. Middle-click
  toggles monocle. The menu is a `Popup.Item` menu inside a frameless window of its own, because Qt sized
  `Popup.Window` menus wrongly on monitors with mixed DPI. It acts on the workspace shown on the bar's own monitor.
- **Workspaces:** YASB's own `KomorebiWorkspaces`, embedded with Catelier's options. The focused workspace is level 1,
  populated ones level 2, empty ones dimmed with `emptyOpacity`. Its offline label is off (`hideIfOffline: true`), because the
  control part reports a stopped komorebi.

### Settings

```qml
// "always", so komorebi can be stopped, reloaded or paused at any time. "auto": only while
// komorebi is stopped or paused. "never" hides it
property string showControl: "always"
// "auto": only while komorebi runs, isn't paused, and the active workspace tiles.
// "always" or "never"
property string showLayout: "auto"
// Layouts in the layout menu, as komorebic names them
property list<string> layouts: ["bsp", "columns", "rows", "grid", "scrolling", "vertical-stack",
    "horizontal-stack", "ultrawide-vertical-stack", "right-main-vertical-stack"]
// Program and arguments for each action
property string komorebic: "komorebic"
property list<string> startArgs: ["start"]
property list<string> stopArgs: ["stop"]
property list<string> reloadArgs: ["reload-configuration"]
property list<string> pauseArgs: ["toggle-pause"]
// Workspace options passed through to KomorebiWorkspaces
property bool hideEmptyWorkspaces: false
// ...the labels and app icon options Catelier uses
// State colors
property color runningColor: theme.colors.textSecondary
property color pausedColor: theme.colors.warning
property color stoppedColor: theme.colors.critical
```

Running isn't colored, because color means a state that needs you. Accent stays for focus.

### What shows when

| komorebi | Control (`auto`) | Layout (`auto`) | Workspaces |
| --- | --- | --- | --- |
| Stopped | Shown, red | Hidden | Hidden |
| Paused | Shown, peach | Hidden | Shown |
| Running, workspace tiles | Hidden | Shown | Shown |
| Running, monocle | Hidden | Shown, monocle drawing | Shown |
| Running, workspace doesn't tile | Hidden | Hidden | Shown |

The table shows `auto`. `always`, Catelier's default for the control, and `never` override its column. With `showControl: "never"` and komorebi stopped, the widget has
nothing to show, and the pill disappears.

If `komorebic` can't be found, komorebi isn't installed: the widget hides entirely, whatever the settings say, so a
plain Windows PC never shows a red "stopped" icon.

The rules use states that change rarely. Window count never shows or hides a part, so the pill doesn't change size as
windows open and close. When a part does appear or go, the width animates over 150 ms.

### Data and actions

- State from the komorebi service: `connected`, `paused`, and the active workspace's `layout`, `tile`, `monocle` and
  `maximized`.
- Actions run `komorebic` through `Process` with a list command (no cmd.exe): `change-layout <name>`, `toggle-monocle`,
  and the start, stop, reload and pause arguments. The service reports the new state; the widget doesn't guess it.
- The version comes from `komorebic --version` when the popup opens.

## GlazeWM widget: `avodahrwx.glazewm`

The same idea for GlazeWM, matching what Catelier's three GlazeWM widgets did in YASB 2:

```text
[binding mode] [tiling direction] [workspaces]
```

- **Binding mode:** the active mode's name, such as `resize`, in peach, since a mode waits for you to finish. Click
  turns the mode off.
- **Tiling direction:** a drawing of columns or rows, showing whether new windows open beside or below. Click switches
  direction.
- **Workspaces:** YASB's own `GlazewmWorkspaces`, embedded, with `hideIfOffline: true`.

Settings, as in the Komorebi widget:

```qml
// "auto": only while a binding mode is on. "always" or "never"
property string showBindingMode: "auto"
// "auto": while GlazeWM runs. "always" or "never"
property string showDirection: "auto"
property color bindingModeColor: theme.colors.warning
```

Data from the GlazeWM service: `connected`, `direction` and `toggleTilingDirection()`, and the binding mode's `name`,
`displayName`, `active` and `disableBindingMode()`. GlazeWM has no paused state in the service, and no start or stop
here: while GlazeWM isn't running, the whole widget hides.

## Drives widget: `avodahrwx.drives`

Space on each volume and health of each physical disk, in one widget, grouped by disk.

### Two kinds of data

| Physical disk | Volume |
| --- | --- |
| Model, type (NVMe, SSD, HDD), health status | Letter, label |
| Temperature, life, available spare, power-on hours, data written | Size, free space |

Every volume belongs to a disk number, so each disk card lists its own volumes.

### Sources

1. **Windows, always.** `drives.ps1`, beside the widget, run by `Process` with Windows PowerShell
   (`powershell.exe -NoProfile -ExecutionPolicy Bypass -File`), prints one JSON object:
   - disks from CIM's `MSFT_PhysicalDisk`: number, model, media type, bus type, health status, size
   - volumes from `MSFT_PartitionDriveLetter` and `Win32_LogicalDisk`: letter, label, size, free space, disk number

   No admin needed (tested 2026-12-02). It reads CIM directly because loading the Storage module for
   `Get-PhysicalDisk` takes about 5 seconds, and CIM about 1. Partitions without a letter, such as recovery, are left out.
2. **LibreHardwareMonitor, when it runs.** The widget reads `http://localhost:8085/data.json` (a setting) and walks the
   tree for storage hardware: `HardwareId` `/nvme/N`, `/ssd/N` or `/hdd/N`. From each it takes the sensors it knows by
   name: Composite Temperature or Temperature, Warning Temperature, Critical Temperature, Life, Available Spare,
   Available Spare Threshold, Power On Hours, Data Written.

### Joining the two

LibreHardwareMonitor's `N` matched Windows' disk number on this machine. The widget joins on `N`, then checks that the
model names agree. If they don't, it joins by model name instead. A disk it can't match shows Windows data only.

### Without LibreHardwareMonitor

Everything from Windows still shows: volumes, space and health status. The popup says that temperatures and wear need
LibreHardwareMonitor's web server; the README has the setup steps. The bar never shows `--`.

### Status

Each disk and volume is OK, warning or critical, with the reasons. The widget's state is the worst of them.

Defaults follow common practice: the drive's own limits where it reports them, otherwise typical manufacturer
operating ranges.

| Check | Warning | Critical | Why |
| --- | --- | --- | --- |
| Windows health status | Warning | Unhealthy | Windows' own verdict from SMART |
| Temperature, NVMe | The drive's Warning Temperature; without one, 70 °C | The drive's Critical Temperature; without one, 80 °C | NVMe drives report their own limits; most start throttling in the 70s |
| Temperature, SATA SSD | 60 °C | 70 °C | 70 °C is the usual top of the operating range |
| Temperature, HDD | 50 °C | 55 °C | Most rate 55–60 °C as the maximum, and run longest below 45 °C |
| Life remaining | Below 20% | Below 10% | Room to replace the drive before it wears out |
| Available spare (NVMe) | Within 10 points of its threshold | At or below its threshold | Below the threshold, NVMe itself raises a critical warning |
| Volume used | 90% | 95% | Explorer shows a drive's bar in red from 90% |

Power-on hours and data written are shown but never raise a warning, since age alone doesn't mean a drive is failing.

Every number in the table is a setting.

### On the bar

- Icon and `C: 51%` (used), in `textTertiary`, tabular figures. The volume is a setting (`barVolume: "C"`).
- Icon and label turn `warning` or `critical` when anything is.
- Left-click opens the popup. Right-click opens the bar volume in Explorer.

### Popup

- Header: "Drives", and where the detailed data comes from.
- One card per physical disk, system disk first, then by disk number:
  - Model, then type and bus ("NVMe SSD").
  - A status chip: Healthy, Warning or Critical, with the reasons below it when not OK.
  - Temperature, life, power-on hours (as years and days), data written. Missing values are left out, not shown as
    `--`.
  - One row per volume: letter and label, a usage bar (accent, or warning or critical past the thresholds), and
    "949 GB free of 1.8 TB". Click a row to open it in Explorer.
- Disks without lettered volumes still get a card.

### Polling

| | Windows script | LibreHardwareMonitor |
| --- | --- | --- |
| Popup closed | Every 60 s | Every 60 s |
| Popup open | Every 5 s | Every 5 s |
| Widget hidden | Paused | Paused |

## Docs

- README rewritten for YASB 3: install from the Addons window or `yasbc addons install avodahrwx.catelier`, the
  settings in `%LOCALAPPDATA%\YASB\settings\avodahrwx.purrlescence.json`, a Window managers section,
  LibreHardwareMonitor for drive details, and the Komorebi, GlazeWM and Drives settings.
- `docs/glazewm.md`: removed. The README's Window managers section covers all three choices.
- New screenshots of the bar and the Drives, Komorebi, calendar and control center popups.
- `install.ps1`: dropped. The Addons window does its job, and the font step is gone.
- Public text goes through the humanizer before it's posted.

## Checking the work

- `node --test`: `check.py` from the yasb skill on every QML folder, against a YASB source checkout (it can't load
  the packages frozen into `C:\Program Files\YASB`), plus the theme's values and the widgets' logic.
- Run live with `watch` on; `yasb.log` has no lines naming our files after each save.
- On screen: all four flavors, Windows light and dark with `flavor: auto`, each translucency level, three accents,
  `radius` at 0, 4, 8 and 16, and both densities.
- Komorebi: each row of the "What shows when" table, by stopping, pausing and floating a workspace.
- GlazeWM: workspaces, a binding mode on and off, switching direction. Then each `wm` choice on a PC without the
  other window managers running.
- Drives: with LibreHardwareMonitor running and closed; thresholds checked by lowering them in settings.
- Two monitors: the secondary bar shows its four pills.

## To verify while building

These are API details the docs don't settle. Each has a fallback.

1. Two copies of Clock under different folder names (`Clock`, `ClockDate`). Fallback: one Clock showing time and date.
2. Reading the theme's `purrlescence` group from a layout and from widgets. Fallback: the layout draws pills in
   `colors.card`.
3. `font.features` for tabular figures. Fallback: Cascadia Mono for numbers.
4. `XMLHttpRequest` to `localhost` from a widget. Fallback: `Process` running `curl.exe`.
5. A slot reporting zero width when all its widgets hide. Fallback: the layout checks each widget's `visible`.
6. Embedding `KomorebiWorkspaces` and `GlazewmWorkspaces` inside our widgets and setting their options.
7. `themes\catelier.qml` importing Purrlescence from its addon folder, and YASB accepting a theme whose root is a
   Theme subtype. Fallback: the settings sit at the top of `Purrlescence.qml`, and the README says to note them
   before updating.
8. `Process` reporting that `komorebic` couldn't start, to tell "not installed" from "stopped". Fallback: run
   `where.exe komorebic` once at startup.
9. A widget copy adding child items (the `HoverHandler` and `ToolTip`) beside its `settings`. Fallback: tooltips only
   on our own widgets, and the rest waits for upstream.

## Upstream

Two new issues, posted 2026-12-02: [#1274](https://github.com/amnweb/yasb/issues/1274) (colors) and
[#1275](https://github.com/amnweb/yasb/issues/1275) (corners and spacing).

1. **Hard-coded colors.** Widget settings that have a theme equivalent but don't use it: the GitHub and Notifications
   badges and GitHub's error color (`critical`), GitHub's unread color (`accent`), Gpu's temperature color
   (`warning`), Media's active color (`success`), NetworkTraffic's tab and detail colors (`card`, `cardBorder`), and
   OBS's live and paused colors (`critical`, `warning`). Colors that are hard-coded on purpose, such as PowerMenu's
   white menu over the darkened screen, are left out.
2. **Inner corners and spacing.** Popups follow `popup.radius`, but the cards, buttons and rows inside them have fixed
   radii and spacing. Asking for these to come from the theme too, for example an item radius derived from
   `popup.radius` and a spacing scale, would let a theme's rounding and density reach every popup.

Two older issues of ours are still open and worth updating for YASB 3:

- [#1232](https://github.com/amnweb/yasb/issues/1232), tooltips for every widget, was written for YASB 2's Python
  widgets and config. A YASB 3 version could follow the `island: false` convention: any widget that declares
  `property string tooltip` gets a themed tooltip from the bar, so every widget has the same look and delay.
- [#1140](https://github.com/amnweb/yasb/issues/1140), a disk health widget, can point to the Drives addon once it's
  published.

## Open questions

None. Density defaults to `relaxed`.
