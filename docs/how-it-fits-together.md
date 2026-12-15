# How Catelier fits together

How YASB 3 builds a bar out of files, and how Catelier uses that. Read it to change Catelier, write a theme or widget
for it, or find where things went since YASB 2. [YASB's docs](https://docs.yasb.dev/preview) have the details of
each piece.

In short: `config.yaml` only wires names together. Every name it uses, whether a theme, a layout or a widget, is a QML
file in a folder. Catelier is a config addon: a whole config folder built from a theme addon, a layout addon, widget
addons and copies of YASB's own widgets.

## The assembly

![config.yaml names a theme, a layout and widgets. YASB looks each name up as a folder of QML files. The theme builds one Theme object, the layout draws the bar and its pill slots, the widgets fill the slots, and services feed the widgets data.](images/yasb3-assembly.svg)

1. `config.yaml` names the theme, and for each bar its screens, its layout and the widgets in each slot.
   It holds no widget options and no colors. That's the big change from YASB 2, where options lived in `config.yaml`
   and colors in `styles.css`.
2. YASB finds each name in a folder. `theme: catelier` is `themes\catelier.qml`, which imports Purrlescence.
   `layout: avodahrwx.taboret` is Taboret. A widget name is looked up in `widgets` first, then among YASB's own.
3. The pieces assemble: the theme builds one Theme object for each bar, the layout draws the bar and its slots
   (each one a pill), and the widgets fill the slots, fed by YASB's services.

The slot names (`launcher`, `wm`, `time` and the rest) come from Taboret. A widget under a slot it doesn't have isn't
shown.

## The widgets folder

| Kind | Name | Examples in Catelier |
| --- | --- | --- |
| Copy of a YASB widget, with Catelier's options | The widget's name | Clock, Cpu, Volume, Media, Systray and more |
| Widget addon | Its id, `login.name` | avodahrwx.komorebi, .glazewm, .drives, .displays and .prefs; amnweb.controlcenter |
| Catelier's own widget, often wrapping another | Any name | ClockDate (a second Clock); CatelierPrefs, CatelierControls, CatelierDrives and CatelierDisplays (addons with Catelier's options) |
| Shared files, in `lib` beside `widgets` | | `CatelierTooltip.qml`, and `FigurePadding.qml`, which keeps the metrics' numbers one width |

Catelier's widgets also add a tooltip and `readonly property bool hoverHighlight: true`, which Taboret reads to light
the widget under the pointer. That's an agreement between Catelier's layout and its widgets, not part of YASB.

## For theme authors: which value wins

When a widget draws, the strongest value wins:

1. A widget's own `settings`, in its copy or a wrapper.
2. The widget's defaults, which mostly point at the theme.
3. The theme's values. Purrlescence computes them from the flavor and accent.
4. YASB's default theme, for whatever the theme leaves unset.

Some of what Catelier needs has no place in YASB's `Theme`, such as the corner radius and the gap between pills.
Purrlescence puts those in `theme["purrlescence"]`, which Taboret and Catelier's widgets read, each falling back to its
own default under another theme. That's why Purrlescence and Taboret come as a pair.

## Settings and Prefs

Updating an addon replaces its folder, and installing a config replaces the whole config folder. So the choices you
make live in a file of their own, `avodahrwx.catelier.json` in Prefs' data folder, `%LOCALAPPDATA%\YASB\data\avodahrwx.prefs`,
with a section for each addon.

![Addons on the bar offer prefsItems. The Prefs panel shows them. Apply writes the settings file. Each addon reads its section again through prefsReload() or prefsValues, with no restart.](images/yasb3-settings-loop.svg)

Addons describe their options as `prefsItems`. Prefs gathers them from every bar, **Apply** writes each addon's
section, and each addon reads its section again without a restart. [Prefs for developers](https://github.com/avodahrwx/yasb-addons-prefs/blob/main/DEVELOPERS.md)
explains how to make your own theme, layout or widget take part.

## Where a change goes

| To change | Do this |
| --- | --- |
| Flavor, accent, translucency, corners, spacing, border, and any addon that supports Prefs | Use Prefs, the dots button at the right end of the bar |
| Which widgets, in which pill, on which screen | Edit `config.yaml` |
| A widget's options | Make a widget of your own that wraps it and overrides those options, and use it in `config.yaml` in its place. The README has an example |
| Colors or fonts beyond the Catppuccin choices | A theme of your own that wraps Purrlescence, named in `config.yaml` |

Your own files survive updates; Catelier's are replaced.

## Where the files are

| Path | What it is |
| --- | --- |
| `%USERPROFILE%\.config\yasb` | The config folder: `config.yaml`, `manifest.json`, `themes`, `layouts`, `lib`, `widgets`, and YASB's log, `yasb.log` |
| `%LOCALAPPDATA%\YASB\data\avodahrwx.prefs` | Your settings, `avodahrwx.catelier.json`, and which Prefs sections are open |
| `%LOCALAPPDATA%\YASB\data\avodahrwx.displays` | Displays' log of display changes and reverts |

## What reloads by itself

Saving `config.yaml`, a widget's main QML file, or the theme or layout reloads the bars that use it. A file with an
error is refused and `yasb.log` says why. Anything else, such as a singleton, a new file in a widget's folder or a
change to `.env`, needs `yasbc reload`.

## Working on Catelier itself

The repository's `catelier` folder is the config addon. Link it into your config folder to work against a live bar.

- Prefs, Displays and Drives are developed in their own repositories
  ([Prefs](https://github.com/avodahrwx/yasb-addons-prefs), [Displays](https://github.com/avodahrwx/yasb-addons-displays),
  [Drives](https://github.com/avodahrwx/yasb-addons-drives)). `tools\sync-*.ps1` copy them into `catelier\widgets`,
  and `tools\watch-addons.ps1` keeps the copies current while you edit. The tests check that the copies match.
- The komorebi and GlazeWM widgets, Purrlescence and Taboret live here.
- `node --test tests/*.test.js` runs the tests, including a compile of every QML file against YASB.
- `tools\build-addons.ps1` builds one ZIP per addon into `dist`, for yasb-addons.
