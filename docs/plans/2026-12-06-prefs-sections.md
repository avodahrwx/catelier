# Prefs collapsible sections Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Prefs popup's headings become sections that open and close, remembered across restarts; rows with
unapplied changes are marked, and each section header shows a badge counting them.

**Architecture:** Pure functions in `prefs-logic.js` group the entries, count changed rows and parse the saved open
state (Node-tested). The Displays section component gains a badge and is copied into Prefs as `PrefsSection.qml`.
`PrefsBus` (the singleton every bar shares) keeps the open state in a small JSON file through FileStore. `Prefs.qml`
renders groups with an outer Repeater and rows through one shared row `Component`.

**Tech Stack:** YASB 3 QML (Qt 6.12, `import Yasb` FileStore), plain JavaScript for Node's test runner, the yasb
skill's `check.py`.

Spec: [docs/specs/2026-12-06-prefs-sections-design.md](../specs/2026-12-06-prefs-sections-design.md).

## Global Constraints

- Repositories: Prefs `C:\Users\simsrw73\projects\yasb-addons-prefs` (branch main), Displays
  `C:\Users\simsrw73\projects\yasb-addons-displays` (branch main), Catelier `C:\Users\simsrw73\projects\catelier`
  (branch yasb3). Commit in each; never push.
- Commits are GPG signed. Never pass `--no-gpg-sign` or `-c commit.gpgsign=false`. On `gpg: signing failed: Timeout`
  stop and report it.
