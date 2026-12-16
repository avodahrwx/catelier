# Catelier for YASB 3 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild Catelier for YASB 3 as a config folder made of a Catppuccin theme (Purrlescence), a pill layout (Taboret), copies of YASB's widgets, and three widgets of our own (Komorebi, GlazeWM, Drives), each publishable as a yasb-addons addon.

**Architecture:** The repo's `catelier\` folder is a complete YASB 3 config folder, and the live bar runs from it through a junction. Logic that can be tested on its own (palettes, theme roles, visibility rules, drive parsing and thresholds) lives in plain `.js` files that both QML and Node load; Node's built-in test runner tests them. QML files are compiled against YASB's own types with the yasb skill's `check.py`, the theme is created for real by a small Python probe, and everything else is checked on the running bar.

**Tech Stack:** YASB 3.0.0 (QML, Qt 6, Python 3.15), Node 24 (`node --test`), Windows PowerShell 5.1, LibreHardwareMonitor's web server (optional).

**Spec:** `docs/specs/2026-12-02-yasb3-design.md`. Read it before starting.

## Global Constraints

- YASB: 3.0.0 dev-6475c963, installed in `C:\Program Files\YASB`. Compile checks run against a source checkout of the same commit in `~\projects\yasb` with its packages in `~\projects\yasb\.venv` (Task 2).
- Addon ids: config `avodahrwx.catelier`, theme `avodahrwx.purrlescence`, layout `avodahrwx.taboret`, widgets `avodahrwx.komorebi`, `avodahrwx.glazewm`, `avodahrwx.drives`. The QML file of each is named after the part after the dot: `Purrlescence.qml`, `Taboret.qml`, `Komorebi.qml`, `Glazewm.qml`, `Drives.qml`.
- Repository URL in any file: `https://github.com/avodahrwx/catelier`.
- Settings defaults: `flavor: "auto"`, `darkFlavor: "mocha"`, `accent: "mauve"`, `translucency: "off"`, `radius: 8`, `density: "relaxed"`.
- Colors: no hex color anywhere in QML. The only hex values are Catppuccin's palettes in `Purrlescence.qml`. Widgets take colors from `theme.colors.*`, `theme.bar.*`, `theme.popup.*`, `theme.menu.*`, or Purrlescence's `theme["purrlescence"]` group with a fallback to a standard theme color.
- Icons: Segoe Fluent Icons, written as `"\uXXXX"` escape text. Never a raw character from U+E000 to U+F8FF; `check.py` reports them.
- Widgets that can hide expose `readonly property bool shown` and set `implicitWidth` to 0 while hidden. Taboret relies on both.
- The yasb skill's rules apply to every widget: `required property BarBase bar`, options in `component Settings`, `BackdropPopup` with `theme`, `font`, `anchor`, `backdropItem`, `enter` and `exit`, `placePopup()`, `Component.onDestruction: popup.hide()`, menus with `popupType: Popup.Window` and the close policy in rule 4, no id named after a property of the item it's used in, explicit `leftPadding`/`rightPadding`/`topPadding`/`bottomPadding`.
- Ask the user before starting, restarting or closing YASB.
- Commits are GPG-signed. Never bypass signing. If `git commit` fails with `gpg: signing failed: Timeout`, ask the user to run `! 'unlock' | gpg --clearsign | Out-Null`, then retry. Every commit message ends with:

  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot
  ```

- Ask the user before any push.
- Text that will be public under the user's name (README, manifests, addon About texts) goes through the humanizer skill before it's committed: no dashes, no bold labels on every item, no staged contrasts.

## File structure

```text
catelier/                                 the YASB config folder, and the config addon
  manifest.json                           config addon manifest
  config.yaml                             bars, layout, theme, and the widgets in each pill
  lib/CatelierTooltip.qml                 the tooltip every Catelier widget shows (source of truth)
  themes/catelier.qml                     the user's settings: wraps Purrlescence
  themes/avodahrwx.purrlescence/
    Purrlescence.qml                      the theme, with Catppuccin's palettes (one file, as yasb-addons requires)
    manifest.json
  layouts/avodahrwx.taboret/
    Taboret.qml                           the bar: places the pills
    PillSlot.qml                          one pill: a WidgetSlot on a rounded background
    manifest.json
  widgets/<Name>/<Name>.qml               copies of YASB's widgets with Catelier's options
  widgets/ClockDate/ClockDate.qml         a second Clock, for the date
  widgets/CatelierControls/CatelierControls.qml   amnweb's control center with Catelier's options
  widgets/amnweb.controlcenter/           amnweb's control center addon (MIT), vendored
  widgets/avodahrwx.komorebi/
    Komorebi.qml, LayoutGlyph.qml, CatelierTooltip.qml, komorebi-logic.js, manifest.json
  widgets/avodahrwx.glazewm/
    Glazewm.qml, CatelierTooltip.qml, glazewm-logic.js, manifest.json
  widgets/avodahrwx.drives/
    Drives.qml, DiskCard.qml, CatelierTooltip.qml, drives.ps1, drives-logic.js, manifest.json
tests/
  helpers/yasb.js                         finds the YASB checkout; runs check.py and the theme probe
  fixtures/lhm-data.json                  LibreHardwareMonitor data from a real PC, trimmed
  fixtures/windows-drives.json            drives.ps1 output from the same PC
  qml-compile.test.js                     compiles every QML file against YASB
  theme.test.js                           creates the theme for real and checks its values
  tooltip-copies.test.js
  komorebi-logic.test.js, glazewm-logic.test.js
  drives-logic.test.js, drives-script.test.js
tools/
  probe_theme.py                          creates Purrlescence with given settings, prints its values
  local.example.json                      where to find the YASB checkout and check.py, if not the defaults
  build-addons.ps1                        ZIPs for yasb-addons
docs/specs/, docs/plans/
docs/addons/                              the About text for each yasb-addons submission
images/, images/covers/                   screenshots, and square covers for yasb-addons
README.md, LICENSE, codebook.toml
```

The widgets' `.js` files are plain JavaScript with top-level `var` and `function` declarations, ending with
`if (typeof module !== "undefined") module.exports = { ... }`. QML imports them with `import "x.js" as X`, where
`module` is undefined, and Node's `require` loads them for the tests.

`CatelierTooltip.qml` exists once in `catelier/lib/` for the widget copies, and as a copy inside each custom widget's
folder, because an addon must hold every file it needs. `tests/tooltip-copies.test.js` keeps the copies identical.

---

### Task 1: Keep YASB 2 on a branch and clear `main`

**Files:**
- Delete from `main`: `styles.css`, `flavors/`, `config.yaml`, `install.ps1`, `build-gallery.ps1`, `docs/glazewm.md`, `images/ccal.png`, `images/ccpu.png`, `images/cctrl.png`, `images/catelier.png`, `images/desktop.png`
- Modify: `README.md` (temporary stub), `.gitignore`, `codebook.toml`
- Create: `catelier/` (empty folders are created by later tasks)

**Interfaces:**
- Produces: a `yasb2` branch and `yasb2-final` tag holding the YASB 2 version; a `main` with only `README.md`, `LICENSE`, `.gitattributes`, `.gitignore`, `codebook.toml` and `docs/`.

- [ ] **Step 1: Tag and branch the YASB 2 version**

```powershell
cd ~\projects\catelier
git status --short          # must be empty; commit or stash anything first
git tag -s yasb2-final -m "Last Catelier release for YASB 2"
git branch yasb2
```

Expected: no output from `git status --short`; the tag and branch exist (`git tag` lists `yasb2-final`, `git branch` lists `yasb2`).

- [ ] **Step 2: Point the YASB 2 README at `main`**

```powershell
git switch yasb2
```

Insert this paragraph after the first heading (`# Catelier`) in `README.md`:

```markdown
This branch is Catelier for YASB 2, and it no longer changes. For YASB 3, see the [main branch](https://github.com/avodahrwx/catelier).
```

```powershell
git add README.md
git commit -m "README: this branch is the YASB 2 version" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
git switch main
```

- [ ] **Step 3: Remove the YASB 2 files from `main`**

```powershell
git rm -r --quiet styles.css flavors config.yaml install.ps1 build-gallery.ps1 docs/glazewm.md images/ccal.png images/ccpu.png images/cctrl.png images/catelier.png images/desktop.png
```

Expected: `git status --short` lists those files as deleted (`D`).

- [ ] **Step 4: Replace README.md with a stub**

Overwrite `README.md` with:

```markdown
# Catelier

Catelier is being rebuilt for YASB 3. For YASB 2, use the [yasb2 branch](https://github.com/avodahrwx/catelier/tree/yasb2).
```

The full README comes in Task 15.

- [ ] **Step 5: Update .gitignore and the word list**

Overwrite `.gitignore` with:

```gitignore
*.bak
.claude/
dist/
node_modules/
# Written by YASB into the live config folder
catelier/yasb.log
catelier/.env
# Machine-specific paths for the tests
tools/local.json
```

Overwrite `codebook.toml` with:

```toml
words = ["Catelier", "Catppuccin", "Komorebi", "komorebic", "YASB", "yasbc", "Purrlescence", "Taboret", "GlazeWM", "frappe", "macchiato", "LibreHardwareMonitor"]
```

- [ ] **Step 6: Commit**

```powershell
git add -A
git commit -m "Start Catelier for YASB 3; YASB 2 lives on the yasb2 branch" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

- [ ] **Step 7: Ask the user, then push**

Ask the user to confirm pushing the tag and both branches. Then:

```powershell
git push origin yasb2 yasb2-final main
```

---

### Task 2: Test tooling

**Files:**
- Create: `tests/helpers/yasb.js`, `tests/qml-compile.test.js`, `tools/local.example.json`

**Interfaces:**
- Produces, from `tests/helpers/yasb.js`: `repo` (string, repo root), `config` (string, `<repo>/catelier`), `yasbSource` (string), `python` (string, the venv's python.exe), `checkPy` (string), `check(target: string): { ok: boolean, output: string }`, `runPython(args: string[]): { status: number, stdout: string, stderr: string }`.

- [ ] **Step 1: Set up the YASB source checkout**

```powershell
git clone https://github.com/amnweb/yasb ~\projects\yasb
cd ~\projects\yasb
git checkout 6475c963
uv venv --python 3.15 .venv
uv pip install --python .venv\Scripts\python.exe -e .
```

Expected: the last command ends without errors. `.venv\Scripts\python.exe -c "import PyQt6, core"` fails only on `core` (it lives in `src`); that's fine.

Check that `check.py` works against it, with one of YASB's own widgets:

```powershell
$check = Get-ChildItem ~\.config\claude\plugins\cache\yasb-skills\yasb\*\skills\yasb\scripts\check.py | Sort-Object FullName | Select-Object -Last 1
~\projects\yasb\.venv\Scripts\python.exe $check.FullName ~\projects\yasb\src\core\qml\Yasb\Widgets\Dnd --yasb ~\projects\yasb
```

Expected: `OK: 1 QML file(s), compiled against YASB`

- [ ] **Step 2: Write the helper**

Create `tests/helpers/yasb.js`:

```js
// Finds the YASB source checkout and the yasb skill's check.py, and runs them for the tests.
// Defaults: the checkout in ~/projects/yasb with its packages in .venv, and the newest check.py in the yasb plugin's
// cache. tools/local.json (see tools/local.example.json) can name others.
const fs = require("node:fs")
const os = require("node:os")
const path = require("node:path")
const { spawnSync } = require("node:child_process")

const repo = path.resolve(__dirname, "..", "..")
const config = path.join(repo, "catelier")
const localFile = path.join(repo, "tools", "local.json")
const local = fs.existsSync(localFile) ? JSON.parse(fs.readFileSync(localFile, "utf8")) : {}

const yasbSource = local.yasbSource ?? path.join(os.homedir(), "projects", "yasb")
const python = path.join(yasbSource, ".venv", "Scripts", "python.exe")

function findCheckPy() {
    if (local.checkPy)
        return local.checkPy
    const cache = path.join(os.homedir(), ".config", "claude", "plugins", "cache", "yasb-skills", "yasb")
    const versions = fs.existsSync(cache) ? fs.readdirSync(cache).sort() : []
    for (const version of versions.reverse()) {
        const file = path.join(cache, version, "skills", "yasb", "scripts", "check.py")
        if (fs.existsSync(file))
            return file
    }
    throw new Error(`check.py not found under ${cache}; set checkPy in tools/local.json`)
}

const checkPy = findCheckPy()

function runPython(args) {
    const result = spawnSync(python, args, { encoding: "utf8", timeout: 120000 })
    if (result.error)
        throw result.error
    return { status: result.status, stdout: result.stdout, stderr: result.stderr }
}

// Compiles every QML file in target (a folder or a file) against YASB's types, and checks its manifest
function check(target) {
    const result = runPython([checkPy, target, "--yasb", yasbSource])
    return { ok: result.status === 0, output: `${result.stdout}${result.stderr}`.trim() }
}

module.exports = { repo, config, yasbSource, python, checkPy, check, runPython }
```

Create `tools/local.example.json`:

```json
{
  "yasbSource": "C:/Users/you/projects/yasb",
  "checkPy": "C:/path/to/yasb-skills/skills/yasb/scripts/check.py"
}
```

- [ ] **Step 3: Write the compile test**

Create `tests/qml-compile.test.js`:

```js
// Compiles every QML file in the config folder against YASB's types. Each addon folder is checked on its own too,
// so its manifest and file names are checked.
const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const { config, check } = require("./helpers/yasb")

function addonFolders() {
    const folders = []
    for (const kind of ["themes", "layouts", "widgets"]) {
        const dir = path.join(config, kind)
        if (!fs.existsSync(dir))
            continue
        for (const name of fs.readdirSync(dir)) {
            const folder = path.join(dir, name)
            if (fs.statSync(folder).isDirectory())
                folders.push(folder)
        }
    }
    return folders
}

test("the config folder compiles", { skip: !fs.existsSync(config) }, () => {
    const result = check(config)
    assert.ok(result.ok, result.output)
})

for (const folder of addonFolders()) {
    test(`${path.relative(config, folder)} compiles and its manifest is valid`, () => {
        const result = check(folder)
        assert.ok(result.ok, result.output)
    })
}
```

- [ ] **Step 4: Run it**

Run: `node --test`
Expected: `# pass 0`, `# skipped 1` (no `catelier\` folder yet), `# fail 0`.

- [ ] **Step 5: Commit**

```powershell
git add tests tools
git commit -m "Tests: compile QML against YASB's types" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---
### Task 3: Purrlescence

**Files:**
- Create: `tools/probe_theme.py`
- Create: `catelier/themes/avodahrwx.purrlescence/Purrlescence.qml`
- Test: `tests/theme.test.js`

**Interfaces:**
- Consumes: `runPython`, `yasbSource`, `config`, `repo` from `tests/helpers/yasb.js` (Task 2).
- Produces: a Theme with the settings properties `flavor`, `darkFlavor`, `accent`, `translucency` (strings), `radius` (real) and `density` (string), and a read-only group `purrlescence` with `flavor` (string), `palette` (object: the active flavor's 26 colors as `"#rrggbb"`), `pill` (color), `radius`, `pillRadius`, `itemRadius` (real), `compact` (bool), `pillInset`, `pillGap`, `pillPadding`, `iconPillPadding`, `widgetSpacing`, `rowSpacing`, `popupPadding`, `workspacePaddingX`, `workspacePaddingY`, `workspaceSpacing` (int). The layout and widgets read it as `theme["purrlescence"]`, which is `undefined` under any other theme.

yasb-addons accepts a theme only as one QML file and its manifest, so the palettes and the rules that pick colors and sizes live in `Purrlescence.qml` itself. The test creates the theme for real with YASB's types, in dark and light mode, and checks what it gives YASB.

- [ ] **Step 1: Write the probe**

Create `tools/probe_theme.py`:

```python
"""Creates Purrlescence once for each set of settings given, and prints the values each one resolves to, as JSON.

python probe_theme.py <YASB source checkout> <themes folder> '<JSON list of settings objects>'

Each settings object holds Purrlescence's properties, such as {"flavor": "mocha"}, and may hold "scheme": "dark" or
"light" (the default) for Windows' mode. Run it with the checkout's own Python (its .venv), which has YASB's
packages. It opens no window.
"""

import json
import os
import sys
import tempfile

yasb_source, themes, settings_list = sys.argv[1], sys.argv[2], json.loads(sys.argv[3])
sys.path.insert(0, os.path.join(yasb_source, "src"))
os.environ["YASB_CONFIG_HOME"] = tempfile.mkdtemp(prefix="catelier-probe-")
# Windows' own platform, not "offscreen": only it can switch between dark and light mode. No window is opened.

from PyQt6.QtCore import Qt, QUrl  # noqa: E402
from PyQt6.QtGui import QColor, QGuiApplication  # noqa: E402
from PyQt6.QtQml import QQmlComponent, QQmlEngine  # noqa: E402

from core.qml_types import register_qml_types  # noqa: E402  # type: ignore
from settings import QML_IMPORT_PATH  # noqa: E402  # type: ignore

COLORS = ["text", "textSecondary", "textTertiary", "textDisabled", "textOnAccent", "background", "backgroundSecondary",
          "card", "cardBorder", "border", "divider", "hover", "pressed", "selected", "control", "controlHover",
          "controlPressed", "controlBorder", "smoke", "accent", "success", "warning", "critical"]
GROUPS = {"colors": COLORS, "bar": ["background", "border"], "popup": ["background", "border", "radius"],
          "menu": ["background", "border", "radius"]}
EXTRAS = ["flavor", "pill", "radius", "pillRadius", "itemRadius", "compact", "pillInset", "pillGap", "pillPadding",
          "iconPillPadding", "widgetSpacing", "rowSpacing", "popupPadding", "workspacePaddingX", "workspacePaddingY",
          "workspaceSpacing"]


def plain(value):
    return value.name(QColor.NameFormat.HexArgb) if isinstance(value, QColor) else value


app = QGuiApplication([])
register_qml_types()
engine = QQmlEngine()
engine.addImportPath(QML_IMPORT_PATH)

results = []
for settings in settings_list:
    scheme = Qt.ColorScheme.Dark if settings.pop("scheme", "light") == "dark" else Qt.ColorScheme.Light
    app.styleHints().setColorScheme(scheme)
    app.processEvents()
    if app.styleHints().colorScheme() != scheme:
        sys.exit(f"Qt did not switch to the {scheme.name} color scheme")
    body = "".join(f"    {key}: {json.dumps(value)}\n" for key, value in settings.items())
    component = QQmlComponent(engine)
    # A file in the themes folder, so the import finds Purrlescence the way the user's catelier.qml does
    component.setData(f'import "avodahrwx.purrlescence"\n\nPurrlescence {{\n{body}}}\n'.encode(),
                      QUrl.fromLocalFile(os.path.join(themes, "probe.qml")))
    theme = component.create()
    if theme is None:
        sys.exit("\n".join(error.toString() for error in component.errors()))
    result = {group: {name: plain(theme.property(group).property(name)) for name in names}
              for group, names in GROUPS.items()}
    result["bar"]["font"] = theme.property("bar").property("font").family()
    extras = theme.property("purrlescence")
    result["purrlescence"] = {name: plain(extras.property(name)) for name in EXTRAS}
    results.append(result)
    theme.deleteLater()

print(json.dumps(results))
```

- [ ] **Step 2: Write the failing test**

Create `tests/theme.test.js`:

```js
// Creates Purrlescence for real, with YASB's types, and checks the values it gives YASB
const test = require("node:test")
const assert = require("node:assert/strict")
const path = require("node:path")
const { config, repo, yasbSource, runPython } = require("./helpers/yasb")

const ACCENTS = ["rosewater", "flamingo", "pink", "mauve", "red", "maroon", "peach", "yellow", "green", "teal", "sky",
    "sapphire", "blue", "lavender"]

function probe(settingsList) {
    const result = runPython([path.join(repo, "tools", "probe_theme.py"), yasbSource, path.join(config, "themes"),
        JSON.stringify(settingsList)])
    assert.equal(result.status, 0, result.stderr)
    return JSON.parse(result.stdout)
}

const cases = {
    mocha: { flavor: "mocha" },
    latte: { flavor: "latte" },
    frappe: { flavor: "frappe" },
    macchiato: { flavor: "macchiato" },
    autoDark: { scheme: "dark", darkFlavor: "macchiato" },
    autoLight: { scheme: "light", darkFlavor: "macchiato" },
    autoDarkBogus: { scheme: "dark", darkFlavor: "nonsense" },
    namedInDark: { scheme: "dark", flavor: "latte" },
    bogusFlavorLight: { scheme: "light", flavor: "nonsense" },
    bogusAccent: { flavor: "mocha", accent: "nonsense" },
    medium: { flavor: "mocha", accent: "blue", translucency: "medium" },
    strong: { flavor: "mocha", translucency: "strong" },
    square: { flavor: "frappe", radius: 0 },
    negative: { flavor: "mocha", radius: -3 },
    compact: { flavor: "mocha", radius: 4, density: "compact" },
    bogusDensity: { flavor: "mocha", density: "nonsense" },
}
for (const accent of ACCENTS)
    cases[`accent-${accent}`] = { flavor: "mocha", accent }

const names = Object.keys(cases)
const results = Object.fromEntries(probe(names.map(name => cases[name])).map((result, index) => [names[index], result]))

test("named flavors", () => {
    assert.equal(results.mocha.purrlescence.flavor, "mocha")
    assert.equal(results.mocha.colors.text, "#ffcdd6f4")
    assert.equal(results.latte.colors.text, "#ff4c4f69")
    assert.equal(results.frappe.colors.text, "#ffc6d0f5")
    assert.equal(results.macchiato.colors.text, "#ffcad3f5")
})

test("auto follows Windows' mode; a named flavor ignores it", () => {
    assert.equal(results.autoDark.purrlescence.flavor, "macchiato")
    assert.equal(results.autoLight.purrlescence.flavor, "latte")
    assert.equal(results.autoDarkBogus.purrlescence.flavor, "mocha")
    assert.equal(results.namedInDark.purrlescence.flavor, "latte")
    assert.equal(results.bogusFlavorLight.purrlescence.flavor, "latte")
})

test("Mocha's roles", () => {
    const { colors, bar, popup, menu, purrlescence } = results.mocha
    assert.equal(colors.textSecondary, "#ffa6adc8")   // subtext0
    assert.equal(colors.textTertiary, "#ff7f849c")    // overlay1
    assert.equal(colors.textDisabled, "#ff6c7086")    // overlay0
    assert.equal(colors.textOnAccent, "#ff11111b")    // crust
    assert.equal(colors.background, "#ff181825")      // mantle
    assert.equal(colors.card, "#80313244")            // surface0 at 50%
    assert.equal(colors.border, "#ff313244")          // surface0
    assert.equal(colors.accent, "#ffcba6f7")          // mauve
    assert.equal(colors.warning, "#fffab387")         // peach
    assert.equal(colors.critical, "#fff38ba8")        // red
    assert.equal(colors.success, "#ffa6e3a1")         // green
    assert.equal(bar.background, "#ff11111b")         // crust
    assert.equal(popup.background, "#ff181825")
    assert.equal(menu.background, "#ff181825")
    // surface0 at 45% over crust, as in YASB 2
    assert.equal(purrlescence.pill, "#ff1f202d")
    assert.ok(["Inter", "Segoe UI Variable Text"].includes(bar.font), bar.font)
})

