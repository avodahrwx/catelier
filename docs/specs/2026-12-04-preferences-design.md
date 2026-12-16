# Preferences: a settings panel for YASB 3 setups

Date: 2026-12-04. Status: built (see docs/plans/2026-12-04-preferences.md).

Renamed the same day: the widget is now Prefs (`avodahrwx.prefs`: `Prefs.qml`, `PrefsBus`, `prefs-logic.js`,
`PrefsTooltip.qml`), made in its own repository, github.com/avodahrwx/yasb-addons-prefs, with a guide for authors in
its `AUTHORS.md`. Catelier keeps a copy in `widgets/avodahrwx.prefs`, refreshed with `tools/sync-prefs.ps1` and checked
by `tests/prefs-copy.test.js`. The text below keeps the old names. The settings files and entries were revised again
in `2026-12-04-prefs-setup-file-design.md`: one file per setup, with a section per addon, and entries offered by the
addons.

## Goal

A widget that opens a small panel of settings an author picks for a whole setup (theme, layout and widgets
together), such as Catelier's flavor, accent and bar border. The user changes them in one place, without knowing which
addon holds which setting, and without editing files.

The widget is a standalone addon, `avodahrwx.preferences`, that any author can use. Catelier is its first user.

## The contract

### Settings files

Each addon's settings live in `%LOCALAPPDATA%\YASB\settings\<addon-id>.json`: one JSON object holding only the values
the user changed. A key that's missing means the addon's default. The folder is outside the config folder, so addon
and config updates never touch it, and it's in no repository.

### An addon that reads settings

1. It reads its file once, when it loads: `FileStore.exists`, then `FileStore.read` (which logs a missing file, so
   `exists` comes first). A file that isn't a JSON object counts as empty, with a warning in the log. A value whose
   JSON type differs from the default's keeps the default.
2. Optionally, it supports live changes with:
   - `function reloadSettings()`, which reads the file again;
   - `readonly property var settingsFiles`, the addon ids of the files it reads, such as
     `["avodahrwx.purrlescence"]`.

   An addon without them gets new values when YASB next loads it.

Nothing checks the files on a timer. A hand edit applies at the next `yasbc reload`, or when the panel next applies.

### The panel's entries

The author lists entries in the widget's `items` setting, in a settings copy of the widget:

```qml
items: [
    { section: "Colors", label: "Dark flavor", file: "avodahrwx.purrlescence", key: "darkFlavor",
      type: "choice", choices: ["mocha", "macchiato", "frappe"], default: "mocha" },
    { label: "Accent", file: "avodahrwx.purrlescence", key: "accent", type: "choice", default: "mauve",
      choices: [{ value: "mauve", color: "#cba6f7" }, { value: "blue", color: "#89b4fa" }] },
    { section: "Bar", label: "Corners", file: "avodahrwx.purrlescence", key: "radius",
      type: "number", min: 0, max: 20, step: 2, unit: "px", default: 8 },
    { label: "Border", file: "avodahrwx.purrlescence", key: "barBorder", type: "choice",
      choices: [{ value: "none", label: "None" }, { value: "muted", label: "Muted" },
                { value: "accent", label: "Accent" }], default: "muted" },
]
```

| Field | Needed | Meaning |
| --- | --- | --- |
| `label` | yes | The entry's name in the panel |
| `file` | yes | The addon id whose settings file holds the value |
| `key` | yes | The key in that file |
| `type` | yes | `choice`, `toggle` or `number` |
| `default` | yes | The addon's own default, repeated: shown when the file doesn't set the key, and what Reset goes back to |
| `section` | no | Starts a heading above this entry |
| `hint` | no | One line of help under the entry |
| `choices` | for `choice` | Plain values, or objects with `value` and optional `label` and `color` |
| `min`, `max`, `step` | for `number` | The slider's range and step |
| `unit` | no | Shown after a number's value, such as `px` |

A `toggle`'s default is `true` or `false`. A `choice`'s default is one of its values, and a `number`'s lies in its
range. An entry that breaks these rules (an unknown `type`, a missing `label`, `file` or `key`, a `default` that doesn't
fit) is left out of the panel, with a warning in the log.

## The widget: `avodahrwx.preferences`

The name avoids "Settings", which every YASB widget already uses for its `component Settings`.

### On the bar

An icon-only button. Its options:

| Option | Default |
| --- | --- |
| `title` | `"Settings"`: the popup's header |
| `tooltip` | the title |
| `icon`, `iconRotation` | Segoe Fluent's "more" dots (`U+E712`), turned 90° upright: Fluent has no vertical dots, and U+22EE in Segoe UI Symbol is too thin beside Fluent icons |
| `iconFont`, `iconSize` | the theme's bar icon font and size |
| `buttonWidth` | 6: the button's width on the bar, set by hand because fonts don't report a glyph's drawn width reliably (Qt gives the dots 9.25 px tall when they're about 2.5) |
| `textColor` | `theme.colors.textSecondary` |
| `items` | `[]` |

The tooltip is the same as our other widgets': the addon ships its own copy of `CatelierTooltip.qml`, so it doesn't
depend on Catelier.

### The popup

A `BackdropPopup` placed like our other popups:

- **Header:** the title.
- **Body:** the entries under their section headings, scrolling when long. A choice with up to 4 options is a row of
  buttons; with more, a dropdown; with colors, a row of swatches with the chosen one ringed and its name shown. A
  toggle is a switch. A number is a slider with its value and unit beside it.
- **Footer:** Reset to defaults on the left; Apply on the right, with Reload YASB beside it when needed.

### Behavior

- **Opening** reads every file the entries name. This is the only time the widget reads them on its own.
- **Changes stay pending** until Apply, or until the user answers the prompt on closing. Apply is disabled while
  nothing is pending.
