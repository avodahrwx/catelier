# Displays Settings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give each active monitor in the Displays popup its resolution, refresh rate, HDR, orientation and "Make main display", with Keep or Revert for the changes that can blank a screen; draw the bar's layout icons; add a collapsible section component.

**Architecture:** `displays.ps1` gains read fields (`mode`, `rotation`, `hdr`, `modes`, `native`) and six change commands (`mode`, `rotate`, `keep`, `revert`, `hdr`, `main`), each with a `check` variant that never applies anything. `displays-logic.js` turns those fields into drop-down entries, labels and the countdown, tested with Node. `DisplaysState.qml` runs every helper job through one queue and owns the pending change and its 15-second countdown, so both survive the popup closing or a bar being rebuilt. `Displays.qml` gets a `DisplaysSection` per monitor card and draws the bar icon with `LayoutIcon`.

**Tech Stack:** QML (Qt 6.12, YASB 3 types, `QtQuick.Shapes`), plain JavaScript (Node's `node:test`), Windows PowerShell 5.1 with C# through `Add-Type` (`ChangeDisplaySettingsExW`, `EnumDisplaySettingsW`, `DisplayConfigGetDeviceInfo`, `DisplayConfigSetDeviceInfo`).

**Spec:** `docs/specs/2026-12-05-displays-settings-design.md` in the Catelier repository.

## Global Constraints

- The addon repository is `C:\Users\simsrw73\projects\yasb-addons-displays`, branch `main`, public at `avodahrwx/yasb-addons-displays`. Never push; the user decides.
- Catelier is `C:\Users\simsrw73\projects\catelier`, branch `yasb3`. Its copy at `catelier/widgets/avodahrwx.displays/` is refreshed only with `pwsh -NoProfile -File tools/sync-displays.ps1`. Never touch Catelier's untracked `.zed/`.
- Commits are GPG signed. Never pass `--no-gpg-sign` or `-c commit.gpgsign=false`. If signing fails with `gpg: signing failed: Timeout`, stop and report BLOCKED.
- Every commit message ends with these two lines:
  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot
  ```
- **Never change a display.** Never run `displays.ps1` with `set`, `mode`, `rotate`, `keep`, `revert`, `hdr` or `main` as the first argument, never click the widget, its tiles or its controls. `displays.ps1 list` and `displays.ps1 check ...` only ask Windows and are safe. Every real change is a live check the user approves one at a time.
- Never start, stop or restart komorebi. `yasbc.exe reload` is allowed.
- `displays.ps1` stays pure ASCII (Windows PowerShell 5.1 reads a file without a BOM as ANSI). Messages it writes use `x` between width and height, such as `2560x1440 at 144 Hz`.
- Icons in QML are `"\uXXXX"` escapes. After writing a QML file, search it for characters U+E000 to U+F8FF; `check.py` reports them.
- No hard-coded colors in QML except `"transparent"`: every color comes from the theme through the widget's `Settings`.
- Write files with the file-writing tool, not shell heredocs, which mangle backslashes.
- Compile check: `C:/Users/simsrw73/src/yasb/.venv/Scripts/python.exe C:/Users/simsrw73/.config/claude/plugins/cache/yasb-skills/yasb/1.2.0/skills/yasb/scripts/check.py C:/Users/simsrw73/projects/yasb-addons-displays --yasb C:/Users/simsrw73/src/yasb` (expect `OK: 5 QML file(s)` once Task 5 adds two files).
- Tests in the addon repository: `node --test .tests/*.test.js`. In Catelier: `node --test tests/*.test.js`.
- README and About text are published under the user's name: no em or en dashes, no "not X but Y" contrasts, no filler.
- Never write the user's monitor serial numbers into a tracked file or a report; tests use ids from `list` at run time, fixtures use made-up ids.

## Deviations from the spec, decided while planning

- **Esc doesn't revert.** BackdropPopup closes itself on Escape and has no signal to tell an Escape from another close. Closing the popup leaves the countdown running, so an unanswered change still reverts at 0. While a change is pending the popup is `pinned`, so it doesn't close when it loses focus.
- **One error line.** A refused change shows in the popup's existing error line under the header, as a refused layout switch does, instead of a line inside the card.
- **Parsed shape.** `parseState` gives each monitor a `display` object (or `null` for a monitor that's off) holding `width`, `height`, `rate`, `hz`, `rotation`, `hdrSupported`, `hdrOn`, `modes` and `native`, instead of the helper's nested field names.
- **Modes are upright.** The helper lists modes and the current mode with the sides of an unrotated monitor; `mode` swaps them back for a monitor in portrait.
- **`switching` goes.** `DisplaysState.switching` was only read inside the singleton; it's replaced by `job`, the running job.
- **The pending change.** `keep` and `revert` clear `pending` before they run, so a slow helper can't run them twice.

## File map

Addon repository `C:\Users\simsrw73\projects\yasb-addons-displays`:

| File | Task | Change |
| --- | --- | --- |
| `displays-logic.js`, `.tests/displays-logic.test.js` | 1 | Parse display settings; tables, labels, countdown, icon shape |
| `displays.ps1`, `.tests/helper.test.js` | 2 | `list` reports mode, rotation, HDR, modes, native |
| `displays.ps1`, `.tests/helper.test.js` | 3 | `mode`, `rotate`, `keep`, `revert`, `hdr`, `main`, and `check` for each |
| `DisplaysState.qml` | 4 | One job queue, the pending change, the countdown, open sections |
| `LayoutIcon.qml`, `DisplaysSection.qml`, `qmldir`, `Displays.qml` | 5 | Drawn bar icon; the section component |
| `Displays.qml` | 6 | Display settings in each card; Keep or Revert; opening for a pending change |
| `README.md`, `.github/yasb-addons-about.md`; Catelier copy | 7 | Docs, sync, live checks |

---

### Task 1: The logic

**Files:**
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\displays-logic.js`
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\.tests\displays-logic.test.js`

**Interfaces:**
- Consumes: the helper's `list` output; for an active monitor it will carry (Task 2) `mode: { width, height, hz, rate }`, `rotation`, `hdr: { supported, on }`, `modes: [{ width, height, rates }]`, `native: { width, height }` or `null`.
- Produces:
  - Each parsed monitor gains `display`: `null`, or `{ width, height, rate, hz, rotation, hdrSupported, hdrOn, modes: [{ width, height, rates }], native: { width, height } | null }`, rates highest first.
  - `KEEP_SECONDS` (15).
  - `resolutionLabel(width, height)` → `"3840 × 2160"`.
  - `modeTable(display)` → `[{ value: "3840x2160", width, height, rates, label, recommended }]`, largest area first.
  - `rateLabel(rate, rates)` → `"59.94 Hz"` or `"60 Hz"`.
  - `rateFor(entry, currentRate)` → number.
  - `modeLabel(width, height, rate, rates)` → `"3840 × 2160 at 59.94 Hz"`.
  - `orientations()` → `[{ value: 0, label: "Landscape" }, ...]`; `orientationLabel(degrees)` → string.
  - `controlsFor(monitor)` → `{ settings, hdr, makeMain }` booleans.
  - `pendingState(pending, now)` → `{ active, seconds, expired }`.
  - `iconShape(state, error)` → `"extend" | "clone" | "single" | "other"`.
  - `settingError(label)` → `"Windows couldn't set " + label`.

- [ ] **Step 1: Write the failing tests**

In `.tests/displays-logic.test.js`, change the expected monitor in the first test (`parseState reads the helper's output and fills in what's missing`) to include `display: null`:

```js
        monitors: [{ id: "A-1", name: "Monitor 1", connection: "", active: true, main: true, hmonitor: 0, display: null }] })
```

Then append:

```js
// An active monitor's display settings as the helper reports them, with made-up values
const dellSettings = {
    mode: { width: 3840, height: 2160, hz: 59.94, rate: 59 },
    rotation: 0,
    hdr: { supported: true, on: false },
    modes: [
        { width: 1920, height: 1080, rates: [60, 120, 59] },
        { width: 3840, height: 2160, rates: [120, 60, 59, 23, 24] },
        { width: 2560, height: 1440, rates: [100, 120] },
    ],
    native: { width: 3840, height: 2160 },
}

function parsedDell(extra) {
    const text = JSON.stringify({ layout: "extend", monitors: [{ ...dell, hmonitor: 1, ...dellSettings, ...extra }] })
    return logic.parseState(text).state.monitors[0]
}

test("parseState reads an active monitor's display settings", () => {
    const display = parsedDell({}).display
    assert.deepEqual(display, {
        width: 3840, height: 2160, rate: 59, hz: 59.94, rotation: 0, hdrSupported: true, hdrOn: false,
        modes: [
            { width: 1920, height: 1080, rates: [120, 60, 59] },
            { width: 3840, height: 2160, rates: [120, 60, 59, 24, 23] },
            { width: 2560, height: 1440, rates: [120, 100] },
        ],
        native: { width: 3840, height: 2160 },
    })
})

test("parseState gives no display settings to a monitor that's off or has none", () => {
    assert.equal(parsedDell({ active: false }).display, null)
    assert.equal(parsedDell({ mode: undefined }).display, null)
    assert.equal(parsedDell({ mode: { width: 0, height: 2160, rate: 59 } }).display, null)
})

test("parseState drops broken modes and fills in the rest", () => {
    const display = parsedDell({
        modes: [{ width: 1920, height: 1080, rates: [60, "x", -1, 59.5] }, { width: "1", height: 2, rates: [60] },
            { width: 800, height: 600, rates: [] }],
        rotation: 45, hdr: null, native: { width: 0, height: 0 }, mode: { width: 1920, height: 1080, rate: 60 },
    })
    assert.deepEqual(display.modes, [{ width: 1920, height: 1080, rates: [60] }])
    assert.equal(display.rotation, 0)
    assert.equal(display.hz, 60)
    assert.equal(display.hdrSupported, false)
    assert.equal(display.native, null)
})

test("modeTable lists resolutions largest first and marks the native one", () => {
    const table = logic.modeTable(parsedDell({}).display)
    assert.deepEqual(table.map(entry => entry.label), ["3840 × 2160 (recommended)", "2560 × 1440", "1920 × 1080"])
    assert.deepEqual(table.map(entry => entry.value), ["3840x2160", "2560x1440", "1920x1080"])
    assert.deepEqual(table[0].rates, [120, 60, 59, 24, 23])
    assert.equal(table[0].recommended, true)
    assert.deepEqual(logic.modeTable(null), [])
})

test("rateLabel writes a rate one below another on the list as NTSC", () => {
    const rates = [120, 119, 60, 59, 24, 23, 144]
    assert.equal(logic.rateLabel(59, rates), "59.94 Hz")
    assert.equal(logic.rateLabel(60, rates), "60 Hz")
    assert.equal(logic.rateLabel(23, rates), "23.98 Hz")
    assert.equal(logic.rateLabel(119, rates), "119.88 Hz")
    assert.equal(logic.rateLabel(144, rates), "144 Hz")
    assert.equal(logic.rateLabel(59, [59]), "59 Hz")
})

test("rateFor keeps the rate when the resolution offers it, otherwise takes the highest", () => {
    const entry = { rates: [120, 60, 59] }
    assert.equal(logic.rateFor(entry, 60), 60)
    assert.equal(logic.rateFor(entry, 144), 120)
    assert.equal(logic.rateFor(null, 60), 0)
})

test("modeLabel names a resolution and rate", () => {
    assert.equal(logic.modeLabel(3840, 2160, 59, [60, 59]), "3840 × 2160 at 59.94 Hz")
    assert.equal(logic.modeLabel(2560, 1440, 144, [144]), "2560 × 1440 at 144 Hz")
})

test("orientations and their labels", () => {
    assert.deepEqual(logic.orientations(), [
        { value: 0, label: "Landscape" }, { value: 90, label: "Portrait" },
        { value: 180, label: "Landscape (flipped)" }, { value: 270, label: "Portrait (flipped)" },
    ])
    assert.equal(logic.orientationLabel(90), "Portrait")
    assert.equal(logic.orientationLabel(45), "Landscape")
})

test("controlsFor shows the settings, HDR and the main display button only where they apply", () => {
    assert.deepEqual(logic.controlsFor(parsedDell({})), { settings: true, hdr: true, makeMain: false })
    assert.deepEqual(logic.controlsFor(parsedDell({ main: false, hdr: { supported: false, on: false } })),
        { settings: true, hdr: false, makeMain: true })
    assert.deepEqual(logic.controlsFor(parsedDell({ active: false })), { settings: false, hdr: false, makeMain: false })
    assert.deepEqual(logic.controlsFor(null), { settings: false, hdr: false, makeMain: false })
})

test("pendingState counts down to the deadline", () => {
    const pending = { id: "A", label: "x", deadline: 20000 }
    assert.deepEqual(logic.pendingState(pending, 5000), { active: true, seconds: 15, expired: false })
    assert.deepEqual(logic.pendingState(pending, 19100), { active: true, seconds: 1, expired: false })
    assert.deepEqual(logic.pendingState(pending, 20000), { active: true, seconds: 0, expired: true })
    assert.deepEqual(logic.pendingState(pending, 25000), { active: true, seconds: 0, expired: true })
    assert.deepEqual(logic.pendingState(null, 5000), { active: false, seconds: 0, expired: false })
    assert.equal(logic.KEEP_SECONDS, 15)
})

test("iconShape draws the layout, and a question mark for anything else or an error", () => {
    assert.equal(logic.iconShape(extended, ""), "extend")
    assert.equal(logic.iconShape(mirrored, ""), "clone")
    assert.equal(logic.iconShape(one, ""), "single")
    assert.equal(logic.iconShape({ layout: "other", monitors: [] }, ""), "other")
    assert.equal(logic.iconShape(extended, "Couldn't read the displays"), "other")
    assert.equal(logic.iconShape(null, ""), "other")
})

test("iconFor gives an empty glyph when the icons are left to be drawn", () => {
    assert.equal(logic.iconFor(extended, { extend: "", clone: "", single: "", unknown: "" }, ""), "")
})

test("settingError names the change", () => {
    assert.equal(logic.settingError("2560 × 1440 at 144 Hz"), "Windows couldn't set 2560 × 1440 at 144 Hz")
})
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `node --test .tests/displays-logic.test.js` in `C:\Users\simsrw73\projects\yasb-addons-displays`
Expected: FAIL. The first test fails on the missing `display: null`, and the new ones fail with `logic.modeTable is not a function` and the like.

- [ ] **Step 3: Implement**

In `displays-logic.js`, after `isObject`, add:

```js
// Seconds a resolution, refresh rate or rotation change waits for Keep before it's put back
var KEEP_SECONDS = 15
var ROTATIONS = [0, 90, 180, 270]

function positiveInt(value) {
    return typeof value === "number" && isFinite(value) && value > 0 && Math.floor(value) === value
}

function byHighest(a, b) {
    return b - a
}

// An active monitor's display settings from the helper's mode, rotation, hdr, modes and native fields, or null for a
// monitor that's off or a report without them
function parseDisplay(monitor) {
    if (monitor.active !== true || !isObject(monitor.mode) || !Array.isArray(monitor.modes))
        return null
    var mode = monitor.mode
    if (!positiveInt(mode.width) || !positiveInt(mode.height) || !positiveInt(mode.rate))
        return null
    var modes = []
    monitor.modes.forEach(function (entry) {
        if (!isObject(entry) || !positiveInt(entry.width) || !positiveInt(entry.height) || !Array.isArray(entry.rates))
            return
        var rates = entry.rates.filter(function (rate) { return positiveInt(rate) }).sort(byHighest)
        if (rates.length > 0)
            modes.push({ width: entry.width, height: entry.height, rates: rates })
    })
    var native = isObject(monitor.native) && positiveInt(monitor.native.width) && positiveInt(monitor.native.height)
        ? { width: monitor.native.width, height: monitor.native.height } : null
    var hdr = isObject(monitor.hdr) ? monitor.hdr : {}
    return {
        width: mode.width,
        height: mode.height,
        rate: mode.rate,
        hz: typeof mode.hz === "number" && isFinite(mode.hz) && mode.hz > 0 ? mode.hz : mode.rate,
        rotation: ROTATIONS.indexOf(monitor.rotation) >= 0 ? monitor.rotation : 0,
        hdrSupported: hdr.supported === true,
        hdrOn: hdr.on === true,
        modes: modes,
        native: native,
    }
}
```

In `parseState`, add one field to the object pushed for each monitor, after `hmonitor`:

```js
            display: parseDisplay(monitor),
```

and extend the comment above `parseState` to end: `; display is the monitor's settings (see parseDisplay) or null`.

Before the `if (typeof module !== "undefined")` block, add:

```js
function resolutionLabel(width, height) {
    return width + " × " + height
}

// The Resolution drop-down: each resolution once, largest first, the monitor's own marked as recommended
function modeTable(display) {
    if (!isObject(display) || !Array.isArray(display.modes))
        return []
    var native = isObject(display.native) ? display.native : null
    return display.modes.slice()
        .sort(function (a, b) { return b.width * b.height - a.width * a.height || b.width - a.width })
        .map(function (entry) {
            var recommended = native !== null && entry.width === native.width && entry.height === native.height
            return {
                value: entry.width + "x" + entry.height,
                width: entry.width,
                height: entry.height,
                rates: entry.rates,
                label: resolutionLabel(entry.width, entry.height) + (recommended ? " (recommended)" : ""),
                recommended: recommended,
            }
        })
}

// A refresh rate as Windows Settings writes it: a whole-number rate one below another on the list is the NTSC rate,
// that one over 1.001 (59 is 59.94 Hz next to 60)
function rateLabel(rate, rates) {
    if (Array.isArray(rates) && rates.indexOf(rate + 1) >= 0)
        return Math.round((rate + 1) / 1.001 * 100) / 100 + " Hz"
    return rate + " Hz"
}

// The rate to use after picking a resolution: the current one when it's offered, otherwise the highest
function rateFor(entry, currentRate) {
    if (!isObject(entry) || !Array.isArray(entry.rates) || entry.rates.length === 0)
        return 0
    return entry.rates.indexOf(currentRate) >= 0 ? currentRate : entry.rates[0]
}

function modeLabel(width, height, rate, rates) {
    return resolutionLabel(width, height) + " at " + rateLabel(rate, rates)
}

function orientations() {
    return [
        { value: 0, label: "Landscape" },
        { value: 90, label: "Portrait" },
        { value: 180, label: "Landscape (flipped)" },
        { value: 270, label: "Portrait (flipped)" },
    ]
}

function orientationLabel(degrees) {
    var list = orientations()
    for (var i = 0; i < list.length; i++) {
        if (list[i].value === degrees)
            return list[i].label
    }
    return list[0].label
}

// Which parts of a monitor card's Display settings show: the section for a monitor that's on and reported its
// settings, HDR where it's supported, and the main display button on any other monitor
function controlsFor(monitor) {
    var display = isObject(monitor) ? monitor.display : null
    var on = isObject(display) && monitor.active === true
    return { settings: on, hdr: on && display.hdrSupported === true, makeMain: on && monitor.main !== true }
}

// A pending change's countdown at the time now (milliseconds): whole seconds left, and whether it ran out
function pendingState(pending, now) {
    if (!isObject(pending) || typeof pending.deadline !== "number")
        return { active: false, seconds: 0, expired: false }
    return {
        active: true,
        seconds: Math.max(0, Math.ceil((pending.deadline - now) / 1000)),
        expired: now >= pending.deadline,
    }
}

// The drawing on the bar: the layout in use, or "other" (a monitor with a question mark) for anything else or an error
function iconShape(state, error) {
    if ((typeof error === "string" && error !== "") || !isObject(state))
        return "other"
    return state.layout === "extend" || state.layout === "clone" || state.layout === "single" ? state.layout : "other"
}

// The popup's line when Windows refuses a resolution, refresh rate or rotation
function settingError(label) {
    return "Windows couldn't set " + label
}
```

Replace the export block with:

```js
if (typeof module !== "undefined")
    module.exports = { KEEP_SECONDS, parseState, errorText, monitorsOf, activeMonitors, displayName, subtitle, current,
        tiles, label, layoutName, swapPair, swapTarget, prefsItems, customLayout, iconFor, tooltip, switchError,
        resolutionLabel, modeTable, rateLabel, rateFor, modeLabel, orientations, orientationLabel, controlsFor,
        pendingState, iconShape, settingError }
```

Also update the header comment's first line to: `// The rules behind the Displays widget: reading the helper's output, the tiles, the display settings, the Prefs`, and its second line to continue `// entries, the right click's target, the bar icon and the tooltip. Plain JavaScript: QML imports it with`, keeping the rest.

- [ ] **Step 4: Run the tests**

Run: `node --test .tests/displays-logic.test.js`
Expected: PASS, every test.

- [ ] **Step 5: Commit**

```bash
git -C C:/Users/simsrw73/projects/yasb-addons-displays add displays-logic.js .tests/displays-logic.test.js
git -C C:/Users/simsrw73/projects/yasb-addons-displays commit -F <message file>
```

Message: `Logic: display settings, mode and rate labels, the Keep countdown and the drawn icon's shape`, then the two trailer lines.

---

### Task 2: The helper reports each monitor's settings

**Files:**
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\displays.ps1`
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\.tests\helper.test.js`

**Interfaces:**
- Consumes: `logic.parseState` with `display` (Task 1).
- Produces: in `list` output, each active monitor gains `mode`, `rotation`, `hdr`, `modes`, `native` exactly as Task 1's Consumes line says. Inside the script: `Read-Monitors` objects gain `Gdi` (the source's GDI name, `\\.\DISPLAY1`, `''` when off) and `Target` (the target info struct); `Read-Display $Monitor` returns an ordered dictionary `{ mode, rotation, hdr, modes, native }`. C# gains `DevMode`, `NewDevMode()`, `GetSettings(device, which)`, `ListModes(device)`, `Upright(mode)`, `GetGdiName(adapterId, sourceId)`, `GetPreferredSize(adapterId, targetId)`, `GetHdr(adapterId, targetId)`, constants `ENUM_CURRENT_SETTINGS` (-1), `ENUM_REGISTRY_SETTINGS` (-2), `DM_INTERLACED` (0x2).

- [ ] **Step 1: Write the failing test**

Append to `.tests/helper.test.js`:

```js
test("list gives each active monitor its mode, modes, rotation and HDR", { skip }, () => {
    const state = list()
    for (const monitor of state.monitors.filter(entry => entry.active)) {
        const display = monitor.display
        assert.ok(display, `${monitor.id} has no display settings`)
        assert.ok(display.modes.length > 0, `${monitor.id} lists no modes`)
        const entry = display.modes.find(mode => mode.width === display.width && mode.height === display.height)
        assert.ok(entry, `${monitor.id}'s mode ${display.width}x${display.height} isn't among its modes`)
        assert.ok(entry.rates.includes(display.rate), `${monitor.id}'s ${display.rate} Hz isn't offered at its resolution`)
        assert.ok(display.hz > 0)
        assert.ok([0, 90, 180, 270].includes(display.rotation))
        assert.equal(typeof display.hdrSupported, "boolean")
        assert.equal(typeof display.hdrOn, "boolean")
        assert.ok(display.native !== null, `${monitor.id} has no native resolution`)
        const areas = display.modes.map(mode => mode.width * mode.height)
        assert.deepEqual(areas, [...areas].sort((a, b) => b - a), "modes are largest first")
        assert.equal(new Set(display.modes.map(mode => `${mode.width}x${mode.height}`)).size, display.modes.length,
            "each resolution once")
    }
    for (const monitor of state.monitors.filter(entry => !entry.active))
        assert.equal(monitor.display, null)
})
```

- [ ] **Step 2: Run it to see it fail**

Run: `node --test .tests/helper.test.js`
Expected: the new test FAILS with `... has no display settings`; the others pass.

- [ ] **Step 3: Add the C# reading code**

In the `$displayConfig` here-string, add these constants after `MODE_SOURCE`:

```csharp
    public const int ENUM_CURRENT_SETTINGS = -1;
    public const int ENUM_REGISTRY_SETTINGS = -2;
    public const uint DM_INTERLACED = 0x2;
```

Add these types after `MonitorInfoEx`:

```csharp
    // DEVMODEW as a display uses it (220 bytes)
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DevMode
    {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string deviceName;
        public ushort specVersion; public ushort driverVersion; public ushort size; public ushort driverExtra;
        public uint fields;
        public int positionX; public int positionY; public uint displayOrientation; public uint displayFixedOutput;
        public short color; public short duplex; public short yResolution; public short ttOption; public short collate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string formName;
        public ushort logPixels; public uint bitsPerPel; public uint pelsWidth; public uint pelsHeight;
        public uint displayFlags; public uint displayFrequency;
        public uint icmMethod; public uint icmIntent; public uint mediaType; public uint ditherType;
        public uint reserved1; public uint reserved2; public uint panningWidth; public uint panningHeight;
    }

    // DISPLAYCONFIG_TARGET_PREFERRED_MODE: the header, then the preferred width and height (80 bytes in all)
    [StructLayout(LayoutKind.Explicit, Size = 80)]
    public struct PreferredMode
    {
        [FieldOffset(0)] public DeviceInfoHeader header;
        [FieldOffset(20)] public uint width;
        [FieldOffset(24)] public uint height;
    }

    // DISPLAYCONFIG_GET_ADVANCED_COLOR_INFO_2 (36 bytes); the older DISPLAYCONFIG_GET_ADVANCED_COLOR_INFO is its first
    // 32 bytes
    [StructLayout(LayoutKind.Sequential)]
    public struct ColorInfo
    {
        public DeviceInfoHeader header; public uint value; public uint colorEncoding; public uint bitsPerColorChannel;
        public uint activeColorMode;
    }

    public class Hdr { public bool Supported; public bool On; }
```

Add these imports after the `SetDisplayConfig` import:

```csharp
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool EnumDisplaySettingsW(string deviceName, int modeNum, ref DevMode mode);

    [DllImport("user32.dll", EntryPoint = "DisplayConfigGetDeviceInfo")]
    static extern int DisplayConfigGetPreferredMode(ref PreferredMode request);

    [DllImport("user32.dll", EntryPoint = "DisplayConfigGetDeviceInfo")]
    static extern int DisplayConfigGetColorInfo(ref ColorInfo request);
```

Replace `GetMonitorHandle` with these two methods (the first is the old method's first half, so the handle lookup stays the same):

```csharp
    // The GDI name of a source, such as \\.\DISPLAY1, or "" when Windows has none for it
    public static string GetGdiName(LUID adapterId, uint sourceId)
    {
        SourceName request = new SourceName();
        request.header.type = 1; // DISPLAYCONFIG_DEVICE_INFO_GET_SOURCE_NAME
        request.header.size = (uint)Marshal.SizeOf(typeof(SourceName));
        request.header.adapterId = adapterId;
        request.header.id = sourceId;
        return DisplayConfigGetSourceName(ref request) == 0 ? request.viewGdiDeviceName : "";
    }

    // The HMONITOR (as a number) of the display a source shows, or 0 when Windows has none for it
    public static long GetMonitorHandle(LUID adapterId, uint sourceId)
    {
        string wanted = GetGdiName(adapterId, sourceId);
        if (wanted == "")
            return 0;
        long found = 0;
        MonitorEnumProc callback = delegate(IntPtr monitor, IntPtr dc, IntPtr rect, IntPtr data)
        {
            MonitorInfoEx info = new MonitorInfoEx();
            info.size = (uint)Marshal.SizeOf(typeof(MonitorInfoEx));
            if (GetMonitorInfoW(monitor, ref info) && info.device == wanted)
            {
                found = monitor.ToInt64();
                return false;
            }
            return true;
        };
        EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, callback, IntPtr.Zero);
        GC.KeepAlive(callback);
        return found;
    }
```

Add these methods before `Activated`:

```csharp
    public static DevMode NewDevMode()
    {
        DevMode mode = new DevMode();
        mode.size = (ushort)Marshal.SizeOf(typeof(DevMode));
        return mode;
    }

    // ENUM_CURRENT_SETTINGS or ENUM_REGISTRY_SETTINGS (the saved ones) of a source, by its GDI name
    public static DevMode GetSettings(string device, int which)
    {
        DevMode mode = NewDevMode();
        if (!EnumDisplaySettingsW(device, which, ref mode))
            throw new InvalidOperationException("Windows has no " + (which == ENUM_REGISTRY_SETTINGS ? "saved" : "current")
                + " settings for " + device);
        return mode;
    }

    // Every mode Windows offers the source
    public static DevMode[] ListModes(string device)
    {
        System.Collections.Generic.List<DevMode> modes = new System.Collections.Generic.List<DevMode>();
        for (int index = 0; ; index++)
        {
            DevMode mode = NewDevMode();
            if (!EnumDisplaySettingsW(device, index, ref mode))
                break;
            modes.Add(mode);
        }
        return modes.ToArray();
    }

    // A mode's width and height as the monitor stands unrotated: a portrait orientation (1 or 3) swaps them
    public static uint[] Upright(DevMode mode)
    {
        bool tall = mode.displayOrientation == 1 || mode.displayOrientation == 3;
        return tall ? new uint[] { mode.pelsHeight, mode.pelsWidth } : new uint[] { mode.pelsWidth, mode.pelsHeight };
    }

    // The monitor's own preferred resolution, or null when Windows doesn't say
    public static uint[] GetPreferredSize(LUID adapterId, uint targetId)
    {
        PreferredMode request = new PreferredMode();
        request.header.type = 3; // DISPLAYCONFIG_DEVICE_INFO_GET_TARGET_PREFERRED_MODE
        request.header.size = (uint)Marshal.SizeOf(typeof(PreferredMode));
        request.header.adapterId = adapterId;
        request.header.id = targetId;
        if (DisplayConfigGetPreferredMode(ref request) != 0 || request.width == 0 || request.height == 0)
            return null;
        return new uint[] { request.width, request.height };
    }

    // Whether the monitor supports HDR and has it on. Windows 11 24H2 and later answer type 15
    // (GET_ADVANCED_COLOR_INFO_2: bit 4 highDynamicRangeSupported, bit 5 highDynamicRangeUserEnabled); older ones
    // type 9 (GET_ADVANCED_COLOR_INFO: bit 0 advancedColorSupported, bit 1 advancedColorEnabled)
    public static Hdr GetHdr(LUID adapterId, uint targetId)
    {
        Hdr hdr = new Hdr();
        ColorInfo request = new ColorInfo();
        request.header.type = 15;
        request.header.size = (uint)Marshal.SizeOf(typeof(ColorInfo));
        request.header.adapterId = adapterId;
        request.header.id = targetId;
        if (DisplayConfigGetColorInfo(ref request) == 0)
        {
            hdr.Supported = (request.value & 0x10) != 0;
            hdr.On = (request.value & 0x20) != 0;
            return hdr;
        }
        request = new ColorInfo();
        request.header.type = 9;
        request.header.size = 32;
        request.header.adapterId = adapterId;
        request.header.id = targetId;
        if (DisplayConfigGetColorInfo(ref request) == 0)
        {
            hdr.Supported = (request.value & 0x1) != 0;
            hdr.On = (request.value & 0x2) != 0;
        }
        return hdr;
    }
```

Before relying on the bit positions, confirm them against Microsoft Learn's pages for `DISPLAYCONFIG_GET_ADVANCED_COLOR_INFO_2` and `DISPLAYCONFIG_GET_ADVANCED_COLOR_INFO` (use the Microsoft Learn tools if you have them). If they differ from the comment, use the documented bits and say so in your report.

- [ ] **Step 4: Read the settings in PowerShell**

In `Read-Monitors`, inside the `if ($null -ne $activePath)` block, after `$handle = ...`, add:

```powershell
            $gdi = [DisplayConfig]::GetGdiName($activePath.sourceInfo.adapterId, $activePath.sourceInfo.id)
            $refresh = $activePath.targetInfo.refreshRate
            if ($refresh.denominator -ne 0) { $hz = [math]::Round($refresh.numerator / $refresh.denominator, 2) }
```

Before that block, next to `$handle = [int64]0`, add `$gdi = ''` and `$hz = 0`. In the `[pscustomobject]` add three properties after `Handle`:

```powershell
            Gdi        = $gdi
            Hz         = $hz
            Target     = $target
```

Add this function after `Read-Monitors`:

```powershell
# An active monitor's mode, rotation, HDR, the modes it offers (each resolution once, largest first, with its whole-
# number refresh rates, highest first) and its native resolution. Widths and heights are the unrotated monitor's
function Read-Display($Monitor) {
    $current = [DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS)
    $size = [DisplayConfig]::Upright($current)
    $table = @{}
    foreach ($mode in [DisplayConfig]::ListModes($Monitor.Gdi)) {
        if (($mode.displayFlags -band [DisplayConfig]::DM_INTERLACED) -ne 0 -or $mode.displayFrequency -le 1) { continue }
        $sides = [DisplayConfig]::Upright($mode)
        $key = '{0}x{1}' -f $sides[0], $sides[1]
        if (-not $table.ContainsKey($key)) {
            $table[$key] = @{ Width = [int]$sides[0]; Height = [int]$sides[1]; Rates = @{} }
        }
        $table[$key].Rates[[int]$mode.displayFrequency] = $true
    }
    $modes = @($table.Values |
        Sort-Object -Property @{ Expression = { $_.Width * $_.Height }; Descending = $true },
            @{ Expression = { $_.Width }; Descending = $true } |
        ForEach-Object {
            [ordered]@{ width = $_.Width; height = $_.Height; rates = @($_.Rates.Keys | Sort-Object -Descending) }
        })
    $preferred = [DisplayConfig]::GetPreferredSize($Monitor.Target.adapterId, $Monitor.Target.id)
    $native = if ($null -ne $preferred) { [ordered]@{ width = [int]$preferred[0]; height = [int]$preferred[1] } }
        elseif ($modes.Count -gt 0) { [ordered]@{ width = $modes[0].width; height = $modes[0].height } }
        else { $null }
    $hdr = [DisplayConfig]::GetHdr($Monitor.Target.adapterId, $Monitor.Target.id)
    $rate = [int]$current.displayFrequency
    [ordered]@{
        mode     = [ordered]@{ width = [int]$size[0]; height = [int]$size[1]; hz = $(if ($Monitor.Hz -gt 0) { $Monitor.Hz } else { $rate }); rate = $rate }
        rotation = [int]$current.displayOrientation * 90
        hdr      = [ordered]@{ supported = $hdr.Supported; on = $hdr.On }
        modes    = $modes
        native   = $native
    }
}
```

Replace `Get-State` with:

```powershell
function Get-State {
    $monitors = Read-Monitors
    [ordered]@{
        layout   = Read-Layout
        monitors = @($monitors | ForEach-Object {
                $entry = [ordered]@{ id = $_.Id; name = $_.Name; connection = $_.Connection; active = $_.Active; main = $_.Main
                    hmonitor = $_.Handle }
                if ($_.Active -and $_.Gdi -ne '') {
                    $display = Read-Display $_
                    foreach ($key in $display.Keys) { $entry[$key] = $display[$key] }
                }
                $entry
            })
    }
}
```

Change the output line at the bottom from `-Depth 4` to `-Depth 8`, since `rates` sits six levels down.

Update the script's `.DESCRIPTION` so `list` reads: `list           Prints the layout and every connected monitor as one line of JSON; an active monitor also has its mode, rotation, HDR state, the modes it offers and its native resolution.`

- [ ] **Step 5: Run the tests**

Run: `node --test .tests/*.test.js`
Expected: PASS, every test, including the earlier helper tests (`check` still changes nothing; `list` still under 5 seconds).
Also run `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoProfile -ExecutionPolicy Bypass -File displays.ps1 list` and look at the output: both monitors have `modes`, `hdr.supported` is `true` on both (this PC), the Dell's `mode.rate` is 59 and `hz` 59.94. Don't copy serial numbers into your report.
Confirm the file is still pure ASCII: `python -c "open(r'C:\Users\simsrw73\projects\yasb-addons-displays\displays.ps1','rb').read().decode('ascii')"` prints nothing.

- [ ] **Step 6: Commit**

Message: `Helper: list reports each active monitor's mode, rotation, HDR and the modes it offers`, then the two trailer lines.

---

### Task 3: The helper changes settings, and checks every change

**Files:**
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\displays.ps1`
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\.tests\helper.test.js`

**Interfaces:**
- Consumes: Task 2's `Read-Monitors` (`Gdi`, `Target`), `Read-Display`, `DevMode`, `GetSettings`.
- Produces: commands `mode ID WxH@RATE`, `rotate ID 0|90|180|270`, `keep ID`, `revert ID`, `hdr ID on|off`, `main ID`, and `check` followed by any of them. Each prints the new state as `list` does, or writes `{"error": "..."}` and exits 1. Error texts the tests pin: `"$Name needs a monitor id"`, `"No connected monitor has the id $Id"`, `"<monitor name> has no WxH mode"`, `"rotate needs 0, 90, 180 or 270, not '$Value'"`, `"hdr needs on or off, not '$Value'"`, `"mode needs WIDTHxHEIGHT@RATE, such as 2560x1440@144, not '$Value'"`.

- [ ] **Step 1: Write the failing tests**

Append to `.tests/helper.test.js`:

```js
test("check accepts every setting change on each active monitor and changes nothing", { skip }, () => {
    const before = list()
    for (const monitor of before.monitors.filter(entry => entry.active)) {
        const display = monitor.display
        const other = display.modes[1] ?? display.modes[0]
        const changes = [
            ["mode", monitor.id, `${display.width}x${display.height}@${display.rate}`],
            ["mode", monitor.id, `${other.width}x${other.height}@${other.rates[0]}`],
            ["rotate", monitor.id, "90"],
            ["rotate", monitor.id, "0"],
            ["keep", monitor.id],
            ["revert", monitor.id],
            ["main", monitor.id],
        ]
        if (display.hdrSupported)
            changes.push(["hdr", monitor.id, display.hdrOn ? "off" : "on"])
        for (const change of changes) {
            const result = run("check", ...change)
            assert.equal(result.status, 0, `check ${change.join(" ")}: ${result.stderr}`)
        }
    }
    assert.deepEqual(list(), before)
})

test("check refuses a mode the monitor doesn't offer", { skip }, () => {
    const monitor = list().monitors.find(entry => entry.active)
    const result = run("check", "mode", monitor.id, "123x45@67")
    assert.equal(result.status, 1)
    assert.equal(logic.errorText(result.stderr, ""), `${monitor.name} has no 123x45 mode`)
})

test("check refuses values a change doesn't take", { skip }, () => {
    const id = list().monitors.find(entry => entry.active).id
    const cases = [
        [["mode", id, "big"], "mode needs WIDTHxHEIGHT@RATE, such as 2560x1440@144, not 'big'"],
        [["rotate", id, "45"], "rotate needs 0, 90, 180 or 270, not '45'"],
        [["hdr", id, "maybe"], "hdr needs on or off, not 'maybe'"],
        [["main"], "main needs a monitor id"],
        [["keep", "NOT-A-MONITOR"], "No connected monitor has the id NOT-A-MONITOR"],
    ]
    for (const [args, message] of cases) {
        const result = run("check", ...args)
        assert.equal(result.status, 1, args.join(" "))
        assert.equal(logic.errorText(result.stderr, ""), message)
    }
})
```

- [ ] **Step 2: Run them to see them fail**

Run: `node --test .tests/helper.test.js`
Expected: the three new tests FAIL (`check mode ...` is read as a layout named `mode`, `Unknown layout: mode`); the earlier ones pass.

- [ ] **Step 3: Add the C# change code**

Add these constants after `DM_INTERLACED`:

```csharp
    public const uint DM_POSITION = 0x20;
    public const uint DM_DISPLAYORIENTATION = 0x80;
    public const uint DM_PELSWIDTH = 0x80000;
    public const uint DM_PELSHEIGHT = 0x100000;
    public const uint DM_DISPLAYFREQUENCY = 0x400000;
    public const uint CDS_UPDATEREGISTRY = 0x1;
    public const uint CDS_TEST = 0x2;
    public const uint CDS_SET_PRIMARY = 0x10;
    public const uint CDS_NORESET = 0x10000000;
```

Add this type after `Hdr`:

```csharp
    // DISPLAYCONFIG_SET_HDR_STATE and DISPLAYCONFIG_SET_ADVANCED_COLOR_STATE: the header, then bit 0 on or off
    [StructLayout(LayoutKind.Sequential)]
    public struct ColorState { public DeviceInfoHeader header; public uint value; }
```

Add these imports after the `DisplayConfigGetColorInfo` import:

```csharp
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int ChangeDisplaySettingsExW(string deviceName, ref DevMode mode, IntPtr window, uint flags, IntPtr param);

    [DllImport("user32.dll", EntryPoint = "ChangeDisplaySettingsExW")]
    static extern int ChangeDisplaySettingsNull(IntPtr deviceName, IntPtr mode, IntPtr window, uint flags, IntPtr param);

    [DllImport("user32.dll")]
    static extern int DisplayConfigSetDeviceInfo(ref ColorState request);
```

Add these methods after `GetHdr`:

```csharp
    // Sets a source's mode: flags 0 changes it until it's saved or put back, CDS_TEST only asks Windows,
    // CDS_UPDATEREGISTRY changes and saves it. 0 means it worked; otherwise a DISP_CHANGE code
    public static int ChangeSettings(string device, DevMode mode, uint flags)
    {
        return ChangeDisplaySettingsExW(device, ref mode, IntPtr.Zero, flags, IntPtr.Zero);
    }

    // Applies every change made with CDS_NORESET at once
    public static int ApplyPending()
    {
        return ChangeDisplaySettingsNull(IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, 0, IntPtr.Zero);
    }

    // The mode with a new resolution and rate, given as the unrotated monitor's; a monitor in portrait takes them swapped
    public static DevMode Sized(DevMode mode, uint width, uint height, uint rate)
    {
        if (mode.displayOrientation == 1 || mode.displayOrientation == 3)
        {
            uint swap = width;
            width = height;
            height = swap;
        }
        mode.pelsWidth = width;
        mode.pelsHeight = height;
        mode.displayFrequency = rate;
        mode.fields = DM_PELSWIDTH | DM_PELSHEIGHT | DM_DISPLAYFREQUENCY;
        return mode;
    }

    // The mode turned to an orientation (0 to 3, DMDO_DEFAULT to DMDO_270), its sides swapped when that changes
    // between landscape and portrait
    public static DevMode Rotated(DevMode mode, uint orientation)
    {
        bool wasTall = mode.displayOrientation == 1 || mode.displayOrientation == 3;
        bool isTall = orientation == 1 || orientation == 3;
        if (wasTall != isTall)
        {
            uint swap = mode.pelsWidth;
            mode.pelsWidth = mode.pelsHeight;
            mode.pelsHeight = swap;
        }
        mode.displayOrientation = orientation;
        mode.fields = DM_DISPLAYORIENTATION | DM_PELSWIDTH | DM_PELSHEIGHT;
        return mode;
    }

    public static DevMode Moved(DevMode mode, int x, int y)
    {
        mode.positionX = x;
        mode.positionY = y;
        mode.fields = DM_POSITION;
        return mode;
    }

    // The mode with the fields that keep or put back a resolution, rate and orientation
    public static DevMode Whole(DevMode mode)
    {
        mode.fields = DM_PELSWIDTH | DM_PELSHEIGHT | DM_DISPLAYFREQUENCY | DM_DISPLAYORIENTATION;
        return mode;
    }

    // Turns HDR on or off: type 16 (SET_HDR_STATE, Windows 11 24H2 and later), then type 10
    // (SET_ADVANCED_COLOR_STATE). 0 means it worked; otherwise the second call's code
    public static int SetHdr(LUID adapterId, uint targetId, bool on)
    {
        ColorState request = new ColorState();
        request.header.type = 16;
        request.header.size = (uint)Marshal.SizeOf(typeof(ColorState));
        request.header.adapterId = adapterId;
        request.header.id = targetId;
        request.value = on ? 1u : 0u;
        if (DisplayConfigSetDeviceInfo(ref request) == 0)
            return 0;
        request.header.type = 10;
        return DisplayConfigSetDeviceInfo(ref request);
    }
```

- [ ] **Step 4: Add the commands**

Replace the `param` block with:

```powershell
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)]
    [ValidateSet('list', 'check', 'set', 'mode', 'rotate', 'keep', 'revert', 'hdr', 'main')][string] $Command,
    [Parameter(Position = 1, ValueFromRemainingArguments)][string[]] $Rest = @()
)
```

Add this line after `[Console]::OutputEncoding = ...`:

```powershell
# The commands that change one monitor's settings; check followed by one of them only asks Windows
$changes = 'mode', 'rotate', 'keep', 'revert', 'hdr', 'main'
```

Add these functions after `Invoke-Layout`:

```powershell
function Find-Active([string] $Id) {
    $monitor = @(Read-Monitors | Where-Object { $_.Id -eq $Id }) | Select-Object -First 1
    if ($null -eq $monitor) { throw "No connected monitor has the id $Id" }
    if (-not $monitor.Active -or $monitor.Gdi -eq '') { throw "$($monitor.Name) is off" }
    $monitor
}

# CDS_TEST when only asking Windows, otherwise the flags the change uses
function Get-ChangeFlags([bool] $Validate, [uint32] $Flags) {
    if ($Validate) { return [DisplayConfig]::CDS_TEST }
    $Flags
}

function Send-Mode([string] $Gdi, $Mode, [uint32] $Flags, [string] $What) {
    $result = [DisplayConfig]::ChangeSettings($Gdi, $Mode, $Flags)
    if ($result -ne 0) { throw "Windows couldn't set $What (code $result)" }
}

# Resolution and refresh rate, until keep saves them or revert puts the saved ones back
function Set-Mode($Monitor, [string] $Value, [bool] $Validate) {
    if ($Value -notmatch '^(\d+)x(\d+)@(\d+)$') { throw "mode needs WIDTHxHEIGHT@RATE, such as 2560x1440@144, not '$Value'" }
    $width = [int]$Matches[1]
    $height = [int]$Matches[2]
    $rate = [int]$Matches[3]
    $entry = @((Read-Display $Monitor).modes | Where-Object { $_.width -eq $width -and $_.height -eq $height }) |
        Select-Object -First 1
    if ($null -eq $entry) { throw "$($Monitor.Name) has no ${width}x$height mode" }
    if ($entry.rates -notcontains $rate) { throw "$($Monitor.Name) has no $rate Hz at ${width}x$height" }
    $current = [DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS)
    $mode = [DisplayConfig]::Sized($current, [uint32]$width, [uint32]$height, [uint32]$rate)
    Send-Mode $Monitor.Gdi $mode (Get-ChangeFlags $Validate 0) "${width}x$height at $rate Hz on $($Monitor.Name)"
}

# Orientation, until keep or revert
function Set-Rotation($Monitor, [string] $Value, [bool] $Validate) {
    $orientations = @{ '0' = 0; '90' = 1; '180' = 2; '270' = 3 }
    if (-not $orientations.ContainsKey($Value)) { throw "rotate needs 0, 90, 180 or 270, not '$Value'" }
    $current = [DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS)
    $mode = [DisplayConfig]::Rotated($current, [uint32]$orientations[$Value])
    Send-Mode $Monitor.Gdi $mode (Get-ChangeFlags $Validate 0) "a rotation of $Value degrees on $($Monitor.Name)"
}

# Saves the monitor's current resolution, rate and orientation
function Save-Settings($Monitor, [bool] $Validate) {
    $mode = [DisplayConfig]::Whole([DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS))
    Send-Mode $Monitor.Gdi $mode (Get-ChangeFlags $Validate ([DisplayConfig]::CDS_UPDATEREGISTRY)) "the settings of $($Monitor.Name)"
}

# Puts back the monitor's saved resolution, rate and orientation
function Restore-Settings($Monitor, [bool] $Validate) {
    $mode = [DisplayConfig]::Whole([DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_REGISTRY_SETTINGS))
    Send-Mode $Monitor.Gdi $mode (Get-ChangeFlags $Validate 0) "the saved settings of $($Monitor.Name)"
}

function Set-Hdr($Monitor, [string] $Value, [bool] $Validate) {
    if ($Value -ne 'on' -and $Value -ne 'off') { throw "hdr needs on or off, not '$Value'" }
    $hdr = [DisplayConfig]::GetHdr($Monitor.Target.adapterId, $Monitor.Target.id)
    if (-not $hdr.Supported) { throw "$($Monitor.Name) doesn't support HDR" }
    if ($Validate) { return }
    $result = [DisplayConfig]::SetHdr($Monitor.Target.adapterId, $Monitor.Target.id, $Value -eq 'on')
    if ($result -ne 0) { throw "Windows couldn't turn HDR $Value on $($Monitor.Name) (code $result)" }
}

# Makes the monitor the main display: it moves to 0,0 and every other display moves by the same amount, all saved and
# applied together
function Set-Main($Monitor, [bool] $Validate) {
    $mainMode = [DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS)
    $moveX = $mainMode.positionX
    $moveY = $mainMode.positionY
    $sources = @(Read-Monitors | Where-Object { $_.Active -and $_.Gdi -ne '' } | ForEach-Object { $_.Gdi } |
        Sort-Object -Unique)
    foreach ($gdi in $sources) {
        $current = [DisplayConfig]::GetSettings($gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS)
        $mode = [DisplayConfig]::Moved($current, $current.positionX - $moveX, $current.positionY - $moveY)
        $flags = Get-ChangeFlags $Validate ([DisplayConfig]::CDS_UPDATEREGISTRY -bor [DisplayConfig]::CDS_NORESET)
        if ($gdi -eq $Monitor.Gdi) { $flags = $flags -bor [DisplayConfig]::CDS_SET_PRIMARY }
        Send-Mode $gdi $mode $flags "$($Monitor.Name) as the main display"
    }
    if ($Validate) { return }
    $result = [DisplayConfig]::ApplyPending()
    if ($result -ne 0) { throw "Windows couldn't make $($Monitor.Name) the main display (code $result)" }
}

# One of the commands in $changes, on the monitor its first argument names
function Invoke-Change([string] $Name, [string[]] $Arguments, [bool] $Validate) {
    if ($null -eq $Arguments) { $Arguments = @() }
    if ($Arguments.Count -lt 1 -or $Arguments[0] -eq '') { throw "$Name needs a monitor id" }
    $monitor = Find-Active $Arguments[0]
    $value = if ($Arguments.Count -gt 1) { $Arguments[1] } else { '' }
    switch ($Name) {
        'mode' { Set-Mode $monitor $value $Validate }
        'rotate' { Set-Rotation $monitor $value $Validate }
        'keep' { Save-Settings $monitor $Validate }
        'revert' { Restore-Settings $monitor $Validate }
        'hdr' { Set-Hdr $monitor $value $Validate }
        'main' { Set-Main $monitor $Validate }
    }
}

function Get-Layout([string[]] $Arguments, [string] $Name) {
    if ($null -eq $Arguments -or $Arguments.Count -eq 0 -or $Arguments[0] -eq '') {
        throw "$Name needs a layout: extend, clone, only:ID, only:main or custom:ID,ID"
    }
    $Arguments[0]
}
```

Replace the `try` block at the bottom with:

```powershell
try {
    Add-Type -TypeDefinition $displayConfig
    $arguments = if ($null -eq $Rest) { @() } else { @($Rest) }
    if ($Command -eq 'set') {
        Invoke-Layout (Get-Layout $arguments 'set') $false
    }
    elseif ($Command -eq 'check') {
        if ($arguments.Count -gt 0 -and $changes -contains $arguments[0]) {
            Invoke-Change $arguments[0] @($arguments | Select-Object -Skip 1) $true
        }
        else {
            Invoke-Layout (Get-Layout $arguments 'check') $true
        }
    }
    elseif ($Command -ne 'list') {
        Invoke-Change $Command $arguments $false
    }
    Get-State | ConvertTo-Json -Depth 8 -Compress
    exit 0
}
```

(the `catch` block stays). Remove the now unused `$Layout` parameter references. Update `.DESCRIPTION` to list the new commands, one line each, in the style of the existing ones:

```
    mode ID WxH@RATE       Sets a monitor's resolution and refresh rate until keep or revert.
    rotate ID DEGREES      Turns a monitor to 0, 90, 180 or 270 degrees until keep or revert.
    keep ID                Saves the monitor's current resolution, refresh rate and orientation.
    revert ID              Puts back the monitor's saved resolution, refresh rate and orientation.
    hdr ID on|off          Turns HDR on or off on a monitor that supports it.
    main ID                Makes the monitor the main display.
    check COMMAND ...      Asks Windows whether a layout or one of the changes above would work, without changing anything.
```

- [ ] **Step 5: Run the tests**

Run: `node --test .tests/*.test.js`
Expected: PASS, every test. The earlier `set and check need a layout` test still passes (`set` alone gives `set needs a layout...`). If `check mode` on the second resolution fails with a DISP_CHANGE code, report it with the mode it tried rather than changing the test.
Confirm `displays.ps1` is still pure ASCII (the command in Task 2, Step 5).

- [ ] **Step 6: Commit**

Message: `Helper: mode, rotate, keep, revert, hdr and main, each with a check that changes nothing`, then the two trailer lines.

---

### Task 4: The shared state runs every job and owns the pending change

**Files:**
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\DisplaysState.qml`

**Interfaces:**
- Consumes: `Logic.parseState`, `Logic.errorText`, `Logic.switchError`, `Logic.label`, `Logic.pendingState`, `Logic.KEEP_SECONDS` (Task 1); the helper's commands (Task 3).
- Produces (properties and functions `Displays.qml` uses in Tasks 5 and 6):
  - `state`, `error`, `busy` as before; `switchRunning` (true while a job other than `list` runs).
  - `pending`: `{ id, label, deadline }` or `null`; `countdown`: `Logic.pendingState(pending, now)`.
  - `openSections`: an object of monitor id to bool; `setSectionOpen(id: string, open: bool)`.
  - `refresh()`, `apply(layout: string)` as before (`apply` does nothing while a change is pending).
  - `setMode(id: string, width: int, height: int, rate: int, label: string)`, `setRotation(id: string, degrees: int, label: string)`: run `mode`/`rotate`, and on success set `pending`.
  - `setHdr(id: string, on: bool, name: string)`, `makeMain(id: string, name: string)`: run `hdr`/`main`.
  - `keep()`, `revert()`.

- [ ] **Step 1: Replace the file**

Write `DisplaysState.qml` as:

```qml
pragma Singleton

import QtQuick
import Yasb
import "displays-logic.js" as Logic

// The display state every Displays widget shows, and the one helper run that reads and changes it. A singleton, so
// the widgets on every bar share one state, one helper, and one pending change with its countdown, which outlast a
// popup closing or a bar being rebuilt
QtObject {
    id: displays

    // The last state the helper read: { layout, monitors }, or null before the first one
    property var state: null
    // A short line for the popup after a run failed, "" after one that worked
    property string error: ""
    readonly property bool busy: runner.running
    // The running (or last) job: its helper arguments, the popup's line if it fails, and for a resolution, refresh
    // rate or rotation change the words that name it while it waits for Keep
    property var job: ({ args: [], fail: "", pendingLabel: "" })
    // The job that runs once the helper is free, or null; a newer one replaces it
    property var queued: null
    // True while the helper changes something (a layout or a setting), not while it only reads
    readonly property bool switchRunning: runner.running && job.args.length > 0 && job.args[0] !== "list"
    // A change waiting for Keep: { id, label, deadline }, or null
    property var pending: null
    // The time, kept current each second while a change is pending, for the countdown
    property double now: Date.now()
    readonly property var countdown: Logic.pendingState(pending, now)
    // Each monitor card's Display settings section, open or closed, by monitor id, for as long as YASB runs
    property var openSections: ({})

    // Windows PowerShell by its full path, so a program named powershell.exe elsewhere on PATH is never run
    readonly property string powershell: (Environment.value("SystemRoot") || "C:\\Windows")
        + "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe"
    readonly property string script: decodeURIComponent(String(Qt.resolvedUrl("displays.ps1"))
        .replace(/^file:\/\/\//, "")).replace(/\//g, "\\")

    function makeJob(args: var, fail: string, pendingLabel: string): var {
        return { args: args, fail: fail, pendingLabel: pendingLabel }
    }

    function start(next: var) {
        job = next
        runner.command = [powershell, "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", script]
            .concat(next.args)
        runner.run()
    }

    // Runs a job now, or once the helper is free
    function run(next: var) {
        if (runner.running) {
            queued = next
            return
        }
        start(next)
    }

    // Reads the state again, once the helper is free
    function refresh() {
        if (runner.running) {
            if (queued === null)
                queued = makeJob(["list"], "", "")
            return
        }
        start(makeJob(["list"], "", ""))
    }

    // Switches to a layout: extend, clone, only:ID, only:main or custom:ID,ID,...
    function apply(layout: string) {
        if (layout === "" || pending !== null)
            return
        run(makeJob(["set", layout], Logic.switchError(state, layout), ""))
    }

    // Resolution and refresh rate, until Keep; label names it, such as "2560 × 1440 at 144 Hz"
    function setMode(id: string, width: int, height: int, rate: int, label: string) {
        if (pending === null)
            run(makeJob(["mode", id, width + "x" + height + "@" + rate], Logic.settingError(label), label))
    }

    // Orientation in degrees, until Keep; label names it, such as "Portrait"
    function setRotation(id: string, degrees: int, label: string) {
        if (pending === null)
            run(makeJob(["rotate", id, String(degrees)], Logic.settingError(label), label))
    }

    // name is the monitor's name, for the error line
    function setHdr(id: string, on: bool, name: string) {
        if (pending === null)
            run(makeJob(["hdr", id, on ? "on" : "off"],
                on ? qsTr("Windows couldn't turn HDR on for %1").arg(name)
                   : qsTr("Windows couldn't turn HDR off for %1").arg(name), ""))
    }

    function makeMain(id: string, name: string) {
        if (pending === null)
            run(makeJob(["main", id], qsTr("Windows couldn't make %1 the main display").arg(name), ""))
    }

    // Saves the pending change
    function keep() {
        if (pending === null)
            return
        const id = pending.id
        pending = null
        run(makeJob(["keep", id], qsTr("Windows couldn't save the display settings"), ""))
    }

    // Puts back what was saved before the pending change
    function revert() {
        if (pending === null)
            return
        const id = pending.id
        pending = null
        run(makeJob(["revert", id], qsTr("Windows couldn't put back the saved display settings"), ""))
    }

    function setSectionOpen(id: string, open: bool) {
        const sections = Object.assign({}, openSections)
        sections[id] = open
        openSections = sections
    }

    function next() {
        const waiting = queued
        queued = null
        if (waiting !== null)
            start(waiting)
    }

    property Process helper: Process {
        id: runner

        shell: false
        timeout: 15000
        encoding: "utf-8"
        onFinished: {
            const done = displays.job
            const parsed = Logic.parseState(runner.output)
            if (parsed.ok) {
                displays.state = parsed.state
                displays.error = ""
                if (done.pendingLabel !== "")
                    displays.pending = { id: done.args[1], label: done.pendingLabel,
                        deadline: Date.now() + Logic.KEEP_SECONDS * 1000 }
            } else {
                displays.error = qsTr("Couldn't read the displays")
                console.warn("Displays: " + parsed.error)
            }
            displays.next()
        }
        onFailed: reason => {
            const done = displays.job
            console.warn("Displays: " + Logic.errorText(runner.errorOutput, reason))
            if (done.args.length > 0 && done.args[0] !== "list") {
                displays.error = done.fail
                // Read again, so the popup shows what's really on
                if (displays.queued === null)
                    displays.queued = displays.makeJob(["list"], "", "")
            } else {
                displays.error = qsTr("Couldn't read the displays")
            }
            displays.next()
        }
    }

    // Counts down a pending change each second, and puts it back when time runs out
    property Timer ticker: Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: displays.pending !== null
        onTriggered: {
            displays.now = Date.now()
            if (displays.countdown.expired)
                displays.revert()
        }
    }

    // A switch adds or removes screens, and so does plugging a monitor in or out
    property Connections screens: Connections {
        target: Qt.application
        function onScreensChanged() {
            displays.refresh()
        }
    }

    Component.onCompleted: refresh()
}
```

- [ ] **Step 2: Compile**

Run the compile check from the Global Constraints.
Expected: `OK: 3 QML file(s), compiled against YASB` (Displays.qml still compiles; it doesn't use `switching`). If `Displays.qml` referenced `DisplaysState.switching`, the check names it: replace it with `DisplaysState.switchRunning`.

- [ ] **Step 3: Run the tests**

Run: `node --test .tests/*.test.js`
Expected: PASS (nothing in the logic or helper changed).

- [ ] **Step 4: Commit**

Message: `State: one job queue for reads, layouts and settings; the pending change and its countdown`, then the two trailer lines.

---

### Task 5: The drawn bar icon and the section component

**Files:**
- Create: `C:\Users\simsrw73\projects\yasb-addons-displays\LayoutIcon.qml`
- Create: `C:\Users\simsrw73\projects\yasb-addons-displays\DisplaysSection.qml`
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\qmldir`
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\Displays.qml`

**Interfaces:**
- Consumes: `Logic.iconFor`, `Logic.iconShape` (Task 1), `DisplaysState.error`.
- Produces: `LayoutIcon { shape: string; color: color; size: real }`; `DisplaysSection { title: string; open: bool; textColor; hoverColor; font; iconFont; chevronClosed: string; chevronOpen: string; signal toggled() }` with its content as children; `Settings.icons` gains `chevronClosed` (`"\ue76c"`) and `chevronOpen` (`"\ue70d"`); `Settings.warningColor`.

- [ ] **Step 1: Write `LayoutIcon.qml`**

```qml
import QtQuick
import QtQuick.Shapes

// The bar's drawing of a layout, in Fluent's thin outline style: drawn in a 24-unit box and scaled to size. "extend"
// is two monitors, one behind and up-right of the other; "clone" two side by side showing the same picture; "single"
// one monitor; "other" one monitor with a question mark
Item {
    id: icon

    property string shape: "other"
    property color color
    property real size: 16

    readonly property var outlines: ({
        extend: "M7 7.5V5.5A1 1 0 0 1 8 4.5H20A1 1 0 0 1 21 5.5V13.5A1 1 0 0 1 20 14.5H18"
            + "M4 8H16A1 1 0 0 1 17 9V16.5A1 1 0 0 1 16 17.5H4A1 1 0 0 1 3 16.5V9A1 1 0 0 1 4 8Z"
            + "M10 17.5V20M7 20H13",
        clone: "M2.5 6H10A1 1 0 0 1 11 7V12.5A1 1 0 0 1 10 13.5H2.5A1 1 0 0 1 1.5 12.5V7A1 1 0 0 1 2.5 6Z"
            + "M14 6H21.5A1 1 0 0 1 22.5 7V12.5A1 1 0 0 1 21.5 13.5H14A1 1 0 0 1 13 12.5V7A1 1 0 0 1 14 6Z"
            + "M6.25 13.5V16.5M4.5 16.5H8M17.75 13.5V16.5M16 16.5H19.5",
        single: "M4 4.5H20A1 1 0 0 1 21 5.5V15.5A1 1 0 0 1 20 16.5H4A1 1 0 0 1 3 15.5V5.5A1 1 0 0 1 4 4.5Z"
            + "M12 16.5V19.5M8.5 19.5H15.5",
        other: "M4 4.5H20A1 1 0 0 1 21 5.5V15.5A1 1 0 0 1 20 16.5H4A1 1 0 0 1 3 15.5V5.5A1 1 0 0 1 4 4.5Z"
            + "M12 16.5V19.5M8.5 19.5H15.5"
            + "M10.25 8.5A1.75 1.75 0 1 1 12.75 10.1C12.25 10.35 12 10.7 12 11.25V11.5",
    })
    readonly property var fills: ({
        extend: "",
        clone: "M3.75 8.25H8.75V11.25H3.75Z M15.25 8.25H20.25V11.25H15.25Z",
        single: "",
        other: "M11.45 13.6A0.55 0.55 0 1 0 12.55 13.6A0.55 0.55 0 1 0 11.45 13.6Z",
    })

    implicitWidth: size
    implicitHeight: size

    Shape {
        width: 24
        height: 24
        scale: icon.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: icon.color
            strokeWidth: 1.5
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathSvg {
                path: icon.outlines[icon.shape] ?? icon.outlines.other
            }
        }

        ShapePath {
            strokeColor: "transparent"
            strokeWidth: 0
            fillColor: icon.color

            PathSvg {
                path: icon.fills[icon.shape] ?? ""
            }
        }
    }
}
```

- [ ] **Step 2: Write `DisplaysSection.qml`**

```qml
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

// A part of a popup that opens and closes under a header row with a chevron. Its children are the content. The
// caller binds open and changes it in toggled(); colors, fonts and chevron glyphs come from the widget's settings.
// Each addon carries its own copy of this file
ColumnLayout {
    id: section

    property string title
    property bool open: false
    property color textColor
    property color hoverColor
    property font font
    property font iconFont
    property string chevronClosed
    property string chevronOpen
    property int duration: 150
    default property alias content: body.data

    signal toggled()

    spacing: 0

    Rectangle {
        id: header

        Layout.fillWidth: true
        implicitHeight: 28
        radius: 4
        color: headerArea.containsMouse || header.activeFocus ? section.hoverColor : "transparent"
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: section.title
        Accessible.onPressAction: section.toggled()
        Keys.onReturnPressed: section.toggled()
        Keys.onSpacePressed: section.toggled()

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            spacing: 6

            Text {
                text: section.open ? section.chevronOpen : section.chevronClosed
                textFormat: Text.PlainText
                color: section.textColor
                font.family: section.iconFont.family
                font.weight: section.iconFont.weight
                font.variableAxes: section.iconFont.variableAxes
                font.pixelSize: 10
            }

            Text {
                Layout.fillWidth: true
                text: section.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: section.textColor
                font: section.font
            }
        }

        MouseArea {
            id: headerArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: section.toggled()
        }
    }

    // Clips the content while it opens and closes; closed, it takes no room and its controls leave the tab order
    Item {
        id: holder

        Layout.fillWidth: true
        implicitHeight: section.open ? body.implicitHeight : 0
        clip: true
        visible: implicitHeight > 0

        Behavior on implicitHeight {
            NumberAnimation {
                duration: section.duration
                easing.type: Easing.OutCubic
            }
        }

        ColumnLayout {
            id: body

            width: parent.width
            spacing: 6
        }
    }
}
```

- [ ] **Step 3: List them in `qmldir`**

`qmldir` becomes:

```
singleton DisplaysState 1.0 DisplaysState.qml
Displays 1.0 Displays.qml
DisplaysTooltip 1.0 DisplaysTooltip.qml
DisplaysSection 1.0 DisplaysSection.qml
LayoutIcon 1.0 LayoutIcon.qml
```

- [ ] **Step 4: Draw the bar icon in `Displays.qml`**

In `component Icons`, add two properties after `contrast`:

```qml
        property string chevronClosed
        property string chevronOpen
```

In `Settings`, add after `textColor`:

```qml
        // The bar icon's color while an error shows
        property color warningColor: theme.colors.warning
```

and change the `icons` block to (the layout glyphs empty, so the icon is drawn; a wrapper that sets a glyph gets the glyph):

```qml
        // The bar's layout icons are drawn (LayoutIcon.qml) while these four are ""; set a glyph to use it instead
        readonly property Icons icons: Icons {
            extend: ""
            clone: ""
            single: ""
            unknown: ""
            swap: "\ue8ab"
            brightness: "\ue706"
            contrast: "\ue793"
            chevronClosed: "\ue76c"
            chevronOpen: "\ue70d"
        }
```

Add these properties after `readonly property var swap: ...`:

```qml
    readonly property string glyph: Logic.iconFor(displayState, settings.icons, DisplaysState.error)
    readonly property color iconColor: DisplaysState.error !== "" ? settings.warningColor : settings.textColor
```

Replace `implicitWidth: icon.implicitWidth` and `implicitHeight: icon.implicitHeight` with:

```qml
    implicitWidth: glyph !== "" ? icon.implicitWidth : drawn.implicitWidth
    // The icon font's line height either way, so the bar keeps its height whichever icon shows
    implicitHeight: icon.implicitHeight
```

Replace the `Text { id: icon ... }` block with:

```qml
    Text {
        id: icon

        anchors.centerIn: parent
        visible: root.glyph !== ""
        text: root.glyph
        textFormat: Text.PlainText
        color: root.iconColor
        font.family: root.settings.iconFont.family
        font.weight: root.settings.iconFont.weight
        font.variableAxes: root.settings.iconFont.variableAxes
        font.pixelSize: root.settings.iconSize
    }

    LayoutIcon {
        id: drawn

        anchors.centerIn: parent
        visible: root.glyph === ""
        shape: Logic.iconShape(root.displayState, DisplaysState.error)
        color: root.iconColor
        size: root.settings.iconSize
    }
```

- [ ] **Step 5: Compile and check the icons**

Run the compile check. Expected: `OK: 5 QML file(s), compiled against YASB`.
Search the three QML files for raw private-use characters: `python -c "import re,glob; [print(f, len(re.findall('[\ue000-\uf8ff]', open(f, encoding='utf-8').read()))) for f in glob.glob(r'C:\Users\simsrw73\projects\yasb-addons-displays\*.qml')]"` prints 0 for each.
Run `node --test .tests/*.test.js`: PASS.

- [ ] **Step 6: Commit**

Message: `The bar's layout icons are drawn; a collapsible section component`, then the two trailer lines.

---

### Task 6: Display settings in each monitor card, with Keep or Revert

**Files:**
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\Displays.qml`

**Interfaces:**
- Consumes: Task 1's `modeTable`, `rateLabel`, `rateFor`, `modeLabel`, `orientations`, `orientationLabel`, `controlsFor`; Task 4's `DisplaysState` members; Task 5's `DisplaysSection`.
- Produces: the finished widget.

- [ ] **Step 1: Block layouts while a change waits, and open for one**

Change `choose` and `swapLayouts` so a pending change blocks them:

```qml
    function choose(layout: string) {
        if (!DisplaysState.switchRunning && DisplaysState.pending === null && layout !== currentLayout)
            DisplaysState.apply(layout)
    }

    function swapLayouts() {
        if (!DisplaysState.switchRunning && DisplaysState.pending === null)
            DisplaysState.apply(swap.layout)
    }
```

Add after `swapLayouts`:

```qml
    // The main display sits at 0,0 in Windows' desktop, so this is the bar on the main display
    readonly property bool onMainScreen: root.Screen.virtualX === 0 && root.Screen.virtualY === 0

    // A change waiting for Keep opens the popup on the main display's bar, so Keep and Revert are in front of the user,
    // even when the change closed the popup or rebuilt the bar
    function showPending() {
        if (DisplaysState.pending === null || !onMainScreen || popup.visible || !root.Window.window?.visible)
            return
        placePopup()
        popup.open()
    }

    Connections {
        target: DisplaysState
        function onPendingChanged() { root.showPending() }
    }
```

Change `Component.onDestruction: popup.hide()` to stay, and add after it:

```qml
    Component.onCompleted: Qt.callLater(root.showPending)
```

In the existing `Connections { target: root.Window.window ... }`, change `onVisibleChanged` to:

```qml
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
            else
                Qt.callLater(root.showPending)
        }
```

In `BackdropPopup { id: popup ... }`, add after `theme: root.theme`:

```qml
        // Stays open while a change waits for Keep, so a click elsewhere doesn't hide the countdown
        pinned: DisplaysState.pending !== null
```

In the tile delegate, change the `MouseArea`'s `enabled` to `!DisplaysState.switchRunning && DisplaysState.pending === null`, and the tile's `opacity` to `(DisplaysState.switchRunning || DisplaysState.pending !== null) && !current ? 0.6 : 1`. In the monitor `Switch`, change `enabled` to `!DisplaysState.switchRunning && DisplaysState.pending === null && !(card.modelData.active && root.activeCount <= 1)`.

- [ ] **Step 2: Add the label component**

After `component SectionLabel`, add:

```qml
    // The name of a setting in a monitor card's Display settings
    component SettingName: Text {
        Layout.preferredWidth: 104
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.settings.popupSecondaryTextColor
        font: root.settings.popupFont
    }
```

- [ ] **Step 3: Add the section and the Keep strip to each card**

In the monitor card's `ColumnLayout { id: cardContent ... }`, after the brightness `Repeater { model: screenLevels.displays ... }`, add:

```qml
                            // Resolution, refresh rate, HDR, orientation and the main display, for a monitor that's on
                            DisplaysSection {
                                id: settingsSection

                                readonly property var display: card.modelData.display
                                readonly property var controls: Logic.controlsFor(card.modelData)
                                readonly property bool waiting: DisplaysState.pending !== null
                                    && DisplaysState.pending.id === card.modelData.id
                                readonly property var table: Logic.modeTable(display)
                                readonly property int resolutionIndex: table.findIndex(entry =>
                                    entry.width === display?.width && entry.height === display?.height)
                                readonly property var resolution: resolutionIndex >= 0 ? table[resolutionIndex] : null
                                readonly property var rates: resolution ? resolution.rates : []

                                Layout.fillWidth: true
                                Layout.topMargin: 6
                                visible: controls.settings && !waiting
                                enabled: !DisplaysState.switchRunning && DisplaysState.pending === null
                                title: qsTr("Display settings")
                                open: DisplaysState.openSections[card.modelData.id] === true
                                textColor: root.settings.popupTextColor
                                hoverColor: root.settings.popupHoverColor
                                font: root.settings.popupFont
                                iconFont: root.settings.popupIconFont
                                chevronClosed: root.settings.icons.chevronClosed
                                chevronOpen: root.settings.icons.chevronOpen
                                onToggled: DisplaysState.setSectionOpen(card.modelData.id, !open)

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    SettingName {
                                        text: qsTr("Resolution")
                                    }

                                    ComboBox {
                                        id: resolutionBox

                                        Layout.fillWidth: true
                                        popup.popupType: Popup.Window
                                        font: root.settings.popupFont
                                        model: settingsSection.table
                                        textRole: "label"
                                        currentIndex: settingsSection.resolutionIndex
                                        Accessible.name: qsTr("Resolution of %1").arg(card.modelData.name)
                                        onActivated: index => {
                                            const entry = settingsSection.table[index]
                                            const rate = Logic.rateFor(entry, settingsSection.display.rate)
                                            if (entry.width !== settingsSection.display.width
                                                    || entry.height !== settingsSection.display.height)
                                                DisplaysState.setMode(card.modelData.id, entry.width, entry.height, rate,
                                                    Logic.modeLabel(entry.width, entry.height, rate, entry.rates))
                                            // The state the helper reads back decides, not the click
                                            resolutionBox.currentIndex = Qt.binding(() => settingsSection.resolutionIndex)
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    SettingName {
                                        text: qsTr("Refresh rate")
                                    }

                                    ComboBox {
                                        id: rateBox

                                        Layout.fillWidth: true
                                        popup.popupType: Popup.Window
                                        font: root.settings.popupFont
                                        model: settingsSection.rates.map(rate => Logic.rateLabel(rate, settingsSection.rates))
                                        currentIndex: settingsSection.rates.indexOf(settingsSection.display?.rate ?? 0)
                                        Accessible.name: qsTr("Refresh rate of %1").arg(card.modelData.name)
                                        onActivated: index => {
                                            const rate = settingsSection.rates[index]
                                            const display = settingsSection.display
                                            if (rate !== display.rate)
                                                DisplaysState.setMode(card.modelData.id, display.width, display.height, rate,
                                                    Logic.modeLabel(display.width, display.height, rate, settingsSection.rates))
                                            rateBox.currentIndex = Qt.binding(() =>
                                                settingsSection.rates.indexOf(settingsSection.display?.rate ?? 0))
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    visible: settingsSection.controls.hdr
                                    spacing: 8

                                    SettingName {
                                        Layout.fillWidth: true
                                        text: qsTr("HDR")
                                    }

                                    Switch {
                                        id: hdrSwitch

                                        checked: settingsSection.display?.hdrOn === true
                                        Accessible.name: qsTr("HDR on %1").arg(card.modelData.name)
                                        onToggled: {
                                            DisplaysState.setHdr(card.modelData.id, hdrSwitch.checked, card.modelData.name)
                                            hdrSwitch.checked = Qt.binding(() => settingsSection.display?.hdrOn === true)
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    SettingName {
                                        text: qsTr("Orientation")
                                    }

                                    ComboBox {
                                        id: orientationBox

                                        readonly property var choices: Logic.orientations()

                                        Layout.fillWidth: true
                                        popup.popupType: Popup.Window
                                        font: root.settings.popupFont
                                        model: choices
                                        textRole: "label"
                                        currentIndex: choices.findIndex(choice =>
                                            choice.value === (settingsSection.display?.rotation ?? 0))
                                        Accessible.name: qsTr("Orientation of %1").arg(card.modelData.name)
                                        onActivated: index => {
                                            const choice = orientationBox.choices[index]
                                            if (choice.value !== settingsSection.display.rotation)
                                                DisplaysState.setRotation(card.modelData.id, choice.value, choice.label)
                                            orientationBox.currentIndex = Qt.binding(() => orientationBox.choices.findIndex(
                                                entry => entry.value === (settingsSection.display?.rotation ?? 0)))
                                        }
                                    }
                                }

                                Button {
                                    Layout.alignment: Qt.AlignRight
                                    visible: settingsSection.controls.makeMain
                                    text: qsTr("Make main display")
                                    font: root.settings.popupFont
                                    onClicked: DisplaysState.makeMain(card.modelData.id, card.modelData.name)
                                }
                            }

                            // In place of the section while this monitor's change waits: Keep, or Revert counting down
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.topMargin: 6
                                visible: settingsSection.waiting
                                spacing: 6

                                Text {
                                    Layout.fillWidth: true
                                    text: qsTr("Keep these display settings?")
                                    textFormat: Text.PlainText
                                    wrapMode: Text.Wrap
                                    color: root.settings.popupTextColor
                                    font: root.settings.popupNameFont
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: DisplaysState.pending?.label ?? ""
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: root.settings.popupSecondaryTextColor
                                    font: root.settings.popupSmallFont
                                }

                                RowLayout {
                                    Layout.alignment: Qt.AlignRight
                                    spacing: 8

                                    Button {
                                        text: qsTr("Keep")
                                        highlighted: true
                                        font: root.settings.popupFont
                                        onClicked: DisplaysState.keep()
                                    }

                                    Button {
                                        text: qsTr("Revert (%1)").arg(DisplaysState.countdown.seconds)
                                        font: root.settings.popupFont
                                        onClicked: DisplaysState.revert()
                                    }
                                }
                            }
```

- [ ] **Step 4: Compile and check**

Run the compile check. Expected: `OK: 5 QML file(s), compiled against YASB`. Search for raw private-use characters as in Task 5. Run `node --test .tests/*.test.js`: PASS.

- [ ] **Step 5: Load it in YASB without changing anything**

Sync Catelier's copy and reload, then read the log. Don't click anything:

```
pwsh -NoProfile -File C:\Users\simsrw73\projects\catelier\tools\sync-displays.ps1
yasbc reload
```

Then read the lines `catelier\yasb.log` gained after the reload. Expected: no line naming `Displays`, `DisplaysState`, `DisplaysSection` or `LayoutIcon`. (The ICC profile warnings `Invalid curv table` and `fromIccProfile: Invalid rTRC` are old and unrelated.) Report any QML error with its line.

- [ ] **Step 6: Commit**

In the addon repository, message: `Popup: display settings in each monitor card, with Keep or Revert for the changes that can blank a screen`, then the two trailer lines. Don't commit Catelier yet; Task 7 does.

---

### Task 7: Docs, Catelier's copy, and the live checks

**Files:**
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\README.md`
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\.github\yasb-addons-about.md`
- Modify: `C:\Users\simsrw73\projects\yasb-addons-displays\manifest.json` (`version` 2, `released` the day of the commit)
- Catelier: `catelier/widgets/avodahrwx.displays/` (synced)

- [ ] **Step 1: README**

In `README.md`, change the first paragraph's second sentence to: `A left click opens a popup where you switch between Extended, Mirrored and one monitor alone, as Win+P does, and set each monitor's brightness, contrast, resolution, refresh rate, HDR and orientation.`

In the Use section, replace the `**Monitors**` line with:

```markdown
  - **Monitors** has a card for each connected monitor, with brightness and contrast sliders when the monitor supports them, and its Display settings (see below). With three or more monitors, each card also has a switch, so you can turn on any combination of monitors.
```

Add this section after "Pick the right click's layouts":

```markdown
## Display settings

Each monitor that's on has a **Display settings** section in its card. Click its title to open it; the popup remembers which are open until YASB restarts.

- **Resolution** lists the monitor's resolutions, largest first. The monitor's own is marked recommended.
- **Refresh rate** lists the rates the monitor offers at its resolution. A new resolution keeps your rate when it offers it, and otherwise takes the highest.
- **HDR** turns HDR on or off. It shows only on monitors that support HDR.
- **Orientation** turns the monitor to portrait or back.
- **Make main display** shows on every monitor that isn't the main display.

After a change to the resolution, refresh rate or orientation, the card asks **Keep these display settings?** Click **Keep** to save the change. Click **Revert**, or wait 15 seconds, to put back what you had. If the change closed the popup, it opens again on your main display. HDR and the main display change at once.

In Mirrored, the monitors share one picture, so a resolution or refresh rate change on one card changes them all.
```

In "How it works", after the first paragraph's first sentence, add: `It also changes a monitor's resolution, refresh rate and orientation through Windows' display settings call, and HDR through the display configuration API. A resolution, refresh rate or orientation change isn't saved until you keep it, so if YASB closes while it waits, Windows goes back to your saved settings the next time you sign in.`

Check the file: `python -c "s=open(r'C:\Users\simsrw73\projects\yasb-addons-displays\README.md',encoding='utf-8').read(); print(s.count(chr(0x2013))+s.count(chr(0x2014)))"` prints 0.

- [ ] **Step 2: About text**

In `.github/yasb-addons-about.md`, in the first paragraph change `and set each monitor's brightness and contrast` to `and set each monitor's brightness, contrast, resolution, refresh rate, HDR and orientation`. In the "What it runs" paragraph, after `to read and switch the layout,` add ` changes resolution, refresh rate, orientation, HDR and the main display,`. Run the same dash check on it: 0.

- [ ] **Step 3: Manifest**

In `manifest.json`, set `"version": 2` and `"released"` to the commit's date (`2026-12-05` if committed today). Keep every other field.

- [ ] **Step 4: Run everything**

In the addon repository: `node --test .tests/*.test.js` (PASS) and the compile check (`OK: 5 QML file(s)`).

- [ ] **Step 5: Commit the addon**

Message: `Docs: display settings, Keep or Revert; version 2`, then the two trailer lines.

- [ ] **Step 6: Sync and commit Catelier**

```
pwsh -NoProfile -File C:\Users\simsrw73\projects\catelier\tools\sync-displays.ps1
```

From `C:\Users\simsrw73\projects\catelier`: `node --test tests/*.test.js` (PASS; the copy test sees 9 files now). `yasbc reload`, then read the new lines of `catelier\yasb.log` as in Task 6, Step 5. Stage only `catelier/widgets/avodahrwx.displays` and commit with the message `Displays copy synced: display settings, drawn icons, Keep or Revert`, then the two trailer lines.

- [ ] **Step 7: Hand over the live checks**

Stop here and report. The controller runs these with the user, one at a time, each only after the user says yes:

1. Look: the bar shows the drawn Extended icon; the popup's cards each have a closed **Display settings** section; opening one shows the Dell at 3840 × 2160 and 59.94 Hz, HDR off, Landscape, and "Make main display" only on the LG.
2. Dell refresh rate to 120 Hz, then **Keep**. Settings > Display shows 120 Hz after a sign-out.
3. Dell resolution to 2560 × 1440, then wait: it reverts after 15 seconds.
4. LG orientation to Portrait, then **Revert**.
5. HDR on the LG, then off.
6. **Make main display** on the LG, then on the Dell.