test("Latte trades shades for contrast", () => {
    const { colors, bar, purrlescence } = results.latte
    assert.equal(colors.textSecondary, "#ff5c5f77")   // subtext1
    assert.equal(colors.textTertiary, "#ff6c6f85")    // subtext0
    assert.equal(colors.textDisabled, "#ff7c7f93")    // overlay2
    assert.equal(colors.textOnAccent, "#ffeff1f5")    // base
    assert.equal(colors.background, "#ffeff1f5")      // base
    assert.equal(bar.background, "#ffdce0e8")         // crust
    assert.equal(purrlescence.pill, "#ffeff1f5")      // base
})

test("every accent is its own color; an unknown one is mauve", () => {
    const colors = ACCENTS.map(accent => results[`accent-${accent}`].colors.accent)
    assert.equal(new Set(colors).size, ACCENTS.length)
    assert.equal(results["accent-blue"].colors.accent, "#ff89b4fa")
    assert.equal(results.bogusAccent.colors.accent, "#ffcba6f7")
})

test("translucency", () => {
    assert.equal(results.medium.colors.accent, "#ff89b4fa")
    assert.equal(results.medium.bar.background, "#6611111b")
    assert.equal(results.medium.purrlescence.pill, "#b31f202d")
    assert.equal(results.medium.popup.background, "#f2181825")
    assert.equal(results.medium.menu.background, "#ff181825")
    assert.equal(results.strong.bar.background, "#3311111b")
    assert.equal(results.strong.purrlescence.pill, "#991f202d")
})

test("radius and density", () => {
    const relaxed = results.mocha
    assert.equal(relaxed.popup.radius, 8)
    assert.equal(relaxed.menu.radius, 8)
    assert.equal(relaxed.purrlescence.pillRadius, 6)
    assert.equal(relaxed.purrlescence.itemRadius, 4)
    assert.equal(relaxed.purrlescence.compact, false)
    assert.equal(relaxed.purrlescence.pillGap, 8)
    assert.equal(relaxed.purrlescence.pillPadding, 6)
    assert.equal(relaxed.purrlescence.iconPillPadding, 10)
    assert.equal(relaxed.purrlescence.widgetSpacing, 12)
    assert.equal(relaxed.purrlescence.pillInset, 4)

    assert.equal(results.square.popup.radius, 0)
    assert.equal(results.square.purrlescence.pillRadius, 0)
    assert.equal(results.negative.popup.radius, 0)

    const compact = results.compact
    assert.equal(compact.popup.radius, 4)
    assert.equal(compact.purrlescence.pillRadius, 3)
    assert.equal(compact.purrlescence.itemRadius, 2)
    assert.equal(compact.purrlescence.compact, true)
    assert.equal(compact.purrlescence.pillGap, 6)
    assert.equal(compact.purrlescence.widgetSpacing, 8)
    assert.equal(compact.purrlescence.workspacePaddingY, 2)

    assert.equal(results.bogusDensity.purrlescence.pillGap, 8)
})
```

- [ ] **Step 3: Run it to see it fail**

Run: `node --test tests/theme.test.js`
Expected: FAIL; the probe exits with `Type Purrlescence unavailable` or a missing-file error.

- [ ] **Step 4: Write the theme**

Create `catelier/themes/avodahrwx.purrlescence/Purrlescence.qml`:

```qml
pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Themes

// Purrlescence: Catppuccin for YASB 3, in all four flavors and any of the 14 accents. Set its options in a small theme
// of your own, so that updating Purrlescence keeps them:
//
//   // %USERPROFILE%\.config\yasb\themes\catelier.qml, with theme: catelier in config.yaml
//   import "avodahrwx.purrlescence"
//
//   Purrlescence {
//       flavor: "auto"
//       accent: "mauve"
//   }
//
// The palettes are Catppuccin's, from https://github.com/catppuccin/palette (MIT).
Theme {
    id: purr

    // "auto" follows Windows: darkFlavor in dark mode, Latte in light mode. Or "latte", "frappe", "macchiato" or "mocha"
    property string flavor: "auto"
    property string darkFlavor: "mocha"
    // rosewater, flamingo, pink, mauve, red, maroon, peach, yellow, green, teal, sky, sapphire, blue or lavender
    property string accent: "mauve"
    // How much of the blurred desktop shows through: "off", "subtle", "medium" or "strong". Needs backdrop: true on the
    // bar in config.yaml, and Windows' transparency effects
    property string translucency: "off"
    // Corner radius in pixels: 0 is square, 8 the default, 16 or more very round
    property real radius: 8
    // "relaxed" (the default) or "compact": the space between and inside items
    property string density: "relaxed"

    readonly property var palettes: ({
        latte: {
            rosewater: "#dc8a78", flamingo: "#dd7878", pink: "#ea76cb", mauve: "#8839ef", red: "#d20f39", maroon: "#e64553",
            peach: "#fe640b", yellow: "#df8e1d", green: "#40a02b", teal: "#179299", sky: "#04a5e5", sapphire: "#209fb5",
            blue: "#1e66f5", lavender: "#7287fd", text: "#4c4f69", subtext1: "#5c5f77", subtext0: "#6c6f85", overlay2: "#7c7f93",
            overlay1: "#8c8fa1", overlay0: "#9ca0b0", surface2: "#acb0be", surface1: "#bcc0cc", surface0: "#ccd0da", base: "#eff1f5",
            mantle: "#e6e9ef", crust: "#dce0e8",
        },
        frappe: {
            rosewater: "#f2d5cf", flamingo: "#eebebe", pink: "#f4b8e4", mauve: "#ca9ee6", red: "#e78284", maroon: "#ea999c",
            peach: "#ef9f76", yellow: "#e5c890", green: "#a6d189", teal: "#81c8be", sky: "#99d1db", sapphire: "#85c1dc",
            blue: "#8caaee", lavender: "#babbf1", text: "#c6d0f5", subtext1: "#b5bfe2", subtext0: "#a5adce", overlay2: "#949cbb",
            overlay1: "#838ba7", overlay0: "#737994", surface2: "#626880", surface1: "#51576d", surface0: "#414559", base: "#303446",
            mantle: "#292c3c", crust: "#232634",
        },
        macchiato: {
            rosewater: "#f4dbd6", flamingo: "#f0c6c6", pink: "#f5bde6", mauve: "#c6a0f6", red: "#ed8796", maroon: "#ee99a0",
            peach: "#f5a97f", yellow: "#eed49f", green: "#a6da95", teal: "#8bd5ca", sky: "#91d7e3", sapphire: "#7dc4e4",
            blue: "#8aadf4", lavender: "#b7bdf8", text: "#cad3f5", subtext1: "#b8c0e0", subtext0: "#a5adcb", overlay2: "#939ab7",
            overlay1: "#8087a2", overlay0: "#6e738d", surface2: "#5b6078", surface1: "#494d64", surface0: "#363a4f", base: "#24273a",
            mantle: "#1e2030", crust: "#181926",
        },
        mocha: {
            rosewater: "#f5e0dc", flamingo: "#f2cdcd", pink: "#f5c2e7", mauve: "#cba6f7", red: "#f38ba8", maroon: "#eba0ac",
            peach: "#fab387", yellow: "#f9e2af", green: "#a6e3a1", teal: "#94e2d5", sky: "#89dceb", sapphire: "#74c7ec",
            blue: "#89b4fa", lavender: "#b4befe", text: "#cdd6f4", subtext1: "#bac2de", subtext0: "#a6adc8", overlay2: "#9399b2",
            overlay1: "#7f849c", overlay0: "#6c7086", surface2: "#585b70", surface1: "#45475a", surface0: "#313244", base: "#1e1e2e",
            mantle: "#181825", crust: "#11111b",
        },
    })

    readonly property var accents: ["rosewater", "flamingo", "pink", "mauve", "red", "maroon", "peach", "yellow",
        "green", "teal", "sky", "sapphire", "blue", "lavender"]

    // How much of each surface's color stays over the blurred desktop
    readonly property var glassLevels: ({
        off: { bar: 1, pill: 1, popup: 1 },
        subtle: { bar: 0.6, pill: 0.8, popup: 0.95 },
        medium: { bar: 0.4, pill: 0.7, popup: 0.95 },
        strong: { bar: 0.2, pill: 0.6, popup: 0.95 },
    })

    // Spacing in pixels for each density
    readonly property var densities: ({
        relaxed: {
            pillGap: 8, pillPadding: 6, iconPillPadding: 10, widgetSpacing: 12, rowSpacing: 8, popupPadding: 12,
            workspacePaddingX: 8, workspacePaddingY: 4, workspaceSpacing: 4,
        },
        compact: {
            pillGap: 6, pillPadding: 4, iconPillPadding: 8, widgetSpacing: 8, rowSpacing: 4, popupPadding: 8,
            workspacePaddingX: 6, workspacePaddingY: 2, workspaceSpacing: 2,
        },
    })

    // A named flavor wins; "auto" (or anything else) follows Windows: darkFlavor in dark mode, Latte in light mode
    function resolveFlavor(name: string, darkName: string, isDark: bool): string {
        const names = ["latte", "frappe", "macchiato", "mocha"]
        if (names.indexOf(name) >= 0)
            return name
        if (!isDark)
            return "latte"
        return names.indexOf(darkName) >= 0 ? darkName : "mocha"
    }

    function hexByte(value: real): string {
        const text = Math.round(Math.max(0, Math.min(255, value))).toString(16)
        return text.length === 1 ? "0" + text : text
    }

    // The color `amount` of the way from one "#rrggbb" color to another
    function mix(from: string, to: string, amount: real): string {
        let result = "#"
        for (const start of [1, 3, 5]) {
            const a = parseInt(from.substr(start, 2), 16)
            const b = parseInt(to.substr(start, 2), 16)
            result += hexByte(a + (b - a) * amount)
        }
        return result
    }

    // "#rrggbb" with an alpha from 0 to 1, as Qt's "#aarrggbb"
    function withAlpha(color: string, alpha: real): string {
        return "#" + hexByte(alpha * 255) + color.substr(1)
    }

    // Which palette color plays each role. Latte trades shades for contrast: its dim grays are too faint on a light
    // background, so each text level is one step darker and the surfaces are the lightest shades.
    function makeRoles(p: var, light: bool, accentName: string, glass: var): var {
        const surface = light ? p.base : p.mantle
        return {
            text: p.text,
            textSecondary: light ? p.subtext1 : p.subtext0,
            textTertiary: light ? p.subtext0 : p.overlay1,
            textDisabled: light ? p.overlay2 : p.overlay0,
            textOnAccent: light ? p.base : p.crust,
            background: surface,
            backgroundSecondary: light ? p.mantle : p.crust,
            card: light ? p.mantle : withAlpha(p.surface0, 0.5),
            cardBorder: light ? withAlpha(p.surface0, 0.6) : withAlpha(p.crust, 0.5),
            border: p.surface0,
            divider: light ? p.surface0 : withAlpha(p.surface1, 0.6),
            hover: light ? withAlpha(p.surface0, 0.6) : withAlpha(p.surface1, 0.5),
            pressed: light ? withAlpha(p.surface0, 0.4) : withAlpha(p.surface1, 0.3),
            selected: light ? withAlpha(p.surface0, 0.7) : withAlpha(p.surface1, 0.5),
            control: light ? p.mantle : withAlpha(p.surface0, 0.8),
            controlHover: light ? p.crust : withAlpha(p.surface1, 0.8),
            controlPressed: withAlpha(p.surface0, 0.5),
            controlBorder: light ? withAlpha(p.surface1, 0.6) : withAlpha(p.surface2, 0.4),
            smoke: light ? withAlpha(p.text, 0.25) : withAlpha(p.crust, 0.4),
            accent: p[accents.indexOf(accentName) >= 0 ? accentName : "mauve"],
            success: p.green,
            warning: p.peach,
            critical: p.red,
            bar: withAlpha(p.crust, glass.bar),
            // Dark flavors: surface0 at 45% over crust, as one color so the pill can be see-through on its own
            pill: withAlpha(light ? p.base : mix(p.crust, p.surface0, 0.45), glass.pill),
            popup: withAlpha(surface, glass.popup),
            menu: surface,
        }
    }

    // Sizes from the radius and density. Pills get 3/4 of the radius and items inside them half, so the shapes stay in
    // proportion; the layout keeps a pill's radius to half its height.
    function makeMetrics(r: real, densityName: string): var {
        const corner = Math.max(0, Number(r) || 0)
        const spacing = densities[densityName] ?? densities.relaxed
        const result = { radius: corner, pillRadius: corner * 0.75, itemRadius: corner / 2,
            compact: densityName === "compact", pillInset: 4 }
        for (const key in spacing)
            result[key] = spacing[key]
        return result
    }

    readonly property string flavorName: resolveFlavor(flavor, darkFlavor, dark)
    readonly property var flavorPalette: palettes[flavorName]
    readonly property var roles: makeRoles(flavorPalette, flavorName === "latte", accent,
        glassLevels[translucency] ?? glassLevels.off)
    readonly property var metrics: makeMetrics(radius, density)
    // Inter when it's installed, otherwise the font that ships with Windows 11
    readonly property string fontFamily: Qt.fontFamilies().indexOf("Inter") >= 0 ? "Inter" : "Segoe UI Variable Text"

    // Values Theme has no place for, read by the Taboret layout and Catelier's widgets as theme["purrlescence"]
    readonly property QtObject purrlescence: QtObject {
        readonly property string flavor: purr.flavorName
        readonly property var palette: purr.flavorPalette
        readonly property color pill: purr.roles.pill
        readonly property real radius: purr.metrics.radius
        readonly property real pillRadius: purr.metrics.pillRadius
        readonly property real itemRadius: purr.metrics.itemRadius
        readonly property bool compact: purr.metrics.compact
        readonly property int pillInset: purr.metrics.pillInset
        readonly property int pillGap: purr.metrics.pillGap
        readonly property int pillPadding: purr.metrics.pillPadding
        readonly property int iconPillPadding: purr.metrics.iconPillPadding
        readonly property int widgetSpacing: purr.metrics.widgetSpacing
        readonly property int rowSpacing: purr.metrics.rowSpacing
        readonly property int popupPadding: purr.metrics.popupPadding
        readonly property int workspacePaddingX: purr.metrics.workspacePaddingX
        readonly property int workspacePaddingY: purr.metrics.workspacePaddingY
        readonly property int workspaceSpacing: purr.metrics.workspaceSpacing
    }

    colors {
        text: purr.roles.text
        textSecondary: purr.roles.textSecondary
        textTertiary: purr.roles.textTertiary
        textDisabled: purr.roles.textDisabled
        textOnAccent: purr.roles.textOnAccent
        background: purr.roles.background
        backgroundSecondary: purr.roles.backgroundSecondary
        card: purr.roles.card
        cardBorder: purr.roles.cardBorder
        border: purr.roles.border
        divider: purr.roles.divider
        hover: purr.roles.hover
        pressed: purr.roles.pressed
        selected: purr.roles.selected
        control: purr.roles.control
        controlHover: purr.roles.controlHover
        controlPressed: purr.roles.controlPressed
        controlBorder: purr.roles.controlBorder
        smoke: purr.roles.smoke
        accent: purr.roles.accent
        success: purr.roles.success
        warning: purr.roles.warning
        critical: purr.roles.critical
    }

    bar {
        background: purr.roles.bar
        border: purr.roles.border
        font.family: purr.fontFamily
        font.pixelSize: 13
        font.weight: Font.Medium
        // Tabular figures, so numbers on the bar keep their width as they change
        font.features: { "tnum": 1 }
    }

    popup {
        background: purr.roles.popup
        border: purr.roles.border
        radius: purr.metrics.radius
        font.family: purr.fontFamily
    }

    menu {
        background: purr.roles.menu
        border: purr.roles.border
        radius: purr.metrics.radius
        font.family: purr.fontFamily
    }
}
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `node --test tests/theme.test.js`
Expected: `# pass 7`, `# fail 0`

- [ ] **Step 6: Commit**

```powershell
git add catelier/themes tools/probe_theme.py tests/theme.test.js
git commit -m "Purrlescence: Catppuccin in every flavor and accent" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 4: The settings file and the live junction

**Files:**
- Create: `catelier/themes/catelier.qml`
- Create: `catelier/themes/avodahrwx.purrlescence/manifest.json`
- Create: `catelier/config.yaml` (first version; Task 5 replaces it)

**Interfaces:**
- Consumes: `Purrlescence` (Task 3).
- Produces: the theme named `catelier` in `config.yaml`: the user's settings on top of Purrlescence.

- [ ] **Step 1: Write the settings file and the manifest**

Create `catelier/themes/catelier.qml`:

```qml
import "avodahrwx.purrlescence"

// Your Catelier settings. Change any value here; updating Purrlescence leaves this file alone.
Purrlescence {
    // "auto" follows Windows: darkFlavor in dark mode, Latte in light mode.
    // Or "latte", "frappe", "macchiato" or "mocha"
    flavor: "auto"
    darkFlavor: "mocha"
    // rosewater, flamingo, pink, mauve, red, maroon, peach, yellow, green, teal, sky, sapphire, blue or lavender
    accent: "mauve"
    // How much of the blurred desktop shows through: "off", "subtle", "medium" or "strong".
    // Needs Windows' transparency effects
    translucency: "off"
    // Corner radius in pixels: 0 is square, 8 the default, 16 or more very round
    radius: 8
    // "relaxed" or "compact": the space between and inside items
    density: "relaxed"
}
```

Create `catelier/themes/avodahrwx.purrlescence/manifest.json`:

```json
{
  "id": "avodahrwx.purrlescence",
  "type": "theme",
  "title": "Purrlescence: Catppuccin, every flavor",
  "description": "Catppuccin for YASB 3 in Latte, Frappe, Macchiato and Mocha with any of its 14 accents, plus settings for translucency, corner radius and spacing",
  "version": 1,
  "released": "2026-12-02"
}
```

- [ ] **Step 2: Compile**

Run: `node --test tests/qml-compile.test.js`
Expected: passes for the config folder and `themes\avodahrwx.purrlescence`; `# fail 0`.

- [ ] **Step 3: Point the live bar at the repo**

Create `catelier/config.yaml` (Task 5 replaces it; this one only shows the theme on YASB's own bar):

```yaml
# Catelier: a quiet Catppuccin bar for YASB 3. https://github.com/avodahrwx/catelier
update_check: true
theme: catelier
bars:
  primary-bar:
    layout: default
    screens:
      - primary
    edge: top
    thickness: 32
    margin:
      top: 8
      left: 8
      right: 8
    reserve_space: true
    backdrop: true
    widgets:
      left:
        - ActiveWindow
      center:
        - Clock
      right:
        - Volume
        - PowerMenu
```

Ask the user before running this: it stops YASB, keeps YASB's default config as `~\.config\yasb.v3-default`, and makes `~\.config\yasb` a junction to the repo.

```powershell
yasbc stop
Rename-Item ~\.config\yasb yasb.v3-default
New-Item -ItemType Junction -Path ~\.config\yasb -Target ~\projects\catelier\catelier
yasbc start
```

Tell the user: if chezmoi or DotForge manages `~\.config\yasb` (it linked it to `linked\yasb` for YASB 2), that entry in the dotfiles repo needs the same change, or the next apply puts the old link back.

- [ ] **Step 4: Check it live**

Run: `Get-Content ~\.config\yasb\yasb.log -Tail 40`
Expected: no lines naming `Purrlescence.qml` or `catelier.qml`, and no alert that the bar fell back to the default theme.

In `catelier/themes/catelier.qml`, set `flavor: "latte"` and save: the bar turns light within a second. Try `accent: "blue"`, `radius: 0` and `translucency: "medium"` the same way, then put the defaults back. Switch Windows between dark and light mode with `flavor: "auto"`: the bar follows.

- [ ] **Step 5: Commit**

```powershell
git add catelier
git commit -m "The settings file, and Catelier's first config" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 5: Taboret and config.yaml

**Files:**
- Create: `catelier/layouts/avodahrwx.taboret/PillSlot.qml`
- Create: `catelier/layouts/avodahrwx.taboret/Taboret.qml`
- Create: `catelier/layouts/avodahrwx.taboret/manifest.json`
- Overwrite: `catelier/config.yaml`

**Interfaces:**
- Consumes: the theme's `purrlescence` group (Task 4), when present.
- Produces: slots `launcher`, `wm`, `window`, `time`, `media`, `metrics`, `controls`, `status`, `power`. A widget is left out of its pill while it has a `shown` property that is `false`; widgets without one always count.

Why the pills are placed by hand: YASB's WidgetSlot keeps a hidden widget's place and the spacing beside it. Hiding the widget's Loader fixes that, but an item inside an invisible parent counts as invisible too, so a Row inside it measures 0 wide; deciding visibility from widths would then never show the widget again. So a Loader is hidden only from the widget's own `shown` flag, which doesn't depend on visibility, and a pill is never hidden: it just becomes 0 wide, and Taboret positions each pill from its neighbor's width instead of using a Row.

- [ ] **Step 1: Write the pill**

Create `catelier/layouts/avodahrwx.taboret/PillSlot.qml`:

```qml
pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Bar

// One of Taboret's pills: the widgets config.yaml lists under `name`, on a rounded background. Its color and sizes
// come from the Purrlescence theme when the bar uses it, otherwise from YASB's theme and these defaults. When none of
// its widgets show, the pill is 0 wide and draws nothing.
Item {
    id: pill

    required property string name
    required property BarBase bar
    // A pill holding a single icon, such as the launcher or the power button, gets more room at its ends
    property bool iconOnly: false
    // The most room the pill may take; its widgets are cut off past it
    property real maxWidth: Number.POSITIVE_INFINITY

    readonly property var purr: bar.theme["purrlescence"] ?? null
    readonly property int ends: iconOnly ? (purr?.iconPillPadding ?? 10) : (purr?.pillPadding ?? 6)
    readonly property bool shown: slot.contentLength > 0

    // YASB keeps a hidden widget's place and the space beside it. Widgets that hide say so with `shown`, which doesn't
    // depend on visibility, so their Loader can be hidden from it without hiding them for good.
    function leaveOutHiddenWidgets() {
        const children = slot.content.children
        for (let i = 0; i < children.length; i++) {
            const loader = children[i] as Loader
            if (loader)
                loader.visible = Qt.binding(() => loader.status === Loader.Ready && loader.item !== null
                    && loader.item.shown !== false)
        }
    }

    width: shown ? Math.min(slot.contentLength + 2 * ends, maxWidth) : 0
    height: parent ? parent.height : 0
    clip: true

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: pill.purr?.pillInset ?? 4
        anchors.bottomMargin: pill.purr?.pillInset ?? 4
        visible: pill.shown
        radius: Math.min(pill.purr?.pillRadius ?? 6, height / 2)
        color: pill.purr?.pill ?? pill.bar.theme.colors.card
    }

    WidgetSlot {
        id: slot

        name: pill.name
        bar: pill.bar
        x: pill.ends
        height: pill.height
        spacing: pill.purr?.widgetSpacing ?? 12
    }

    Connections {
        target: slot.content
        function onChildrenChanged() { pill.leaveOutHiddenWidgets() }
    }

    Component.onCompleted: leaveOutHiddenWidgets()
}
```

- [ ] **Step 2: Write the layout**

Create `catelier/layouts/avodahrwx.taboret/Taboret.qml`:

```qml
pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Bar

