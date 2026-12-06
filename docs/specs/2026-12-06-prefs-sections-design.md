# Prefs: collapsible sections

Date: 2026-12-06. Status: approved, not built. Addon `avodahrwx.prefs`, repository `avodahrwx/yasb-addons-prefs`;
Catelier carries the synced copy through `tools/sync-prefs.ps1`. Follows the section component from
[the Displays settings spec](2026-12-05-displays-settings-design.md).

## Why

Every addon that offers settings adds its rows to one Prefs popup, so the list grows long and scrolls. Its headings
are plain text. Collapsing each heading's rows keeps the popup short and lets the user open only the part they need.

## Scope

In this piece:

- Each heading in the Prefs popup becomes a section that opens and closes, as the monitor cards' Display settings
  section does in Displays.
- Which sections are open is remembered across YASB restarts.
- A closed section with unsaved changes says how many on its header.

Not in this piece:

- Accordion behaviour (opening one closes the others). Sections open and close independently.
- Changes to the settings file, Apply, the footer or how entries are gathered.

## Grouping

`prefs-logic.js` gets `groupEntries(entries)`, which turns the checked entry list into `[{ title, entries }]`:

- An entry whose `section` is not "" starts a group with that title.
- The entries after it, up to the next entry with a `section`, belong to that group.
- Entries before the first heading form a group with title "". It shows at the top with no header and never
  collapses.
- An empty list gives an empty array.

Two groups may share a title (an author repeats a heading). They stay separate groups and share one open state.

## The section component

`PrefsSection.qml` is a copy of `DisplaysSection.qml`, renamed: a header row (chevron, title) that toggles its content
with a short height animation, focusable, opened with Enter, Space or a click. The caller binds `open` and changes it
in `toggled()`.

Both copies gain one property, `note` (string, default ""). When it isn't "", the header shows it after the title, in
the header's `textColor`, and the title elides before the note does. Displays leaves it empty. The two files stay identical apart
from their names and comments that name their addon.

## The popup

The Repeater over `root.entries` becomes two:

- An outer Repeater over `Logic.groupEntries(root.entries)`. A titled group is a `PrefsSection`; the untitled group is
  a plain `ColumnLayout`.
- An inner Repeater over the group's entries.

The row delegate moves unchanged into an inline `component EntryRow`, used by both, except that the heading `Text`
inside it goes away: the section header replaces it. The "No settings to show" line stays.

A closed section's `note` is "· N changed" (`qsTr("· %1 changed")`), where N is how many of its entries have a value in
`root.pending`. An open section, or one with no pending changes, has note "".

## Remembered state

`PrefsBus`, the singleton every bar shares, gets:

- `openSections`: an object from heading text to true or false, always reassigned, never changed in place.
- `setSectionOpen(title, open)`: sets one heading and writes the file.
- A read of the file once, when the singleton is created.

The file is `%LOCALAPPDATA%\YASB\avodahrwx.prefs.sections.json`, a JSON object such as
`{ "Komorebi": true, "Displays": false }`, read and written with FileStore.

- A heading not in the file starts closed.
- A missing file, a file that isn't a JSON object, or a value that isn't true or false counts as closed. Prefs shows no
  error for it, and the next toggle writes a good file.
- Headings that no longer exist stay in the file. They cost nothing and come back if the addon returns.
- The parsing goes in `prefs-logic.js` as `parseOpenSections(text)`, so the Node tests cover it.

The file holds only open and closed state. It is separate from the settings file, which holds the user's values.

## Settings

Three new options in `Settings`, with the same defaults as Displays:

- `chevronClosed`: the chevron of a closed section, default `""`.
- `chevronOpen`: the chevron of an open section, default `""`.
- `popupHoverColor`: the header's colour under the pointer or with focus, default `theme.colors.hover`.

The header uses `popupStrongFont` for the title, `popupSecondaryTextColor` for the title and note, and the bar's icon
font for the chevron.

## Tests

- `prefs-logic.test.js`: `groupEntries` with no headings, with leading untitled entries, with consecutive headings, with
  a repeated heading, and with an empty list. `parseOpenSections` with "", text that isn't JSON, an array, a valid
  object, and an object with a non-boolean value.
- `check.py` on the widget against YASB.
- Live check by the user: open and close sections, see the note on a closed section with a pending change, reload YASB
  and find the same sections open.

## Docs

- Prefs README: sections open and close, their state is kept in the state file named above, and a closed section shows
  its unsaved changes.
- Displays: `DisplaysSection.qml` gains `note`, with no visible change.
- Catelier: copies synced with `tools/sync-prefs.ps1` and `tools/sync-displays.ps1`.
