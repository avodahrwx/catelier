# Preferences Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A YASB 3 widget addon, `avodahrwx.preferences`, that opens a small author-defined panel of settings and
saves them to `%LOCALAPPDATA%\YASB\settings\<addon-id>.json`, with Catelier as its first user.

**Architecture:** Plain logic (checking entries, reading and merging JSON) lives in `preferences-logic.js`, tested
with Node. `Preferences.qml` is the bar button and popup; a singleton, `PreferencesBus`, tells every copy of the widget
to call `reloadSettings()` on its bar's theme and layout after an apply. Purrlescence stops polling its file and gains
`reloadSettings()`; Taboret gets an `end` pill; `CatelierPreferences` wraps the addon with Catelier's seven entries.

**Tech Stack:** QML (Qt 6.12, YASB 3 types), plain JavaScript shared between QML and Node 24, Node's test runner,
Python 3.15 with PyQt6 for the theme probe, PowerShell 7 for the build script.

**Spec:** `docs/specs/2026-12-04-preferences-design.md`.

## Global Constraints

- Settings files: `%LOCALAPPDATA%\YASB\settings\<addon-id>.json`, one JSON object, only changed values.
- No timer reads a settings file. Files are read when an addon loads, when the popup opens, before a write, and by
  `reloadSettings()`.
- An addon supporting live changes provides `function reloadSettings()` and `readonly property var settingsFiles`.
- Entry fields: `label`, `file`, `key`, `type` (`choice`, `toggle`, `number`), `default` required; `section`, `hint`,
  `choices`, `min`, `max`, `step`, `unit` as the spec's table says. A choice with up to 4 options is buttons, more is a
  dropdown, any color makes swatches.
- Saving: read the file again just before writing; set changed keys; remove keys equal to their default; write JSON
  indented by 2 spaces with a final newline; `{}` when no keys are left. A file that isn't a JSON object is never
  overwritten.
- Closing with changes pending asks "Apply your changes?" with Apply and Discard; the popup is `pinned` while changes
  are pending.
- QML: `pragma ComponentBehavior: Bound`; every option in `component Settings` with a theme default; no hard-coded
  colors or font families; icons as `"\uXXXX"` escapes, never raw characters; user-visible text in `qsTr()`.
- Lines at most 120 characters; LF line endings (`.gitattributes` sets `eol=lf`).
- Tests: `node --test tests/*.test.js` from the repo root (a folder path fails). All must pass before each commit.
- Commits are GPG-signed; never bypass signing. If signing times out, stop and ask the user to run
  `! 'unlock' | gpg --clearsign | Out-Null`. Commit messages: a plain sentence subject, no `feat:` prefix, ending with
  the two attribution lines the session gives.
- Public text (README, `docs/addons/*.md`) reads as written by a person: no dashes as connectors, no "not X but Y",
  no filler. Keep the existing README voice.
- Don't start, stop or restart komorebi. `yasbc reload` is fine.

---

### Task 1: Purrlescence reads its file once and offers reloadSettings()

**Files:**
- Modify: `catelier/themes/avodahrwx.purrlescence/Purrlescence.qml` (header comment, lines 6-23; settings block after
  `barBorder`)
- Modify: `tools/probe_theme.py`
- Modify: `tests/theme.test.js`

**Interfaces:**
- Produces: on the Purrlescence object, `function reloadSettings()` (no arguments, no return) and
  `readonly property var settingsFiles: ["avodahrwx.purrlescence"]`. `settingsInterval` and the `settingsWatcher`
  Timer are removed.

- [ ] **Step 1: Make the probe call reloadSettings() instead of waiting**

In `tools/probe_theme.py`, replace the docstring sentence about `rewriteJson`:

```python
"light" (the default) for Windows' mode. "settingsJson" is written to the settings file the theme reads, which is
otherwise a file that doesn't exist, so the user's own is never read; "rewriteJson" replaces it once the theme is
made, and then the theme's reloadSettings() runs, unless "reload" is false. Run it with the checkout's own Python (its
.venv), which has YASB's packages. It opens no window.
```

Change the import line `from PyQt6.QtCore import Qt, QUrl  # noqa: E402` to:

```python
from PyQt6.QtCore import QMetaObject, Qt, QUrl  # noqa: E402
```

Remove `import time`. In the loop, replace:

```python
    rewrite = settings.pop("rewriteJson", None)
    settings.setdefault("settingsFile", settings_file)
    settings.setdefault("settingsInterval", 50)
```

with:

```python
    rewrite = settings.pop("rewriteJson", None)
    reload = settings.pop("reload", True)
    settings.setdefault("settingsFile", settings_file)
```

and replace:

```python
    if rewrite is not None:
        write_text(settings_file, rewrite)
        deadline = time.monotonic() + 0.5
        while time.monotonic() < deadline:
            app.processEvents()
            time.sleep(0.01)
```

with:

```python
    if rewrite is not None:
        write_text(settings_file, rewrite)
        if reload:
            QMetaObject.invokeMethod(theme, "reloadSettings")
        app.processEvents()
```

- [ ] **Step 2: Add the tests**

In `tests/theme.test.js`, add to `cases` after the `fileEmptied` line:

```js
    fileEditedNoReload: {
        flavor: "mocha", settingsJson: '{ "accent": "blue" }', rewriteJson: '{ "accent": "green" }', reload: false,
    },
```

and replace the test `"settings file: read when the theme starts, and again when it changes"` with:

```js
test("settings file: read when the theme starts, and again by reloadSettings()", () => {
    const fromFile = results.fromFile
    assert.equal(fromFile.purrlescence.flavor, "macchiato")
    assert.equal(fromFile.colors.accent, "#ff8aadf4")
    assert.equal(fromFile.popup.radius, 4)
    assert.equal(fromFile.purrlescence.barBorderWidth, 0)
    assert.equal(results.fileEdited.colors.accent, "#ffa6e3a1")
    assert.equal(results.fileEmptied.colors.accent, "#ffcba6f7")
})

test("settings file: nothing reads it again on its own", () => {
    assert.equal(results.fileEditedNoReload.colors.accent, "#ff89b4fa")
})
```

- [ ] **Step 3: Run the theme tests to see them fail**

Run: `node --test tests/theme.test.js`
Expected: FAIL. The probe exits because `reloadSettings` doesn't exist (`QMetaObject.invokeMethod` raises), or the
assertions on `fileEdited` fail.

- [ ] **Step 4: Change Purrlescence**

Replace the header comment lines

```qml
// The bar follows a saved change within a couple of seconds. A theme of your own that wraps Purrlescence can set the
// options in QML instead, and what it sets wins over the file:
```

with:

```qml
// The theme reads it when it loads. After editing it by hand, run `yasbc reload`; the Preferences widget
// (avodahrwx.preferences) applies its changes at once, through reloadSettings(). A theme of your own that wraps
// Purrlescence can set the options in QML instead, and what it sets wins over the file:
```

Replace the block from `// The options file, and how often in milliseconds to look for a change to it` through the
end of the `settingsWatcher` Timer (its closing `}`) with:

```qml
    // The options file, read when the theme loads and again by reloadSettings()
    property string settingsFile: "%LOCALAPPDATA%\\YASB\\settings\\avodahrwx.purrlescence.json"
    // The settings files this theme reads, by addon id, so the Preferences widget knows its changes reached the bar
    readonly property var settingsFiles: ["avodahrwx.purrlescence"]
    // The file's text: "" when there's no file
    property string settingsText: readSettingsFile()
    readonly property var userSettings: parseSettings(settingsText)

    // Checking that the file exists first keeps a missing file out of the log
    function readSettingsFile(): string {
        return FileStore.exists(settingsFile) ? FileStore.read(settingsFile) : ""
    }

    // Reads the options file again, for the Preferences widget after it saves the file
    function reloadSettings() {
        settingsText = readSettingsFile()
    }
```