// Taboret: a floating bar of pills for a bar at the top or bottom of the screen. Launcher, window manager and window
// on the left, the time in the middle, and media, metrics, controls, status and power on the right. config.yaml lists
// each pill's widgets under its name. Corners and spacing follow the Purrlescence theme's radius and density.
BarBase {
    id: taboret

    readonly property var purr: theme["purrlescence"] ?? null
    readonly property int gap: purr?.pillGap ?? 8

    // Where a pill starts when it follows `pill`, or ends when it comes before it: one gap away, or none when that
    // pill is empty
    function after(pill: Item): real {
        return pill.width > 0 ? pill.x + pill.width + gap : pill.x
    }

    function before(pill: Item, width: real): real {
        return (pill.width > 0 ? pill.x - gap : pill.x) - width
    }

    color: theme.bar.background
    radius: purr?.radius ?? 8
    padding: 4

    PillSlot {
        id: launcherPill

        name: "launcher"
        bar: taboret
        iconOnly: true
    }

    PillSlot {
        id: wmPill

        name: "wm"
        bar: taboret
        x: taboret.after(launcherPill)
    }

    PillSlot {
        id: windowPill

        name: "window"
        bar: taboret
        x: taboret.after(wmPill)
        // Up to the time, so a long title never runs under it
        maxWidth: Math.max(0, timePill.x - taboret.gap - x)
    }

    PillSlot {
        id: timePill

        name: "time"
        bar: taboret
        x: Math.round((parent.width - width) / 2)
    }

    PillSlot {
        id: powerPill

        name: "power"
        bar: taboret
        iconOnly: true
        x: parent.width - width
    }

    PillSlot {
        id: statusPill

        name: "status"
        bar: taboret
        x: taboret.before(powerPill, width)
    }

    PillSlot {
        id: controlsPill

        name: "controls"
        bar: taboret
        x: taboret.before(statusPill, width)
    }

    PillSlot {
        id: metricsPill

        name: "metrics"
        bar: taboret
        x: taboret.before(controlsPill, width)
    }

    PillSlot {
        id: mediaPill

        name: "media"
        bar: taboret
        x: taboret.before(metricsPill, width)
    }
}
```

Create `catelier/layouts/avodahrwx.taboret/manifest.json`:

```json
{
  "id": "avodahrwx.taboret",
  "type": "layout",
  "title": "Taboret: a bar of pills",
  "description": "A floating bar where each group of widgets sits on its own pill, and an empty pill disappears. Pairs with the Purrlescence theme for corners and spacing",
  "version": 1,
  "released": "2026-12-02"
}
```

- [ ] **Step 3: Write config.yaml**

Overwrite `catelier/config.yaml`. The `wm` slot uses YASB's own `KomorebiWorkspaces` until Task 10, and widgets from later tasks are left out until their task adds them:

```yaml
# Catelier: a quiet Catppuccin bar for YASB 3. https://github.com/avodahrwx/catelier
#
# Your settings (flavor, accent, translucency, corners and spacing) are in themes\catelier.qml.
# The window manager pill: avodahrwx.komorebi for komorebi, avodahrwx.glazewm for GlazeWM,
# or WindowsDesktops for neither. Change it on both bars.

update_check: true
theme: catelier

bars:
  primary-bar:
    layout: avodahrwx.taboret
    screens:
      - primary
    edge: top
    thickness: 32
    margin:
      top: 8
      left: 8
      right: 8
    reserve_space: true
    backdrop: true
    animation:
      type: fade
      duration: 200
    widgets:
      launcher:
        - Launchpad
      wm:
        - KomorebiWorkspaces
      window:
        - ActiveWindow
      time:
        - Clock
      media:
        - Media
        - AudioVisualizer
      metrics:
        - Memory
        - Cpu
        - Gpu
        - NetworkTraffic
      controls:
        - Systray
        - Network
        - Bluetooth
        - Volume
      status:
        - Github
        - Updates
        - Dnd
        - Notifications
      power:
        - PowerMenu

  # Every other screen: a slim bar with the launcher, window manager, window and time
  secondary-bar:
    layout: avodahrwx.taboret
    screens:
      - "*"
    edge: top
    thickness: 32
    margin:
      top: 8
      left: 8
      right: 8
    reserve_space: true
    backdrop: true
    animation:
      type: fade
      duration: 200
    widgets:
      launcher:
        - Launchpad
      wm:
        - KomorebiWorkspaces
      window:
        - ActiveWindow
      time:
        - Clock
```

- [ ] **Step 4: Compile**

Run: `node --test tests/qml-compile.test.js`
Expected: passes for the config folder, `themes\avodahrwx.purrlescence` and `layouts\avodahrwx.taboret`; `# fail 0`.

- [ ] **Step 5: Check it live**

YASB reloads the config and layout on save. Run: `Get-Content ~\.config\yasb\yasb.log -Tail 40`
Expected: no lines naming `Taboret.qml` or `PillSlot.qml`, and no "slot ... not shown" warnings.

On screen:
- Nine pills where there are widgets, with one gap between neighbors and none doubled.
- With nothing playing, the media pill is gone and the metrics pill moves into its place. Start some audio and it comes back.
- The status pill shows only Dnd and Notifications until GitHub or Updates have something.
- In `themes\catelier.qml`, `radius: 0` squares the bar and pills; `radius: 16` makes the pills capsules; `density: "compact"` tightens the gaps. Put the defaults back.

- [ ] **Step 6: Commit**

```powershell
git add catelier/layouts catelier/config.yaml
git commit -m "Taboret: a bar of pills, and Catelier's config" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 6: The tooltip, and the launcher, window, time and power widgets

**Files:**
- Create: `catelier/lib/CatelierTooltip.qml`
- Create: `catelier/widgets/Launchpad/Launchpad.qml`, `catelier/widgets/ActiveWindow/ActiveWindow.qml`, `catelier/widgets/Clock/Clock.qml`, `catelier/widgets/ClockDate/ClockDate.qml`, `catelier/widgets/PowerMenu/PowerMenu.qml`
- Modify: `catelier/config.yaml` (add `ClockDate`)
- Test: `tests/tooltip-copies.test.js`

**Interfaces:**
- Produces: `CatelierTooltip` (an Item that fills its parent): `required property BarBase bar`, `property string text`, `property int delay: 500`. Copies import it with `import "../../lib"`; custom widgets keep a byte-identical copy beside their QML file.

A widget copy is YASB's widget with a `settings { }` block and anything else added after it, exactly as `yasbc addons install <Name>` writes one. Inside `settings { }`, `theme` is the bar's theme.

- [ ] **Step 1: Write the tooltip**

Create `catelier/lib/CatelierTooltip.qml`:

```qml
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Yasb.Bar
import Yasb.Themes

// The tooltip on Catelier's widgets, styled like their popups. Put it last in a widget, with its text:
//
//   CatelierTooltip {
//       bar: root.bar
//       text: qsTr("CPU")
//   }
//
// It fills the widget, shows after a pause while the pointer rests there, and stays away once the widget is pressed,
// so it never covers the popup the press opens. Pointer handlers don't take clicks from the widget.
Item {
    id: tip

    required property BarBase bar
    property string text
    property int delay: 500

    readonly property Theme theme: bar.theme
    readonly property var purr: theme["purrlescence"] ?? null
    property bool pressedSinceEnter: false

    anchors.fill: parent

    HoverHandler {
        id: hover

        onHoveredChanged: {
            if (!hovered)
                tip.pressedSinceEnter = false
        }
    }

    PointHandler {
        acceptedButtons: Qt.AllButtons
        onActiveChanged: {
            if (active)
                tip.pressedSinceEnter = true
        }
    }

    ToolTip {
        id: toolTip

        popupType: Popup.Window
        visible: hover.hovered && !tip.pressedSinceEnter && tip.text !== ""
        delay: tip.delay
        text: tip.text
        x: Math.round((tip.width - implicitWidth) / 2)
        // Away from the bar's edge
        y: tip.bar.edge === "bottom" ? -implicitHeight - tip.theme.popup.gap : tip.height + tip.theme.popup.gap
        leftPadding: 10
        rightPadding: 10
        topPadding: 6
        bottomPadding: 6

        contentItem: Text {
            text: toolTip.text
            textFormat: Text.PlainText
            color: tip.theme.colors.text
            font.family: tip.theme.popup.font.family
            font.pixelSize: 12
        }

        background: Rectangle {
            color: tip.theme.popup.background
            border.color: tip.theme.popup.border
            radius: tip.purr?.itemRadius ?? 4
        }
    }
}
```

- [ ] **Step 2: Write the copy-sync test**

Create `tests/tooltip-copies.test.js`:

```js
// Each custom widget carries its own CatelierTooltip.qml, since an addon must hold every file it needs. They must
// all match the one in catelier/lib.
const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const { config } = require("./helpers/yasb")

const source = path.join(config, "lib", "CatelierTooltip.qml")
const widgets = path.join(config, "widgets")
const custom = fs.existsSync(widgets) ? fs.readdirSync(widgets).filter(name => name.startsWith("avodahrwx.")) : []

test("the tooltip exists in lib", () => {
    assert.ok(fs.existsSync(source))
})

for (const name of custom) {
    test(`${name} has the same CatelierTooltip.qml as lib`, () => {
        const copy = path.join(widgets, name, "CatelierTooltip.qml")
        assert.ok(fs.existsSync(copy), `${copy} is missing; copy it from catelier/lib`)
        assert.equal(fs.readFileSync(copy, "utf8"), fs.readFileSync(source, "utf8"))
    })
}
```

Run: `node --test tests/tooltip-copies.test.js`
Expected: `# pass 1` (no custom widgets yet).

- [ ] **Step 3: Write the copies**

Create `catelier/widgets/Launchpad/Launchpad.qml`:

```qml
import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Launchpad as Catelier's launcher: the icon at the second level, group corners and tile spacing from the theme
Launchpad {
    id: launchpad

    settings {
        textColor: theme.colors.textSecondary
        groupRadius: (theme["purrlescence"]?.radius ?? 8) * 1.5
        tilePadding: theme["purrlescence"]?.compact ? 24 : 32
    }

    CatelierTooltip {
        bar: launchpad.bar
        text: qsTr("Apps")
    }
}
```

Create `catelier/widgets/ActiveWindow/ActiveWindow.qml`:

```qml
import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's ActiveWindow at Catelier's first level. Taboret cuts the pill off before the time, so the title has room for
// 48 characters
ActiveWindow {
    id: activeWindow

    settings {
        maxLength: 48
        showIcon: true
    }

    CatelierTooltip {
        bar: activeWindow.bar
        text: activeWindow.tracker.window.app_name || activeWindow.tracker.window.process?.name || ""
    }
}
```

Create `catelier/widgets/Clock/Clock.qml`:

```qml
import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Clock with the time, at Catelier's first level. The theme's bar font has tabular figures, so the width holds
Clock {
    id: clock

    property date now: new Date()

    settings {
        format: "HH:mm"
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: clock.now = new Date()
    }

    CatelierTooltip {
        bar: clock.bar
        text: clock.now.toLocaleDateString(Qt.locale(), "dddd d MMMM yyyy")
    }
}
```

Create `catelier/widgets/ClockDate/ClockDate.qml`:

```qml
import QtQuick
import Yasb.Widgets
import "../../lib"

// A second YASB Clock with the date, a step dimmer than the time. It opens the same calendar
Clock {
    id: clockDate

    property date now: new Date()

    color: clockDate.bar.theme.colors.textSecondary

    settings {
        format: "ddd d MMM"
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: clockDate.now = new Date()
    }

    CatelierTooltip {
        bar: clockDate.bar
        text: clockDate.now.toLocaleDateString(Qt.locale(), "dddd d MMMM yyyy")
    }
}
```

Create `catelier/widgets/PowerMenu/PowerMenu.qml`:

```qml
import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's PowerMenu with its icon in the critical color, as in every Catelier flavor. The full-screen menu keeps YASB's
// white text over the darkened screen
PowerMenu {
    id: powerMenu

    settings {
        textColor: theme.colors.critical
    }

    CatelierTooltip {
        bar: powerMenu.bar
        text: qsTr("Power")
    }
}
```

- [ ] **Step 4: Add the date to config.yaml**

In `catelier/config.yaml`, change the `time` slot on both bars to:

```yaml
      time:
        - Clock
        - ClockDate
```

- [ ] **Step 5: Compile**

Run: `node --test tests/qml-compile.test.js tests/tooltip-copies.test.js`
Expected: all pass, including `widgets\ClockDate` and the other four copies; `# fail 0`.

- [ ] **Step 6: Check it live**

Run: `Get-Content ~\.config\yasb\yasb.log -Tail 40`
Expected: no lines naming the five copies or `CatelierTooltip.qml`. A `File name case mismatch` line for a new folder means YASB needs a restart: ask the user, then `yasbc reload`.

On screen:
- The time is bright, the date beside it dimmer, in the same pill.
- Hovering each of the five shows its tooltip under the widget after half a second, styled like a popup.
- Clicking the time opens the calendar and the tooltip doesn't come back until the pointer leaves and returns.
- Each widget's own hover highlight and clicks still work.
- The power icon is red; the launcher icon is dimmer than the window title.

- [ ] **Step 7: Commit**

```powershell
git add catelier tests/tooltip-copies.test.js
git commit -m "Tooltip, and the launcher, window, time and power widgets" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 7: Metrics and media widgets

**Files:**
- Create: `catelier/widgets/Memory/Memory.qml`, `catelier/widgets/Cpu/Cpu.qml`, `catelier/widgets/Gpu/Gpu.qml`, `catelier/widgets/NetworkTraffic/NetworkTraffic.qml`, `catelier/widgets/Media/Media.qml`, `catelier/widgets/AudioVisualizer/AudioVisualizer.qml`

**Interfaces:**
- Consumes: `CatelierTooltip` (Task 6); the theme's `purrlescence.palette` (Task 4), with a standard theme color when it's missing.
- Uses from YASB's widgets: `format(template: string): string` on Cpu, Memory and Gpu, which fills a label's placeholders; `label` (string) on Media.

Metrics are the third level (`textTertiary`), so they're there when you look and quiet when you don't. Media is the second.

- [ ] **Step 1: Write the metrics copies**

Create `catelier/widgets/Memory/Memory.qml`:

```qml
import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Memory at Catelier's third level
Memory {
    id: memory

    settings {
        textColor: theme.colors.textTertiary
    }

    CatelierTooltip {
        bar: memory.bar
        text: memory.format(qsTr("Memory {virtual_mem_percent:.0f}% · {virtual_mem_used} of {virtual_mem_total}"))
    }
}
```

Create `catelier/widgets/Cpu/Cpu.qml`:

```qml
import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's CPU at Catelier's third level
Cpu {
    id: cpu

    settings {
        textColor: theme.colors.textTertiary
    }

    CatelierTooltip {
        bar: cpu.bar
        text: cpu.format(qsTr("CPU {info[percent][total]:.0f}% · {info[freq][current]:.0f} MHz"))
    }
}
```

Create `catelier/widgets/Gpu/Gpu.qml`:

```qml
import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's GPU at Catelier's third level. Its temperature color was a fixed orange; here it's the theme's warning color
Gpu {
    id: gpu

    settings {
        textColor: theme.colors.textTertiary
        temperatureColor: theme.colors.warning
    }

    CatelierTooltip {
        bar: gpu.bar
        text: gpu.format(qsTr("GPU {info[utilization]:.0f}% · {info[temp]} °C · {info[mem_used]} of {info[mem_total]}"))
    }
}
```

Create `catelier/widgets/NetworkTraffic/NetworkTraffic.qml`:

```qml
import QtQuick
import Yasb.Widgets

// YASB's NetworkTraffic at Catelier's third level. Its graph and tab colors were fixed; here they come from the
// flavor (sky down, mauve up, green for the internet) and the theme's cards. It has its own tooltip.
NetworkTraffic {
    settings {
        textColor: theme.colors.textTertiary
        downColor: theme["purrlescence"]?.palette?.sky ?? theme.colors.accent
        upColor: theme["purrlescence"]?.palette?.mauve ?? theme.colors.accent
        internetColor: theme["purrlescence"]?.palette?.green ?? theme.colors.success
        tabColor: theme.colors.card
        tabBorderColor: theme.colors.cardBorder
        detailColor: theme.colors.card
        detailBorderColor: theme.colors.cardBorder
    }
}
```

- [ ] **Step 2: Write the media copies**

Create `catelier/widgets/Media/Media.qml`:

```qml
import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Media at Catelier's second level. Its playing color was a fixed green; here it's the accent
Media {
    id: media

    settings {
        textColor: theme.colors.textSecondary
        activeColor: theme.colors.accent
        maxLabelWidth: 180
        imageRadius: (theme["purrlescence"]?.radius ?? 8) * 1.5
    }

    CatelierTooltip {
        bar: media.bar
        text: media.label
    }
}
```

Create `catelier/widgets/AudioVisualizer/AudioVisualizer.qml`:

```qml
import QtQuick
import Yasb.Widgets

// YASB's AudioVisualizer, small enough for a pill, at the third level. It hides while nothing plays. It has no
// tooltip: it only moves with the sound
AudioVisualizer {
    settings {
        color: theme.colors.textTertiary
        graphHeight: 14
        barCount: 8
    }
}
```

- [ ] **Step 3: Compile**

Run: `node --test tests/qml-compile.test.js`
Expected: all pass, including the six new folders; `# fail 0`.

- [ ] **Step 4: Check it live**

Run: `Get-Content ~\.config\yasb\yasb.log -Tail 40`
Expected: no lines naming the six copies. Restart with the user's OK if a `File name case mismatch` line appears.

On screen:
- Memory, CPU, GPU and network traffic are dimmer than the media title, which is dimmer than the window title.
- The numbers keep their width as they change.
- Each metric's tooltip shows the fuller reading, for example `CPU 12% · 3800 MHz`.
- Playing audio shows the media pill with the accent-colored play state and the visualizer inside the pill's height.
- The traffic popup's graph and tabs use flavor colors, not blue and white.

- [ ] **Step 5: Commit**

```powershell
git add catelier/widgets
git commit -m "Metrics and media widgets in Catelier's style" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 8: Controls and status widgets

**Files:**
- Create: `catelier/widgets/amnweb.controlcenter/` (vendored addon, with `LICENSE`)
- Create: `catelier/widgets/CatelierControls/CatelierControls.qml`
- Create: `catelier/widgets/Systray/Systray.qml`, `catelier/widgets/Network/Network.qml`, `catelier/widgets/Bluetooth/Bluetooth.qml`, `catelier/widgets/Volume/Volume.qml`, `catelier/widgets/Github/Github.qml`, `catelier/widgets/Updates/Updates.qml`, `catelier/widgets/Dnd/Dnd.qml`, `catelier/widgets/Notifications/Notifications.qml`, `catelier/widgets/WindowsDesktops/WindowsDesktops.qml`
- Modify: `catelier/config.yaml` (add `CatelierControls`)

**Interfaces:**
- Consumes: `CatelierTooltip` (Task 6); amnweb's `ControlCenter` type and its `settings` (`textColor`, `tileRadius`, `cardRadius`).
- Uses from YASB's widgets: `connectionName` and `connectionStatus` (strings) on Network.

Controls and status are the second level. Peach (`warning`) marks something waiting for you; the accent marks focus, which is why do not disturb turns accent when it's on.

- [ ] **Step 1: Vendor amnweb's control center**

The live config folder is the repo, so `yasbc` installs it straight into place:

```powershell
yasbc addons install amnweb.controlcenter
gh api repos/amnweb/yasb-addons/contents/LICENSE --jq .content | ForEach-Object { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($_)) } | Set-Content -NoNewline -Encoding utf8 ~\projects\catelier\catelier\widgets\amnweb.controlcenter\LICENSE
Get-ChildItem ~\projects\catelier\catelier\widgets\amnweb.controlcenter
```

Expected: `ControlCenter.qml`, `manifest.json` and `LICENSE` (MIT, Copyright (c) 2026 amnweb). Read `ControlCenter.qml` once before committing it: it's someone else's code going into this repo.

- [ ] **Step 2: Write the control center copy**

Create `catelier/widgets/CatelierControls/CatelierControls.qml`:

```qml
import QtQuick
import "../amnweb.controlcenter" as Addon
import "../../lib"

// amnweb's Control Center addon with Catelier's options: the icon at the second level, and tiles and cards rounded
// like the rest of the bar. Updating the addon leaves this file alone
Addon.ControlCenter {
    id: controls

    settings {
        textColor: theme.colors.textSecondary
        tileRadius: theme["purrlescence"]?.radius ?? 8
        cardRadius: theme["purrlescence"]?.radius ?? 8
    }

    CatelierTooltip {
        bar: controls.bar
        text: qsTr("Quick settings")
    }
}
```

- [ ] **Step 3: Write the controls copies**

Create `catelier/widgets/Systray/Systray.qml`:

```qml
import QtQuick
import Yasb.Widgets

// YASB's Systray at Catelier's second level. Each tray icon has its app's own tooltip
Systray {
    settings {
        textColor: theme.colors.textSecondary
    }
}
```

Create `catelier/widgets/Network/Network.qml`:

```qml
import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's Network at Catelier's second level
Network {
    id: network

    settings {
        textColor: theme.colors.textSecondary
    }

    CatelierTooltip {
        bar: network.bar
        text: [network.connectionName, network.connectionStatus].filter(part => part !== "").join(" · ")
    }
}
```

Create `catelier/widgets/Bluetooth/Bluetooth.qml`:

```qml
import QtQuick
import Yasb.Widgets

// YASB's Bluetooth at Catelier's second level; connected shows in the accent. It has its own tooltip
Bluetooth {
    settings {
        textColor: theme.colors.textSecondary
    }
}
```

Create `catelier/widgets/Volume/Volume.qml`:

```qml
import QtQuick
import Yasb.Widgets

// YASB's Volume at Catelier's second level. It has its own tooltip
Volume {
    settings {
        textColor: theme.colors.textSecondary
    }
}
```

- [ ] **Step 4: Write the status copies**

Create `catelier/widgets/Github/Github.qml`:

```qml
import QtQuick
import Yasb.Widgets

// YASB's GitHub, shown only while there are notifications. Its badge was a fixed red; here it's peach, Catelier's
// "waiting for you". It has its own tooltip
Github {
    settings {
        hideEmpty: true
        textColor: theme.colors.textSecondary
        badgeColor: theme.colors.warning
        unreadColor: theme.colors.accent
    }
}
```

Create `catelier/widgets/Updates/Updates.qml`:

```qml
import QtQuick
import Yasb.Widgets

// YASB's Updates, shown only while updates wait, in peach. It has its own tooltip
Updates {
    settings {
        hideWhenNone: true
        textColor: theme.colors.textSecondary
    }
}
```

Create `catelier/widgets/Dnd/Dnd.qml`:

```qml
import QtQuick
import Yasb.Widgets