- **Apply** saves each file with pending changes, then has every copy of the widget reload its bar:
  1. Read the file again just before writing, so a hand edit made while the popup was open isn't lost.
  2. Set the changed keys, and remove each key whose value equals its entry's `default`, so the file holds only real
     changes.
  3. Write it as JSON indented by 2 spaces. A file left with no keys is written as `{}`.
  4. A singleton in the widget's folder announces the apply. Each copy of the widget calls `reloadSettings()` on its
     bar's theme (`bar.theme`) and layout (`bar`) when they have it.
- **Reload YASB** appears after an Apply that changed a file no bar's theme or layout lists in `settingsFiles`. It
  runs `yasbc reload` through `Process`.
- **Reset to defaults** sets every entry back to its default as a pending change, so the user can look before applying.
- **Closing with nothing pending** works like any popup: a click outside, a press on the bar, Escape or the button.
- **Closing with changes pending** asks first. While anything is pending the popup is `pinned`, so losing focus or a
  press on the bar no longer closes it. Instead those, a click on the widget's button and Escape show a bar at the
  bottom of the popup: "Apply your changes?" with **Apply** and **Discard**. Apply saves and closes (or stays open
  with Reload YASB when that's needed); Discard drops the pending changes and closes. Going back to the panel's
  controls hides the bar again. The popup stays on screen while it asks, even over another window.
- **Escape** reaches `BackdropPopup.close()` directly, so the widget's popup replaces `close()` with its own that asks
  when changes are pending. QML lets a type override its base's function, but this has to be checked in the build; if
  it doesn't work, Escape discards the pending changes, as Escape does in a dialog.
- A bar without the widget hears nothing, and catches up at the next reload. Catelier puts the widget on both bars.

### Errors

- A file that isn't valid JSON is never overwritten. The footer names it ("avodahrwx.purrlescence.json isn't valid
  JSON: fix or delete it"), and its entries are disabled.
- A wrong-type value in a file shows as the default, and stays in the file until that entry is changed and applied.
- When `FileStore.write` returns `false`, the footer says "Couldn't save <file>", and the changes stay pending.

### Files

```
widgets/avodahrwx.preferences/
  Preferences.qml          the widget and its popup
  preferences-logic.js     plain logic, tested with Node
  PreferencesBus.qml       the singleton that announces an apply (pragma Singleton)
  qmldir                   declares the singleton
  CatelierTooltip.qml      copy of lib/CatelierTooltip.qml
  manifest.json
```

`preferences-logic.js` holds everything that doesn't need QML: checking entries, reading a file's values against the
defaults, merging changes into a file's text, the pending set, and which changed files no bar reloads.

## Catelier's side

### Purrlescence

- The timer and `settingsInterval` go. The file is read once, when the theme loads.
- New: `reloadSettings()` and `settingsFiles: ["avodahrwx.purrlescence"]`.
- The README says hand edits apply at the next `yasbc reload`, and points to the panel.

### Taboret

A new pill, slot `end`, at the far right after the power pill; the power pill moves left of it when it shows. It has
the regular pills' end padding, not the icon pills' wider one, so with the 6 px dots button it's half a power pill wide.
It's empty, and so takes no room, unless `config.yaml` puts a widget in it. Taboret has no settings yet, so no
`reloadSettings()`.

### CatelierPreferences

`widgets/CatelierPreferences/CatelierPreferences.qml` wraps the addon (`import "../avodahrwx.preferences" as Addon`),
as CatelierControls wraps amnweb's Control Center. `config.yaml` puts it in the `end` pill on both bars. Its title is
"Catelier", and its entries:

| Section | Entry | Key | Control |
| --- | --- | --- | --- |
| Colors | Flavor: Auto, Latte, Frappé, Macchiato, Mocha | `flavor` | dropdown |
| | Dark flavor: Mocha, Macchiato, Frappé, with the hint "What Auto uses in dark mode" | `darkFlavor` | buttons |
| | Accent: the 14 accents | `accent` | swatches, colored from the flavor in use (`theme.purrlescence.palette`) |
| | Translucency: Off, Subtle, Medium, Strong | `translucency` | buttons |
| Bar | Corners: 0 to 20 px, steps of 2 | `radius` | slider |
| | Density: Relaxed, Compact | `density` | buttons |
| | Border: None, Muted, Accent | `barBorder` | buttons |

All seven are in `avodahrwx.purrlescence`'s file.

### Also

- `config.yaml`'s header comment still says the settings are in `themes\catelier.qml`; it should point to the panel
  and the JSON file.
- README: the Settings section leads with the panel, keeps the JSON file for reference, and lists the new addon.
- `build-addons.ps1` packs `avodahrwx.preferences` like the other addons.

## Testing

- Node unit tests for `preferences-logic.js`: checking entries, reading values against defaults (missing keys, wrong
  types, a file that isn't an object), merging (keys equal to the default removed, other keys kept, invalid JSON
  refused), the pending set, and the files no bar reloads.
- The theme probe calls Purrlescence's `reloadSettings()` after rewriting the file, replacing the timer test.
- The QML compile test covers the new files; the tooltip-copy test gets the new copy.
- By hand on the live bar: each control, Apply with the popup open, closing with changes pending (Apply, Discard,
  Escape, a click on another window), Reset, Reload YASB for a file no bar reloads, and a broken JSON file.

## Out of scope

- Text entries.
- Live changes for widgets on the bar; they get new values at the next reload.
- A settings schema in `manifest.json` with a settings page in YASB itself (a possible upstream proposal later).
- Publishing to yasb-addons, which happens with Catelier's other addons.