Leave `parseSettings()` and `setting()` as they are.

- [ ] **Step 5: Run all tests**

Run: `node --test tests/*.test.js`
Expected: PASS, 0 fail (69 tests).

- [ ] **Step 6: Commit**

```bash
git add catelier/themes/avodahrwx.purrlescence/Purrlescence.qml tools/probe_theme.py tests/theme.test.js
git commit -m "Purrlescence reads its settings once, and again on reloadSettings()" -m "No timer checks the file any more. The Preferences widget calls reloadSettings() after it saves; a hand edit applies at the next yasbc reload." -m "<attribution lines>"
```

---

### Task 2: The Preferences widget

One task, as the QML compile test checks every addon folder: the logic can't be committed without the widget.

**Files:**
- Create: `catelier/widgets/avodahrwx.preferences/preferences-logic.js`
- Test: `tests/preferences-logic.test.js`
- Create: `catelier/widgets/avodahrwx.preferences/Preferences.qml`
- Create: `catelier/widgets/avodahrwx.preferences/PreferencesBus.qml`
- Create: `catelier/widgets/avodahrwx.preferences/qmldir`
- Create: `catelier/widgets/avodahrwx.preferences/CatelierTooltip.qml` (exact copy of `catelier/lib/CatelierTooltip.qml`)
- Create: `catelier/widgets/avodahrwx.preferences/manifest.json`
- Test: existing `tests/qml-compile.test.js` and `tests/tooltip-copies.test.js` pick the folder up by themselves.

**Interfaces:**
- Consumes: Task 1's `reloadSettings()` and `settingsFiles` on the theme (called dynamically, so any theme or
  layout can offer them).
- Produces: the widget type `Preferences` with `settings` options `title`, `tooltip`, `items`, `settingsFolder`,
  `icon`, `iconRotation`, `iconFont`, `iconSize`, `textColor` and popup look options; the singleton `PreferencesBus`
  with `signal applied(var files)`, `function announce(files: var): var`, `function cover(files: var)`.