// YASB's do not disturb: dim while off, accent while on, since it's a focus mode. It has its own tooltip
Dnd {
    settings {
        textColor: theme.colors.textSecondary
        priorityColor: theme.colors.accent
        alarmsColor: theme.colors.accent
    }
}
```

Create `catelier/widgets/Notifications/Notifications.qml`:

```qml
import QtQuick
import Yasb.Widgets

// YASB's Notifications. Its badge was a fixed red; here it's peach. It has its own tooltip
Notifications {
    settings {
        textColor: theme.colors.textSecondary
        badgeColor: theme.colors.warning
    }
}
```

Create `catelier/widgets/WindowsDesktops/WindowsDesktops.qml`:

```qml
import QtQuick
import Yasb.Widgets
import "../../lib"

// YASB's virtual desktops, for the window manager pill on a PC without komorebi or GlazeWM. Styled like the workspace
// buttons: the current desktop on an accent tint, spacing from the theme's density
WindowsDesktops {
    id: desktops

    settings {
        textColor: theme.colors.text
        activeBackground: Qt.alpha(theme.colors.accent, 0.3)
        hoverColor: theme.colors.hover
        emptyOpacity: 0.55
        spacing: theme["purrlescence"]?.workspaceSpacing ?? 4
        buttonPadding: theme["purrlescence"]?.workspacePaddingX ?? 8
    }

    CatelierTooltip {
        bar: desktops.bar
        text: qsTr("Virtual desktops")
    }
}
```

- [ ] **Step 5: Add the control center to config.yaml**

In `catelier/config.yaml`, change the primary bar's `controls` slot to:

```yaml
      controls:
        - Systray
        - Network
        - Bluetooth
        - Volume
        - CatelierControls
```

- [ ] **Step 6: Compile**

Run: `node --test tests/qml-compile.test.js`
Expected: all pass, including `widgets\amnweb.controlcenter`, `widgets\CatelierControls` and the nine copies; `# fail 0`.

- [ ] **Step 7: Check it live**

Run: `Get-Content ~\.config\yasb\yasb.log -Tail 40`
Expected: no lines naming the new files. Restart with the user's OK if a `File name case mismatch` line appears.

On screen:
- The controls and status icons are dimmer than the window title and brighter than the metrics.
- The control center opens, with tiles rounded like the popups; at `radius: 0` they're square.
- Do not disturb turns accent when switched on in its menu.
- The notification badge is peach.
- Temporarily put `WindowsDesktops` in the primary bar's `wm` slot: the desktops show with the current one tinted. Put `KomorebiWorkspaces` back.

- [ ] **Step 8: Commit**

```powershell
git add catelier
git commit -m "Controls and status widgets, and amnweb's control center" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 9: Komorebi logic

**Files:**
- Create: `catelier/widgets/avodahrwx.komorebi/komorebi-logic.js`
- Test: `tests/komorebi-logic.test.js`

**Interfaces:**
- Produces, from `komorebi-logic.js`:
  - `layoutKey(name: string): string`: komorebic's name for a layout: `"VerticalStack"` and `"vertical_stack"` give `"vertical-stack"`, `"BSP"` gives `"bsp"`
  - `tiles(layout: string, monocle: bool): Array<[x, y, w, h]>`: fractions of a unit square
  - `layoutLabel(layout: string, monocle: bool): string`: `"Vertical stack"`, `"BSP"`, `"Monocle"`
  - `controlState(connected: bool, paused: bool): "running" | "paused" | "stopped"`
  - `parts(state: { installed, connected, paused, tile }, settings: { showControl, showLayout }): { control: bool, layout: bool, workspaces: bool }`

- [ ] **Step 1: Write the failing tests**

Create `tests/komorebi-logic.test.js`:

```js
const test = require("node:test")
const assert = require("node:assert/strict")
const path = require("node:path")
const { config } = require("./helpers/yasb")

const logic = require(path.join(config, "widgets", "avodahrwx.komorebi", "komorebi-logic.js"))
const auto = { showControl: "auto", showLayout: "auto" }
const running = { installed: true, connected: true, paused: false, tile: true }
const stopped = { installed: true, connected: false, paused: false, tile: false }

test("layout names in komorebic's form", () => {
    assert.equal(logic.layoutKey("VerticalStack"), "vertical-stack")
    assert.equal(logic.layoutKey("UltrawideVerticalStack"), "ultrawide-vertical-stack")
    assert.equal(logic.layoutKey("RightMainVerticalStack"), "right-main-vertical-stack")
    assert.equal(logic.layoutKey("BSP"), "bsp")
    assert.equal(logic.layoutKey("vertical_stack"), "vertical-stack")
    assert.equal(logic.layoutKey(""), "")
})

test("layout labels", () => {
    assert.equal(logic.layoutLabel("VerticalStack", false), "Vertical stack")
    assert.equal(logic.layoutLabel("bsp", false), "BSP")
    assert.equal(logic.layoutLabel("Grid", true), "Monocle")
})

test("each layout draws distinct tiles inside the square", () => {
    const names = ["bsp", "columns", "rows", "grid", "scrolling", "vertical-stack", "horizontal-stack",
        "ultrawide-vertical-stack", "right-main-vertical-stack"]
    const drawings = names.map(name => JSON.stringify(logic.tiles(name, false)))
    assert.equal(new Set(drawings).size, names.length)
    for (const name of names)
        for (const [x, y, w, h] of logic.tiles(name, false)) {
            assert.ok(x >= 0 && y >= 0 && w > 0 && h > 0, name)
            assert.ok(x + w <= 1.0001 && y + h <= 1.0001, name)
        }
    assert.deepEqual(logic.tiles("Columns", true), [[0, 0, 1, 1]])
    assert.equal(logic.tiles("Custom", false).length, 2)
})

test("control state", () => {
    assert.equal(logic.controlState(false, false), "stopped")
    assert.equal(logic.controlState(true, true), "paused")
    assert.equal(logic.controlState(true, false), "running")
})

test("what shows when, with auto", () => {
    assert.deepEqual(logic.parts(stopped, auto), { control: true, layout: false, workspaces: false })
    assert.deepEqual(logic.parts({ ...running, paused: true }, auto), { control: true, layout: false, workspaces: true })
    assert.deepEqual(logic.parts(running, auto), { control: false, layout: true, workspaces: true })
    assert.deepEqual(logic.parts({ ...running, tile: false }, auto), { control: false, layout: false, workspaces: true })
})

test("always and never override auto; the drawing still needs komorebi running", () => {
    assert.deepEqual(logic.parts(running, { showControl: "always", showLayout: "never" }),
        { control: true, layout: false, workspaces: true })
    assert.deepEqual(logic.parts(stopped, { showControl: "never", showLayout: "always" }),
        { control: false, layout: false, workspaces: false })
})

test("not installed hides everything", () => {
    assert.deepEqual(logic.parts({ ...running, installed: false }, { showControl: "always", showLayout: "always" }),
        { control: false, layout: false, workspaces: false })
})
```

- [ ] **Step 2: Run them to see them fail**

Run: `node --test tests/komorebi-logic.test.js`
Expected: FAIL with `Cannot find module '...komorebi-logic.js'`

- [ ] **Step 3: Write the logic**

Create `catelier/widgets/avodahrwx.komorebi/komorebi-logic.js`:

```js
// The rules behind Catelier's Komorebi widget: which parts show in each state, and the small drawing of each layout.
// Plain JavaScript: QML imports it with `import "komorebi-logic.js" as Logic`, and Node loads it for the tests.

// Each layout as tiles in a unit square, [x, y, width, height]: a tiny picture of where its windows go
var TILES = {
    "bsp": [[0, 0, 0.5, 1], [0.5, 0, 0.5, 0.5], [0.5, 0.5, 0.25, 0.5], [0.75, 0.5, 0.25, 0.5]],
    "columns": [[0, 0, 1 / 3, 1], [1 / 3, 0, 1 / 3, 1], [2 / 3, 0, 1 / 3, 1]],
    "rows": [[0, 0, 1, 1 / 3], [0, 1 / 3, 1, 1 / 3], [0, 2 / 3, 1, 1 / 3]],
    "grid": [[0, 0, 0.5, 0.5], [0.5, 0, 0.5, 0.5], [0, 0.5, 0.5, 0.5], [0.5, 0.5, 0.5, 0.5]],
    "scrolling": [[0, 0, 0.4, 1], [0.45, 0, 0.4, 1], [0.9, 0, 0.1, 1]],
    "vertical-stack": [[0, 0, 0.5, 1], [0.5, 0, 0.5, 0.5], [0.5, 0.5, 0.5, 0.5]],
    "horizontal-stack": [[0, 0, 1, 0.5], [0, 0.5, 0.5, 0.5], [0.5, 0.5, 0.5, 0.5]],
    "ultrawide-vertical-stack": [[0.25, 0, 0.5, 1], [0, 0, 0.25, 1], [0.75, 0, 0.25, 0.5], [0.75, 0.5, 0.25, 0.5]],
    "right-main-vertical-stack": [[0.5, 0, 0.5, 1], [0, 0, 0.5, 0.5], [0, 0.5, 0.5, 0.5]],
    "monocle": [[0, 0, 1, 1]],
}

// A custom layout, or one komorebi adds later
var OTHER_TILES = [[0, 0, 0.5, 1], [0.5, 0, 0.5, 1]]

function layoutKey(name) {
    return String(name || "").replace(/([a-z0-9])([A-Z])/g, "$1-$2").replace(/[_\s]+/g, "-").toLowerCase()
}

function tiles(layout, monocle) {
    return monocle ? TILES.monocle : TILES[layoutKey(layout)] || OTHER_TILES
}

function layoutLabel(layout, monocle) {
    if (monocle)
        return "Monocle"
    var key = layoutKey(layout)
    if (key === "bsp")
        return "BSP"
    var words = key.split("-").join(" ")
    return words.charAt(0).toUpperCase() + words.slice(1)
}

function controlState(connected, paused) {
    return !connected ? "stopped" : paused ? "paused" : "running"
}

function choose(mode, automatic) {
    return mode === "always" ? true : mode === "never" ? false : automatic
}

// Control, "auto": while komorebi is stopped or paused, when its buttons are needed. Layout, "auto": while komorebi
// runs and the active workspace tiles; never while komorebi is stopped, since there's nothing to draw. Nothing at all
// when komorebi isn't installed.
function parts(state, settings) {
    if (!state.installed)
        return { control: false, layout: false, workspaces: false }
    var control = controlState(state.connected, state.paused)
    return {
        control: choose(settings.showControl, control !== "running"),
        layout: state.connected && choose(settings.showLayout, control === "running" && state.tile),
        workspaces: state.connected,
    }
}

if (typeof module !== "undefined")
    module.exports = { TILES, layoutKey, tiles, layoutLabel, controlState, parts }
```

- [ ] **Step 4: Run them to see them pass**

Run: `node --test tests/komorebi-logic.test.js`
Expected: `# pass 7`, `# fail 0`

- [ ] **Step 5: Commit**

```powershell
git add catelier/widgets/avodahrwx.komorebi tests/komorebi-logic.test.js
git commit -m "Komorebi widget: visibility rules and layout drawings" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 10: Komorebi widget

**Files:**
- Create: `catelier/widgets/avodahrwx.komorebi/LayoutGlyph.qml`
- Create: `catelier/widgets/avodahrwx.komorebi/Komorebi.qml`
- Create: `catelier/widgets/avodahrwx.komorebi/CatelierTooltip.qml` (copy of `catelier/lib/CatelierTooltip.qml`)
- Create: `catelier/widgets/avodahrwx.komorebi/manifest.json`
- Modify: `catelier/config.yaml`

**Interfaces:**
- Consumes: `komorebi-logic.js` (Task 9); YASB's `KomorebiWorkspacesModel` (`connected`, `paused`, `workspaces` with `active`, `layout`, `tile`, `monocle`), the `KomorebiWorkspaces` widget and its `settings`, `Process`, `BackdropPopup`.
- Produces: `LayoutGlyph` (`property var tiles`, `property color color`; 16 × 12 by default), reused by the GlazeWM widget in Task 11. `Komorebi` exposes `readonly property bool shown`.

- [ ] **Step 1: Write the layout drawing**

Create `catelier/widgets/avodahrwx.komorebi/LayoutGlyph.qml`:

```qml
pragma ComponentBehavior: Bound

import QtQuick

// A small drawing of a window layout: one outlined tile for each window position, as [x, y, width, height] fractions
Item {
    id: glyph

    property var tiles: []
    property color color

    implicitWidth: 16
    implicitHeight: 12

    Repeater {
        model: glyph.tiles

        Rectangle {
            required property var modelData

            x: Math.round(modelData[0] * glyph.width)
            y: Math.round(modelData[1] * glyph.height)
            width: Math.max(2, Math.round((modelData[0] + modelData[2]) * glyph.width) - x - 1)
            height: Math.max(2, Math.round((modelData[1] + modelData[3]) * glyph.height) - y - 1)
            radius: 1
            color: Qt.alpha(glyph.color, 0.25)
            border.width: 1
            border.color: glyph.color
        }
    }
}
```

- [ ] **Step 2: Write the widget**

Copy the tooltip in:

```powershell
Copy-Item catelier\lib\CatelierTooltip.qml catelier\widgets\avodahrwx.komorebi\
```

Create `catelier/widgets/avodahrwx.komorebi/Komorebi.qml`:

```qml
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import Yasb.Widgets
import "komorebi-logic.js" as Logic

// Komorebi for Catelier: komorebi's workspaces, a small drawing of the active workspace's layout, and komorebi's state,
// each shown only while it's useful. Click the drawing for a menu of layouts, or middle-click it for monocle. Click the
// state for start, stop, reload and pause. Without komorebi (https://github.com/LGUG2Z/komorebi) installed, the widget
// hides.
Item {
    id: root

    component Icons: QtObject {
        property string control
        property string start
        property string stop
        property string reload
        property string pause
    }

    component Settings: QtObject {
        required property Theme theme
        readonly property var purr: theme["purrlescence"] ?? null

        // "auto": only while komorebi is stopped or paused, when its buttons are needed. Or "always" or "never"
        property string showControl: "auto"
        // "auto": only while komorebi runs, isn't paused, and the active workspace tiles. Or "always" or "never"
        property string showLayout: "auto"
        // Layouts in the layout menu, as komorebic names them
        property list<string> layouts: ["bsp", "columns", "rows", "grid", "scrolling", "vertical-stack",
            "horizontal-stack", "ultrawide-vertical-stack", "right-main-vertical-stack"]
        // komorebic, or its full path, and the arguments each button passes to it
        property string komorebic: "komorebic"
        property list<string> startArgs: ["start"]
        property list<string> stopArgs: ["stop"]
        property list<string> reloadArgs: ["reload-configuration"]
        property list<string> pauseArgs: ["toggle-pause"]
        // Workspace buttons, passed to YASB's KomorebiWorkspaces. Labels can use {index} and {name}
        property bool hideEmptyWorkspaces: false
        property string emptyLabel: "{index}"
        property string populatedLabel: "{index}"
        property string activeLabel: "{index}"
        property bool enableScrollSwitching: true
        property real emptyOpacity: 0.55
        property int workspacePaddingX: purr?.workspacePaddingX ?? 8
        property int workspacePaddingY: purr?.workspacePaddingY ?? 4
        property int workspaceSpacing: purr?.workspaceSpacing ?? 4
        // Space between the parts
        property int spacing: purr ? Math.round(purr.widgetSpacing / 2) : 6
        property color textColor: theme.colors.text
        property color activeWorkspaceColor: Qt.alpha(theme.colors.accent, 0.3)
        property color hoveredWorkspaceColor: theme.colors.hover
        property color layoutColor: theme.colors.textSecondary
        // komorebi's state. Running isn't colored: color means something needs you
        property color runningColor: theme.colors.textSecondary
        property color pausedColor: theme.colors.warning
        property color stoppedColor: theme.colors.critical
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            control: "\uf0e2"
            start: "\ue768"
            stop: "\ue71a"
            reload: "\ue72c"
            pause: "\ue769"
        }
        property real itemRadius: purr?.itemRadius ?? 4
        property int popupWidth: 300
        property int popupPadding: purr?.popupPadding ?? 12
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupDividerColor: theme.colors.divider
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int menuWidth: 240
        property color menuColor: theme.menu.background
        property color menuBorderColor: theme.menu.border
        property color menuTextColor: theme.colors.text
        property real menuRadius: theme.menu.radius
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
    }

    // A button in the popup
    component ActionButton: Rectangle {
        id: button

        required property Settings settings
        required property Theme theme
        required property string icon
        required property string label

        signal triggered()

        implicitWidth: buttonRow.implicitWidth + 24
        implicitHeight: 32
        radius: settings.itemRadius
        color: !enabled ? theme.colors.control : buttonArea.pressed ? theme.colors.controlPressed
            : buttonArea.containsMouse ? theme.colors.controlHover : theme.colors.control
        border.width: 1
        border.color: theme.colors.controlBorder
        opacity: enabled ? 1 : 0.5
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.onPressAction: {
            if (enabled)
                triggered()
        }

        Row {
            id: buttonRow

            anchors.centerIn: parent
            spacing: 6

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: button.icon
                textFormat: Text.PlainText
                color: button.settings.popupTextColor
                font.family: button.settings.popupIconFont.family
                font.weight: button.settings.popupIconFont.weight
                font.variableAxes: button.settings.popupIconFont.variableAxes
                font.pixelSize: 14
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: button.label
                textFormat: Text.PlainText
                color: button.settings.popupTextColor
                font: button.settings.popupFont
            }
        }

        MouseArea {
            id: buttonArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.triggered()
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property string edge: bar.edge
    // null until known. A full path counts as installed; a bare name is looked up on PATH
    property var installed: /[\\/]/.test(settings.komorebic) ? true : null
    readonly property var activeWorkspace: komorebi.workspaces.find(workspace => workspace.active) ?? null
    readonly property string komorebiState: Logic.controlState(komorebi.connected, komorebi.paused)
    readonly property bool stopped: komorebiState === "stopped"
    readonly property var parts: Logic.parts({
        installed: installed === true,
        connected: komorebi.connected,
        paused: komorebi.paused,
        tile: activeWorkspace?.tile ?? false,
    }, { showControl: settings.showControl, showLayout: settings.showLayout })
    readonly property bool shown: parts.control || parts.layout || parts.workspaces
    readonly property color stateColor: stopped ? settings.stoppedColor
        : komorebiState === "paused" ? settings.pausedColor : settings.runningColor
    readonly property string stateText: stopped ? qsTr("Stopped")
        : komorebiState === "paused" ? qsTr("Paused") : qsTr("Running")
    readonly property string versionText: String(versionReader.output ?? "").split("\n")[0].trim()
    readonly property string layoutName: Logic.layoutLabel(activeWorkspace?.layout ?? "", activeWorkspace?.monocle ?? false)

    function runKomorebic(args: var) {
        komorebicRun.command = [settings.komorebic].concat(args)
        komorebicRun.run()
    }

    // Under the control part, on the bar's side away from the screen edge, kept on the screen
    function placePopup() {
        const start = controlPart.mapToGlobal(0, 0)
        const gap = settings.popupGap
        let px = start.x + (controlPart.width - popup.width) / 2
        let py = edge === "bottom" ? start.y - popup.height - gap : start.y + controlPart.height + gap
        const screen = root.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8))
        py = Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + screen.desktopAvailableHeight - popup.height - 8))
        popup.x = Math.round(px)
        popup.y = Math.round(py)
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        versionReader.run()
        placePopup()
        popup.open()
    }

    function toggleLayoutMenu() {
        if (layoutMenu.visible) {
            layoutMenu.close()
            return
        }
        const gap = settings.popupGap
        layoutMenu.popup(layoutPart, 0, edge === "bottom" ? -layoutMenu.height - gap : layoutPart.height + gap)
    }

    implicitWidth: shown ? row.implicitWidth : 0
    implicitHeight: row.implicitHeight
    visible: shown

    Component.onCompleted: {
        if (installed === null)
            finder.run()
    }

    // The popup is a separate window, so hide it when the widget is destroyed
    Component.onDestruction: popup.hide()

    KomorebiWorkspacesModel {
        id: komorebi

        screenName: root.bar.screenName
    }

    Process {
        id: finder

        command: ["where.exe", root.settings.komorebic]
        onFinished: root.installed = true
        onFailed: root.installed = false
    }

    Process {
        id: komorebicRun
    }

    Process {
        id: versionReader

        command: [root.settings.komorebic, "--version"]
    }

    // Hides the popup with the bar, and keeps it next to the widget when the bar moves or the popup grows
    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) root.placePopup() }
        function onYChanged() { if (popup.visible) root.placePopup() }
    }

    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) root.placePopup() }
    }

    Row {
        id: row

        height: parent.height

        Item {
            id: controlPart

            width: root.parts.control ? controlIcon.implicitWidth
                + (root.parts.layout || root.parts.workspaces ? root.settings.spacing : 0) : 0
            height: parent.height
            clip: true
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("komorebi: %1").arg(root.stateText)
            Accessible.onPressAction: root.togglePopup()

            Behavior on width {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }

            Text {
                id: controlIcon

                anchors.verticalCenter: parent.verticalCenter
                text: root.settings.icons.control
                textFormat: Text.PlainText
                color: root.stateColor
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
                text: qsTr("komorebi: %1").arg(root.stateText)
            }
        }

        Item {
            id: layoutPart

            width: root.parts.layout ? glyph.width + (root.parts.workspaces ? root.settings.spacing : 0) : 0
            height: parent.height
            clip: true
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Layout: %1").arg(root.layoutName)
            Accessible.onPressAction: root.toggleLayoutMenu()

            Behavior on width {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }

            LayoutGlyph {
                id: glyph

                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 12
                tiles: Logic.tiles(root.activeWorkspace?.layout ?? "", root.activeWorkspace?.monocle ?? false)
                color: root.settings.layoutColor
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton)
                        root.runKomorebic(["toggle-monocle"])
                    else
                        root.toggleLayoutMenu()
                }
            }

            CatelierTooltip {
                bar: root.bar
                text: root.layoutName
            }
        }

        KomorebiWorkspaces {
            id: workspaceButtons

            anchors.verticalCenter: parent.verticalCenter
            bar: root.bar
            visible: root.parts.workspaces

            settings {
                hideIfOffline: true
                offlineLabel: ""
                floatOverrideLabel: ""
                hideEmptyWorkspaces: root.settings.hideEmptyWorkspaces
                emptyLabel: root.settings.emptyLabel
                populatedLabel: root.settings.populatedLabel
                activeLabel: root.settings.activeLabel
                enableScrollSwitching: root.settings.enableScrollSwitching
                emptyOpacity: root.settings.emptyOpacity
                horizontalPadding: root.settings.workspacePaddingX
                verticalPadding: root.settings.workspacePaddingY
                spacing: root.settings.workspaceSpacing
                textColor: root.settings.textColor
                activeColor: root.settings.activeWorkspaceColor
                hoveredColor: root.settings.hoveredWorkspaceColor
            }
        }
    }

    Menu {
        id: layoutMenu

        // A window of its own, so it shows whole outside the bar
        popupType: Popup.Window
        // A press on the drawing that opened it is left to the drawing, which closes it again
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        // Its window is reused, and Windows would show it under another window raised since
        onAboutToShow: contentItem.Window.window?.raise()
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: root.settings.menuOpenDuration; easing.type: Easing.OutCubic }
        }
        topInset: 0
        leftInset: 0
        rightInset: 0
        bottomInset: 0
        font: root.settings.menuFont
        palette.active.text: root.settings.menuTextColor
        palette.inactive.text: root.settings.menuTextColor

        background: Rectangle {
            implicitWidth: root.settings.menuWidth
            radius: root.settings.menuRadius
            color: root.settings.menuColor
            border.color: root.settings.menuBorderColor
        }

        Instantiator {
            model: root.settings.layouts

            delegate: MenuItem {
                id: layoutItem

                required property string modelData

                text: Logic.layoutLabel(modelData, false)
                checkable: true
                checked: Logic.layoutKey(root.activeWorkspace?.layout ?? "") === modelData
                onTriggered: root.runKomorebic(["change-layout", modelData])

                contentItem: Row {
                    spacing: 10

                    LayoutGlyph {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 12
                        tiles: Logic.tiles(layoutItem.modelData, false)
                        color: layoutItem.checked ? root.theme.colors.accent : root.settings.menuTextColor
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: layoutItem.text
                        textFormat: Text.PlainText
                        font: layoutItem.font
                        color: root.settings.menuTextColor
                    }
                }
            }

            onObjectAdded: (index, object) => layoutMenu.insertItem(index, object)
            onObjectRemoved: (index, object) => layoutMenu.removeItem(object)
        }
    }

    BackdropPopup {
        id: popup

        property real reveal: 0

        title: "komorebi"
        width: root.settings.popupWidth
        height: popupContent.implicitHeight
        anchor: controlPart
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible)
                reveal = 0
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: root.settings.popupRadius
            color: root.settings.popupColor
            border.width: 1
            border.color: root.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.85 + popup.reveal * 0.15
            transformOrigin: root.edge === "bottom" ? Item.Bottom : Item.Top

            ColumnLayout {
                id: popupContent

                width: parent.width
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.margins: root.settings.popupPadding

                    Text {
                        Layout.fillWidth: true
                        text: "komorebi"
                        textFormat: Text.PlainText
                        color: root.settings.popupTextColor
                        font: root.settings.popupTitleFont
                    }

                    Text {
                        text: root.stateText
                        textFormat: Text.PlainText
                        color: root.stateColor
                        font: root.settings.popupFont
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: root.settings.popupDividerColor
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: root.settings.popupPadding
                    Layout.rightMargin: root.settings.popupPadding
                    Layout.topMargin: root.settings.popupPadding
                    visible: text !== ""
                    text: root.versionText
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                }

                Flow {
                    Layout.fillWidth: true
                    Layout.margins: root.settings.popupPadding
                    spacing: 8

                    ActionButton {
                        settings: root.settings
                        theme: root.theme
                        icon: root.stopped ? root.settings.icons.start : root.settings.icons.stop
                        label: root.stopped ? qsTr("Start") : qsTr("Stop")
                        onTriggered: root.runKomorebic(root.stopped ? root.settings.startArgs : root.settings.stopArgs)
                    }

                    ActionButton {
                        settings: root.settings
                        theme: root.theme
                        enabled: !root.stopped
                        icon: root.settings.icons.reload
                        label: qsTr("Reload")
                        onTriggered: root.runKomorebic(root.settings.reloadArgs)
                    }

                    ActionButton {
                        settings: root.settings
                        theme: root.theme
                        enabled: !root.stopped
                        icon: root.komorebiState === "paused" ? root.settings.icons.start : root.settings.icons.pause
                        label: root.komorebiState === "paused" ? qsTr("Resume") : qsTr("Pause")
                        onTriggered: root.runKomorebic(root.settings.pauseArgs)
                    }
                }
            }
        }
    }
}
```

Create `catelier/widgets/avodahrwx.komorebi/manifest.json`:

```json
{
  "id": "avodahrwx.komorebi",
  "type": "widget",
  "title": "Komorebi: workspaces, layout and state",
  "description": "komorebi's workspaces, a drawing of the active layout with a menu to change it, and komorebi's state with start, stop, reload and pause, each shown only when useful",
  "version": 1,
  "released": "2026-12-02"
}
```

- [ ] **Step 3: Use it in config.yaml**

In `catelier/config.yaml`, change the `wm` slot on both bars to:

```yaml
      wm:
        - avodahrwx.komorebi