- Every commit message ends with:
  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot
  ```
- Never stage `.zed/`.
- Files use LF line endings. Glyphs are written as `"\uXXXX"` escapes, never raw characters (U+E000 to U+F8FF).
- State file: `%LOCALAPPDATA%\YASB\avodahrwx.prefs.sections.json`, a JSON object from heading text to true or false.
  A heading not in it, a missing file, a file that isn't a JSON object, or a value that isn't true or false counts
  as closed; no error is shown.
- Badge accessible name: `qsTr("%1, %2 changed")` with title and count. At badge 0 the badge is hidden and takes no
  room.
- New Prefs `Settings` options and defaults: `chevronClosed: "\ue76c"`, `chevronOpen: "\ue70d"`,
  `popupHoverColor: theme.colors.hover`, `popupChangedColor: theme.colors.accent`,
  `badgeColor: theme.colors.accent`, `badgeTextColor: theme.colors.textOnAccent`.
- A changed row (its entry's id is a key of `root.pending`) has its label in `popupChangedColor` and
  `popupStrongFont`; otherwise `popupTextColor` and `popupFont`.
- `DisplaysSection.qml` and `PrefsSection.qml` have identical text.
- Tests: Prefs `node --test .tests/*.test.js` (its `examples.test.js` also runs `check.py` on the repository when a
  YASB checkout with `.venv` is at `~/src/yasb`); Displays `node --test .tests/*.test.js`; Catelier
  `node --test tests/*.test.js`.
- Compile check for a folder: `C:\Users\simsrw73\src\yasb\.venv\Scripts\python.exe
  C:\Users\simsrw73\.config\claude\plugins\cache\yasb-skills\yasb\1.2.0\skills\yasb\scripts\check.py FOLDER --yasb
  C:\Users\simsrw73\src\yasb`.

**Deviation from the spec, decided while planning:** the spec names the shared row an inline `component EntryRow`.
QML inline components don't see the enclosing file's ids, and the row uses `root` throughout, so the row is a
`Component { id: entryRow }` declared in `Prefs.qml` instead. It is still written once and used by both Repeaters.

---

### Task 1: Logic for groups, changed counts and open state

**Files:**
- Modify: `C:\Users\simsrw73\projects\yasb-addons-prefs\prefs-logic.js` (add three functions before the
  `module.exports` block; extend the exports)
- Test: `C:\Users\simsrw73\projects\yasb-addons-prefs\.tests\prefs-logic.test.js` (append)

**Interfaces:**
- Produces:
  - `groupEntries(entries: Array<Entry>) -> Array<{ title: string, entries: Array<Entry> }>`
  - `changedCount(entries: Array<Entry>, pending: Object) -> number`
  - `parseOpenSections(text: string) -> Object` (heading text to boolean)

- [ ] **Step 1: Write the failing tests** (append to `.tests/prefs-logic.test.js`; `logic`, `entry`, `corners`,
  `seconds`, `border`, `flavor` already exist at the top of the file)

```js
test("groups: rows before the first heading form an untitled group", () => {
    const groups = logic.groupEntries([entry(border), entry(corners), entry(seconds)])
    assert.deepEqual(groups.map(g => g.title), ["", "Bar"])
    assert.deepEqual(groups.map(g => g.entries.map(e => e.key)), [["barBorder"], ["radius", "seconds"]])
})

test("groups: no headings give one untitled group", () => {
    const groups = logic.groupEntries([entry(border), entry(flavor)])
    assert.deepEqual(groups.map(g => g.title), [""])
    assert.equal(groups[0].entries.length, 2)
})

test("groups: each heading starts a group, even a repeated one", () => {
    const a = entry({ ...border, section: "Theme" })
    const b = entry({ ...flavor, section: "Bar" })
    const c = entry({ ...corners, section: "Theme" })
    const groups = logic.groupEntries([a, b, c])
    assert.deepEqual(groups.map(g => g.title), ["Theme", "Bar", "Theme"])
    assert.deepEqual(groups.map(g => g.entries.length), [1, 1, 1])
})

test("groups: an empty list gives no groups", () => {
    assert.deepEqual(logic.groupEntries([]), [])
})

test("changed rows are counted by entry id in pending", () => {
    const rows = [entry(border), entry(flavor), entry(corners)]
    assert.equal(logic.changedCount(rows, {}), 0)
    assert.equal(logic.changedCount(rows, { [rows[1].id]: "mocha" }), 1)
    assert.equal(logic.changedCount(rows, { [rows[0].id]: "none", [rows[1].id]: "mocha", [rows[2].id]: 4 }), 3)
    assert.equal(logic.changedCount(rows, { "someone.else/key": 1 }), 0)
})

test("open sections: only true and false values of a JSON object are kept", () => {
    assert.deepEqual(logic.parseOpenSections(""), {})
    assert.deepEqual(logic.parseOpenSections("{ not json"), {})
    assert.deepEqual(logic.parseOpenSections("[true]"), {})
    assert.deepEqual(logic.parseOpenSections("null"), {})
    assert.deepEqual(logic.parseOpenSections('{ "Bar": true, "Theme": false }'), { Bar: true, Theme: false })
    assert.deepEqual(logic.parseOpenSections('{ "Bar": "yes", "Clock": 1, "Theme": true }'), { Theme: true })
})
```

- [ ] **Step 2: Run them to see them fail**

Run (in the Prefs repository): `node --test .tests/prefs-logic.test.js`
Expected: the six new tests FAIL with `logic.groupEntries is not a function` (and the like); earlier tests pass.

- [ ] **Step 3: Implement** (in `prefs-logic.js`, before `if (typeof module !== "undefined")`)

```js
// The entries in groups for the panel: an entry with a section heading starts a group with that title, and the
// entries after it belong to it. Entries before the first heading form a group with title "", shown without a header
function groupEntries(entries) {
    var groups = []
    entries.forEach(function (entry) {
        if (entry.section !== "" || groups.length === 0)
            groups.push({ title: entry.section, entries: [] })
        groups[groups.length - 1].entries.push(entry)
    })
    return groups
}

// How many of the entries hold a change that Apply will save
function changedCount(entries, pending) {
    return entries.filter(function (entry) {
        return Object.prototype.hasOwnProperty.call(pending, entry.id)
    }).length
}

// Which sections are open, from the state file's text: heading text to true or false. Anything else counts as closed
function parseOpenSections(text) {
    var parsed
    try {
        parsed = JSON.parse(text)
    } catch (e) {
        return {}
    }
    if (parsed === null || typeof parsed !== "object" || Array.isArray(parsed))
        return {}
    var result = {}
    for (var title in parsed) {
        if (parsed[title] === true || parsed[title] === false)
            result[title] = parsed[title]
    }
    return result
}
```

Extend the exports:

```js
if (typeof module !== "undefined")
    module.exports = { checkEntries, gatherItems, setupId, parseSettings, sectionOf, valueFor, choiceIndex, choiceLabel,
        numberText, snapNumber, changesBySection, mergeSettings, uncovered, groupEntries, changedCount,
        parseOpenSections }
```

- [ ] **Step 4: Run the tests**

Run: `node --test .tests/*.test.js`
Expected: all PASS (the examples tests may report skipped if no YASB checkout; they must not fail).

- [ ] **Step 5: Commit** (Prefs repository)

```bash
git add prefs-logic.js .tests/prefs-logic.test.js
git commit -m "Logic: group entries by heading, count changed rows, read which sections are open

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 2: A count badge on the section header (Displays)

**Files:**
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\DisplaysSection.qml`

**Interfaces:**
- Produces: on the section component, `property int badge: 0`, `property color badgeColor`,
  `property color badgeTextColor`. Task 3 copies this file verbatim as `PrefsSection.qml`.

- [ ] **Step 1: Add the properties** after `property int duration: 150`:

```qml
    // A count shown in a pill at the header's right end, such as unsaved changes; 0 hides it
    property int badge: 0
    property color badgeColor
    property color badgeTextColor
```

- [ ] **Step 2: Name the badge for screen readers.** Replace `Accessible.name: section.title` in `header` with:

```qml
        Accessible.name: section.badge > 0 ? qsTr("%1, %2 changed").arg(section.title).arg(section.badge)
                                           : section.title
```

- [ ] **Step 3: Draw the badge.** In the header's `RowLayout`, after the title `Text` (the one with
  `Layout.fillWidth: true`), add:

```qml
            // Hidden at 0, and then a RowLayout gives it no room. The title fills and elides first
            Rectangle {
                visible: section.badge > 0
                implicitHeight: 16
                implicitWidth: Math.max(implicitHeight, badgeText.implicitWidth + 10)
                radius: implicitHeight / 2
                color: section.badgeColor

                Text {
                    id: badgeText

                    anchors.centerIn: parent
                    text: String(section.badge)
                    textFormat: Text.PlainText
                    color: section.badgeTextColor
                    font.family: section.font.family
                    font.pixelSize: 11
                    font.weight: 600
                }
            }
```

- [ ] **Step 4: Check**

Run the compile check (Global Constraints) on `C:\Users\simsrw73\projects\yasb-addons-displays`.
Expected: `OK` for every QML file, no raw-glyph report.
Run: `node --test .tests/*.test.js` in the Displays repository. Expected: PASS.
`Displays.qml` doesn't set `badge`, so the popup looks the same.

- [ ] **Step 5: Commit** (Displays repository)

```bash
git add DisplaysSection.qml
git commit -m "Section: an optional count badge on the header, shared with Prefs

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 3: Sections, remembered state and changed rows in Prefs

**Files:**
- Create: `C:\Users\simsrw73\projects\yasb-addons-prefs\PrefsSection.qml` (verbatim copy of Task 2's
  `DisplaysSection.qml`)
- Modify: `C:\Users\simsrw73\projects\yasb-addons-prefs\qmldir`
- Modify: `C:\Users\simsrw73\projects\yasb-addons-prefs\PrefsBus.qml`
- Modify: `C:\Users\simsrw73\projects\yasb-addons-prefs\Prefs.qml` (Settings, lines ~22-84; the list's
  `ColumnLayout { id: rows }`, lines ~552-739)

**Interfaces:**
- Consumes: `Logic.groupEntries`, `Logic.changedCount`, `Logic.parseOpenSections` (Task 1); section component
  properties `title`, `open`, `textColor`, `hoverColor`, `font`, `iconFont`, `chevronClosed`, `chevronOpen`, `badge`,
  `badgeColor`, `badgeTextColor`, signal `toggled()`, default property `content` (Task 2).
- Produces: `PrefsBus.openSections` (object), `PrefsBus.setSectionOpen(title: string, open: bool)`.

- [ ] **Step 1: Copy the component and register it**

```bash
cp ../yasb-addons-displays/DisplaysSection.qml PrefsSection.qml
```

`qmldir` becomes:

```
singleton PrefsBus 1.0 PrefsBus.qml
Prefs 1.0 Prefs.qml
PrefsSection 1.0 PrefsSection.qml
PrefsTooltip 1.0 PrefsTooltip.qml
```

- [ ] **Step 2: Remembered open state in `PrefsBus.qml`.** Add imports under `import QtQuick`:

```qml
import Yasb
import "prefs-logic.js" as Logic
```

Extend the top comment with: `It also keeps which sections of the panel are open, in a file of their own, so they
stay open across restarts.` Add inside the `QtObject`, after `property var offers: []`:

```qml
    // Which panel sections are open, by heading text. Always reassigned, never changed in place, so bindings that
    // read it run again
    property var openSections: ({})
    readonly property string sectionsFile: "%LOCALAPPDATA%\\YASB\\avodahrwx.prefs.sections.json"
```

and after `contribute()`:

```qml
    // Opens or closes the sections under one heading, and saves which are open
    function setSectionOpen(title: string, open: bool) {
        const next = Object.assign({}, openSections)
        next[title] = open
        openSections = next
        if (!FileStore.write(sectionsFile, JSON.stringify(next, null, 2) + "\n"))
            console.warn("Prefs: couldn't save which sections are open to " + sectionsFile)
    }

    Component.onCompleted: openSections = Logic.parseOpenSections(
        FileStore.exists(sectionsFile) ? FileStore.read(sectionsFile) : "")
```

- [ ] **Step 3: New settings in `Prefs.qml`'s `component Settings`.** After `property color criticalColor:
  theme.colors.critical` add:

```qml
        property color popupHoverColor: theme.colors.hover
        // A row's label while it holds a change that Apply will save
        property color popupChangedColor: theme.colors.accent
        // The count of a section's changed rows on its header
        property color badgeColor: theme.colors.accent
        property color badgeTextColor: theme.colors.textOnAccent
        // The chevrons of closed and open sections, from Segoe Fluent Icons
        property string chevronClosed: "\ue76c"
        property string chevronOpen: "\ue70d"
```

- [ ] **Step 4: The row as one shared Component.** Cut the `Repeater { model: root.entries ... }` block out of
  `ColumnLayout { id: rows }` (it starts at `Repeater {` with `model: root.entries` and ends with the Repeater's
  closing brace just before `rows`' closing brace). Declare the row as a child of the widget's root `Item`, after
  the `BackdropPopup { ... }` block:

```qml
    // One settings row. Both the untitled group and the sections show their rows with it; a Component declared here
    // sees root, which an inline component wouldn't
    Component {
        id: entryRow

        ColumnLayout {
            id: row

            required property var modelData
            readonly property var entry: modelData
            readonly property var value: root.shownValue(entry)
            // Holds a value that Apply will save
            readonly property bool changed: Object.prototype.hasOwnProperty.call(root.pending, entry.id)

            Layout.fillWidth: true
            spacing: 4
            enabled: root.editable(entry)
            opacity: enabled ? 1 : 0.5

            // ... the old delegate's children, unchanged, except as listed below
        }
    }
```

  Move every child of the old delegate into it, keeping them unchanged, with these exceptions:
  - Delete the heading `Text` (the one with `visible: row.entry.section !== ""`); the section header replaces it.
  - Delete `required property int index`; nothing uses it once the heading is gone.
  - In the first `RowLayout`, the label `Text` (`text: row.entry.label`) gets:

```qml
                    color: row.changed ? root.settings.popupChangedColor : root.settings.popupTextColor
                    font: row.changed ? root.settings.popupStrongFont : root.settings.popupFont
```

- [ ] **Step 5: Groups in the list.** In `ColumnLayout { id: rows }`, where the Repeater was (after the
  "No settings to show" `Text`), add:

```qml
                        // The untitled group's rows always show; each heading's rows are in a section that opens
                        // and closes, remembered by PrefsBus
                        Repeater {
                            model: Logic.groupEntries(root.entries)

                            ColumnLayout {
                                id: group

                                required property var modelData
                                readonly property bool titled: modelData.title !== ""

                                Layout.fillWidth: true
                                spacing: root.settings.rowSpacing

                                Repeater {
                                    model: group.titled ? [] : group.modelData.entries
                                    delegate: entryRow
                                }

                                PrefsSection {
                                    Layout.fillWidth: true
                                    visible: group.titled
                                    title: group.modelData.title
                                    open: PrefsBus.openSections[group.modelData.title] === true
                                    textColor: root.settings.popupSecondaryTextColor
                                    hoverColor: root.settings.popupHoverColor
                                    font: root.settings.popupStrongFont
                                    iconFont: root.settings.iconFont
                                    chevronClosed: root.settings.chevronClosed
                                    chevronOpen: root.settings.chevronOpen
                                    badge: Logic.changedCount(group.modelData.entries, root.pending)
                                    badgeColor: root.settings.badgeColor
                                    badgeTextColor: root.settings.badgeTextColor
                                    onToggled: PrefsBus.setSectionOpen(group.modelData.title, !open)

                                    Repeater {
                                        model: group.titled ? group.modelData.entries : []
                                        delegate: entryRow
                                    }
                                }
                            }
                        }
```

- [ ] **Step 6: Check**

Run the compile check (Global Constraints) on `C:\Users\simsrw73\projects\yasb-addons-prefs`.
Expected: `OK` for every QML file and the manifest, no raw-glyph report. Fix anything it names.
Run: `node --test .tests/*.test.js`. Expected: PASS, including `examples.test.js`'s check.py run.
Run: `cmp PrefsSection.qml ../yasb-addons-displays/DisplaysSection.qml`. Expected: no output.

- [ ] **Step 7: Commit** (Prefs repository)

```bash
git add PrefsSection.qml qmldir PrefsBus.qml Prefs.qml
git commit -m "Sections that open and close, remembered across restarts; changed rows marked and counted

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 4: Docs, Catelier copies and a copies test

**Files:**
- Modify: `C:\Users\simsrw73\projects\yasb-addons-prefs\README.md` ("What Prefs does"; "Where your settings are
  stored")
- Modify: `C:\Users\simsrw73\projects\yasb-addons-prefs\AUTHORS.md` (the `section` row of the Entries table)
- Modify: `C:\Users\simsrw73\projects\catelier\tests\tooltip-copies.test.js`
- Sync: `catelier\widgets\avodahrwx.prefs\*` and `catelier\widgets\avodahrwx.displays\*` through the tools

- [ ] **Step 1: Prefs README.** In "What Prefs does", replace the first bullet with:

```markdown
- **One panel for everything.** The settings of your theme, layout and widgets appear together, in sections you
  open and close by clicking their headings. The panel remembers which sections are open, even after a restart.
  Each setting is a dropdown, a row of buttons, a set of color swatches, a switch or a slider.
- **You see what you changed.** A setting you changed but haven't applied has its name in bold and in the accent
  color, and each section's heading shows how many of its settings changed.
```

At the end of "Where your settings are stored", add:

```markdown
Which sections of the panel are open is kept apart from your settings, in
`%LOCALAPPDATA%\YASB\avodahrwx.prefs.sections.json`. Delete it to close them all.
```

- [ ] **Step 2: AUTHORS.md.** The `section` row of the Entries table becomes:

```markdown
| `section` | No | A heading above this entry; it and the entries after it form a section that opens and closes. An addon's first entry without one gets the addon's `prefsTitle`. |
```

Run the humanizer rules on both edits: no em or en dashes, no "not X but Y", no filler.

- [ ] **Step 3: Commit** (Prefs repository)

```bash
git add README.md AUTHORS.md
git commit -m "Docs: sections, their remembered state, and marked changes

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

- [ ] **Step 4: Catelier copies test.** Append to `catelier/tests/tooltip-copies.test.js`:

```js
// Prefs and Displays carry the same section component under their own names
test("Prefs and Displays have the same section component", () => {
    assertSame(path.join(widgets, "avodahrwx.prefs", "PrefsSection.qml"),
        path.join(widgets, "avodahrwx.displays", "DisplaysSection.qml"))
})
```

- [ ] **Step 5: Sync and test** (Catelier repository)

```powershell
pwsh -NoProfile -File tools/sync-displays.ps1
pwsh -NoProfile -File tools/sync-prefs.ps1
node --test tests/*.test.js
```

Expected: both syncs succeed; all tests PASS, including `prefs-copy`, `displays-copy`, the new section test and
`qml-compile`.

- [ ] **Step 6: Commit** (Catelier repository; check `git status` first and stage only the synced widget folders and
  the test, never `.zed/`)

```bash
git add catelier/widgets/avodahrwx.prefs catelier/widgets/avodahrwx.displays tests/tooltip-copies.test.js
git commit -m "Prefs and Displays copies synced: collapsible Prefs sections, a badge on the section header

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Live check (the user)

After `yasbc reload`:

1. Open Prefs: every heading is a closed section with a chevron; rows above the first heading show.
2. Open two sections; both stay open. Close one.
3. Change a value: its label turns bold and accent, and its section's badge shows 1. Close the section: the badge
   stays. Set the value back: mark and badge go.
4. Change two values, Apply: every mark and badge clears.
5. `yasbc reload`, open Prefs: the same sections are open.