- Produces, in `preferences-logic.js` (all plain functions; `module.exports` for Node, global functions for QML's `import ... as Logic`):
  - `checkEntries(items: any): { entries: Entry[], problems: string[] }`
  - `Entry`: `{ id: "<file>/<key>", label, file, key, type, default, section: string, hint: string,
    choices: { value, label: string, color: string }[], min: number, max: number, step: number, unit: string,
    style: "buttons" | "dropdown" | "swatches" | "toggle" | "number" }`
  - `parseSettings(text: string): { ok: boolean, values: object, error: string }`
  - `valueFor(entry: Entry, values: object): any` (the file's value when it fits the entry, otherwise the default)
  - `choiceIndex(entry: Entry, value: any): number` (-1 when not found)
  - `choiceLabel(entry: Entry, value: any): string`
  - `numberText(entry: Entry, value: number): string`
  - `snapNumber(entry: Entry, value: number): number`
  - `changesByFile(entries: Entry[], pending: object): { [file]: { changes: object, defaults: object } }`
  - `mergeSettings(text: string, changes: object, defaults: object): { ok: boolean, text: string, error: string }`
  - `uncovered(files: string[], covered: string[]): string[]`

- [ ] **Step 1: Write the failing tests**

Create `tests/preferences-logic.test.js`:

```js
const test = require("node:test")
const assert = require("node:assert/strict")
const path = require("node:path")
const { config } = require("./helpers/yasb")

const logic = require(path.join(config, "widgets", "avodahrwx.preferences", "preferences-logic.js"))
const file = "avodahrwx.purrlescence"
const border = { label: "Border", file, key: "barBorder", type: "choice", default: "muted",
    choices: [{ value: "none", label: "None" }, { value: "muted", label: "Muted" }, { value: "accent", label: "Accent" }] }
const flavor = { label: "Flavor", file, key: "flavor", type: "choice", default: "auto",
    choices: ["auto", "latte", "frappe", "macchiato", "mocha"] }
const accent = { label: "Accent", file, key: "accent", type: "choice", default: "mauve",
    choices: [{ value: "mauve", color: "#cba6f7" }, { value: "blue", color: "#89b4fa" }] }
const corners = { section: "Bar", label: "Corners", file, key: "radius", type: "number", min: 0, max: 20, step: 2,
    unit: "px", default: 8 }
const seconds = { label: "Seconds", hint: "On the clock", file: "avodahrwx.clock", key: "seconds", type: "toggle",
    default: false }

function entry(item) {
    const result = logic.checkEntries([item])
    assert.deepEqual(result.problems, [])
    return result.entries[0]
}

test("entries: ids, normalized choices and styles", () => {
    const { entries, problems } = logic.checkEntries([border, flavor, accent, corners, seconds])
    assert.deepEqual(problems, [])
    assert.deepEqual(entries.map(e => e.style), ["buttons", "dropdown", "swatches", "number", "toggle"])
    assert.equal(entries[0].id, "avodahrwx.purrlescence/barBorder")
    assert.deepEqual(entries[1].choices[1], { value: "latte", label: "latte", color: "" })
    assert.deepEqual(entries[2].choices[0], { value: "mauve", label: "mauve", color: "#cba6f7" })
    assert.equal(entries[3].section, "Bar")
    assert.equal(entries[3].unit, "px")
    assert.equal(entries[4].hint, "On the clock")
    assert.equal(entries[0].section, "")
})

test("entries: broken items are left out, each with a reason", () => {
    const broken = [
        "text",
        { file, key: "a", type: "toggle", default: true },
        { label: "A", file: "..\\evil", key: "a", type: "toggle", default: true },
        { label: "A", file, type: "toggle", default: true },
        { label: "A", file, key: "a", type: "text", default: "" },
        { label: "A", file, key: "a", type: "choice", choices: [], default: "x" },
        { label: "A", file, key: "a", type: "choice", choices: ["x"], default: "y" },
        { label: "A", file, key: "a", type: "choice", choices: [{ value: {} }], default: "x" },
        { label: "A", file, key: "a", type: "toggle", default: "yes" },
        { label: "A", file, key: "a", type: "number", min: 0, max: 10, default: 5 },
        { label: "A", file, key: "a", type: "number", min: 10, max: 0, step: 1, default: 5 },
        { label: "A", file, key: "a", type: "number", min: 0, max: 10, step: 1, default: 11 },
    ]
    const { entries, problems } = logic.checkEntries(broken)
    assert.equal(entries.length, 0)
    assert.equal(problems.length, broken.length)
    assert.match(problems[1], /^Item 2 needs a label/)
    assert.match(problems[2], /^Item 3 \(A\) needs a file/)
    assert.match(problems[4], /must be choice, toggle or number/)
})

test("entries: a second item with the same file and key is left out", () => {
    const { entries, problems } = logic.checkEntries([border, { ...border, label: "Again" }])
    assert.equal(entries.length, 1)
    assert.match(problems[0], /^Item 2 \(Again\) has the same file and key/)
})

test("entries: items that aren't a list make no entries", () => {
    assert.deepEqual(logic.checkEntries(undefined), { entries: [], problems: [] })
})

test("parsing a settings file", () => {
    assert.deepEqual(logic.parseSettings(""), { ok: true, values: {}, error: "" })
    assert.deepEqual(logic.parseSettings("  \n"), { ok: true, values: {}, error: "" })
    assert.deepEqual(logic.parseSettings('{ "accent": "blue" }'), { ok: true, values: { accent: "blue" }, error: "" })
    assert.deepEqual(logic.parseSettings("{ accent"), { ok: false, values: {}, error: "isn't valid JSON" })
    assert.deepEqual(logic.parseSettings("[1]"), { ok: false, values: {}, error: "should hold one JSON object" })
    assert.deepEqual(logic.parseSettings("null"), { ok: false, values: {}, error: "should hold one JSON object" })
})

test("a file's value, or the default when it doesn't fit", () => {
    assert.equal(logic.valueFor(entry(border), { barBorder: "accent" }), "accent")
    assert.equal(logic.valueFor(entry(border), { barBorder: "loud" }), "muted")
    assert.equal(logic.valueFor(entry(border), {}), "muted")
    assert.equal(logic.valueFor(entry(corners), { radius: 12 }), 12)
    assert.equal(logic.valueFor(entry(corners), { radius: "12" }), 8)
    assert.equal(logic.valueFor(entry(corners), { radius: 40 }), 8)
    assert.equal(logic.valueFor(entry(seconds), { seconds: true }), true)
    assert.equal(logic.valueFor(entry(seconds), { seconds: 1 }), false)
})

test("choices and numbers as the panel shows them", () => {
    assert.equal(logic.choiceIndex(entry(border), "accent"), 2)
    assert.equal(logic.choiceIndex(entry(border), "loud"), -1)
    assert.equal(logic.choiceLabel(entry(border), "accent"), "Accent")
    assert.equal(logic.choiceLabel(entry(border), "loud"), "")
    assert.equal(logic.numberText(entry(corners), 8), "8 px")
    assert.equal(logic.numberText(entry({ ...corners, unit: undefined }), 8), "8")
    assert.equal(logic.snapNumber(entry(corners), 7.2), 8)
    assert.equal(logic.snapNumber(entry(corners), -3), 0)
    assert.equal(logic.snapNumber(entry(corners), 99), 20)
    const tenths = entry({ ...corners, min: 0, max: 1, step: 0.1, default: 0.5 })
    assert.equal(logic.snapNumber(tenths, 0.30000000000000004), 0.3)
})

test("pending changes grouped by file", () => {
    const { entries } = logic.checkEntries([border, corners, seconds])
    const pending = { "avodahrwx.purrlescence/barBorder": "accent", "avodahrwx.clock/seconds": true }
    assert.deepEqual(logic.changesByFile(entries, pending), {
        "avodahrwx.purrlescence": { changes: { barBorder: "accent" }, defaults: { barBorder: "muted" } },
        "avodahrwx.clock": { changes: { seconds: true }, defaults: { seconds: false } },
    })
    assert.deepEqual(logic.changesByFile(entries, {}), {})
})

test("merging changes into a file", () => {
    const defaults = { barBorder: "muted", radius: 8 }
    assert.deepEqual(logic.mergeSettings("", { barBorder: "accent" }, defaults),
        { ok: true, text: '{\n  "barBorder": "accent"\n}\n', error: "" })
    assert.deepEqual(logic.mergeSettings('{ "accent": "blue", "barBorder": "none" }', { barBorder: "muted" }, defaults),
        { ok: true, text: '{\n  "accent": "blue"\n}\n', error: "" })
    assert.deepEqual(logic.mergeSettings('{ "radius": 4 }', { radius: 8 }, defaults),
        { ok: true, text: "{}\n", error: "" })
    assert.deepEqual(logic.mergeSettings("{ broken", { radius: 4 }, defaults),
        { ok: false, text: "", error: "isn't valid JSON" })
})

test("saved files that no bar reloads", () => {
    assert.deepEqual(logic.uncovered(["a", "b"], ["b", "c"]), ["a"])
    assert.deepEqual(logic.uncovered(["a"], ["a"]), [])
})
```

- [ ] **Step 2: Run it to see it fail**

Run: `node --test tests/preferences-logic.test.js`
Expected: FAIL with `Cannot find module '...preferences-logic.js'`.

- [ ] **Step 3: Write the logic**

Create `catelier/widgets/avodahrwx.preferences/preferences-logic.js`:

```js
// The rules behind the Preferences widget: checking the author's entries, reading settings files and merging changes
// into them. Plain JavaScript: QML imports it with `import "preferences-logic.js" as Logic`, and Node loads it for the
// tests.

var TYPES = ["choice", "toggle", "number"]
// A choice with up to this many options is a row of buttons; more make a dropdown
var MAX_BUTTONS = 4
// An addon id names a file, so it may hold only these characters
var FILE_ID = /^[A-Za-z0-9][A-Za-z0-9._-]*$/

function isObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value)
}

function isPlain(value) {
    return typeof value === "string" || typeof value === "boolean" || (typeof value === "number" && isFinite(value))
}

function isText(value) {
    return typeof value === "string" && value.trim() !== ""
}

function isNumber(value) {
    return typeof value === "number" && isFinite(value)
}

function has(object, key) {
    return Object.prototype.hasOwnProperty.call(object, key)
}

// A choice as { value, label, color }; a plain value is its own label
function normalizeChoice(choice) {
    if (!isObject(choice))
        return { value: choice, label: String(choice), color: "" }
    return {
        value: choice.value,
        label: choice.label !== undefined ? String(choice.label) : String(choice.value),
        color: choice.color !== undefined && choice.color !== null ? String(choice.color) : "",
    }
}

// Why an item can't be an entry, or "" when it can
function itemProblem(item) {
    if (!isObject(item))
        return "isn't an object"
    if (!isText(item.label))
        return "needs a label"
    if (!isText(item.file) || !FILE_ID.test(item.file))
        return "needs a file: an addon id such as avodahrwx.purrlescence"
    if (!isText(item.key))
        return "needs a key"
    if (TYPES.indexOf(item.type) < 0)
        return "has type " + JSON.stringify(item.type) + ", but it must be choice, toggle or number"
    if (item.type === "choice") {
        if (!Array.isArray(item.choices) || item.choices.length === 0)
            return "needs choices"
        var values = item.choices.map(function (choice) { return normalizeChoice(choice).value })
        if (!values.every(isPlain))
            return "has a choice whose value isn't text, a number or true or false"
        if (values.indexOf(item.default) < 0)
            return "has a default that isn't one of its choices"
    } else if (item.type === "toggle") {
        if (typeof item.default !== "boolean")
            return "needs a default of true or false"
    } else {
        if (!isNumber(item.min) || !isNumber(item.max) || !isNumber(item.step))
            return "needs min, max and step as numbers"
        if (item.min >= item.max || item.step <= 0)
            return "needs min below max, and a step above 0"
        if (!isNumber(item.default) || item.default < item.min || item.default > item.max)
            return "needs a default number from min to max"
    }
    return ""
}

function makeEntry(item) {
    var choices = item.type === "choice" ? item.choices.map(normalizeChoice) : []
    var style = item.type
    if (item.type === "choice") {
        var colored = choices.some(function (choice) { return choice.color !== "" })
        style = colored ? "swatches" : choices.length <= MAX_BUTTONS ? "buttons" : "dropdown"
    }
    var number = item.type === "number"
    return {
        id: item.file + "/" + item.key,
        label: item.label,
        file: item.file,
        key: item.key,
        type: item.type,
        default: item.default,
        section: isText(item.section) ? item.section : "",
        hint: isText(item.hint) ? item.hint : "",
        choices: choices,
        min: number ? item.min : 0,
        max: number ? item.max : 0,
        step: number ? item.step : 0,
        unit: isText(item.unit) ? item.unit : "",
        style: style,
    }
}

// The author's items, checked. An item that breaks the rules is left out, with a line in problems saying why
function checkEntries(items) {
    var entries = []
    var problems = []
    var seen = {}
    var list = Array.isArray(items) ? items : []
    for (var i = 0; i < list.length; i++) {
        var item = list[i]
        var name = "Item " + (i + 1) + (isObject(item) && isText(item.label) ? " (" + item.label + ")" : "")
        var problem = itemProblem(item)
        if (problem === "" && has(seen, item.file + "/" + item.key))
            problem = "has the same file and key as an earlier item"
        if (problem !== "") {
            problems.push(name + " " + problem)
            continue
        }
        seen[item.file + "/" + item.key] = true
        entries.push(makeEntry(item))
    }
    return { entries: entries, problems: problems }
}

// A settings file's text as its values. "" is a file with no values; anything but one JSON object is an error
function parseSettings(text) {
    if (String(text).trim() === "")
        return { ok: true, values: {}, error: "" }
    var parsed
    try {
        parsed = JSON.parse(text)
    } catch (error) {
        return { ok: false, values: {}, error: "isn't valid JSON" }
    }
    if (!isObject(parsed))
        return { ok: false, values: {}, error: "should hold one JSON object" }
    return { ok: true, values: parsed, error: "" }
}

function fits(entry, value) {
    if (entry.type === "choice")
        return choiceIndex(entry, value) >= 0
    if (entry.type === "toggle")
        return typeof value === "boolean"
    return isNumber(value) && value >= entry.min && value <= entry.max
}

// The file's value when it fits the entry, otherwise the entry's default
function valueFor(entry, values) {
    return has(values, entry.key) && fits(entry, values[entry.key]) ? values[entry.key] : entry.default
}

function choiceIndex(entry, value) {
    for (var i = 0; i < entry.choices.length; i++) {
        if (entry.choices[i].value === value)
            return i
    }
    return -1
}

function choiceLabel(entry, value) {
    var index = choiceIndex(entry, value)
    return index >= 0 ? entry.choices[index].label : ""
}

function numberText(entry, value) {
    return String(value) + (entry.unit !== "" ? " " + entry.unit : "")
}

// A number on the entry's steps and inside its range, without the float noise steps like 0.1 leave
function snapNumber(entry, value) {
    var clamped = Math.min(entry.max, Math.max(entry.min, value))
    var snapped = entry.min + Math.round((clamped - entry.min) / entry.step) * entry.step
    return Number(Math.min(entry.max, snapped).toFixed(10))
}

// Pending changes, { entry id: value }, as { file: { changes: { key: value }, defaults: { key: default } } }
function changesByFile(entries, pending) {
    var result = {}
    for (var i = 0; i < entries.length; i++) {
        var entry = entries[i]
        if (!has(pending, entry.id))
            continue
        if (!has(result, entry.file))
            result[entry.file] = { changes: {}, defaults: {} }
        result[entry.file].changes[entry.key] = pending[entry.id]
        result[entry.file].defaults[entry.key] = entry.default
    }
    return result
}

// A file's text with the changes set, and keys equal to their default removed so the file keeps only real changes.
// A file that isn't one JSON object is refused, so a hand edit is never lost
function mergeSettings(text, changes, defaults) {
    var parsed = parseSettings(text)
    if (!parsed.ok)
        return { ok: false, text: "", error: parsed.error }
    var result = {}
    for (var key in parsed.values)
        result[key] = parsed.values[key]
    for (var name in changes) {
        if (changes[name] === defaults[name])
            delete result[name]
        else
            result[name] = changes[name]
    }
    return { ok: true, text: JSON.stringify(result, null, 2) + "\n", error: "" }
}

// The saved files that no bar's theme or layout reads
function uncovered(files, covered) {
    return files.filter(function (file) { return covered.indexOf(file) < 0 })
}

if (typeof module !== "undefined")
    module.exports = { checkEntries, parseSettings, valueFor, choiceIndex, choiceLabel, numberText, snapNumber,
        changesByFile, mergeSettings, uncovered }
```

- [ ] **Step 4: Run the tests**

Run: `node --test tests/preferences-logic.test.js`
Expected: PASS, 10 tests. Don't run the whole suite yet: the compile test fails on the folder until the widget is in.

- [ ] **Step 5: The singleton, qmldir, tooltip copy and manifest**

`catelier/widgets/avodahrwx.preferences/PreferencesBus.qml`:

```qml
pragma Singleton

import QtQuick

// One object for every bar: after a copy of the Preferences widget saves settings files, it tells every copy here, and
// each one has its own bar's theme and layout read them again
QtObject {
    // The files the bars' themes and layouts read, gathered while `applied` is being handled
    property var covered: []

    signal applied(var files)

    // Tells every copy which files were saved, and returns the ones some bar read again
    function announce(files: var): var {
        covered = []
        applied(files)
        return covered
    }

    function cover(files: var) {
        covered = covered.concat(files)
    }
}
```

`catelier/widgets/avodahrwx.preferences/qmldir` (a folder with a qmldir is imported through it, so it lists every
QML file the widget uses):

```text
singleton PreferencesBus 1.0 PreferencesBus.qml
Preferences 1.0 Preferences.qml
CatelierTooltip 1.0 CatelierTooltip.qml
```

Copy the tooltip byte for byte:

```bash
cp catelier/lib/CatelierTooltip.qml catelier/widgets/avodahrwx.preferences/CatelierTooltip.qml
```

`catelier/widgets/avodahrwx.preferences/manifest.json`:

```json
{
  "id": "avodahrwx.preferences",
  "type": "widget",
  "title": "Preferences: a settings panel for your setup",
  "description": "A button that opens a short list of settings the author of a setup picks, such as the theme's flavor and accent, saved in a file updates never touch",
  "version": 1,
  "released": "2026-12-04"
}
```

- [ ] **Step 6: The widget**

`catelier/widgets/avodahrwx.preferences/Preferences.qml`:

```qml
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "preferences-logic.js" as Logic

// Preferences: a small panel of settings that the author of a setup picks, such as the theme's flavor, accent and bar
// border. Each entry is one key in an addon's settings file, %LOCALAPPDATA%\YASB\settings\<addon id>.json. Apply saves
// the files and has each bar's theme and layout read them again, through their reloadSettings(); an addon without it
// takes the change when YASB next loads it, which the Reload YASB button does. Closing the panel with changes not
// applied asks whether to apply or discard them.
Item {
    id: root

    component Settings: QtObject {
        required property Theme theme
        readonly property var purr: theme["purrlescence"] ?? null // qmllint disable missing-property

        // The panel's header, and the text shown when the pointer rests on the button
        property string title: qsTr("Settings")
        property string tooltip: title
        // The entries, each { label, file, key, type, default } and more, as the README describes
        property var items: []
        // The folder of the settings files
        property string settingsFolder: "%LOCALAPPDATA%\\YASB\\settings"
        // Segoe Fluent's "more" dots, turned upright
        property string icon: "\ue712"
        property real iconRotation: 90
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        property color textColor: theme.colors.textSecondary
        property int rowSpacing: purr?.rowSpacing ?? 8
        property int popupPadding: purr?.popupPadding ?? 12
        property int popupWidth: 340
        property int swatchSize: 20
        property color popupColor: theme.panel.background
        property color popupBorderColor: theme.panel.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupDividerColor: theme.colors.divider
        property color criticalColor: theme.colors.critical
        property real popupRadius: theme.panel.radius
        property real popupGap: theme.panel.gap
        property int popupOpenDuration: theme.panel.openDuration
        property int popupCloseDuration: theme.panel.closeDuration
        property font popupFont
        popupFont.family: theme.panel.font.family
        popupFont.pixelSize: 13
        property font popupStrongFont
        popupStrongFont.family: theme.panel.font.family
        popupStrongFont.pixelSize: 13
        popupStrongFont.weight: 600
        property font popupSmallFont
        popupSmallFont.family: theme.panel.font.family
        popupSmallFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.panel.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property string edge: bar.edge
    readonly property bool shown: true
    readonly property var checked: Logic.checkEntries(settings.items)
    readonly property var entries: checked.entries
    // Each settings file as the panel last read it: { addon id: { ok, values, error } }
    property var files: ({})
    // Changes not applied yet: { entry id: value }
    property var pending: ({})
    readonly property int pendingCount: Object.keys(pending).length
    // A broken file or a failed save, shown in the footer
    property string message: ""
    // Whether the footer asks to apply or discard, after a try to close with changes pending
    property bool asking: false
    // Whether a saved file is read by no bar's theme or layout, so only a reload brings it in
    property bool reloadNeeded: false
    // A glyph turned a quarter takes its height across the bar
    readonly property bool sideways: Math.abs(settings.iconRotation % 180) === 90

    function logProblems() {
        for (const problem of checked.problems)
            console.warn(`Preferences: ${problem}`)
    }

    function settingsPath(file: string): string {
        return settings.settingsFolder + "\\" + file + ".json"
    }

    function readText(file: string): string {
        const path = settingsPath(file)
        return FileStore.exists(path) ? FileStore.read(path) : ""
    }

    // Reads every file the entries name, and notes the broken ones in the footer
    function readFiles() {
        const result = {}
        const broken = []
        for (const entry of entries) {
            if (entry.file in result)
                continue
            result[entry.file] = Logic.parseSettings(readText(entry.file))
            if (!result[entry.file].ok)
                broken.push(qsTr("%1.json %2: fix or delete it").arg(entry.file).arg(result[entry.file].error))
        }
        files = result
        message = broken.join("\n")
    }

    function editable(entry: var): bool {
        return files[entry.file]?.ok ?? true
    }

    // The value in the file, or the default
    function savedValue(entry: var): var {
        const file = files[entry.file]
        return file?.ok ? Logic.valueFor(entry, file.values) : entry.default
    }

    // The value the panel shows: a pending change, or the saved value
    function shownValue(entry: var): var {
        return entry.id in pending ? pending[entry.id] : savedValue(entry)
    }

    function setValue(entry: var, value: var) {
        const next = Object.assign({}, pending)
        if (value === savedValue(entry))
            delete next[entry.id]
        else
            next[entry.id] = value
        pending = next
        asking = false
    }

    function anyNotDefault(): bool {
        return entries.some(entry => editable(entry) && shownValue(entry) !== entry.default)
    }

    // Every entry back to its default, as pending changes
    function resetAll() {
        const next = {}
        for (const entry of entries) {
            if (editable(entry) && entry.default !== savedValue(entry))
                next[entry.id] = entry.default
        }
        pending = next
        asking = false
    }

    // Saves the pending changes and has every bar read them. False when a file couldn't be saved; its changes stay
    // pending
    function apply(): bool {
        const byFile = Logic.changesByFile(entries, pending)
        const saved = []
        const problems = []
        for (const file of Object.keys(byFile)) {
            const merged = Logic.mergeSettings(readText(file), byFile[file].changes, byFile[file].defaults)
            if (!merged.ok)
                problems.push(qsTr("%1.json %2: fix or delete it").arg(file).arg(merged.error))
            else if (!FileStore.write(settingsPath(file), merged.text))
                problems.push(qsTr("Couldn't save %1.json").arg(file))
            else
                saved.push(file)
        }
        const left = {}
        for (const entry of entries) {
            if (entry.id in pending && saved.indexOf(entry.file) < 0)
                left[entry.id] = pending[entry.id]
        }
        readFiles()
        pending = left
        asking = false
        if (problems.length > 0)
            message = problems.join("\n")
        if (saved.length > 0 && Logic.uncovered(saved, PreferencesBus.announce(saved)).length > 0)
            reloadNeeded = true
        return problems.length === 0
    }

    // This bar's theme and layout read the saved files again, when they read any of them
    function reloadBar(saved: var) {
        const targets = [root.theme, root.bar]
        for (const target of targets) {
            const reads = target.settingsFiles ?? []
            if (typeof target.reloadSettings === "function" && saved.some(file => reads.indexOf(file) >= 0)) {
                target.reloadSettings()
                PreferencesBus.cover(reads)
            }
        }
    }

    function applyAndClose() {
        if (apply() && !reloadNeeded)
            panel.close()
    }

    function discardAndClose() {
        pending = ({})
        asking = false
        panel.close()
    }

    function reloadYasb() {
        reloadNeeded = false
        yasbc.start()
    }

    // Next to the widget on the bar's side away from the screen edge, kept on the screen
    function placePopup() {
        const start = mapToGlobal(0, 0)
        const gap = settings.popupGap
        let px = start.x + (width - panel.width) / 2
        let py = edge === "bottom" ? start.y - panel.height - gap : start.y + height + gap
        const screen = root.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - panel.width - 8))
        py = Math.max(screen.virtualY + 8,
            Math.min(py, screen.virtualY + screen.desktopAvailableHeight - panel.height - 8))
        panel.x = Math.round(px)
        panel.y = Math.round(py)
    }

    function togglePopup() {
        if (panel.visible) {
            panel.close()
            return
        }
        readFiles()
        pending = ({})
        asking = false
        placePopup()
        panel.open()
    }

    implicitWidth: sideways ? iconText.implicitHeight : iconText.implicitWidth
    implicitHeight: sideways ? iconText.implicitWidth : iconText.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: settings.tooltip
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onCompleted: logProblems()
    onCheckedChanged: logProblems()
    // The panel is a separate window, so hide it when the widget is destroyed
    Component.onDestruction: panel.hide()

    Process {
        id: yasbc

        command: ["yasbc.exe", "reload"]
    }

    Connections {
        target: PreferencesBus
        function onApplied(files: var) {
            root.reloadBar(files)
        }
    }

    // Hides the panel with the bar, and keeps it next to the widget when the bar moves or the panel grows
    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                panel.hide()
        }
        function onXChanged() { if (panel.visible) root.placePopup() }
        function onYChanged() { if (panel.visible) root.placePopup() }
    }

    Connections {
        target: panel
        function onHeightChanged() { if (panel.visible) root.placePopup() }
    }

    // While changes are pending the panel is pinned, so losing focus or a press on the bar doesn't close it: it asks
    Connections {
        target: panel.window
        function onActiveChanged() {
            Qt.callLater(() => {
                if (panel.visible && !panel.window.active && root.pendingCount > 0)
                    root.asking = true
            })
        }
    }

    Connections {
        target: panel.bar
        ignoreUnknownSignals: true
        function onPressed() {
            if (panel.visible && root.pendingCount > 0)
                root.asking = true
        }
    }

    Text {
        id: iconText

        anchors.centerIn: parent
        text: root.settings.icon
        textFormat: Text.PlainText
        rotation: root.settings.iconRotation
        color: root.settings.textColor
        font.family: root.settings.iconFont.family
        font.weight: root.settings.iconFont.weight
        font.variableAxes: root.settings.iconFont.variableAxes
        font.pixelSize: root.settings.iconSize
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePopup()
    }

    CatelierTooltip {
        bar: root.bar
        text: root.settings.tooltip
    }

    BackdropPopup {
        id: panel

        property real reveal: 0

        // Escape and a close of the window come here too. With changes pending it asks; otherwise it's
        // BackdropPopup's own close(), as YASB writes it
        function close() {
            if (root.pendingCount > 0) {
                root.asking = true
                return
            }
            if (!panel.window.visible || panel.closing)
                return
            panel.enter?.stop()
            if (panel.exit) {
                panel.closing = true
                panel.exit.restart()
            } else {
                panel.window.hide()
            }
        }

        title: root.settings.title
        width: root.settings.popupWidth
        height: Math.min(popupContent.implicitHeight, root.Screen.desktopAvailableHeight - 40)
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        pinned: root.pendingCount > 0
        enter: NumberAnimation { target: panel; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: panel; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                // Whatever closed it, changes still pending now are dropped
                root.pending = ({})
                root.asking = false
            }
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: root.settings.popupRadius
            color: root.settings.popupColor
            border.width: 1
            border.color: root.settings.popupBorderColor
            opacity: panel.reveal
            scale: 0.85 + panel.reveal * 0.15
            transformOrigin: root.edge === "bottom" ? Item.Bottom : Item.Top

            ColumnLayout {
                id: popupContent

                anchors.fill: parent
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    Layout.margins: root.settings.popupPadding
                    text: root.settings.title
                    textFormat: Text.PlainText
                    color: root.settings.popupTextColor
                    font: root.settings.popupTitleFont
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: root.settings.popupDividerColor
                }

                Flickable {
                    id: list

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    Layout.preferredHeight: rows.implicitHeight + 2 * root.settings.popupPadding
                    clip: true
                    contentHeight: rows.implicitHeight + 2 * root.settings.popupPadding
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {}

                    ColumnLayout {
                        id: rows

                        x: root.settings.popupPadding
                        y: root.settings.popupPadding
                        width: list.width - 2 * root.settings.popupPadding
                        spacing: root.settings.rowSpacing

                        Text {
                            Layout.fillWidth: true
                            visible: root.entries.length === 0
                            wrapMode: Text.Wrap
                            text: qsTr("No settings to show")
                            textFormat: Text.PlainText
                            color: root.settings.popupSecondaryTextColor
                            font: root.settings.popupFont
                        }

                        Repeater {
                            model: root.entries

                            ColumnLayout {
                                id: row

                                required property var modelData
                                required property int index
                                readonly property var entry: modelData
                                readonly property var value: root.shownValue(entry)

                                Layout.fillWidth: true
                                spacing: 4
                                enabled: root.editable(entry)
                                opacity: enabled ? 1 : 0.5

                                Text {
                                    Layout.fillWidth: true
                                    Layout.topMargin: row.index > 0 ? root.settings.rowSpacing : 0
                                    visible: row.entry.section !== ""
                                    text: row.entry.section
                                    textFormat: Text.PlainText
                                    color: root.settings.popupSecondaryTextColor
                                    font: root.settings.popupStrongFont
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        Layout.fillWidth: true
                                        text: row.entry.label
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        color: root.settings.popupTextColor
                                        font: root.settings.popupFont
                                    }

                                    // The chosen swatch's name, or a number's value
                                    Text {
                                        visible: text !== ""
                                        text: row.entry.style === "swatches" ? Logic.choiceLabel(row.entry, row.value)
                                            : row.entry.type === "number" ? Logic.numberText(row.entry, row.value) : ""
                                        textFormat: Text.PlainText
                                        color: root.settings.popupSecondaryTextColor
                                        font: root.settings.popupFont
                                    }

                                    Switch {
                                        id: toggle

                                        visible: row.entry.type === "toggle"
                                        onToggled: root.setValue(row.entry, checked)

                                        Binding on checked {
                                            value: row.value === true
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    visible: row.entry.style === "buttons"
                                    spacing: 4

                                    Repeater {
                                        model: row.entry.style === "buttons" ? row.entry.choices : []

                                        Button {
                                            required property var modelData

                                            Layout.fillWidth: true
                                            text: modelData.label
                                            highlighted: modelData.value === row.value
                                            onClicked: root.setValue(row.entry, modelData.value)
                                        }
                                    }
                                }

                                ComboBox {
                                    id: dropdown

                                    Layout.fillWidth: true
                                    visible: row.entry.style === "dropdown"
                                    model: row.entry.style === "dropdown" ? row.entry.choices : []
                                    textRole: "label"
                                    popup.popupType: Popup.Window
                                    onActivated: index => root.setValue(row.entry, row.entry.choices[index].value)

                                    Binding on currentIndex {
                                        value: Logic.choiceIndex(row.entry, row.value)
                                    }
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    visible: row.entry.style === "swatches"
                                    spacing: 6

                                    Repeater {
                                        model: row.entry.style === "swatches" ? row.entry.choices : []

                                        Rectangle {
                                            id: swatch

                                            required property var modelData
                                            readonly property bool chosen: modelData.value === row.value

                                            width: root.settings.swatchSize
                                            height: width
                                            radius: width / 2
                                            color: modelData.color !== "" ? modelData.color
                                                : root.settings.popupDividerColor
                                            border.width: chosen ? 2 : 0
                                            border.color: root.settings.popupTextColor
                                            Accessible.role: Accessible.RadioButton
                                            Accessible.name: modelData.label
                                            Accessible.checked: chosen

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.setValue(row.entry, swatch.modelData.value)
                                            }
                                        }
                                    }
                                }

                                Slider {
                                    id: slider

                                    Layout.fillWidth: true
                                    visible: row.entry.type === "number"
                                    from: row.entry.min
                                    to: row.entry.max
                                    stepSize: row.entry.step
                                    snapMode: Slider.SnapAlways
                                    onMoved: root.setValue(row.entry, Logic.snapNumber(row.entry, value))

                                    Binding on value {
                                        when: !slider.pressed
                                        value: row.entry.type === "number" ? row.value : 0
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: row.entry.hint !== ""
                                    wrapMode: Text.Wrap
                                    text: row.entry.hint
                                    textFormat: Text.PlainText
                                    color: root.settings.popupSecondaryTextColor
                                    font: root.settings.popupSmallFont
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: root.settings.popupDividerColor
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.margins: root.settings.popupPadding
                    spacing: root.settings.rowSpacing

                    Text {
                        Layout.fillWidth: true
                        visible: root.message !== ""
                        wrapMode: Text.Wrap
                        text: root.message
                        textFormat: Text.PlainText
                        color: root.settings.criticalColor
                        font: root.settings.popupSmallFont
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: !root.asking
                        spacing: 8

                        Button {
                            text: qsTr("Reset to defaults")
                            flat: true
                            enabled: root.anyNotDefault()
                            onClicked: root.resetAll()
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Button {
                            visible: root.reloadNeeded
                            text: qsTr("Reload YASB")
                            onClicked: root.reloadYasb()
                        }

                        Button {
                            text: qsTr("Apply")
                            highlighted: true
                            enabled: root.pendingCount > 0
                            onClicked: root.apply()
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: root.asking
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Apply your changes?")
                            textFormat: Text.PlainText
                            color: root.settings.popupTextColor
                            font: root.settings.popupStrongFont
                        }

                        Button {
                            text: qsTr("Discard")
                            onClicked: root.discardAndClose()
                        }

                        Button {
                            text: qsTr("Apply")
                            highlighted: true
                            onClicked: root.applyAndClose()
                        }
                    }
                }
            }
        }
    }
}
```

The two `enter:`/`exit:` lines run past 120 characters, as the same lines in `Drives.qml` do; keep them as one line
each to match.

- [ ] **Step 7: Compile and check**

Run: `node --test tests/*.test.js`
Expected: PASS, 0 fail, including `widgets\avodahrwx.preferences compiles and its manifest is valid` and
`avodahrwx.preferences has the same CatelierTooltip.qml as lib`.

If the compile reports that `close` can't be declared because BackdropPopup already has it, delete the whole
`function close() { ... }` block from the popup. Escape then closes the popup, and the `onVisibleChanged` handler
drops the pending changes: the spec's fallback. Note it in the report.

Also run the skill's checker with qmllint-level detail on the folder, and fix anything it names:

Run: `C:/Users/simsrw73/projects/yasb/.venv/Scripts/python.exe C:/Users/simsrw73/.config/claude/plugins/cache/yasb-skills/yasb/1.2.0/skills/yasb/scripts/check.py catelier/widgets/avodahrwx.preferences --yasb C:/Users/simsrw73/projects/yasb`
Expected: no errors.

- [ ] **Step 8: Search for raw icon characters**

Run: `grep -nP '[\x{E000}-\x{F8FF}]' catelier/widgets/avodahrwx.preferences/*.qml`
Expected: no output.

- [ ] **Step 9: Commit**

```bash
git add catelier/widgets/avodahrwx.preferences tests/preferences-logic.test.js
git commit -m "Preferences: a settings panel widget, with its logic and the bus that reloads every bar" -m "<attribution lines>"
```

---

### Task 3: Catelier uses Preferences

**Files:**
- Modify: `catelier/layouts/avodahrwx.taboret/Taboret.qml` (header comment; the power pill; a new end pill)
- Create: `catelier/widgets/CatelierPreferences/CatelierPreferences.qml`
- Modify: `catelier/config.yaml` (header comment line 3; an `end` slot on both bars)

**Interfaces:**
- Consumes: the `Preferences` type and its `settings` options from Task 2; Purrlescence's keys `flavor`,
  `darkFlavor`, `accent`, `translucency`, `radius`, `density`, `barBorder` and `theme.purrlescence.palette`.
- Produces: Taboret slot `end`; widget `CatelierPreferences`.

- [ ] **Step 1: Taboret's end pill**

In the header comment of `Taboret.qml`, replace
`// on the left, the time in the middle, and media, metrics, controls, status and power on the right. config.yaml lists`
with these two lines (rewrap the rest of the comment to 120 characters):

```qml
// on the left, the time in the middle, and media, metrics, controls, status and power on the right, with an end pill
// after power for one last icon, such as the Preferences button. config.yaml lists
```

Replace the power pill:

```qml
    PillSlot {
        id: powerPill

        name: "power"
        bar: taboret
        iconOnly: true
        x: parent.width - width
    }
```

with:

```qml
    // The last pill on the right; with nothing in it, it takes no room and power sits at the end
    PillSlot {
        id: endPill

        name: "end"
        bar: taboret
        iconOnly: true
        x: parent.width - width
    }

    PillSlot {
        id: powerPill

        name: "power"
        bar: taboret
        iconOnly: true
        x: taboret.before(endPill, width)
    }
```

- [ ] **Step 2: Catelier's settings copy**

Create `catelier/widgets/CatelierPreferences/CatelierPreferences.qml`:

```qml
import QtQuick
import "../avodahrwx.preferences" as Addon

// The Preferences widget with Catelier's settings: the theme's flavor, accent, translucency, corners, spacing and bar
// border, all kept in Purrlescence's settings file. Updating the addon leaves this file alone
Addon.Preferences {
    settings {
        title: qsTr("Catelier")
        tooltip: qsTr("Catelier settings")
        items: {
            const file = "avodahrwx.purrlescence"
            // Each accent's swatch in the flavor in use
            const palette = theme["purrlescence"]?.palette ?? {} // qmllint disable missing-property
            const accents = [["rosewater", "Rosewater"], ["flamingo", "Flamingo"], ["pink", "Pink"],
                ["mauve", "Mauve"], ["red", "Red"], ["maroon", "Maroon"], ["peach", "Peach"], ["yellow", "Yellow"],
                ["green", "Green"], ["teal", "Teal"], ["sky", "Sky"], ["sapphire", "Sapphire"], ["blue", "Blue"],
                ["lavender", "Lavender"]]
            const choices = pairs => pairs.map(([value, label]) => ({ value: value, label: label }))
            return [
                { section: qsTr("Colors"), label: qsTr("Flavor"), file: file, key: "flavor", type: "choice",
                  default: "auto", choices: choices([["auto", qsTr("Auto")], ["latte", "Latte"],
                      ["frappe", "Frappé"], ["macchiato", "Macchiato"], ["mocha", "Mocha"]]) },
                { label: qsTr("Dark flavor"), hint: qsTr("What Auto uses in dark mode"), file: file,
                  key: "darkFlavor", type: "choice", default: "mocha",
                  choices: choices([["mocha", "Mocha"], ["macchiato", "Macchiato"], ["frappe", "Frappé"]]) },
                { label: qsTr("Accent"), file: file, key: "accent", type: "choice", default: "mauve",
                  choices: accents.map(([value, label]) => ({ value: value, label: label,
                      color: palette[value] ?? "" })) },
                { label: qsTr("Translucency"), file: file, key: "translucency", type: "choice", default: "off",
                  choices: choices([["off", qsTr("Off")], ["subtle", qsTr("Subtle")], ["medium", qsTr("Medium")],
                      ["strong", qsTr("Strong")]]) },
                { section: qsTr("Bar"), label: qsTr("Corners"), file: file, key: "radius", type: "number",
                  min: 0, max: 20, step: 2, unit: "px", default: 8 },
                { label: qsTr("Density"), file: file, key: "density", type: "choice", default: "relaxed",
                  choices: choices([["relaxed", qsTr("Relaxed")], ["compact", qsTr("Compact")]]) },
                { label: qsTr("Border"), file: file, key: "barBorder", type: "choice", default: "muted",
                  choices: choices([["none", qsTr("None")], ["muted", qsTr("Muted")], ["accent", qsTr("Accent")]]) },
            ]
        }
    }
}
```

- [ ] **Step 3: config.yaml**

Replace line 3:

```yaml
# Your settings (flavor, accent, translucency, corners and spacing) are in themes\catelier.qml.
```

with:

```yaml
# Your settings (flavor, accent, translucency, corners, spacing and border) are in the panel the dots button at the
# right end of the bar opens. They're kept in %LOCALAPPDATA%\YASB\settings\avodahrwx.purrlescence.json.
```

In `primary-bar`'s `widgets`, after the `power:` slot, add:

```yaml
      end:
        - CatelierPreferences
```

In `secondary-bar`'s `widgets`, after the `time:` slot, add the same two lines.

- [ ] **Step 4: Tests**

Run: `node --test tests/*.test.js`
Expected: PASS, 0 fail.

- [ ] **Step 5: Check it on the live bar**

The config folder is live (`~/.config/yasb` is this repo's `catelier\` folder). A new singleton needs a restart, so:

Run: `yasbc reload`, wait 10 seconds, then read the log lines from the last minute:
`grep -n "$(date +%H:%M)" catelier/yasb.log | grep -i "error\|preferences\|warn"`
Expected: no QML errors and no `Preferences:` warnings (warnings name items the logic rejected). Report what you see;
the controller checks the popup by hand with the user.

- [ ] **Step 6: Commit**

```bash
git add catelier/layouts/avodahrwx.taboret/Taboret.qml catelier/widgets/CatelierPreferences catelier/config.yaml
git commit -m "Catelier: a Preferences button at the right end of both bars" -m "Taboret gets an end pill after power. CatelierPreferences lists the seven theme settings, with the accent swatches in the flavor in use." -m "<attribution lines>"
```

---

### Task 4: Build and docs

**Files:**
- Modify: `tools/build-addons.ps1:35-42` (the `$addons` list)
- Modify: `README.md` (addon table near line 61; the Settings section; a new Preferences section after the drives
  widget's section; the slots list if it names Taboret's pills)
- Create: `docs/addons/preferences.md`
- Modify: `docs/addons/catelier.md`, `docs/addons/purrlescence.md` (both still say settings are in
  `themes\catelier.qml`)
- Modify: `docs/specs/2026-12-04-preferences-design.md` (status line; icon row)

- [ ] **Step 1: The build list**

Add after the `'avodahrwx.drives'` line in `$addons`:

```powershell
    'avodahrwx.preferences'  = Join-Path $config 'widgets\avodahrwx.preferences'
```

Run (the tree must be clean except for this file, so commit first or stash; the script refuses untracked files in
addon folders): `pwsh -NoProfile -File tools/build-addons.ps1`
Expected: seven ZIPs in `dist\`, including `avodahrwx.preferences.zip`, and check.py OK for each.

- [ ] **Step 2: README**

1. Add a row to the addon table after the drives widget's row:

   ```markdown
   | The preferences widget | `yasbc addons install avodahrwx.preferences` | Make a settings copy that lists your entries, as in [Preferences](#preferences) |
   ```

2. In the Settings section, make the first paragraph lead with the panel. Replace its first sentence
   ("Your settings go in `%LOCALAPPDATA%\YASB\settings\avodahrwx.purrlescence.json`.") with:

   ```markdown
   Change your settings in the panel that the dots button at the right end of the bar opens. Pick what you like and press **Apply** to see it at once; closing the panel with changes you haven't applied asks whether to keep them. The panel saves them in `%LOCALAPPDATA%\YASB\settings\avodahrwx.purrlescence.json`, and you can also edit that file yourself.
   ```

   and replace "The bar picks up a saved change within a couple of seconds." with
   "After editing the file by hand, run `yasbc reload` to see the change."

3. Add a section after the drives widget's section:

   ````markdown
   ## Preferences

   The preferences widget is a button that opens a short list of settings you choose, for your theme, layout and widgets together. Each entry changes one setting in an addon's settings file, `%LOCALAPPDATA%\YASB\settings\<addon id>.json`, which updates never touch. **Apply** saves the files and has each bar's theme and layout read them again; closing with changes not applied asks whether to apply or discard them.

   List your entries in a settings copy, the way `widgets\CatelierPreferences` does:

   ```qml
   import QtQuick
   import "../avodahrwx.preferences" as Addon

   Addon.Preferences {
       settings {
           title: qsTr("My setup")
           items: [
               { label: "Accent", file: "avodahrwx.purrlescence", key: "accent", type: "choice", default: "mauve",
                 choices: [{ value: "mauve", color: "#cba6f7" }, { value: "blue", color: "#89b4fa" }] },
               { label: "Corners", file: "avodahrwx.purrlescence", key: "radius", type: "number",
                 min: 0, max: 20, step: 2, unit: "px", default: 8 },
           ]
       }
   }
   ```

   | Field | Needed | Meaning |
   | --- | --- | --- |
   | `label` | yes | The entry's name in the panel |
   | `file` | yes | The addon id whose settings file holds the value |
   | `key` | yes | The key in that file |
   | `type` | yes | `choice`, `toggle` or `number` |
   | `default` | yes | The addon's own default for the key |
   | `section` | no | A heading above this entry |
   | `hint` | no | One line of help under the entry |
   | `choices` | for `choice` | Plain values, or objects with `value` and an optional `label` and `color`. Up to four show as buttons, more as a dropdown, and any color makes them swatches |
   | `min`, `max`, `step` | for `number` | The slider's range and step |
   | `unit` | no | Shown after a number, such as `px` |

   An entry that breaks these rules is left out, and YASB's log says why. The widget's other options are `tooltip`, `icon`, `iconRotation`, `iconFont`, `iconSize` and `textColor`.

   For an addon of your own to take changes while YASB runs, read its file when it loads, and give it a `reloadSettings()` function that reads the file again and a `settingsFiles` list with its addon id. Purrlescence does both. Changes to an addon without them apply when YASB loads it again, and the panel offers a **Reload YASB** button for that.
   ````

4. If the README lists Taboret's slots (search for `power`), add `end` after `power` with "one last icon, such as the
   Preferences button".

- [ ] **Step 3: docs/addons**

Create `docs/addons/preferences.md`:

```markdown
A button for the bar that opens a short list of settings, picked by whoever put the setup together: a theme's flavor and accent, a bar border, a widget's options. You don't need to know which addon holds which setting, or edit any files.

Each entry changes one setting in an addon's settings file in `%LOCALAPPDATA%\YASB\settings`, which updates never touch. **Apply** shows a change at once on every bar where the theme or layout supports it, through a `reloadSettings()` function; for other addons the panel offers a button that reloads YASB. Closing the panel with changes you haven't applied asks whether to apply or discard them.

You list the entries in a settings copy of the widget: choices (as buttons, a dropdown or color swatches), on and off switches, and sliders for numbers. The README has the fields and an example.

The widget reads and writes only the settings files its entries name, and runs `yasbc reload` when you press Reload YASB. Nothing is sent anywhere.
```

In `docs/addons/catelier.md`, replace the paragraph that begins "Your settings are in `themes\catelier.qml`" with:

```markdown
Your settings are in a panel that the dots button at the right end of the bar opens: the flavor (or `auto`, which follows Windows' dark and light mode), the accent, translucency, corner radius, spacing and the bar's border. They're saved in `%LOCALAPPDATA%\YASB\settings\avodahrwx.purrlescence.json`, outside the config folder, so updating Catelier or any of its addons keeps them.
```

Also add Preferences to its list of widgets ("three widgets of its own: Komorebi, GlazeWM and Drives" becomes "four
widgets of its own: Komorebi, GlazeWM, Drives and Preferences").

In `docs/addons/purrlescence.md`, find the text that says settings go in `themes\catelier.qml` or a theme of your own,
and say instead that they go in `%LOCALAPPDATA%\YASB\settings\avodahrwx.purrlescence.json` (only the settings you
change, read when the theme loads; the Preferences widget applies changes at once), and that a theme of your own that
wraps Purrlescence can still set them in QML.

- [ ] **Step 4: The spec**

In `docs/specs/2026-12-04-preferences-design.md`: change `Status: design approved, not built.` to
`Status: built (see docs/plans/2026-12-04-preferences.md).` In the bar options table, replace the `icon` row and
`iconFont`, `iconSize` row with:

```markdown
| `icon`, `iconRotation` | Segoe Fluent's "more" dots (`\ue712`), turned 90° upright: Fluent has no vertical dots, and U+22EE in Segoe UI Symbol is too thin beside Fluent icons |
| `iconFont`, `iconSize` | the theme's bar icon font and size |
```

- [ ] **Step 5: Tests and commit**

Run: `node --test tests/*.test.js`
Expected: PASS.

```bash
git add tools/build-addons.ps1 README.md docs/addons docs/specs/2026-12-04-preferences-design.md
git commit -m "Preferences: build it with the other addons, and document it" -m "<attribution lines>"
```

---

## Checking by hand (controller, with the user)

On the live bar, after Task 3's reload:

1. The dots button sits at the right end of both bars, with the tooltip "Catelier settings".
2. The popup shows Colors (Flavor dropdown, Dark flavor buttons with its hint, Accent swatches in the current flavor,
   Translucency buttons) and Bar (Corners slider with "8 px", Density, Border).
3. Change Border to Accent and press Apply: both bars change at once, the popup stays open, and the file holds
   `{ "barBorder": "accent" }`.
4. Change Accent, click on another window: the popup stays and asks "Apply your changes?". Discard closes it with the
   accent unchanged. Repeat with Apply.
5. Change something and press Escape: it asks (or, with the fallback, closes and drops the change).
6. Reset to defaults, then Apply: the file is `{}`.
7. Write `{ broken` to the file, open the popup: the footer names the file and the entries are dimmed; nothing
   overwrites it. Delete the file afterwards.
8. Only with the user's OK, as it reloads YASB: an entry for a file no bar reads shows Reload YASB after Apply.