```

- [ ] **Step 4: Compile and test**

Run: `node --test`
Expected: all pass, including `widgets\avodahrwx.komorebi compiles and its manifest is valid` and `avodahrwx.komorebi has the same CatelierTooltip.qml as lib`; `# fail 0`.

- [ ] **Step 5: Check it live**

Run: `Get-Content ~\.config\yasb\yasb.log -Tail 40`
Expected: no lines naming `Komorebi.qml`, `LayoutGlyph.qml` or `komorebi-logic.js`. Restart with the user's OK if a `File name case mismatch` line appears.

Some of these stop or pause komorebi, which rearranges the user's windows: ask the user before each one.

| Do | Expect in the `wm` pill |
| --- | --- |
| Nothing (komorebi running, tiling workspace) | Layout drawing, then workspaces; no control icon |
| Hover the drawing | Tooltip with the layout's name |
| Click the drawing, pick Columns | A menu of drawings and names, the current one checked; the workspace changes to columns and the drawing follows |
| Middle-click the drawing | Monocle on, the drawing is one tile; middle-click again to undo |
| `komorebic toggle-pause` | A peach control icon appears and the drawing goes; run it again to undo |
| `komorebic stop` | Only a red control icon. Click it: a popup with Stopped, the version, Start enabled, Reload and Pause dimmed. Press Start |
| `showControl: "always"` in the widget's settings | The control icon stays while running, in the second-level color. Put back `"auto"` |
| `komorebic: "komorebic-missing"` in the widget's settings | The whole pill disappears. Put back `"komorebic"` |

Parts slide in and out over 150 ms, and the pill never shows an empty gap.

- [ ] **Step 6: Commit**

```powershell
git add catelier
git commit -m "Komorebi widget: workspaces, layout and state in one pill" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 11: GlazeWM widget

**Files:**
- Create: `catelier/widgets/avodahrwx.glazewm/glazewm-logic.js`
- Create: `catelier/widgets/avodahrwx.glazewm/Glazewm.qml`
- Create: `catelier/widgets/avodahrwx.glazewm/LayoutGlyph.qml` (copy of the Komorebi widget's)
- Create: `catelier/widgets/avodahrwx.glazewm/CatelierTooltip.qml` (copy of `catelier/lib/CatelierTooltip.qml`)
- Create: `catelier/widgets/avodahrwx.glazewm/manifest.json`
- Overwrite: `tests/tooltip-copies.test.js` (also keeps the two LayoutGlyph.qml copies identical)
- Test: `tests/glazewm-logic.test.js`

**Interfaces:**
- Consumes: `LayoutGlyph` (Task 10); YASB's `GlazewmTiling` (`connected`, `direction`, `toggleTilingDirection()`), `GlazewmBindingModes` (`active`, `displayName`, `disableBindingMode()`), and the `GlazewmWorkspaces` widget with its `settings`.
- Produces, from `glazewm-logic.js`: `parts(state: { connected, bindingActive }, settings: { showBindingMode, showDirection }): { bindingMode, direction, workspaces }`, `directionTiles(direction: string)`, `directionLabel(direction: string): string`. `Glazewm` exposes `readonly property bool shown`.

- [ ] **Step 1: Write the failing tests**

Create `tests/glazewm-logic.test.js`:

```js
const test = require("node:test")
const assert = require("node:assert/strict")
const path = require("node:path")
const { config } = require("./helpers/yasb")

const logic = require(path.join(config, "widgets", "avodahrwx.glazewm", "glazewm-logic.js"))
const auto = { showBindingMode: "auto", showDirection: "auto" }

test("nothing while GlazeWM isn't running", () => {
    assert.deepEqual(logic.parts({ connected: false, bindingActive: false }, { showBindingMode: "always", showDirection: "always" }),
        { bindingMode: false, direction: false, workspaces: false })
})

test("auto: the binding mode only while one is on", () => {
    assert.deepEqual(logic.parts({ connected: true, bindingActive: false }, auto),
        { bindingMode: false, direction: true, workspaces: true })
    assert.deepEqual(logic.parts({ connected: true, bindingActive: true }, auto),
        { bindingMode: true, direction: true, workspaces: true })
})

test("always and never", () => {
    assert.deepEqual(logic.parts({ connected: true, bindingActive: false }, { showBindingMode: "always", showDirection: "never" }),
        { bindingMode: true, direction: false, workspaces: true })
})

test("direction drawings and labels", () => {
    assert.deepEqual(logic.directionTiles("horizontal"), [[0, 0, 0.5, 1], [0.5, 0, 0.5, 1]])
    assert.deepEqual(logic.directionTiles("vertical"), [[0, 0, 1, 0.5], [0, 0.5, 1, 0.5]])
    assert.equal(logic.directionLabel("horizontal"), "New windows open beside")
    assert.equal(logic.directionLabel("vertical"), "New windows open below")
    assert.equal(logic.directionLabel(""), "")
})
```

Overwrite `tests/tooltip-copies.test.js`:

```js
// Each custom widget carries its own copies of shared files, since an addon must hold every file it needs. They must
// match their source: CatelierTooltip.qml from catelier/lib, LayoutGlyph.qml from the Komorebi widget.
const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const { config } = require("./helpers/yasb")

const widgets = path.join(config, "widgets")
const custom = fs.existsSync(widgets) ? fs.readdirSync(widgets).filter(name => name.startsWith("avodahrwx.")) : []
const tooltip = path.join(config, "lib", "CatelierTooltip.qml")
const glyph = path.join(widgets, "avodahrwx.komorebi", "LayoutGlyph.qml")

function assertSame(copy, source) {
    assert.ok(fs.existsSync(copy), `${copy} is missing; copy it from ${source}`)
    assert.equal(fs.readFileSync(copy, "utf8"), fs.readFileSync(source, "utf8"), `${copy} differs from ${source}`)
}

test("the tooltip exists in lib", () => {
    assert.ok(fs.existsSync(tooltip))
})

for (const name of custom) {
    test(`${name} has the same CatelierTooltip.qml as lib`, () => {
        assertSame(path.join(widgets, name, "CatelierTooltip.qml"), tooltip)
    })
}

test("the GlazeWM widget has the same LayoutGlyph.qml as the Komorebi widget",
    { skip: !custom.includes("avodahrwx.glazewm") }, () => {
        assertSame(path.join(widgets, "avodahrwx.glazewm", "LayoutGlyph.qml"), glyph)
    })
```

Run: `node --test tests/glazewm-logic.test.js`
Expected: FAIL with `Cannot find module '...glazewm-logic.js'`

- [ ] **Step 2: Write the logic**

Create `catelier/widgets/avodahrwx.glazewm/glazewm-logic.js`:

```js
// The rules behind Catelier's GlazeWM widget: which parts show, and the drawing of the tiling direction.
// Plain JavaScript: QML imports it with `import "glazewm-logic.js" as Logic`, and Node loads it for the tests.

function choose(mode, automatic) {
    return mode === "always" ? true : mode === "never" ? false : automatic
}

// Binding mode, "auto": only while one is on. Direction, "auto": while GlazeWM runs. Nothing while it doesn't.
function parts(state, settings) {
    if (!state.connected)
        return { bindingMode: false, direction: false, workspaces: false }
    return {
        bindingMode: choose(settings.showBindingMode, state.bindingActive),
        direction: choose(settings.showDirection, true),
        workspaces: true,
    }
}

// Two tiles side by side for horizontal, one above the other for vertical
function directionTiles(direction) {
    return direction === "vertical" ? [[0, 0, 1, 0.5], [0, 0.5, 1, 0.5]] : [[0, 0, 0.5, 1], [0.5, 0, 0.5, 1]]
}

function directionLabel(direction) {
    return direction === "vertical" ? "New windows open below"
        : direction === "horizontal" ? "New windows open beside" : ""
}

if (typeof module !== "undefined")
    module.exports = { parts, directionTiles, directionLabel }
```

Run: `node --test tests/glazewm-logic.test.js`
Expected: `# pass 4`, `# fail 0`

- [ ] **Step 3: Write the widget**

Copy the shared files in:

```powershell
Copy-Item catelier\lib\CatelierTooltip.qml catelier\widgets\avodahrwx.glazewm\
Copy-Item catelier\widgets\avodahrwx.komorebi\LayoutGlyph.qml catelier\widgets\avodahrwx.glazewm\
```

Create `catelier/widgets/avodahrwx.glazewm/Glazewm.qml`:

```qml
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Yasb
import Yasb.Bar
import Yasb.Themes
import Yasb.Widgets
import "glazewm-logic.js" as Logic

// GlazeWM for Catelier: GlazeWM's workspaces, the direction new windows open in, and the active binding mode, each
// shown only while it's useful. Click the direction to switch it, or the binding mode to leave it. The widget hides
// while GlazeWM (https://github.com/glzr-io/glazewm) isn't running.
Item {
    id: root

    component Settings: QtObject {
        required property Theme theme
        readonly property var purr: theme["purrlescence"] ?? null

        // GlazeWM's IPC server
        property string serverUri: "ws://localhost:6123"
        // "auto": only while a binding mode is on. Or "always" or "never"
        property string showBindingMode: "auto"
        // "auto": while GlazeWM runs. Or "always" or "never"
        property string showDirection: "auto"
        // Workspace buttons, passed to YASB's GlazewmWorkspaces
        property bool monitorExclusive: true
        property bool enableScrollSwitching: true
        property int workspaceSpacing: purr?.workspaceSpacing ?? 4
        // Space between the parts
        property int spacing: purr ? Math.round(purr.widgetSpacing / 2) : 6
        property color textColor: theme.colors.text
        property color focusedWorkspaceColor: Qt.alpha(theme.colors.accent, 0.3)
        property color activeWorkspaceColor: theme.colors.selected
        property color hoveredWorkspaceColor: theme.colors.hover
        property color directionColor: theme.colors.textSecondary
        // A binding mode waits for you to finish it, so it's peach
        property color bindingModeColor: theme.colors.warning
        // Labels on the bar take the bar's font; parts set here replace the bar's
        property font font
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property var parts: Logic.parts({ connected: tiling.connected, bindingActive: modes.active },
        { showBindingMode: settings.showBindingMode, showDirection: settings.showDirection })
    readonly property bool shown: parts.bindingMode || parts.direction || parts.workspaces

    implicitWidth: shown ? row.implicitWidth : 0
    implicitHeight: row.implicitHeight
    visible: shown

    GlazewmTiling {
        id: tiling

        serverUri: root.settings.serverUri
    }

    GlazewmBindingModes {
        id: modes

        serverUri: root.settings.serverUri
    }

    Row {
        id: row

        height: parent.height

        Item {
            id: modePart

            width: root.parts.bindingMode ? modeLabel.implicitWidth + root.settings.spacing : 0
            height: parent.height
            clip: true
            Accessible.role: Accessible.Button
            Accessible.name: qsTr("Binding mode: %1").arg(modeLabel.text)
            Accessible.onPressAction: modes.disableBindingMode()

            Behavior on width {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }

            Label {
                id: modeLabel

                anchors.verticalCenter: parent.verticalCenter
                text: modes.active ? modes.displayName : qsTr("No mode")
                textFormat: Text.PlainText
                color: root.settings.bindingModeColor
                font: root.settings.font
            }

            MouseArea {
                anchors.fill: parent
                enabled: modes.active
                cursorShape: Qt.PointingHandCursor
                onClicked: modes.disableBindingMode()
            }

            CatelierTooltip {
                bar: root.bar
                text: modes.active ? qsTr("Click to leave %1").arg(modes.displayName) : ""
            }
        }

        Item {
            id: directionPart

            width: root.parts.direction ? glyph.width + root.settings.spacing : 0
            height: parent.height
            clip: true
            Accessible.role: Accessible.Button
            Accessible.name: Logic.directionLabel(tiling.direction)
            Accessible.onPressAction: tiling.toggleTilingDirection()

            Behavior on width {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }

            LayoutGlyph {
                id: glyph

                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 12
                tiles: Logic.directionTiles(tiling.direction)
                color: root.settings.directionColor
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: tiling.toggleTilingDirection()
            }

            CatelierTooltip {
                bar: root.bar
                text: Logic.directionLabel(tiling.direction)
            }
        }

        GlazewmWorkspaces {
            id: workspaceButtons

            anchors.verticalCenter: parent.verticalCenter
            bar: root.bar
            visible: root.parts.workspaces

            settings {
                serverUri: root.settings.serverUri
                monitorExclusive: root.settings.monitorExclusive
                hideIfOffline: true
                offlineLabel: ""
                enableScrollSwitching: root.settings.enableScrollSwitching
                spacing: root.settings.workspaceSpacing
                textColor: root.settings.textColor
                focusedColor: root.settings.focusedWorkspaceColor
                activeColor: root.settings.activeWorkspaceColor
                hoveredColor: root.settings.hoveredWorkspaceColor
            }
        }
    }
}
```

Create `catelier/widgets/avodahrwx.glazewm/manifest.json`:

```json
{
  "id": "avodahrwx.glazewm",
  "type": "widget",
  "title": "GlazeWM: workspaces, direction and mode",
  "description": "GlazeWM's workspaces, the direction new windows open in, and the active binding mode, each shown only when useful. Hides while GlazeWM isn't running",
  "version": 1,
  "released": "2026-12-02"
}
```

- [ ] **Step 4: Compile and test**

Run: `node --test`
Expected: all pass, including `widgets\avodahrwx.glazewm compiles and its manifest is valid`, both copy checks, and `# pass 4` from the GlazeWM logic; `# fail 0`.

- [ ] **Step 5: Check it live**

Put `avodahrwx.glazewm` in the primary bar's `wm` slot. With GlazeWM not running, the `wm` pill disappears and the window pill moves left; `yasb.log` has no lines naming `Glazewm.qml`. Put `avodahrwx.komorebi` back.

A full check needs GlazeWM running, which this PC doesn't use. Ask the user whether to install GlazeWM to test it, or to leave the running check to someone who uses it. With GlazeWM running and komorebi stopped: workspaces with the focused one tinted, the direction drawing switching on click, and `resize` mode showing in peach until clicked.

- [ ] **Step 6: Commit**

```powershell
git add catelier tests/glazewm-logic.test.js tests/tooltip-copies.test.js
git commit -m "GlazeWM widget: workspaces, direction and binding mode in one pill" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 12: The drives script

**Files:**
- Create: `catelier/widgets/avodahrwx.drives/drives.ps1`
- Create: `tests/fixtures/windows-drives.json`, `tests/fixtures/lhm-data.json`
- Test: `tests/drives-script.test.js`

**Interfaces:**
- Produces: `drives.ps1` prints one line of JSON, `{ disks: [...], volumes: [...] }`:
  - each disk: `number` (int, Windows' disk number), `model` (string, trimmed), `mediaType` (`"HDD"`, `"SSD"`, `"SCM"` or `"Unspecified"`), `busType` (such as `"NVMe"`, `"SATA"`, `"USB"`), `health` (`"Healthy"`, `"Warning"`, `"Unhealthy"` or `"Unknown"`), `size` (bytes)
  - each volume: `letter` (string, no colon), `label` (string), `size`, `free` (bytes), `disk` (int, the disk it's on)
- Fixtures for Task 13: the script's output and LibreHardwareMonitor's `data.json` (trimmed to the drives and one CPU) from the same PC, captured 2026-12-02.

It reads the storage classes through CIM directly: `Get-PhysicalDisk` and `Get-Partition` take about 5 seconds to load, CIM about 1. Reliability counters (temperature, wear) need admin rights, so they come from LibreHardwareMonitor instead.

- [ ] **Step 1: Write the fixtures**

Create `tests/fixtures/windows-drives.json`:

```json
{
  "disks": [
    {
      "number": 1,
      "model": "WDC WD10EZEX-00BN5A0",
      "mediaType": "HDD",
      "busType": "SATA",
      "health": "Healthy",
      "size": 1000204886016
    },
    {
      "number": 2,
      "model": "Samsung SSD 990 PRO 2TB",
      "mediaType": "SSD",
      "busType": "NVMe",
      "health": "Healthy",
      "size": 2000398934016
    },
    {
      "number": 0,
      "model": "Samsung SSD 860 EVO 1TB",
      "mediaType": "SSD",
      "busType": "SATA",
      "health": "Healthy",
      "size": 1000204886016
    }
  ],
  "volumes": [
    {
      "letter": "C",
      "label": "",
      "size": 1999203463168,
      "free": 1010112471040,
      "disk": 2
    },
    {
      "letter": "G",
      "label": "Games",
      "size": 1000202039296,
      "free": 338779516928,
      "disk": 0
    },
    {
      "letter": "S",
      "label": "store",
      "size": 1000202039296,
      "free": 377188704256,
      "disk": 1
    }
  ]
}
```

Create `tests/fixtures/lhm-data.json`:

```json
{
 "Text": "Sensor",
 "Children": [
  {
   "Text": "FIXTURE-PC",
   "Children": [
    {
     "Text": "12th Gen Intel Core i7-12700KF",
     "HardwareId": "/intelcpu/0",
     "Children": [
      {
       "Text": "Powers",
       "Children": [
        {
         "Text": "CPU Package",
         "SensorId": "/intelcpu/0/power/0",
         "Type": "Power",
         "Value": "109.8 W"
        }
       ]
      },
      {
       "Text": "Temperatures",
       "Children": [
        {
         "Text": "CPU Package",
         "SensorId": "/intelcpu/0/temperature/14",
         "Type": "Temperature",
         "Value": "79.0 °C"
        }
       ]
      }
     ]
    },
    {
     "Text": "Samsung SSD 990 PRO 2TB",
     "HardwareId": "/nvme/2",
     "Children": [
      {
       "Text": "Temperatures",
       "Children": [
        {
         "Text": "Composite Temperature",
         "SensorId": "/nvme/2/temperature/0",
         "Type": "Temperature",
         "Value": "51.0 °C"
        },
        {
         "Text": "Warning Temperature",
         "SensorId": "/nvme/2/temperature/10",
         "Type": "Temperature",
         "Value": "81.0 °C"
        },
        {
         "Text": "Critical Temperature",
         "SensorId": "/nvme/2/temperature/11",
         "Type": "Temperature",
         "Value": "84.0 °C"
        }
       ]
      },
      {
       "Text": "Load",
       "Children": [
        {
         "Text": "Used Space",
         "SensorId": "/nvme/2/load/30",
         "Type": "Load",
         "Value": "49.6 %"
        }
       ]
      },
      {
       "Text": "Levels",
       "Children": [
        {
         "Text": "Life",
         "SensorId": "/nvme/2/level/20",
         "Type": "Level",
         "Value": "97.0 %"
        },
        {
         "Text": "Available Spare",
         "SensorId": "/nvme/2/level/100",
         "Type": "Level",
         "Value": "100.0 %"
        },
        {
         "Text": "Available Spare Threshold",
         "SensorId": "/nvme/2/level/101",
         "Type": "Level",
         "Value": "10.0 %"
        }
       ]
      },
      {
       "Text": "Factors",
       "Children": [
        {
         "Text": "Power On Hours",
         "SensorId": "/nvme/2/factor/24",
         "Type": "Factor",
         "Value": "15218.000"
        }
       ]
      },
      {
       "Text": "Data",
       "Children": [
        {
         "Text": "Data Written",
         "SensorId": "/nvme/2/data/22",
         "Type": "Data",
         "Value": "39591.0 GB"
        }
       ]
      }
     ]
    },
    {
     "Text": "Samsung SSD 860 EVO 1TB ",
     "HardwareId": "/ssd/0",
     "Children": [
      {
       "Text": "Temperatures",
       "Children": [
        {
         "Text": "Temperature",
         "SensorId": "/ssd/0/temperature/0",
         "Type": "Temperature",
         "Value": "43.0 °C"
        }
       ]
      },
      {
       "Text": "Load",
       "Children": [
        {
         "Text": "Used Space",
         "SensorId": "/ssd/0/load/30",
         "Type": "Load",
         "Value": "66.1 %"
        }
       ]
      },
      {
       "Text": "Levels",
       "Children": [
        {
         "Text": "Life",
         "SensorId": "/ssd/0/level/20",
         "Type": "Level",
         "Value": "97.0 %"
        }
       ]
      },
      {
       "Text": "Factors",
       "Children": [
        {
         "Text": "Power On Hours",
         "SensorId": "/ssd/0/factor/24",
         "Type": "Factor",
         "Value": "71839.000"
        }
       ]
      },
      {
       "Text": "Data",
       "Children": [
        {
         "Text": "Data Written",
         "SensorId": "/ssd/0/data/22",
         "Type": "Data",
         "Value": "23275.0 GB"
        }
       ]
      }
     ]
    },
    {
     "Text": "WDC WD10EZEX-00BN5A0",
     "HardwareId": "/hdd/1",
     "Children": [
      {
       "Text": "Temperatures",
       "Children": [
        {
         "Text": "Temperature",
         "SensorId": "/hdd/1/temperature/0",
         "Type": "Temperature",
         "Value": "31.0 °C"
        }
       ]
      },
      {
       "Text": "Load",
       "Children": [
        {
         "Text": "Used Space",
         "SensorId": "/hdd/1/load/30",
         "Type": "Load",
         "Value": "62.3 %"
        }
       ]
      },
      {
       "Text": "Factors",
       "Children": [
        {
         "Text": "Power On Hours",
         "SensorId": "/hdd/1/factor/24",
         "Type": "Factor",
         "Value": "85319.000"
        }
       ]
      }
     ]
    }
   ]
  }
 ]
}
```

- [ ] **Step 2: Write the failing test**

Create `tests/drives-script.test.js`:

```js
// Runs drives.ps1 in Windows PowerShell 5.1, as YASB does, and checks the shape of what it prints on this PC
const test = require("node:test")
const assert = require("node:assert/strict")
const path = require("node:path")
const { spawnSync } = require("node:child_process")
const { config } = require("./helpers/yasb")

