# Prefs, revised: one settings file per setup, entries from the addons

Date: 2026-12-04. Revises `2026-12-04-preferences-design.md` (the widget is now Prefs, `avodahrwx.prefs`, in
github.com/avodahrwx/yasb-addons-prefs). Status: built.

## Why

Settings belong to a setup (a bar with its theme, layout and widgets), not to each addon. A user who installs a
complete setup such as Catelier and then adds a widget by another author should get one settings file for all of it,
see that widget's settings in the panel without editing anything, and see changes to it at once.

## The settings file

One file per setup: `%LOCALAPPDATA%\YASB\settings\<setup id>.json`.

- The setup id is the `id` in the config folder's `manifest.json` (a config addon has one): `avodahrwx.catelier` for
  Catelier. FileStore reads a relative path from the config folder, so `FileStore.read("manifest.json")` finds it.
- With no manifest, or one without a usable id (letters, digits, `.`, `_`, `-`, starting with a letter or digit), the
  setup id is `config`.
- The file holds one section per addon, keyed by the addon's id. Each section holds only that addon's changed values:

  ```json
  {
    "avodahrwx.purrlescence": { "accent": "blue", "barBorder": "accent" },
    "john.weather": { "units": "metric" }
  }
  ```

- Sections keep addons apart, so two addons can use the same key names without clashing.
- When a section has nothing left, Prefs removes it; when no sections are left, the file is `{}`.
- The rules from the first design still hold: Prefs reads the file just before writing, never overwrites a file that
  isn't one JSON object or can't be read, and writes 2-space indented JSON with a final newline. New: it also refuses
  to write when the section it changes exists but isn't an object.

## The addon contract

An addon that keeps settings:

- `readonly property string settingsId`: its addon id, the name of its section.
- Reads the setup file when it loads, and takes its section (a missing or non-object section counts as empty).
  A value whose JSON type differs from the default's keeps the default.
- Optionally, for changes that show at once: `function reloadSettings()`, which reads the file again.
- Optionally, its own panel entries: `readonly property var prefsItems`, a list of entries without `addon` (Prefs
  fills in the addon's `settingsId`), and `readonly property string prefsTitle`, the heading for them (default: the
  `settingsId`).

`settingsFiles` from the first design is gone: the file is shared, and `settingsId` says which section an addon reads.

An addon finds the setup file with a few lines it carries itself (no import of Prefs, so it works without Prefs):

```qml
function setupSettingsFile(): string {
    let id = "config"
    if (FileStore.exists("manifest.json")) {
        try {
            const manifest = JSON.parse(FileStore.read("manifest.json"))
            if (/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(manifest?.id ?? ""))
                id = manifest.id
        } catch (error) {
            // A broken manifest leaves the setup id as "config"
        }
    }
    return "%LOCALAPPDATA%\\YASB\\settings\\" + id + ".json"
}
```

## The Prefs widget

### Entries

- An entry's `file` becomes `addon`: the id of the section that holds its value. The other fields are unchanged.
- The panel's entries are, in order:
  1. the author's `items` from the settings copy;
  2. the entries every Prefs-ready addon offers through `prefsItems`, gathered from every bar: each bar's theme, its
     layout, and every widget on it. Each addon's entries come once, however many bars it's on, in the order the
     addons are found (theme, layout, then widgets from the first bar on).
- A gathered entry gets `addon` set to its addon's `settingsId`. The first entry of each addon gets its `prefsTitle`
  as its section heading when it has no `section` of its own.
- A gathered entry whose addon and key are already among the author's items is left out: the author's version wins.
- A new option, `gather` (default `true`), turns gathering off, for a setup that wants only its own list.
- Entries are gathered each time the popup opens.

### Reloading

- After Apply, every copy of the widget walks its own bar: the theme, the layout, and every item under the bar. Each
  object that has a `settingsId` and a `reloadSettings()` function, and whose section changed, has
  `reloadSettings()` called.
- Reload YASB shows when a changed section belongs to no addon that reloaded.
- A bar without the widget isn't reached, as before.

### The file

- The widget's `settingsFolder` option becomes `settingsFile`, defaulting to the setup file. Tests and unusual setups
  can point it elsewhere.

### Gathering across bars

The singleton `PrefsBus` gains `gather()`: it emits `gathering`, each copy of the widget adds what it finds on its bar
with `contribute(list)`, and `gather()` returns the combined list. `applied(sections)` and `cover(ids)` work as before,
with section ids in place of file ids.

## Purrlescence

- `settingsId: "avodahrwx.purrlescence"`; the file is the setup file; it reads its section.
- It offers its own seven entries through `prefsItems` (flavor, dark flavor, accent swatches in the flavor in use,
  translucency, corners, density, border), under `prefsTitle: "Purrlescence"`, in sections "Colors" and "Bar".
- Catelier's settings copy, `CatelierPrefs`, then sets only its title and tooltip: the entries come from the theme.

## Taboret

No settings yet, so nothing changes. When it gets some, it follows the same contract.

## Tests

- Logic: gathering (order, addon filled in, titles, duplicates across bars, the author's entries winning, `gather`
  off), sections in reading and merging (empty sections removed, a non-object section refused), the setup id rules.
- Theme probe: Purrlescence reads its section of the setup file; another addon's section doesn't affect it.
- QML compile, including the examples in `AUTHORS.md`: a Prefs-ready theme, a Prefs-ready widget, and a settings copy.
- By hand: the panel shows Purrlescence's entries from the theme with an empty `CatelierPrefs`; Apply changes the bar
  at once; the file holds a `"avodahrwx.purrlescence"` section.

## Migration

The earlier per-addon files (`avodahrwx.purrlescence.json`) are no longer read. The only one in use held the default
border, so nothing needs moving; it can be deleted.

## Revision, 2026-12-05: Prefs hands addons their settings

So that an addon needn't carry the same 35 lines of file reading, Prefs reads the file and hands each addon on its bar
its section. The contract becomes `settingsId`, a writable `property var userSettings: ({})`, and optionally
`prefsItems` and `prefsTitle`.

- Prefs hands the sections over once the bar is built (`Qt.callLater` from `Component.onCompleted`), after each Apply
  to the addons whose section changed, and again when the bar's theme changes, since YASB swaps in a new theme object
  when only the theme's file was saved.
- An addon with a `reloadSettings()` still reads the file itself: Prefs calls that instead, and leaves its
  `userSettings` alone. Purrlescence stays this way, so it works without Prefs.
- The cost: an addon that leaves the reading to Prefs runs on its defaults on a bar without Prefs. AUTHORS.md says so.
- Measured on the live bar with a push-only Purrlescence and an accent border, by sampling the outline's pixel about
  every 7 ms: no frame showed the default border on `yasbc reload` (the bar fades in already in the accent), none
  after saving `themes\catelier.qml` once the theme-change hand-over was added (before it, the border fell back to
  muted and stayed), and Apply changed it at once.
- The aim is to propose built-in settings reading to YASB (a type in `import Yasb` that reads an addon's section of the
  setup's file and says when it changes), after which Prefs would only write the file and gather entries.
