# How Catelier fits together

This guide explains how YASB 3 builds a bar out of files, and how Catelier uses that. Read it if you want to change
Catelier, write a theme or widget for it, or you're coming from YASB 2 and wonder where everything went.

In short: `config.yaml` only wires names together. Every name it uses, whether a theme, a layout or a widget, is looked
up as a QML file in a folder, and those files hold what YASB 2 kept in one big config and a stylesheet. Catelier is a
config addon: a whole config folder built from a theme addon, a layout addon, widget addons and copies of YASB's own
widgets.

- [The assembly](#the-assembly)
- [From YASB 2 to YASB 3](#from-yasb-2-to-yasb-3)
- [The widgets folder](#the-widgets-folder)
- [For theme authors: which value wins](#for-theme-authors-which-value-wins)
- [Settings and Prefs](#settings-and-prefs)
- [Where the files are](#where-the-files-are)
- [Where a change goes](#where-a-change-goes)
- [What reloads by itself](#what-reloads-by-itself)

## The assembly

![config.yaml names a theme, a layout and widgets. YASB looks each name up as a folder of QML files. The theme builds one Theme object, the layout draws the bar and its pill slots, the widgets fill the slots, and services feed the widgets data.](images/yasb3-assembly.svg)

Read the drawing from left to right:

1. **`config.yaml` names things.** It says which theme to use, and for each bar, which screens it's on, which layout
   draws it and which widgets go in each slot. It holds no widget options and no colours.
2. **YASB finds each name in a folder.** `theme: catelier` is `themes\catelier.qml`, which imports the Purrlescence
   theme addon. `layout: avodahrwx.taboret` is the Taboret layout addon. A widget name is first looked up as a folder
   in `widgets`, then as one of YASB's own widgets.
3. **The pieces assemble.** The theme builds one Theme object for each bar. The layout draws the bar and its slots;
   in Catelier each slot is a pill. The widgets fill the slots, and YASB's Python services (CPU, network, media,
   files, processes) feed them data. The theme's colours and fonts reach the layout and every widget.

The slot names in `config.yaml` (`launcher`, `wm`, `time` and so on) come from the layout. Taboret defines ten of
them; a widget listed under a slot the layout doesn't have isn't shown.

## From YASB 2 to YASB 3

In YASB 2, `config.yaml` defined every widget with its type and options, and one `styles.css` coloured everything by
CSS class:

```yaml
widgets:
  clock:
    type: "yasb.clock.ClockWidget"
    options:
      label: "{%H:%M}"
bars:
  primary-bar:
    widgets:
      right: ["clock"]
```

```css
.clock-widget .label { color: #cdd6f4; }
```

Widgets were Python inside YASB, so you could change their options and their CSS but not their code.

In YASB 3, `config.yaml` keeps only the bars and the names in each slot. Options moved into each widget's own QML
file, colours and fonts into the theme, and the bar's shape into the layout:

```yaml
bars:
  primary-bar:
    widgets:
      time: [Clock]
```

```qml
// widgets\Clock\Clock.qml
import Yasb.Widgets

Clock {
    settings {
        format: "HH:mm"
        font.weight: Font.Bold
    }
}
```

### Why YASB's own widgets now sit in folders like addons

With options gone from `config.yaml`, the only place to change one of YASB's widgets is a file of its own.
`yasbc addons install Clock` writes `widgets\Clock\Clock.qml`, whose root is YASB's `Clock` with a `settings` block,
and YASB uses that file from then on. The addon tools manage these copies too: they record which version of the
widget a copy came from, and `yasbc addons update Clock` refreshes a copy and keeps your values. So a copy of a
built-in looks like an addon on disk, but it doesn't add a widget. It replaces one by name.

## The widgets folder

A widget name in `config.yaml` finds the first match: a folder in `widgets`, then YASB's own widget. Catelier's
`widgets` folder holds four kinds of thing:

| Kind | Name | Root of its QML | Made by | Examples in Catelier |
| --- | --- | --- | --- | --- |
| Copy of a built-in | The built-in's name, such as `Clock` | `Clock { settings { … } }` from `Yasb.Widgets` | `yasbc addons install Clock`; updated with `yasbc addons update` | Clock, Cpu, Volume, Media, Systray and more |
| Widget addon | An id, `login.name`, with a `manifest.json` | Its own widget | `yasbc addons install ID` or a GitHub link; an update replaces the folder | avodahrwx.komorebi, .glazewm, .drives, .displays, .prefs and .tasks; amnweb.controlcenter |
| Your own widget | Any `Name\Name.qml` | Anything, often another widget as its base | You | ClockDate (a second Clock), CatelierPrefs (Prefs with Catelier's title), CatelierControls, CatelierDrives and CatelierDisplays (the addons at Catelier's levels) |
| Shared files | `lib\`, beside `widgets` | Components that widgets import | You | `lib\CatelierTooltip.qml`, imported as `"../../lib"` |

Catelier's copies change more than options. They add a tooltip and `readonly property bool hoverHighlight: true`,
which Taboret reads to light the pill under the pointer. That's an agreement between Catelier's layout and its
widgets, not part of YASB.

## For theme authors: which value wins

A theme is a QML file whose root is `Theme`. You set only what you change, in four groups: `colors`, `bar`, `popup`
and `menu`. `dark ? A : B` picks a value by Windows' light or dark mode. Each widget's options start from the theme,
so one theme recolours every widget whose copy doesn't set its own colour.

When a widget draws, the strongest value wins:

1. **A widget copy's `settings`.** `font.weight: Font.Bold` in `Clock.qml` beats everything below it.
2. **The widget's own defaults.** Most point at the theme: a popup's background is `theme.popup.background`.
3. **The theme's values.** Purrlescence computes them from the flavor and accent in your settings file.
4. **YASB's default theme**, for whatever the theme leaves unset.

The layout isn't part of the theme. It draws the bar itself (fill, corners, border, padding and slots) and reads the
theme for its colours.

Some of what Catelier needs has no place in YASB's `Theme`, such as the corner radius and the gap between pills.
Purrlescence puts those in an extra object that Taboret and Catelier's widgets read as `theme["purrlescence"]`, and
each falls back to its own default under any other theme. This is Catelier's convention, and it's why Purrlescence
and Taboret come as a matched pair.

## Settings and Prefs

Updating an addon replaces its folder, and installing a config replaces the whole config folder. So the values you
choose (flavor, accent, translucency, corners, spacing, border) live in a file of their own:
`avodahrwx.catelier.json` in Prefs' data folder, `%LOCALAPPDATA%\YASB\data\avodahrwx.prefs`, named after the id in
the config's `manifest.json`, with a section for each addon. Prefs edits that file.

![Addons on the bar offer prefsItems. The Prefs panel shows them. Apply writes the settings file. Each addon reads its section again through prefsReload() or prefsValues, with no restart.](images/yasb3-settings-loop.svg)

1. Addons describe their options as `prefsItems`: Purrlescence brings its flavor, accent and the rest, and Displays
   brings its own.
2. Prefs (the dots button, `CatelierPrefs`) gathers the entries from every bar and shows them under their headings.
3. **Apply** writes your changes into each addon's own section of the settings file. A value you never changed stays
   out of the file, so the addon's default applies.
4. Each addon reads its section again, through its `prefsReload()` or its `prefsValues`, and the bar updates
   without a restart.

[Prefs for developers](https://github.com/avodahrwx/yasb-addons-prefs/blob/main/DEVELOPERS.md) explains how to
make your own theme, layout or widget take part.

## Where the files are

YASB reads only your config folder, `%USERPROFILE%\.config\yasb`. Installed, Catelier fills it like this:

| Path | What it is |
| --- | --- |
| `config.yaml` | Your bars and the widgets in each pill |
| `manifest.json` | The config's id, `avodahrwx.catelier`, which names the settings file |
| `themes\catelier.qml` | The theme `config.yaml` names; it imports Purrlescence and can override its options |
| `themes\avodahrwx.purrlescence\` | The theme addon |
| `layouts\avodahrwx.taboret\` | The layout addon: `Taboret.qml` and `PillSlot.qml` |
| `lib\` | `CatelierTooltip.qml`, shared by Catelier's widgets |
| `widgets\Clock\`, `widgets\Cpu\` … | Copies of YASB's widgets |
| `widgets\CatelierPrefs\`, `widgets\ClockDate\` … | Catelier's own widgets |
| `widgets\avodahrwx.*\` | Widget addons |
| `yasb.log` | What YASB did and what failed; `yasbc log` follows it |

Your data lives outside the config folder, in YASB's data folders, `%LOCALAPPDATA%\YASB\data`, so updates never
touch it. Each addon has a folder of its own, named after it:

| Path | What it is |
| --- | --- |
| `avodahrwx.prefs\avodahrwx.catelier.json` | The values you set in Prefs |
| `avodahrwx.prefs\sections.json` | Which Prefs sections are open |
| `avodahrwx.displays\displays.log` | Displays' record of display changes and reverts |
| `avodahrwx.tasks\cache.json` | The last task list Tasks read |

### Working on Catelier itself

In this repository, the `catelier` folder is the config addon: what you'd find in a config folder after installing
it. To develop against a live bar, link its folders into your config folder (with junctions or symbolic links), so
saving a file in the repository reloads the bar.

- Prefs, Displays, Drives and Tasks are developed in their own repositories
  ([Prefs](https://github.com/avodahrwx/yasb-addons-prefs),
  [Displays](https://github.com/avodahrwx/yasb-addons-displays), [Drives](https://github.com/avodahrwx/yasb-addons-drives),
  [Tasks](https://github.com/avodahrwx/yasb-addons-tasks)).
  `tools\sync-prefs.ps1`, `tools\sync-displays.ps1`, `tools\sync-drives.ps1` and `tools\sync-tasks.ps1` copy them into
  `catelier\widgets`, and the tests check that the copies still match.
- The komorebi and GlazeWM widgets, Purrlescence and Taboret live here.
- `tools\build-addons.ps1` builds one ZIP per addon into `dist`, for yasb-addons.
- `node --test tests/*.test.js` runs the tests, which include compiling every QML file against YASB.

## Where a change goes

| To change | Edit | Notes |
| --- | --- | --- |
| Which widgets, in which pill, on which screen | `config.yaml` | Slot names must be ones Taboret has. |
| A colour or font everywhere | Purrlescence, or `themes\catelier.qml` to override it | To pick a flavor or accent, use Prefs. |
| Pill shape, gaps, bar border | Taboret, from Purrlescence's extras | The values come from `theme["purrlescence"]`. |
| What one of YASB's widgets shows, or its size | Its copy, such as `widgets\Clock\Clock.qml` | Values there beat the theme. |
| An addon widget's options | A widget of your own that wraps it | An update replaces the addon's folder. See [Changing a widget's options](../README.md#changing-a-widgets-options). |
| A choice users should make | An entry in the addon's `prefsItems` | Saved to the settings file, never to the addon's folder. |

## What reloads by itself

Saving `config.yaml` rebuilds the bars. Saving a widget's QML file, or the theme or layout that `config.yaml` names,
reloads the bars that use it. A file with an error is refused, and the bar keeps the version it had; `yasb.log` says
why.

These need `yasbc reload` (or **Reload YASB** in the tray menu):

- A change to a singleton, such as Prefs' `PrefsBus` or Displays' `DisplaysState`.
- A file newly added to a widget's folder.
- A change to `.env`.