const script = path.join(config, "widgets", "avodahrwx.drives", "drives.ps1")

test("drives.ps1 prints this PC's disks and volumes", () => {
    const started = Date.now()
    const result = spawnSync("powershell.exe", ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", script],
        { encoding: "utf8", timeout: 30000 })
    assert.equal(result.status, 0, result.stderr)
    assert.ok(Date.now() - started < 10000, "took longer than 10 seconds")

    const data = JSON.parse(result.stdout)
    assert.ok(Array.isArray(data.disks) && data.disks.length > 0)
    assert.ok(Array.isArray(data.volumes) && data.volumes.length > 0)
    for (const disk of data.disks) {
        assert.equal(typeof disk.number, "number")
        assert.equal(typeof disk.model, "string")
        assert.ok(["Healthy", "Warning", "Unhealthy", "Unknown"].includes(disk.health), disk.health)
        assert.ok(disk.size > 0)
    }
    const numbers = data.disks.map(disk => disk.number)
    for (const volume of data.volumes) {
        assert.match(volume.letter, /^[A-Z]$/)
        assert.ok(numbers.includes(volume.disk), `${volume.letter}: is on disk ${volume.disk}, which isn't listed`)
        assert.ok(volume.free <= volume.size)
    }
    assert.ok(data.volumes.some(volume => volume.letter === "C"))
})
```

Run: `node --test tests/drives-script.test.js`
Expected: FAIL; PowerShell reports that the file `drives.ps1` does not exist.

- [ ] **Step 3: Write the script**

Create `catelier/widgets/avodahrwx.drives/drives.ps1`:

```powershell
# Prints this PC's physical disks and lettered volumes as one line of JSON, for Catelier's Drives widget.
# Needs no admin rights. Runs in Windows PowerShell 5.1 and PowerShell 7.
$ErrorActionPreference = 'Stop'
$storage = 'root/Microsoft/Windows/Storage'

# MSFT_PhysicalDisk's numbers, as the names Get-PhysicalDisk shows
$mediaTypes = @{ 0 = 'Unspecified'; 3 = 'HDD'; 4 = 'SSD'; 5 = 'SCM' }
$busTypes = @{
    1 = 'SCSI'; 3 = 'ATA'; 6 = 'Fibre Channel'; 7 = 'USB'; 8 = 'RAID'; 9 = 'iSCSI'; 10 = 'SAS'; 11 = 'SATA'
    12 = 'SD'; 13 = 'MMC'; 15 = 'File Backed Virtual'; 16 = 'Storage Spaces'; 17 = 'NVMe'
}
$healthStates = @{ 0 = 'Healthy'; 1 = 'Warning'; 2 = 'Unhealthy'; 5 = 'Unknown' }

function Get-EnumName([hashtable] $Table, $Value) {
    if ($null -ne $Value -and $Table.ContainsKey([int]$Value)) { $Table[[int]$Value] } else { "$Value" }
}

$disks = @(Get-CimInstance -Namespace $storage -ClassName MSFT_PhysicalDisk | ForEach-Object {
        [pscustomobject]@{
            number    = [int]$_.DeviceId
            model     = "$($_.FriendlyName)".Trim()
            mediaType = Get-EnumName $mediaTypes $_.MediaType
            busType   = Get-EnumName $busTypes $_.BusType
            health    = Get-EnumName $healthStates $_.HealthStatus
            size      = [int64]$_.Size
        }
    })

# Which disk each drive letter is on
$diskOfLetter = @{}
Get-CimInstance -Namespace $storage -ClassName MSFT_Partition |
    Where-Object { [int]$_.DriveLetter -ne 0 } |
    ForEach-Object { $diskOfLetter["$($_.DriveLetter)"] = [int]$_.DiskNumber }

$volumes = @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType = 3' | ForEach-Object {
        $letter = "$($_.DeviceID)".TrimEnd(':')
        if ($diskOfLetter.ContainsKey($letter)) {
            [pscustomobject]@{
                letter = $letter
                label  = "$($_.VolumeName)"
                size   = [int64]$_.Size
                free   = [int64]$_.FreeSpace
                disk   = $diskOfLetter[$letter]
            }
        }
    })

[pscustomobject]@{ disks = $disks; volumes = $volumes } | ConvertTo-Json -Depth 4 -Compress
```

- [ ] **Step 4: Run the test to see it pass**

Run: `node --test tests/drives-script.test.js`
Expected: `# pass 1`, `# fail 0`

- [ ] **Step 5: Commit**

```powershell
git add catelier/widgets/avodahrwx.drives tests/fixtures tests/drives-script.test.js
git commit -m "Drives widget: read disks and volumes without admin rights" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 13: Drives logic

**Files:**
- Create: `catelier/widgets/avodahrwx.drives/drives-logic.js`
- Test: `tests/drives-logic.test.js`

**Interfaces:**
- Consumes: the fixtures from Task 12.
- Produces, from `drives-logic.js`:
  - `DEFAULT_THRESHOLDS`: `{ nvmeWarnTemp: 70, nvmeCritTemp: 80, ssdWarnTemp: 60, ssdCritTemp: 70, hddWarnTemp: 50, hddCritTemp: 55, lifeWarn: 20, lifeCrit: 10, spareMargin: 10, usedWarn: 90, usedCrit: 95 }`
  - `parseLhm(root: object): Array<{ kind: "nvme"|"ssd"|"hdd", index: int, model: string, temperature?, warningTemperature?, criticalTemperature?, life?, availableSpare?, spareThreshold?, powerOnHours?, dataWrittenGB? }>`
  - `parseWindows(data: object | null): { disks: [], volumes: [] }`
  - `join(windows, lhmDrives): Array<Disk>` where `Disk` is the Windows disk plus `kind`, `detailed` (bool), `sensors` (object), `volumes` (its volumes, by letter), `system` (bool, holds C:); system disk first, then by number
  - `evaluate(disks, thresholds): { state: "ok"|"warning"|"critical", disks }`: each disk gains `status: { state, reasons: [{ level, text }] }`; each volume gains `status` and `usedPercent` (int)
  - `firstReason(report): string`, `findVolume(disks, letter)`, `barLabel(volume): string`
  - `formatBytes(bytes): string`, `formatHours(hours): string`, `formatWritten(gigabytes): string`, `describeKind(disk): string`, `volumeName(volume): string`, `volumeText(volume): string`, `stateLabel(state): string`, `readings(disk): Array<{ label, value }>`

- [ ] **Step 1: Write the failing tests**

Create `tests/drives-logic.test.js`:

```js
const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const { config, repo } = require("./helpers/yasb")

const logic = require(path.join(config, "widgets", "avodahrwx.drives", "drives-logic.js"))
const fixture = name => JSON.parse(fs.readFileSync(path.join(repo, "tests", "fixtures", name), "utf8"))
const windows = logic.parseWindows(fixture("windows-drives.json"))
const lhm = logic.parseLhm(fixture("lhm-data.json"))

function disk(overrides) {
    return {
        number: 0, model: "Test", mediaType: "SSD", busType: "SATA", health: "Healthy", size: 1e12, kind: "ssd",
        detailed: true, sensors: {}, volumes: [], system: false, ...overrides,
    }
}

test("LibreHardwareMonitor: the three drives and their readings, not the CPU", () => {
    assert.deepEqual(lhm.map(drive => `${drive.kind}/${drive.index}`), ["nvme/2", "ssd/0", "hdd/1"])
    const [nvme, ssd, hdd] = lhm
    assert.equal(nvme.model, "Samsung SSD 990 PRO 2TB")
    assert.equal(nvme.temperature, 51)
    assert.equal(nvme.warningTemperature, 81)
    assert.equal(nvme.criticalTemperature, 84)
    assert.equal(nvme.life, 97)
    assert.equal(nvme.availableSpare, 100)
    assert.equal(nvme.spareThreshold, 10)
    assert.equal(nvme.powerOnHours, 15218)
    assert.equal(nvme.dataWrittenGB, 39591)
    assert.equal(ssd.model, "Samsung SSD 860 EVO 1TB")
    assert.equal(ssd.temperature, 43)
    assert.equal(hdd.life, undefined)
    assert.equal(hdd.powerOnHours, 85319)
})

test("parseLhm and parseWindows take bad input quietly", () => {
    assert.deepEqual(logic.parseLhm(null), [])
    assert.deepEqual(logic.parseLhm({}), [])
    assert.deepEqual(logic.parseWindows(null), { disks: [], volumes: [] })
})

test("join: each disk gets its readings and volumes, system disk first", () => {
    const disks = logic.join(windows, lhm)
    assert.deepEqual(disks.map(d => d.number), [2, 0, 1])
    assert.equal(disks[0].system, true)
    assert.equal(disks[0].kind, "nvme")
    assert.equal(disks[0].sensors.temperature, 51)
    assert.deepEqual(disks[0].volumes.map(v => v.letter), ["C"])
    assert.equal(disks[1].kind, "ssd")
    assert.deepEqual(disks[1].volumes.map(v => v.letter), ["G"])
    assert.equal(disks[2].kind, "hdd")
    assert.equal(disks[2].sensors.powerOnHours, 85319)
    assert.ok(disks.every(d => d.detailed))
})

test("join: without LibreHardwareMonitor, Windows data only", () => {
    const disks = logic.join(windows, [])
    assert.deepEqual(disks.map(d => d.kind), ["nvme", "ssd", "hdd"])
    assert.ok(disks.every(d => !d.detailed && Object.keys(d.sensors).length === 0))
})

test("join: a model match wins when the numbers disagree", () => {
    const moved = lhm.map(drive => ({ ...drive, index: drive.index + 10 }))
    const disks = logic.join(windows, moved)
    assert.equal(disks[0].sensors.temperature, 51)
    assert.equal(disks[2].sensors.powerOnHours, 85319)
})

test("evaluate: this PC's drives are healthy", () => {
    const report = logic.evaluate(logic.join(windows, lhm))
    assert.equal(report.state, "ok")
    assert.deepEqual(report.disks[0].volumes[0].usedPercent, 49)
    assert.equal(logic.firstReason(report), "")
})

test("temperatures: the NVMe drive's own limits, otherwise the defaults by type", () => {
    const nvme = disk({ kind: "nvme", sensors: { temperature: 81, warningTemperature: 81, criticalTemperature: 84 } })
    const [checked] = logic.evaluate([nvme]).disks
    assert.equal(checked.status.state, "warning")
    assert.equal(checked.status.reasons[0].text, "Temperature 81 °C, at or above 81 °C")

    assert.equal(logic.evaluate([disk({ kind: "nvme", sensors: { temperature: 80 } })]).state, "critical")
    assert.equal(logic.evaluate([disk({ kind: "ssd", sensors: { temperature: 60 } })]).state, "warning")
    assert.equal(logic.evaluate([disk({ kind: "ssd", sensors: { temperature: 59 } })]).state, "ok")
    assert.equal(logic.evaluate([disk({ kind: "hdd", sensors: { temperature: 55 } })]).state, "critical")
    assert.equal(logic.evaluate([disk({ kind: "hdd", sensors: { temperature: 50 } })]).state, "warning")
})

test("life, spare and Windows' health", () => {
    assert.equal(logic.evaluate([disk({ sensors: { life: 19 } })]).state, "warning")
    assert.equal(logic.evaluate([disk({ sensors: { life: 9 } })]).state, "critical")
    assert.equal(logic.evaluate([disk({ sensors: { life: 20 } })]).state, "ok")
    assert.equal(logic.evaluate([disk({ sensors: { availableSpare: 15, spareThreshold: 10 } })]).state, "warning")
    assert.equal(logic.evaluate([disk({ sensors: { availableSpare: 10, spareThreshold: 10 } })]).state, "critical")
    assert.equal(logic.evaluate([disk({ health: "Warning" })]).state, "warning")
    assert.equal(logic.evaluate([disk({ health: "Unhealthy" })]).state, "critical")
})

test("hours and data written never warn", () => {
    assert.equal(logic.evaluate([disk({ sensors: { powerOnHours: 200000, dataWrittenGB: 900000 } })]).state, "ok")
})

test("volumes: 90% full warns, 95% is critical, and custom thresholds apply", () => {
    const volume = used => ({ letter: "D", label: "", size: 100, free: 100 - used, disk: 0 })
    assert.equal(logic.evaluate([disk({ volumes: [volume(89)] })]).state, "ok")
    assert.equal(logic.evaluate([disk({ volumes: [volume(90)] })]).state, "warning")
    const full = logic.evaluate([disk({ volumes: [volume(96)] })])
    assert.equal(full.state, "critical")
    assert.equal(logic.firstReason(full), "D: is 96% full")
    assert.equal(logic.evaluate([disk({ volumes: [volume(80)] })], { usedWarn: 75 }).state, "warning")
})

test("the worst reason comes first", () => {
    const report = logic.evaluate([disk({ sensors: { life: 15 } }), disk({ number: 1, health: "Unhealthy" })])
    assert.equal(logic.firstReason(report), "Windows reports the drive as unhealthy")
})

test("formatting", () => {
    assert.equal(logic.formatBytes(1010112471040), "941 GB")
    assert.equal(logic.formatBytes(1999203463168), "1.8 TB")
    assert.equal(logic.formatBytes(1000202039296), "932 GB")
    assert.equal(logic.formatBytes(512), "512 B")
    assert.equal(logic.formatHours(15218), "1 year 269 days")
    assert.equal(logic.formatHours(85319), "9 years 269 days")
    assert.equal(logic.formatHours(8760), "1 year")
    assert.equal(logic.formatHours(30), "1 day")
    assert.equal(logic.formatHours(5), "5 hours")
    assert.equal(logic.formatWritten(39591), "39.6 TB")
    assert.equal(logic.formatWritten(512), "512 GB")
    assert.equal(logic.stateLabel("warning"), "Warning")
})

test("names, labels and readings", () => {
    const disks = logic.evaluate(logic.join(windows, lhm)).disks
    assert.equal(logic.describeKind(disks[0]), "NVMe SSD")
    assert.equal(logic.describeKind(disks[1]), "SATA SSD")
    assert.equal(logic.describeKind(disks[2]), "SATA HDD")
    const c = logic.findVolume(disks, "c")
    assert.equal(logic.volumeName(c), "C:")
    assert.equal(logic.volumeName(logic.findVolume(disks, "G")), "G: Games")
    assert.equal(logic.volumeText(c), "941 GB free of 1.8 TB")
    assert.equal(logic.barLabel(c), "C: 49%")
    assert.equal(logic.findVolume(disks, "Q"), null)
    assert.deepEqual(logic.readings(disks[0]), [
        { label: "Temperature", value: "51 °C" },
        { label: "Life", value: "97%" },
        { label: "Spare", value: "100%" },
        { label: "On for", value: "1 year 269 days" },
        { label: "Written", value: "39.6 TB" },
    ])
    assert.deepEqual(logic.readings(disks[2]).map(r => r.label), ["Temperature", "On for"])
})
```

Run: `node --test tests/drives-logic.test.js`
Expected: FAIL with `Cannot find module '...drives-logic.js'`

- [ ] **Step 2: Write the logic**

Create `catelier/widgets/avodahrwx.drives/drives-logic.js`:

```js
// The rules behind Catelier's Drives widget: reading LibreHardwareMonitor's data.json, joining it with the disks and
// volumes drives.ps1 prints, judging each against the thresholds, and formatting the numbers.
// Plain JavaScript: QML imports it with `import "drives-logic.js" as Logic`, and Node loads it for the tests.

// Temperatures in °C, the rest in percent. NVMe drives use their own warning and critical temperatures when they
// report them.
var DEFAULT_THRESHOLDS = {
    nvmeWarnTemp: 70, nvmeCritTemp: 80,
    ssdWarnTemp: 60, ssdCritTemp: 70,
    hddWarnTemp: 50, hddCritTemp: 55,
    lifeWarn: 20, lifeCrit: 10,
    spareMargin: 10,
    usedWarn: 90, usedCrit: 95,
}

// LibreHardwareMonitor's sensor names, and what each reading is called here
var SENSORS = {
    "Composite Temperature": "temperature",
    "Temperature": "temperature",
    "Warning Temperature": "warningTemperature",
    "Critical Temperature": "criticalTemperature",
    "Life": "life",
    "Available Spare": "availableSpare",
    "Available Spare Threshold": "spareThreshold",
    "Power On Hours": "powerOnHours",
    "Data Written": "dataWrittenGB",
}

var SENSOR_KEYS = ["temperature", "warningTemperature", "criticalTemperature", "life", "availableSpare",
    "spareThreshold", "powerOnHours", "dataWrittenGB"]

var RANK = { ok: 0, warning: 1, critical: 2 }

function worse(a, b) {
    return RANK[b] > RANK[a] ? b : a
}

// The first number in a value such as "51.0 °C" or "97,0 %"
function numberIn(text) {
    var match = String(text === undefined || text === null ? "" : text).match(/-?\d+(?:[.,]\d+)?/)
    return match ? parseFloat(match[0].replace(",", ".")) : null
}

function parseLhm(root) {
    var drives = []

    // The first sensor of each name counts: on NVMe drives Composite Temperature comes before the others
    function collect(node, drive) {
        var children = node.Children || []
        for (var i = 0; i < children.length; i++) {
            var child = children[i]
            var key = child.SensorId ? SENSORS[child.Text] : undefined
            if (key && drive[key] === undefined) {
                var value = numberIn(child.Value)
                if (value !== null)
                    drive[key] = value
            }
            collect(child, drive)
        }
    }

    function visit(node) {
        var id = /^\/(nvme|ssd|hdd)\/(\d+)$/.exec(node.HardwareId || "")
        if (id) {
            var drive = { kind: id[1], index: Number(id[2]), model: String(node.Text || "").trim() }
            collect(node, drive)
            drives.push(drive)
            return
        }
        var children = node.Children || []
        for (var i = 0; i < children.length; i++)
            visit(children[i])
    }

    if (root && typeof root === "object")
        visit(root)
    return drives
}

function parseWindows(data) {
    return {
        disks: data && Array.isArray(data.disks) ? data.disks : [],
        volumes: data && Array.isArray(data.volumes) ? data.volumes : [],
    }
}

function normalized(model) {
    return String(model || "").trim().toLowerCase().replace(/\s+/g, " ")
}

function sameModel(a, b) {
    var x = normalized(a)
    var y = normalized(b)
    return x !== "" && y !== "" && (x === y || x.indexOf(y) >= 0 || y.indexOf(x) >= 0)
}

function kindOf(disk, match) {
    if (match)
        return match.kind
    if (disk.busType === "NVMe")
        return "nvme"
    if (disk.mediaType === "HDD")
        return "hdd"
    if (disk.mediaType === "SSD")
        return "ssd"
    return "other"
}

// LibreHardwareMonitor's drive number matched Windows' disk number on the PC this was written on, so that's tried
// first, checked against the model; then the model alone
function join(windows, lhmDrives) {
    var unused = lhmDrives.slice()
    var disks = windows.disks.map(function (disk) {
        var match = null
        for (var i = 0; i < unused.length && !match; i++)
            if (unused[i].index === disk.number && sameModel(unused[i].model, disk.model))
                match = unused[i]
        for (var j = 0; j < unused.length && !match; j++)
            if (sameModel(unused[j].model, disk.model))
                match = unused[j]
        if (match)
            unused.splice(unused.indexOf(match), 1)
        var sensors = {}
        if (match)
            SENSOR_KEYS.forEach(function (key) {
                if (match[key] !== undefined)
                    sensors[key] = match[key]
            })
        var volumes = windows.volumes.filter(function (volume) { return volume.disk === disk.number })
            .sort(function (a, b) { return a.letter < b.letter ? -1 : a.letter > b.letter ? 1 : 0 })
        return {
            number: disk.number, model: disk.model, mediaType: disk.mediaType, busType: disk.busType,
            health: disk.health, size: disk.size, kind: kindOf(disk, match), detailed: match !== null,
            sensors: sensors, volumes: volumes,
            system: volumes.some(function (volume) { return String(volume.letter).toUpperCase() === "C" }),
        }
    })
    return disks.sort(function (a, b) {
        return a.system !== b.system ? (a.system ? -1 : 1) : a.number - b.number
    })
}

function withDefaults(thresholds) {
    var result = {}
    for (var key in DEFAULT_THRESHOLDS)
        result[key] = thresholds && typeof thresholds[key] === "number" ? thresholds[key] : DEFAULT_THRESHOLDS[key]
    return result
}

function temperatureLimits(disk, t) {
    var s = disk.sensors
    if (disk.kind === "nvme")
        return {
            warning: s.warningTemperature > 0 ? s.warningTemperature : t.nvmeWarnTemp,
            critical: s.criticalTemperature > 0 ? s.criticalTemperature : t.nvmeCritTemp,
        }
    if (disk.kind === "hdd")
        return { warning: t.hddWarnTemp, critical: t.hddCritTemp }
    return { warning: t.ssdWarnTemp, critical: t.ssdCritTemp }
}

function evaluateDisk(disk, t) {
    var state = "ok"
    var reasons = []
    function flag(level, text) {
        state = worse(state, level)
        reasons.push({ level: level, text: text })
    }
    var s = disk.sensors || {}
    if (disk.health === "Unhealthy")
        flag("critical", "Windows reports the drive as unhealthy")
    else if (disk.health === "Warning")
        flag("warning", "Windows reports a problem with the drive")
    if (typeof s.temperature === "number") {
        var limits = temperatureLimits(disk, t)
        if (s.temperature >= limits.critical)
            flag("critical", "Temperature " + Math.round(s.temperature) + " °C, at or above " + limits.critical + " °C")
        else if (s.temperature >= limits.warning)
            flag("warning", "Temperature " + Math.round(s.temperature) + " °C, at or above " + limits.warning + " °C")
    }
    if (typeof s.life === "number") {
        if (s.life < t.lifeCrit)
            flag("critical", Math.round(s.life) + "% of its life left, below " + t.lifeCrit + "%")
        else if (s.life < t.lifeWarn)
            flag("warning", Math.round(s.life) + "% of its life left, below " + t.lifeWarn + "%")
    }
    if (typeof s.availableSpare === "number" && typeof s.spareThreshold === "number") {
        if (s.availableSpare <= s.spareThreshold)
            flag("critical", "Spare area " + s.availableSpare + "%, at or below the drive's " + s.spareThreshold + "% limit")
        else if (s.availableSpare < s.spareThreshold + t.spareMargin)
            flag("warning", "Spare area " + s.availableSpare + "%, close to the drive's " + s.spareThreshold + "% limit")
    }
    reasons.sort(function (a, b) { return RANK[b.level] - RANK[a.level] })
    return { state: state, reasons: reasons }
}

function usedPercent(volume) {
    return volume.size > 0 ? Math.round((volume.size - volume.free) / volume.size * 100) : 0
}

function evaluateVolume(volume, t) {
    var used = volume.size > 0 ? (volume.size - volume.free) / volume.size * 100 : 0
    var level = used >= t.usedCrit ? "critical" : used >= t.usedWarn ? "warning" : "ok"
    var reasons = level === "ok" ? [] : [{ level: level, text: volume.letter + ": is " + Math.round(used) + "% full" }]
    return { state: level, reasons: reasons }
}

function evaluate(disks, thresholds) {
    var t = withDefaults(thresholds)
    var state = "ok"
    var evaluated = disks.map(function (disk) {
        var status = evaluateDisk(disk, t)
        state = worse(state, status.state)
        var volumes = disk.volumes.map(function (volume) {
            var volumeStatus = evaluateVolume(volume, t)
            state = worse(state, volumeStatus.state)
            return Object.assign({}, volume, { status: volumeStatus, usedPercent: usedPercent(volume) })
        })
        return Object.assign({}, disk, { status: status, volumes: volumes })
    })
    return { state: state, disks: evaluated }
}

// The first reason at the report's worst level, for the tooltip
function firstReason(report) {
    if (report.state === "ok")
        return ""
    for (var i = 0; i < report.disks.length; i++) {
        var disk = report.disks[i]
        var all = disk.status.reasons.concat.apply(disk.status.reasons,
            disk.volumes.map(function (volume) { return volume.status.reasons }))
        for (var j = 0; j < all.length; j++)
            if (all[j].level === report.state)
                return all[j].text
    }
    return ""
}

function findVolume(disks, letter) {
    var wanted = String(letter || "").toUpperCase()
    for (var i = 0; i < disks.length; i++)
        for (var j = 0; j < disks[i].volumes.length; j++)
            if (String(disks[i].volumes[j].letter).toUpperCase() === wanted)
                return disks[i].volumes[j]
    return null
}

function barLabel(volume) {
    return volume ? volume.letter + ": " + volume.usedPercent + "%" : ""
}

// In 1024s, the way Explorer shows sizes: "941 GB", "1.8 TB"
function formatBytes(bytes) {
    var units = ["B", "KB", "MB", "GB", "TB", "PB"]
    var value = Math.max(0, Number(bytes) || 0)
    var unit = 0
    while (value >= 1024 && unit < units.length - 1) {
        value /= 1024
        unit++
    }
    var shown = value >= 100 || unit === 0 ? Math.round(value) : Math.round(value * 10) / 10
    return shown + " " + units[unit]
}

function plural(count, word) {
    return count + " " + word + (count === 1 ? "" : "s")
}

function formatHours(hours) {
    var whole = Math.max(0, Math.floor(hours))
    if (whole < 24)
        return plural(whole, "hour")
    var days = Math.floor(whole / 24)
    var years = Math.floor(days / 365)
    var rest = days % 365
    var parts = []
    if (years > 0)
        parts.push(plural(years, "year"))
    if (rest > 0 || years === 0)
        parts.push(plural(rest, "day"))
    return parts.join(" ")
}

// Drives count what they've written in 1000s, so this does too
function formatWritten(gigabytes) {
    return gigabytes >= 1000 ? Math.round(gigabytes / 100) / 10 + " TB" : Math.round(gigabytes) + " GB"
}

function describeKind(disk) {
    if (disk.kind === "nvme")
        return "NVMe SSD"
    if (disk.kind === "hdd")
        return disk.busType ? disk.busType + " HDD" : "HDD"
    if (disk.kind === "ssd")
        return disk.busType ? disk.busType + " SSD" : "SSD"
    return disk.busType || disk.mediaType || ""
}

function volumeName(volume) {
    return volume.label ? volume.letter + ": " + volume.label : volume.letter + ":"
}

function volumeText(volume) {
    return formatBytes(volume.free) + " free of " + formatBytes(volume.size)
}

function stateLabel(state) {
    return state === "critical" ? "Critical" : state === "warning" ? "Warning" : "Healthy"
}

// The readings a disk card shows, leaving out any the drive doesn't report
function readings(disk) {
    var s = disk.sensors || {}
    var list = []
    if (typeof s.temperature === "number")
        list.push({ label: "Temperature", value: Math.round(s.temperature) + " °C" })
    if (typeof s.life === "number")
        list.push({ label: "Life", value: Math.round(s.life) + "%" })
    if (typeof s.availableSpare === "number")
        list.push({ label: "Spare", value: Math.round(s.availableSpare) + "%" })
    if (typeof s.powerOnHours === "number")
        list.push({ label: "On for", value: formatHours(s.powerOnHours) })
    if (typeof s.dataWrittenGB === "number")
        list.push({ label: "Written", value: formatWritten(s.dataWrittenGB) })
    return list
}

if (typeof module !== "undefined")
    module.exports = {
        DEFAULT_THRESHOLDS, parseLhm, parseWindows, join, evaluate, firstReason, findVolume, barLabel, formatBytes,
        formatHours, formatWritten, describeKind, volumeName, volumeText, stateLabel, readings,
    }
```

- [ ] **Step 3: Run the tests to see them pass**

Run: `node --test tests/drives-logic.test.js`
Expected: `# pass 13`, `# fail 0`

- [ ] **Step 4: Commit**

```powershell
git add catelier/widgets/avodahrwx.drives/drives-logic.js tests/drives-logic.test.js
git commit -m "Drives widget: join Windows and LibreHardwareMonitor data, judge each drive" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 14: Drives widget

**Files:**
- Create: `catelier/widgets/avodahrwx.drives/DiskCard.qml`
- Create: `catelier/widgets/avodahrwx.drives/Drives.qml`
- Create: `catelier/widgets/avodahrwx.drives/CatelierTooltip.qml` (copy of `catelier/lib/CatelierTooltip.qml`)
- Create: `catelier/widgets/avodahrwx.drives/manifest.json`
- Modify: `catelier/config.yaml`

**Interfaces:**
- Consumes: `drives.ps1` (Task 12) and `drives-logic.js` (Task 13); YASB's `Process` (`format: "json"`, `data`, `interval`, `active`, `run()`, `start()`), `BackdropPopup`.
- Produces: `DiskCard` (`required property var disk`, an evaluated disk from `Logic.evaluate`; `required property QtObject settings`; `required property Theme theme`; `signal openVolume(string letter)`). `Drives` exposes `readonly property bool shown` (always `true`).

- [ ] **Step 1: Write the disk card**

Create `catelier/widgets/avodahrwx.drives/DiskCard.qml`:

```qml
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb.Themes
import "drives-logic.js" as Logic

// One physical disk in the Drives popup: its model and type, its health with the reasons when it isn't healthy, the
// readings LibreHardwareMonitor gives, and a row for each of its volumes. Click a volume to open it in Explorer.
Rectangle {
    id: card

    required property var disk
    required property QtObject settings
    required property Theme theme

    signal openVolume(string letter)

    readonly property string diskState: disk.status.state
    readonly property color stateColor: diskState === "critical" ? settings.criticalColor
        : diskState === "warning" ? settings.warningColor : settings.popupSecondaryTextColor
    readonly property var readings: Logic.readings(disk)
    readonly property int inner: settings.popupPadding

    function levelColor(level: string): color {
        return level === "critical" ? settings.criticalColor : level === "warning" ? settings.warningColor
            : settings.usageColor
    }

    implicitHeight: content.implicitHeight + 2 * inner
    radius: settings.cardRadius
    color: settings.cardColor
    border.width: 1
    border.color: settings.cardBorderColor

    ColumnLayout {
        id: content

        x: card.inner
        y: card.inner
        width: card.width - 2 * card.inner
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: card.disk.model
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: card.settings.popupTextColor
                    font: card.settings.popupStrongFont
                }

                Text {
                    Layout.fillWidth: true
                    text: [Logic.describeKind(card.disk), Logic.formatBytes(card.disk.size)].filter(part => part !== "").join(" · ")
                    textFormat: Text.PlainText
                    color: card.settings.popupSecondaryTextColor
                    font: card.settings.popupSmallFont
                }
            }

            // The health chip
            Rectangle {
                implicitWidth: chipRow.implicitWidth + 16
                implicitHeight: 22
                radius: height / 2
                color: Qt.alpha(card.stateColor, 0.15)

                Row {
                    id: chipRow

                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.diskState === "critical" ? card.settings.icons.critical
                            : card.diskState === "warning" ? card.settings.icons.warning : card.settings.icons.healthy
                        textFormat: Text.PlainText
                        color: card.stateColor
                        font.family: card.settings.popupIconFont.family
                        font.pixelSize: 12
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Logic.stateLabel(card.diskState)
                        textFormat: Text.PlainText
                        color: card.stateColor
                        font: card.settings.popupSmallFont
                    }
                }
            }
        }

        Repeater {
            model: card.disk.status.reasons

            Text {
                required property var modelData

                Layout.fillWidth: true
                text: modelData.text
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: card.levelColor(modelData.level)
                font: card.settings.popupSmallFont
            }
        }

        Flow {
            Layout.fillWidth: true
            visible: card.readings.length > 0
            spacing: 12

            Repeater {
                model: card.readings

                Text {
                    required property var modelData

                    text: modelData.label + " " + modelData.value
                    textFormat: Text.PlainText
                    color: card.settings.popupSecondaryTextColor
                    font: card.settings.popupSmallFont
                }
            }
        }

        Repeater {
            model: card.disk.volumes

            Item {
                id: volumeRow

                required property var modelData

                Layout.fillWidth: true
                implicitHeight: volumeColumn.implicitHeight + 8
                Accessible.role: Accessible.Button
                Accessible.name: Logic.volumeName(modelData) + ", " + Logic.volumeText(modelData)
                Accessible.onPressAction: card.openVolume(modelData.letter)

                Rectangle {
                    anchors.fill: parent
                    radius: card.settings.itemRadius
                    color: volumeArea.containsMouse ? card.settings.popupHoverColor : "transparent"
                }

                ColumnLayout {
                    id: volumeColumn

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            Layout.fillWidth: true
                            text: Logic.volumeName(volumeRow.modelData)
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: card.settings.popupTextColor
                            font: card.settings.popupFont
                        }

                        Text {
                            text: Logic.volumeText(volumeRow.modelData)
                            textFormat: Text.PlainText
                            color: card.settings.popupSecondaryTextColor
                            font: card.settings.popupSmallFont
                        }
                    }

                    // How full it is
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 4
                        radius: 2
                        color: card.settings.trackColor

                        Rectangle {
                            width: parent.width * Math.min(100, volumeRow.modelData.usedPercent) / 100
                            height: parent.height
                            radius: 2
                            color: card.levelColor(volumeRow.modelData.status.state)
                        }
                    }
                }

                MouseArea {
                    id: volumeArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.openVolume(volumeRow.modelData.letter)
                }
            }
        }
    }
}
```

- [ ] **Step 2: Write the widget**

Copy the tooltip in:

```powershell
Copy-Item catelier\lib\CatelierTooltip.qml catelier\widgets\avodahrwx.drives\
```

Create `catelier/widgets/avodahrwx.drives/Drives.qml`:

```qml
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "drives-logic.js" as Logic

// Drives for Catelier: how full a volume is, on the bar, and in the popup every physical disk with its health,
// readings and volumes. Windows gives the disks, volumes and health status, with no admin rights needed.
// LibreHardwareMonitor's web server, while it runs, adds temperature, life, spare area, hours on and data written.
// The icon turns peach or red when a disk or volume needs a look. Right-click opens the volume in Explorer.
Item {
    id: root

    component Icons: QtObject {
        property string drive
        property string warning
        property string critical
        property string healthy
    }

    component Settings: QtObject {
        required property Theme theme
        readonly property var purr: theme["purrlescence"] ?? null

        // The volume on the bar, by its letter
        property string barVolume: "C"
        // Milliseconds between readings, and between readings while the popup is open
        property int updateInterval: 60000
        property int popupInterval: 5000
        // LibreHardwareMonitor's web server (in LibreHardwareMonitor: Options, Remote Web Server, Run). "" to not ask it
        property string lhmUrl: "http://localhost:8085/data.json"
        // Warning and critical levels. Temperatures in °C: NVMe drives use their own limits when they report them
        property real nvmeWarnTemp: 70
        property real nvmeCritTemp: 80
        property real ssdWarnTemp: 60
        property real ssdCritTemp: 70
        property real hddWarnTemp: 50
        property real hddCritTemp: 55
        // Life left, in percent
        property real lifeWarn: 20
        property real lifeCrit: 10
        // Spare area: a warning within this many points of the drive's own threshold, critical at it
        property real spareMargin: 10
        // How full a volume is, in percent
        property real usedWarn: 90
        property real usedCrit: 95
        property color textColor: theme.colors.textTertiary
        property color warningColor: theme.colors.warning
        property color criticalColor: theme.colors.critical
        property color usageColor: theme.colors.accent
        property color trackColor: theme.colors.divider
        // Labels on the bar take the bar's font; parts set here replace the bar's
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            drive: "\ueda2"
            warning: "\ue7ba"
            critical: "\uea39"
            healthy: "\ue73e"
        }
        property real itemRadius: purr?.itemRadius ?? 4
        property real cardRadius: purr?.radius ?? 8
        property int rowSpacing: purr?.rowSpacing ?? 8
        property int popupPadding: purr?.popupPadding ?? 12
        property int popupWidth: 380
        property color popupColor: theme.popup.background
        property color popupBorderColor: theme.popup.border
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupDividerColor: theme.colors.divider
        property color popupHoverColor: theme.colors.hover
        property color cardColor: theme.colors.card
        property color cardBorderColor: theme.colors.cardBorder
        property real popupRadius: theme.popup.radius
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupStrongFont
        popupStrongFont.family: theme.popup.font.family
        popupStrongFont.pixelSize: 13
        popupStrongFont.weight: 600
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 16
        popupTitleFont.weight: 600
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property string edge: bar.edge
    readonly property bool shown: true
    property var lhmDrives: []
    property bool lhmReached: false
    readonly property var thresholds: ({
        nvmeWarnTemp: settings.nvmeWarnTemp, nvmeCritTemp: settings.nvmeCritTemp,
        ssdWarnTemp: settings.ssdWarnTemp, ssdCritTemp: settings.ssdCritTemp,
        hddWarnTemp: settings.hddWarnTemp, hddCritTemp: settings.hddCritTemp,
        lifeWarn: settings.lifeWarn, lifeCrit: settings.lifeCrit, spareMargin: settings.spareMargin,
        usedWarn: settings.usedWarn, usedCrit: settings.usedCrit,
    })
    readonly property var report: Logic.evaluate(Logic.join(Logic.parseWindows(windowsReader.data), lhmDrives), thresholds)
    readonly property var barVolume: Logic.findVolume(report.disks, settings.barVolume)
    readonly property color stateColor: report.state === "critical" ? settings.criticalColor
        : report.state === "warning" ? settings.warningColor : settings.textColor
    readonly property string summary: report.state === "ok" ? qsTr("Drives healthy") : Logic.firstReason(report)
    readonly property string scriptPath: localPath(Qt.resolvedUrl("drives.ps1"))

    function localPath(url: var): string {
        return decodeURIComponent(String(url).replace(/^file:\/\/\//, "")).replace(/\//g, "\\")
    }

    // Asks LibreHardwareMonitor for its readings. When it doesn't answer, the widget shows Windows' data alone
    function fetchLhm() {
        if (settings.lhmUrl === "") {
            lhmDrives = []
            lhmReached = false
            return
        }
        const request = new XMLHttpRequest()
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE)
                return
            let drives = []
            try {
                if (request.status === 200)
                    drives = Logic.parseLhm(JSON.parse(request.responseText))
            } catch (error) {
                drives = []
            }
            root.lhmDrives = drives
            root.lhmReached = request.status === 200
        }
        request.open("GET", settings.lhmUrl)
        request.send()
    }

    function refresh() {
        windowsReader.run()
        fetchLhm()
    }

    function openVolume(letter: string) {
        explorer.command = ["explorer.exe", letter + ":\\"]
        explorer.start()
    }

    // Next to the widget on the bar's side away from the screen edge, kept on the screen
    function placePopup() {
        const start = mapToGlobal(0, 0)
        const gap = settings.popupGap
        let px = start.x + (width - popup.width) / 2
        let py = edge === "bottom" ? start.y - popup.height - gap : start.y + height + gap
        const screen = root.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8))
        py = Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + screen.desktopAvailableHeight - popup.height - 8))
        popup.x = Math.round(px)
        popup.y = Math.round(py)
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        refresh()
        placePopup()
        popup.open()
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: [Logic.barLabel(barVolume), summary].filter(part => part !== "").join(", ")
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    // The popup is a separate window, so hide it when the widget is destroyed
    Component.onDestruction: popup.hide()

    Process {
        id: windowsReader

        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", root.scriptPath]
        format: "json"
        timeout: 30000
        interval: popup.visible ? root.settings.popupInterval : root.settings.updateInterval
        active: root.visible
    }

    Timer {
        interval: popup.visible ? root.settings.popupInterval : root.settings.updateInterval
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: root.fetchLhm()
    }

    Process {
        id: explorer
    }

    // Hides the popup with the bar, and keeps it next to the widget when the bar moves or the popup grows
    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) root.placePopup() }
        function onYChanged() { if (popup.visible) root.placePopup() }
    }

    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) root.placePopup() }
    }

    Row {
        id: row

        height: parent.height
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.report.state === "critical" ? root.settings.icons.critical
                : root.report.state === "warning" ? root.settings.icons.warning : root.settings.icons.drive
            textFormat: Text.PlainText
            color: root.stateColor
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: Logic.barLabel(root.barVolume)
            textFormat: Text.PlainText
            color: root.stateColor
            font: root.settings.font
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.openVolume(root.settings.barVolume)
            else
                root.togglePopup()
        }
    }

    CatelierTooltip {
        bar: root.bar
        text: [root.barVolume ? Logic.volumeName(root.barVolume) + " " + Logic.volumeText(root.barVolume) : "", root.summary]
            .filter(part => part !== "").join(" · ")
    }

    BackdropPopup {
        id: popup

        property real reveal: 0

        title: qsTr("Drives")
        width: root.settings.popupWidth
        height: popupContent.implicitHeight
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible)
                reveal = 0
        }

        Rectangle {
            id: surface

            anchors.fill: parent
            radius: root.settings.popupRadius
            color: root.settings.popupColor
            border.width: 1
            border.color: root.settings.popupBorderColor
            opacity: popup.reveal
            scale: 0.85 + popup.reveal * 0.15
            transformOrigin: root.edge === "bottom" ? Item.Bottom : Item.Top

            ColumnLayout {
                id: popupContent

                width: parent.width
                spacing: 0

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.margins: root.settings.popupPadding
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Drives")
                        textFormat: Text.PlainText
                        color: root.settings.popupTextColor
                        font: root.settings.popupTitleFont
                    }

                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: root.lhmReached ? qsTr("With readings from LibreHardwareMonitor")
                            : qsTr("Temperatures and wear need LibreHardwareMonitor's web server")
                        textFormat: Text.PlainText
                        color: root.settings.popupSecondaryTextColor
                        font: root.settings.popupSmallFont
                    }
                }

                // The header's bottom line, which the loading bar runs along
                LoadingLine {
                    Layout.fillWidth: true
                    running: windowsReader.running
                    trackColor: root.settings.popupDividerColor
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.margins: root.settings.popupPadding
                    spacing: root.settings.rowSpacing

                    Repeater {
                        model: root.report.disks

                        DiskCard {
                            required property var modelData

                            Layout.fillWidth: true
                            disk: modelData
                            settings: root.settings
                            theme: root.theme
                            onOpenVolume: letter => root.openVolume(letter)
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: root.report.disks.length === 0
                        wrapMode: Text.Wrap
                        text: windowsReader.running ? qsTr("Reading...") : windowsReader.error || qsTr("No drives found")
                        textFormat: Text.PlainText
                        color: root.settings.popupSecondaryTextColor
                        font: root.settings.popupFont
                    }
                }
            }
        }
    }
}
```

Create `catelier/widgets/avodahrwx.drives/manifest.json`:

```json
{
  "id": "avodahrwx.drives",
  "type": "widget",
  "title": "Drives: space and health",
  "description": "How full your drives are and how healthy each disk is, with temperature and wear from LibreHardwareMonitor when it runs. No admin rights or sensor IDs needed",
  "version": 1,
  "released": "2026-12-02"
}
```

- [ ] **Step 3: Use it in config.yaml**

In `catelier/config.yaml`, change the primary bar's `metrics` slot to:

```yaml
      metrics:
        - Memory
        - Cpu
        - Gpu
        - avodahrwx.drives
        - NetworkTraffic
```

- [ ] **Step 4: Compile and test**

Run: `node --test`
Expected: all pass, including `widgets\avodahrwx.drives compiles and its manifest is valid` and its tooltip copy; `# fail 0`.

- [ ] **Step 5: Check it live**

Run: `Get-Content ~\.config\yasb\yasb.log -Tail 40`
Expected: no lines naming `Drives.qml`, `DiskCard.qml`, `drives-logic.js` or `drives.ps1`. Restart with the user's OK if a `File name case mismatch` line appears.

With LibreHardwareMonitor running and its web server on:
- The bar shows the drive icon and `C: 49%` (or this PC's current figure) at the third level.
- Its tooltip reads like `C: 941 GB free of 1.8 TB · Drives healthy`.
- The popup lists the 990 PRO first (it holds C:), then the 860 EVO and the WD, each with a Healthy chip, readings (temperature, life, spare, on for, written; the WD has temperature and on for only), and a usage bar per volume.
- Clicking G: Games opens it in Explorer. Right-clicking the bar widget opens C:.

Then:
- Close LibreHardwareMonitor. Within a minute, or at once by reopening the popup, the readings go and the header says temperatures and wear need LibreHardwareMonitor's web server. Disks, volumes and Healthy chips stay. Start it again.
- In the widget's settings, set `usedWarn: 40`: the icon turns to the peach warning icon, the C: bar turns peach, and the tooltip says `C: is 49% full`. Set `usedCrit: 45`: everything turns red. Put both back.
- Set `ssdWarnTemp: 30`: the 860 EVO's chip turns to Warning with the reason under it. Put it back.

- [ ] **Step 6: Commit**

```powershell
git add catelier
git commit -m "Drives widget: space and health for every disk" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

---

### Task 15: Packaging, README and the final check

**Files:**
- Create: `catelier/manifest.json`
- Create: `tools/build-addons.ps1`
- Create: `docs/addons/catelier.md`, `docs/addons/purrlescence.md`, `docs/addons/taboret.md`, `docs/addons/komorebi.md`, `docs/addons/glazewm.md`, `docs/addons/drives.md`
- Create: `images/catelier.png`, `images/desktop.png`, `images/drives.png`, `images/komorebi.png`, `images/calendar.png`, `images/controls.png`, and square covers in `images/covers/`
- Overwrite: `README.md`
- Modify: `docs/specs/2026-12-02-yasb3-design.md` (status line)

**Interfaces:**
- Consumes: every addon folder and its `manifest.json` (Tasks 3 to 14).
- Produces: `dist\<id>.zip` for the six addons, each with its files at the top, as yasb-addons expects.

yasb-addons rules to keep in mind: a theme ZIP holds only its QML file and `manifest.json`; logs and `.env` files can't be in a config; covers are square PNG or JPG images of at least 800 × 800 (themes get a generated one); `released` can't be in the future.

- [ ] **Step 1: Write the config manifest**

Create `catelier/manifest.json`:

```json
{
  "id": "avodahrwx.catelier",
  "type": "config",
  "title": "Catelier",
  "description": "A quiet Catppuccin bar of pills: launcher, workspaces, window, clock, media, metrics with drive health, controls and status. For komorebi, GlazeWM or plain Windows",
  "version": 1,
  "released": "2026-12-02"
}
```

Before building, set `released` in all six manifests to the day of the build.

- [ ] **Step 2: Write the build script**

Create `tools/build-addons.ps1`:

```powershell
<#
.SYNOPSIS
    Builds the ZIP files for yasb-addons in dist\.

.DESCRIPTION
    One ZIP for each addon: the config (the whole catelier folder), the theme, the layout and the three widgets. Each
    holds its files at the top, as yasb-addons expects. YASB's logs, and files or folders whose names start with a
    dot (such as .env), are left out. Run the tests first: node --test
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repo = Split-Path -Parent $PSScriptRoot
$config = Join-Path $repo 'catelier'
$dist = Join-Path $repo 'dist'

$addons = [ordered]@{
    'avodahrwx.catelier'     = $config
    'avodahrwx.purrlescence' = Join-Path $config 'themes\avodahrwx.purrlescence'
    'avodahrwx.taboret'      = Join-Path $config 'layouts\avodahrwx.taboret'
    'avodahrwx.komorebi'     = Join-Path $config 'widgets\avodahrwx.komorebi'
    'avodahrwx.glazewm'      = Join-Path $config 'widgets\avodahrwx.glazewm'
    'avodahrwx.drives'       = Join-Path $config 'widgets\avodahrwx.drives'
}

if (Test-Path $dist) {
    Remove-Item $dist -Recurse -Force
}
New-Item -ItemType Directory $dist | Out-Null

foreach ($id in $addons.Keys) {
    $source = $addons[$id]
    $manifest = Get-Content (Join-Path $source 'manifest.json') -Raw | ConvertFrom-Json
    if ($manifest.id -ne $id) {
        throw "$source\manifest.json has the id $($manifest.id), not $id"
    }
    if ([datetime]::ParseExact($manifest.released, 'yyyy-MM-dd', $null) -gt (Get-Date)) {
        throw "$source\manifest.json is released in the future: $($manifest.released)"
    }

    $files = @(Get-ChildItem $source -Recurse -File | Where-Object {
            $relative = $_.FullName.Substring($source.Length + 1)
            $hidden = @($relative -split '\\' | Where-Object { $_.StartsWith('.') })
            $hidden.Count -eq 0 -and $_.Name -notlike '*.log' -and $_.Name -notlike '*.log.*'
        })

    $stage = Join-Path $dist $id
    foreach ($file in $files) {
        $target = Join-Path $stage $file.FullName.Substring($source.Length + 1)
        New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
        Copy-Item $file.FullName $target
    }
    $zip = Join-Path $dist "$id.zip"
    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip
    Remove-Item $stage -Recurse -Force
    '{0,-26} version {1}  {2,3} files  {3}' -f $id, $manifest.version, $files.Count, $zip
}
```

- [ ] **Step 3: Build and inspect**

Run: `node --test`, then `pwsh -NoProfile -File tools\build-addons.ps1`
Expected: all tests pass; six lines, one per addon. Then:

```powershell
Add-Type -AssemblyName System.IO.Compression.FileSystem
foreach ($zip in Get-ChildItem dist\*.zip) {
    $zip.Name
    $archive = [IO.Compression.ZipFile]::OpenRead($zip.FullName)
    $archive.Entries | ForEach-Object { "  $($_.FullName)" }
    $archive.Dispose()
}
```

Expected: `avodahrwx.purrlescence.zip` holds exactly `Purrlescence.qml` and `manifest.json`. Each widget ZIP holds its QML files, `.js` files, `CatelierTooltip.qml`, its `manifest.json`, and `drives.ps1` for Drives. The config ZIP holds `config.yaml`, `manifest.json`, `lib\`, `themes\`, `layouts\` and `widgets\`, and no `yasb.log`.

Then check the config ZIP installs: ask the user, then install it into a scratch config folder and look at the log:

```powershell
$scratch = New-Item -ItemType Directory "$env:TEMP\catelier-install-test" -Force
Expand-Archive dist\avodahrwx.catelier.zip -DestinationPath $scratch -Force
~\projects\yasb\.venv\Scripts\python.exe (Get-ChildItem ~\.config\claude\plugins\cache\yasb-skills\yasb\*\skills\yasb\scripts\check.py | Select-Object -Last 1).FullName $scratch --yasb ~\projects\yasb
```

Expected: `OK: ... QML file(s), compiled against YASB`.

- [ ] **Step 4: Screenshots and covers**

Ask the user to take these with Catelier in Mocha, mauve, the defaults otherwise, and save them as PNG:

| File | What |
| --- | --- |
| `images/catelier.png` | The whole bar, from YASB's bar menu (right-click the bar, Screenshot) |
| `images/desktop.png` | The desktop with the bar, two tiled windows and the media popup open |
| `images/drives.png` | The Drives popup |
| `images/komorebi.png` | The komorebi layout menu open |
| `images/calendar.png` | The calendar popup |
| `images/controls.png` | The control center |

Make the square covers (ImageMagick is installed with scoop; the fill is Mocha's base):

```powershell
New-Item -ItemType Directory images\covers -Force | Out-Null
magick images\desktop.png -gravity center -crop "%[fx:min(w,h)]x%[fx:min(w,h)]+0+0" +repage -resize 1200x1200 images\covers\catelier.png
foreach ($pair in @(@('taboret', 'catelier'), @('komorebi', 'komorebi'), @('glazewm', 'komorebi'), @('drives', 'drives'))) {
    magick "images\$($pair[1]).png" -resize 1000x1000 -background '#1e1e2e' -gravity center -extent 1200x1200 "images\covers\$($pair[0]).png"
}
magick identify images\covers\*.png
```

Expected: five 1200 × 1200 PNGs. If GlazeWM was tested in Task 11, replace `glazewm.png` with a screenshot of its pill.

- [ ] **Step 5: Write the About texts**

These go into the yasb-addons submission form, one per addon. Create each file with this content, then run each through the humanizer skill.

Create `docs/addons/catelier.md`:

```markdown
Catelier is a floating bar of pills in Catppuccin colors. The launcher, window manager and active window sit on the left, the time in the middle, and media, system metrics, controls, status and power on the right. A pill disappears when it has nothing to show.

It comes with the Purrlescence theme, the Taboret layout and three widgets of its own: Komorebi, GlazeWM and Drives. It also includes amnweb's Control Center (MIT), with tiles rounded to match.

Your settings are in `themes\catelier.qml`: the flavor (or `auto`, which follows Windows' dark and light mode), the accent, translucency, corner radius and spacing. Updates leave that file alone.

It's set up for komorebi. For GlazeWM, put `avodahrwx.glazewm` in the `wm` slot of both bars in `config.yaml`; for neither, `WindowsDesktops`.

The Drives widget runs a small PowerShell script that reads your disks and volumes from Windows, with no admin rights. If LibreHardwareMonitor's web server runs on `localhost:8085`, it also reads temperatures and wear from it. Nothing is sent anywhere.

Inter is used for text when it's installed; otherwise Segoe UI Variable.
```

Create `docs/addons/purrlescence.md`:

```markdown
Catppuccin for YASB 3, in Latte, Frappe, Macchiato and Mocha, with any of the 14 accents.

With `flavor: "auto"` it follows Windows: your dark flavor (Mocha unless you pick another) in dark mode, Latte in light mode. Latte is adjusted for contrast, with each text level a step darker than Catppuccin's grays.

To keep your settings when Purrlescence updates, make a theme of your own next to it, such as `themes\mine.qml`, and set `theme: mine` in config.yaml:

    import "avodahrwx.purrlescence"

    Purrlescence {
        flavor: "auto"
        darkFlavor: "mocha"
        accent: "mauve"
        translucency: "off"
        radius: 8
        density: "relaxed"
    }

`translucency` is off, subtle, medium or strong, and needs `backdrop: true` on the bar. `radius` sets every corner: 0 is square, 16 or more very round. `density` is relaxed or compact.

Corners inside YASB's own popups are fixed in its widgets, so they keep their shape for now.
```

Create `docs/addons/taboret.md`:

```markdown
A floating bar where each group of widgets sits on its own rounded pill. Its slots, from left to right: `launcher`, `wm`, `window`, `time` (centered), `media`, `metrics`, `controls`, `status` and `power`. List widgets under these names in config.yaml.

A pill whose widgets all hide disappears, and so does its gap, so the bar never shows an empty pill.

With the Purrlescence theme, corners and spacing follow its radius and density settings. With any other theme, the pills use the theme's card color and Catelier's default sizes.

It's made for a bar at the top or bottom of the screen.
```

Create `docs/addons/komorebi.md`:

```markdown
komorebi in one widget: its workspaces, a small drawing of the active workspace's layout, and komorebi's state.

Each part shows only while it's useful. The layout drawing shows while komorebi runs and the workspace tiles; click it for a menu of layouts, or middle-click it for monocle. The state icon shows while komorebi is stopped (red) or paused (peach); click it for start, stop, reload and pause. Both can be set to always or never in the widget's settings.

It runs komorebic for its buttons. Without komorebi installed, the widget hides itself.
```

Create `docs/addons/glazewm.md`:

```markdown
GlazeWM in one widget: its workspaces, the direction new windows open in, and the active binding mode.

Click the direction to switch it. The binding mode shows only while one is on, in peach, and a click leaves it. Both can be set to always or never in the widget's settings.

It talks to GlazeWM on `ws://localhost:6123`. While GlazeWM isn't running, the widget hides itself.
```

Create `docs/addons/drives.md`:

```markdown
How full your drives are and how healthy each disk is.

The bar shows how full C: is (or the drive you choose). The popup lists every physical disk with its health, and each of its volumes with a usage bar; click one to open it in Explorer. The icon turns peach or red when a disk is too hot, wearing out, reported unhealthy by Windows, or a volume is nearly full. The limits are settings, and NVMe drives use their own temperature limits.

It runs a small PowerShell script that reads disks and volumes from Windows, with no admin rights.

For temperature, life, spare area, hours and data written, run LibreHardwareMonitor and turn on Options, Remote Web Server, Run. The widget reads it from `http://localhost:8085/data.json` and finds every drive by itself. Without it, you still get space and Windows' health status. Nothing is sent anywhere.
```

- [ ] **Step 6: Write the README**

Overwrite `README.md` with the text below, then run it through the humanizer skill.

````markdown
# Catelier

![The Catelier bar: launcher, workspaces and window pills on the left, the time in the center, and media, metrics, controls, status and power pills on the right](images/catelier.png)

A quiet command center for [YASB](https://github.com/amnweb/yasb) 3 on Windows: compact, orderly and information-rich, with enough restraint to stay out of your way while you work. It's built on the [Catppuccin](https://catppuccin.com/) palettes and works with [komorebi](https://github.com/LGUG2Z/komorebi), [GlazeWM](https://github.com/glzr-io/glazewm), or neither.

It comes in all four flavors (Latte, Frappé, Macchiato and Mocha) with your choice of accent, and you can set its translucency, corners and spacing.

For YASB 2, use the [yasb2 branch](https://github.com/avodahrwx/catelier/tree/yasb2). YASB 3 can't read YASB 2 configs.

![A desktop with Catelier's bar along the top, a code editor and a terminal tiled below it, and the media popup open](images/desktop.png)

The name is Catppuccin plus *atelier*, French for an artist's studio. The parts are named for the studio too: the Taboret layout is the stand that holds the tools, and the Purrlescence theme is the finish. This is not an official Catppuccin port.

## Design

Important information is brighter and heavier so it catches your eye; everything else is quieter and recedes. Related information and controls sit together, so the bar is quick to scan.

- **A floating top bar of pills.** Widgets are grouped into rounded pills: launcher, window manager, active window, time, media, system metrics, controls, status and power. A pill with nothing to show disappears.
- **Three levels of emphasis.** The time, focused workspace and active window title use the brightest text. Media, controls and status icons are a step dimmer. Metrics are dimmest, so they're there when you look and quiet when you don't.
- **Color means state.** The accent marks focus, peach marks something waiting for you (GitHub notifications, updates, a binding mode), and red marks a critical reading or the power button. Everything else is neutral.
- **Nothing on the bar changes width as values tick.** Numbers use tabular figures, and details open in popups.
- **One look for every popup**, and a tooltip on every widget.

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

## Settings

Your settings are in `themes\catelier.qml` in your config folder (`%USERPROFILE%\.config\yasb`). The bar changes as soon as you save it, and updating Catelier leaves it alone.

```qml
import "avodahrwx.purrlescence"

Purrlescence {
    flavor: "auto"
    darkFlavor: "mocha"
    accent: "mauve"
    translucency: "off"
    radius: 8
    density: "relaxed"
}
```

- `flavor`: `latte`, `frappe`, `macchiato` or `mocha`, or `auto`, which follows Windows: `darkFlavor` in dark mode, Latte in light mode.
- `accent`: any of the 14 Catppuccin accents: `rosewater`, `flamingo`, `pink`, `mauve`, `red`, `maroon`, `peach`, `yellow`, `green`, `teal`, `sky`, `sapphire`, `blue` or `lavender`. In Latte, lavender is too pale to read well.
- `translucency`: `off`, `subtle`, `medium` or `strong`: how much of the blurred desktop shows through. It needs **Transparency effects** on in Windows **Settings → Personalization → Colors**. The pills keep more of their color than the bar, so their text stays readable, and popups stay nearly solid.
- `radius`: corners in pixels. 0 is square, 8 the default, 16 or more makes the pills capsules. Corners inside YASB's own popups are fixed in its widgets for now.
- `density`: `relaxed` or `compact`, the space between and inside pills.

**Latte is adjusted for contrast.** Catppuccin's dim grays are too faint on a light background, so in Latte the bar and popups use the lightest shades and each text level is one step darker. Colors still come only from the Catppuccin palette.

### The pills

`config.yaml` lists each pill's widgets under its name: `launcher`, `wm`, `window`, `time`, `media`, `metrics`, `controls`, `status` and `power`. Move a widget between pills, or remove it, by editing those lists.

### Changing a widget's options

The copies of YASB's widgets that Catelier styles are in `widgets\<Name>\<Name>.qml`; change any option there. For any other YASB widget, `yasbc addons install <Name>` gives you a copy to change.

An addon widget's options are in its own file, which an update replaces. To keep yours, make a widget of your own that wraps it, the way `widgets\CatelierControls` wraps amnweb's Control Center. For the drives widget, save this as `widgets\MyDrives\MyDrives.qml` and put `MyDrives` in config.yaml in its place:

```qml
import "../avodahrwx.drives" as Addon

Addon.Drives {
    settings {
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

The komorebi and GlazeWM widgets hide themselves on a PC without that window manager, so the rest of the bar still works. With GlazeWM, turn off its own bar: in GlazeWM's `config.yaml`, remove the `zebar` entry from `general.startup_commands`.

## Drives

The drives widget shows how full C: is, and its popup lists every disk with its health and every volume with a usage bar. It reads Windows with no admin rights. The icon turns peach or red when a disk is too hot, wearing out or reported unhealthy, or a volume is nearly full.

For temperatures, life left, spare area, hours on and data written, run [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) as administrator and turn on **Options → Remote Web Server → Run**. The widget finds each drive on its own; there are no sensor IDs to set.

| Check | Warning | Critical |
| --- | --- | --- |
| Windows' health status | Warning | Unhealthy |
| NVMe temperature | The drive's own warning temperature, or 70 °C | The drive's own critical temperature, or 80 °C |
| SATA SSD temperature | 60 °C | 70 °C |
| Hard drive temperature | 50 °C | 55 °C |
| Life left | Below 20% | Below 10% |
| NVMe spare area | Within 10 points of the drive's threshold | At or below it |
| Volume used | 90% | 95% |

Hours on and data written are shown but never warn: age alone doesn't mean a drive is failing. Each limit is an option you can change, as in [Changing a widget's options](#changing-a-widgets-options).

## Related

Catelier is the bar in my own desktop setup. These are the projects around it:

- **[dotfiles-windows](https://github.com/simsrw73/dotfiles-windows)**: My whole Windows setup, managed with chezmoi: `~/.config`, the PowerShell profile, apps, keys and secrets. The other projects here are either used by it or published from it.
- **[w11dwm-config](https://github.com/simsrw73/w11dwm-config)**: The keyboard-driven tiling desktop (komorebi, AutoHotkey, yasb, Flow Launcher, wpm), copied out of dotfiles-windows to share and discuss. Its key bindings, app launcher and window switcher are built on Legend.ahk.
- **[Legend.ahk](https://github.com/simsrw73/Legend.ahk)**: An AutoHotkey v2 library: an Alt+/ overlay of the shortcuts for the app you're in, which-key style chord menus, pickers and a window switcher. It runs the keys in w11dwm-config and dotfiles-windows.
- **[DotForge](https://github.com/simsrw73/DotForge)**: A PowerShell module that installs and configures command-line tools: XDG paths, fzf pickers, completions, shell hooks. The PowerShell profile in dotfiles-windows loads it, and it sets up Starship to read the starship-p9cat config.
- **[starship-p9cat](https://github.com/simsrw73/starship-p9cat)**: A Starship prompt in the powerlevel9k style, in Catppuccin colors. It's the prompt in dotfiles-windows, and a port of the CatPow theme from poshcat.omp.
- **[poshcat.omp](https://github.com/simsrw73/poshcat.omp)**: Catppuccin themes for Oh My Posh, including CatPow, a powerlevel10k-style theme. It was my prompt before Starship; starship-p9cat carries CatPow over.
- **[zenppuccin](https://github.com/simsrw73/zenppuccin)**: A Catppuccin theme for Zen Browser, in all four flavors with your choice of accent and optional translucency.

## Credits

Colors are from [Catppuccin](https://github.com/catppuccin/catppuccin), which is MIT-licensed. The control center is amnweb's [Control Center](https://github.com/amnweb/yasb-addons) addon, MIT-licensed; its license is in `catelier\widgets\amnweb.controlcenter`. See [LICENSE](LICENSE).
````

- [ ] **Step 7: Mark the spec as built**

In `docs/specs/2026-12-02-yasb3-design.md`, change the line `Status: draft for review, 2026-12-02` to:

```markdown
Status: approved 2026-12-02. Implementation plan: [docs/plans/2026-12-02-yasb3-implementation.md](../plans/2026-12-02-yasb3-implementation.md)
```

- [ ] **Step 8: The final check**

Run: `node --test`
Expected: every test passes; `# fail 0`.

Then go through the spec's "Checking the work" on the live bar, in this order, putting each setting back afterwards:

- All four flavors, then `flavor: "auto"` with Windows switched between dark and light.
- Each translucency level, with **Transparency effects** on.
- Three accents: mauve, blue and peach.
- `radius` at 0, 4, 8 and 16, and both densities.
- The Komorebi table from Task 10, the GlazeWM check from Task 11 if GlazeWM is available, and the Drives checks from Task 14.
- With a second monitor connected (ask the user), the secondary bar shows only the launcher, window manager, window and time pills.
- `Get-Content ~\.config\yasb\yasb.log -Tail 100` has no warnings or errors naming Catelier's files.

- [ ] **Step 9: Commit**

```powershell
git add -A
git status --short     # check that dist\ and yasb.log aren't listed
git commit -m "Catelier for YASB 3: packaging, README and screenshots" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`nClaude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot"
```

- [ ] **Step 10: Push and submit, with the user**

Ask the user before pushing `main`. Then the user submits each addon through yasb-addons' **Submit an addon** form, which posts publicly under their name: the ZIP from `dist\`, the cover from `images\covers\` (none for the theme), and the About text from `docs\addons\`. Submit Purrlescence, Taboret, Komorebi, GlazeWM and Drives first, and Catelier last, since it uses the others.

After Drives is listed, offer to draft a comment for [amnweb/yasb#1140](https://github.com/amnweb/yasb/issues/1140) (the disk health request) pointing to it, for the user to review before anything is posted.
