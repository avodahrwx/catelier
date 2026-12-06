# Displays: the helper owns Keep or Revert — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Keep or Revert survive YASB restarting itself on every screen change: the helper writes the pending change to a file and starts its own safety timer before applying, `keep`/`revert` end it, and `list` reports it so the restarted widget shows Keep and Revert with the seconds left.

**Architecture:** `displays.ps1` gains a pending file (`%LOCALAPPDATA%\YASB\avodahrwx.displays.pending.json`), a `watch TOKEN` command run as its own hidden process, `pending` in `list`, and `keep`/`revert` that work from the file. `displays-logic.js` parses `pending`. `DisplaysState.qml` stops owning the countdown: `pending` comes from the state, it reads the state each second while one is pending, and it no longer reverts on its own.

**Tech Stack:** Windows PowerShell 5.1 (C# via Add-Type, unchanged here), plain JavaScript with `node:test`, QML (Qt 6.12, YASB 3).

**Spec:** `docs/specs/2026-12-05-displays-settings-design.md`, section "Keep or Revert" (revised).

## Global Constraints

- Addon repository `C:\Users\simsrw73\projects\yasb-addons-displays`, branch `main`, at `74f65d6`. Catelier `C:\Users\simsrw73\projects\catelier`, branch `yasb3`; refresh its copy only with `pwsh -NoProfile -File tools/sync-displays.ps1`. Never touch Catelier's `.zed/`. Never push.
- Commits are GPG signed; never `--no-gpg-sign`; on `gpg: signing failed: Timeout` stop and report BLOCKED. Every message ends with exactly:
  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_013L2snMGfdq9iecEAiwMTot
  ```
- **Never change a display.** Never run `displays.ps1` with `set`, `mode`, `rotate`, `keep`, `revert`, `hdr`, `main` or `restore` first, against the real pending file. `list`, `check ...`, and `watch` against a test pending file whose `revert` is a `check` command are safe. Never click, type into or screenshot the desktop.
- Never start, stop or restart komorebi. `yasbc reload` is allowed.
- `displays.ps1` stays pure ASCII. Files use LF endings. Write files with the file-editing tool, not heredocs.
- Icons in QML are `"\uXXXX"` escapes; no raw U+E000 to U+F8FF characters. No hard-coded colors except `"transparent"`.
- Compile check: `C:/Users/simsrw73/src/yasb/.venv/Scripts/python.exe C:/Users/simsrw73/.config/claude/plugins/cache/yasb-skills/yasb/1.2.0/skills/yasb/scripts/check.py C:/Users/simsrw73/projects/yasb-addons-displays --yasb C:/Users/simsrw73/src/yasb` (expect `OK: 5 QML file(s)`).
- Tests: addon `node --test .tests/*.test.js`; Catelier `node --test tests/*.test.js`.
- README and About text: no em or en dashes, no "not X but Y" contrasts, no filler; every claim true of the code.
- Never write monitor serial numbers into tracked files or reports; mask ids.

## Decisions made while planning

- The widget passes the change's label as the last argument (`mode ID WxH@RATE LABEL`, `rotate ID DEG LABEL`), so the popup's wording (with `×` and "59.94 Hz") stays in `displays-logic.js` and the helper stays ASCII. The label is optional; without it the helper writes `WxH at RATE Hz` or `Rotation DEG`.
- Tests point the helper at a test pending file with a named parameter, `-PendingFile PATH`. The timer passes it on to `watch`.
- `check keep ID` and `check revert ID` are refused when nothing is pending for that monitor, as the real commands are.
- The widget no longer reverts when the countdown reaches 0; the timer does. At 0 the strip shows "Revert (0)" until the next read shows the change gone.

---

### Task 1: The helper: pending file, timer, keep and revert

**Files:**
- Modify: `displays.ps1`
- Modify: `.tests/helper.test.js`

**Interfaces:**
- Produces: `list` output gains a top-level `pending`: `null` or `{ id, label, deadline }` (deadline in Unix milliseconds). Commands: `mode ID WxH@RATE [LABEL]`, `rotate ID DEG [LABEL]`, `keep ID`, `revert ID`, `watch TOKEN`; named parameter `-PendingFile PATH` on every command. Error texts the tests pin: `"No change is waiting for Keep on <name>"`, `"A change is already waiting for Keep"`.

- [ ] **Step 1: Write the failing tests**

In `.tests/helper.test.js`, change `run` so tests can pass the test pending file, and add a helper for it:

```js
const fs = require("node:fs")
const os = require("node:os")

// A pending file of the tests' own, so no test ever touches the user's
const pendingFile = path.join(os.tmpdir(), `displays-test-pending-${process.pid}.json`)

function run(...args) {
    return spawnSync(powershell, ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", script,
        "-PendingFile", pendingFile, ...args], { encoding: "utf8", timeout: 30000 })
}

function writePending(fields) {
    fs.writeFileSync(pendingFile, JSON.stringify({ token: "T-1", label: "Test", deadline: Date.now() + 15000,
        revert: ["check", "rotate", fields.id, "0"], ...fields }))
}

function clearPending() {
    fs.rmSync(pendingFile, { force: true })
}
```

In the test `check accepts every setting change on each active monitor and changes nothing`, remove the two entries `["keep", monitor.id]` and `["revert", monitor.id]` from `changes` (they now need a pending change; the tests below cover them), and call `clearPending()` at its start.

Append:

```js
test("list reports no pending change without a pending file", { skip }, () => {
    clearPending()
    const result = run("list")
    assert.equal(result.status, 0, result.stderr)
    assert.equal(JSON.parse(result.stdout).pending, null)
})

test("list reports a pending change from the pending file", { skip }, () => {
    const id = list().monitors.find(entry => entry.active).id
    const deadline = Date.now() + 15000
    writePending({ id, label: "3840 × 2160 at 120 Hz", deadline })
    const result = run("list")
    clearPending()
    assert.equal(result.status, 0, result.stderr)
    assert.deepEqual(JSON.parse(result.stdout).pending, { id, label: "3840 × 2160 at 120 Hz", deadline })
})

test("list deletes a pending file long past its deadline without acting", { skip }, () => {
    const id = list().monitors.find(entry => entry.active).id
    writePending({ id, deadline: Date.now() - 60000 })
    const result = run("list")
    assert.equal(result.status, 0, result.stderr)
    assert.equal(JSON.parse(result.stdout).pending, null)
    assert.equal(fs.existsSync(pendingFile), false)
})

test("check keep and check revert are refused with nothing pending", { skip }, () => {
    clearPending()
    const monitor = list().monitors.find(entry => entry.active)
    for (const command of ["keep", "revert"]) {
        const result = run("check", command, monitor.id)
        assert.equal(result.status, 1, command)
        assert.equal(logic.errorText(result.stderr, ""), `No change is waiting for Keep on ${monitor.name}`)
    }
})

test("check keep and check revert are accepted for the pending monitor", { skip }, () => {
    const id = list().monitors.find(entry => entry.active).id
    writePending({ id })
    for (const command of ["keep", "revert"]) {
        const result = run("check", command, id)
        assert.equal(result.status, 0, `${command}: ${result.stderr}`)
    }
    assert.equal(fs.existsSync(pendingFile), true, "a check leaves the pending file alone")
    clearPending()
})

test("check mode is refused while a change is pending", { skip }, () => {
    const monitor = list().monitors.find(entry => entry.active)
    const display = monitor.display
    writePending({ id: monitor.id })
    const result = run("check", "mode", monitor.id, `${display.width}x${display.height}@${display.rate}`)
    clearPending()
    assert.equal(result.status, 1)
    assert.equal(logic.errorText(result.stderr, ""), "A change is already waiting for Keep")
})

test("watch runs the revert at the deadline and deletes the file", { skip }, () => {
    const id = list().monitors.find(entry => entry.active).id
    writePending({ id, token: "T-2", deadline: Date.now() + 1500 })
    const started = Date.now()
    const result = run("watch", "T-2")
    assert.equal(result.status, 0, result.stderr)
    assert.ok(Date.now() - started >= 1400, "watch waited for the deadline")
    assert.equal(fs.existsSync(pendingFile), false)
})

test("watch exits without acting when the file holds another token", { skip }, () => {
    const id = list().monitors.find(entry => entry.active).id
    writePending({ id, token: "T-3", deadline: Date.now() + 500 })
    const result = run("watch", "T-OTHER")
    assert.equal(result.status, 0, result.stderr)
    assert.equal(fs.existsSync(pendingFile), true)
    clearPending()
})
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `node --test .tests/helper.test.js`
Expected: the new tests FAIL (`-PendingFile` is an unknown parameter, `watch` isn't a command).

- [ ] **Step 3: Implement**

Change the `param` block to:

```powershell
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)]
    [ValidateSet('list', 'check', 'set', 'mode', 'rotate', 'keep', 'revert', 'hdr', 'main', 'restore', 'watch')]
    [string] $Command,
    # The pending change's file; tests pass one of their own
    [string] $PendingFile = '',
    [Parameter(Position = 1, ValueFromRemainingArguments)][string[]] $Rest = @()
)
```

After `$changes = ...`, add:

```powershell
$pendingPath = if ($PendingFile -ne '') { $PendingFile } else { Join-Path $env:LOCALAPPDATA 'YASB\avodahrwx.displays.pending.json' }
# Seconds a change waits for Keep, and how long past its deadline a file is still taken as pending
$keepMilliseconds = 15000
$staleMilliseconds = 30000

function Get-Now { [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }

# The pending change ({ token, id, label, deadline, revert }), or $null when there is none or the file is unreadable
function Read-Pending {
    if (-not (Test-Path -LiteralPath $pendingPath)) { return $null }
    try { $pending = [IO.File]::ReadAllText($pendingPath) | ConvertFrom-Json } catch { return $null }
    if ($null -eq $pending -or @($pending.PSObject.Properties.Name) -notcontains 'token') { return $null }
    $pending
}

function Write-Pending($Pending) {
    $folder = Split-Path -Parent $pendingPath
    if (-not (Test-Path -LiteralPath $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
    [IO.File]::WriteAllText($pendingPath, ($Pending | ConvertTo-Json -Compress -Depth 4), [Text.UTF8Encoding]::new($false))
}

# Deletes the pending file when it still holds this token
function Remove-Pending([string] $Token) {
    $pending = Read-Pending
    if ($null -ne $pending -and $pending.token -eq $Token) { Remove-Item -LiteralPath $pendingPath -Force -ErrorAction SilentlyContinue }
}

# Starts the safety timer as its own hidden process, which outlives this helper and YASB
function Start-Watch([string] $Token) {
    $powershell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $arguments = @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden',
        '-File', ('"' + $PSCommandPath + '"'), 'watch', $Token)
    if ($PendingFile -ne '') { $arguments += @('-PendingFile', ('"' + $PendingFile + '"')) }
    Start-Process -FilePath $powershell -ArgumentList $arguments -WindowStyle Hidden | Out-Null
}

# Records a change before it's applied, and starts its timer: YASB may stop this helper as soon as the screens change
function Start-Pending($Monitor, [string] $Label, [string[]] $Revert) {
    $token = [Guid]::NewGuid().ToString('N')
    Write-Pending ([ordered]@{ token = $token; id = $Monitor.Id; label = $Label; deadline = (Get-Now) + $keepMilliseconds
        revert = $Revert })
    Start-Watch $token
    $token
}

# Refuses a new change while one waits for Keep
function Assert-NothingPending {
    $pending = Read-Pending
    if ($null -ne $pending -and [long]$pending.deadline + $staleMilliseconds -gt (Get-Now)) {
        throw 'A change is already waiting for Keep'
    }
}

# The pending change for this monitor, or an error
function Get-PendingFor($Monitor) {
    $pending = Read-Pending
    if ($null -eq $pending -or $pending.id -ne $Monitor.Id) { throw "No change is waiting for Keep on $($Monitor.Name)" }
    $pending
}

# Applies a pending change's revert (a mode or rotate, unsaved); a check revert only asks Windows, for the tests
function Invoke-Revert($Pending) {
    $revert = @($Pending.revert)
    if ($revert[0] -eq 'check') {
        Invoke-Change $revert[1] @($revert | Select-Object -Skip 2) $true $false
    }
    else {
        Invoke-Change $revert[0] @($revert | Select-Object -Skip 1) $false $false
    }
}

# The safety timer: waits for the deadline, then puts the change back unless Keep or Revert ended it
function Invoke-Watch([string] $Token) {
    while ($true) {
        $pending = Read-Pending
        if ($null -eq $pending -or $pending.token -ne $Token) { return }
        $left = [long]$pending.deadline - (Get-Now)
        if ($left -le 0) { break }
        Start-Sleep -Milliseconds ([int][math]::Min($left, 1000))
    }
    Remove-Pending $Token
    Invoke-Revert $pending
}
```

Change `Set-Mode` and `Set-Rotation` to take a label and whether to track the change. `Set-Mode` becomes:

```powershell
# Resolution and refresh rate, until keep saves them or revert or the timer puts the old ones back. Track is false
# when the change is itself a revert
function Set-Mode($Monitor, [string] $Value, [string] $Label, [bool] $Validate, [bool] $Track) {
    if ($Value -notmatch '^(\d+)x(\d+)@(\d+)$') { throw "mode needs WIDTHxHEIGHT@RATE, such as 2560x1440@144, not '$Value'" }
    $width = [int]$Matches[1]
    $height = [int]$Matches[2]
    $rate = [int]$Matches[3]
    $display = Read-Display $Monitor
    $entry = @($display.modes | Where-Object { $_.width -eq $width -and $_.height -eq $height }) | Select-Object -First 1
    if ($null -eq $entry) { throw "$($Monitor.Name) has no ${width}x$height mode" }
    if ($entry.rates -notcontains $rate) { throw "$($Monitor.Name) has no $rate Hz at ${width}x$height" }
    if ($Track) { Assert-NothingPending }
    $current = [DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS)
    $mode = [DisplayConfig]::Sized($current, [uint32]$width, [uint32]$height, [uint32]$rate)
    $what = "${width}x$height at $rate Hz on $($Monitor.Name)"
    if ($Validate -or -not $Track) {
        Send-Mode $Monitor.Gdi $mode (Get-ChangeFlags $Validate 0) $what
        return
    }
    if ($Label -eq '') { $Label = "${width}x$height at $rate Hz" }
    $back = @('mode', $Monitor.Id, ('{0}x{1}@{2}' -f $display.mode.width, $display.mode.height, $display.mode.rate))
    $token = Start-Pending $Monitor $Label $back
    try { Send-Mode $Monitor.Gdi $mode 0 $what }
    catch { Remove-Pending $token; throw }
}
```

`Set-Rotation` becomes:

```powershell
function Set-Rotation($Monitor, [string] $Value, [string] $Label, [bool] $Validate, [bool] $Track) {
    $orientations = @{ '0' = 0; '90' = 1; '180' = 2; '270' = 3 }
    if (-not $orientations.ContainsKey($Value)) { throw "rotate needs 0, 90, 180 or 270, not '$Value'" }
    if ($Track) { Assert-NothingPending }
    $current = [DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS)
    $mode = [DisplayConfig]::Rotated($current, [uint32]$orientations[$Value])
    $what = "a rotation of $Value degrees on $($Monitor.Name)"
    if ($Validate -or -not $Track) {
        Send-Mode $Monitor.Gdi $mode (Get-ChangeFlags $Validate 0) $what
        return
    }
    if ($Label -eq '') { $Label = "Rotation $Value" }
    $back = @('rotate', $Monitor.Id, [string]([int]$current.displayOrientation * 90))
    $token = Start-Pending $Monitor $Label $back
    try { Send-Mode $Monitor.Gdi $mode 0 $what }
    catch { Remove-Pending $token; throw }
}
```

Replace `Save-Settings` (the database save that put the Dell at 60 Hz) with:

```powershell
# Saves the monitor's mode exactly as it is now, and ends its pending change
function Save-Settings($Monitor, [bool] $Validate) {
    $pending = Get-PendingFor $Monitor
    $mode = [DisplayConfig]::Whole([DisplayConfig]::GetSettings($Monitor.Gdi, [DisplayConfig]::ENUM_CURRENT_SETTINGS))
    Send-Mode $Monitor.Gdi $mode (Get-ChangeFlags $Validate ([DisplayConfig]::CDS_UPDATEREGISTRY)) "the settings of $($Monitor.Name)"
    if (-not $Validate) { Remove-Pending $pending.token }
}
```

Replace `Restore-Settings` (used by `revert`) with:

```powershell
# Puts back what the monitor had before its pending change, unsaved, and ends the pending change
function Restore-Settings($Monitor, [bool] $Validate) {
    $pending = Get-PendingFor $Monitor
    if ($Validate) {
        $revert = @($pending.revert)
        if ($revert[0] -eq 'check') { $revert = @($revert | Select-Object -Skip 1) }
        Invoke-Change $revert[0] @($revert | Select-Object -Skip 1) $true $false
        return
    }
    Remove-Pending $pending.token
    Invoke-Revert $pending
}
```

Remove the C# `SaveConfig` method if nothing else uses it (keep `Restore`, used by `restore`).

Change `Invoke-Change` to take `[bool] $Track` after `$Validate` and pass the label (the third argument) on:

```powershell
function Invoke-Change([string] $Name, [string[]] $Arguments, [bool] $Validate, [bool] $Track = $true) {
```

with the `mode` and `rotate` cases becoming:

```powershell
        'mode' { Set-Mode $monitor $value $label $Validate $Track }
        'rotate' { Set-Rotation $monitor $value $label $Validate $Track }
```

where, next to `$value`, `$label = if ($Arguments.Count -gt 2) { $Arguments[2] } else { '' }`. Keep the existing handling of `restore` (no id) before the monitor lookup.

In `Get-State`, add `pending` after `monitors`:

```powershell
        pending  = $(
            $found = Read-Pending
            if ($null -eq $found) { $null }
            elseif ([long]$found.deadline + $staleMilliseconds -lt (Get-Now)) {
                # Its timer never ran (a sign-out, say); Windows has its saved settings back by now
                Remove-Item -LiteralPath $pendingPath -Force -ErrorAction SilentlyContinue
                $null
            }
            else { [ordered]@{ id = $found.id; label = $found.label; deadline = [long]$found.deadline } })
```

In the dispatch at the bottom, handle `watch` before the others and skip printing the state for it:

```powershell
    if ($Command -eq 'watch') {
        if ($arguments.Count -lt 1) { throw 'watch needs a token' }
        Invoke-Watch $arguments[0]
        exit 0
    }
```

Update `.DESCRIPTION`: `mode ID WxH@RATE [LABEL]` and `rotate ID DEGREES [LABEL]` say "starts a 15-second timer that puts the old one back unless keep ends it"; `keep ID` "saves the pending change"; `revert ID` "puts back what the monitor had before the pending change"; add `watch TOKEN  The timer mode and rotate start; not for direct use.` and a line for `-PendingFile`.

- [ ] **Step 4: Run the tests**

Run: `node --test .tests/*.test.js`
Expected: PASS, every test. Confirm the real pending file was never created: `Test-Path "$env:LOCALAPPDATA\YASB\avodahrwx.displays.pending.json"` is `False`. Confirm `displays.ps1` is pure ASCII and has no CR bytes.

- [ ] **Step 5: Commit**

Message: `Helper: the pending change lives in a file with its own timer, so it survives YASB restarting; Keep saves the exact mode`.

---

### Task 2: The widget follows the helper's pending change

**Files:**
- Modify: `displays-logic.js`, `.tests/displays-logic.test.js`
- Modify: `DisplaysState.qml`

**Interfaces:**
- Consumes: Task 1's `pending` in `list`, `mode ID WxH@RATE LABEL`, `rotate ID DEG LABEL`.
- Produces: parsed state gains `pending` (`null` or `{ id, label, deadline }`); `DisplaysState.pending` is read-only from the state; `keep()`, `revert()` unchanged in name.

- [ ] **Step 1: Logic test**

Append to `.tests/displays-logic.test.js`:

```js
test("parseState reads the pending change", () => {
    const base = { layout: "extend", monitors: [{ ...dell, hmonitor: 1 }] }
    const read = pending => logic.parseState(JSON.stringify({ ...base, pending })).state.pending
    assert.deepEqual(read({ id: dell.id, label: "3840 × 2160 at 120 Hz", deadline: 1000 }),
        { id: dell.id, label: "3840 × 2160 at 120 Hz", deadline: 1000 })
    assert.equal(read(null), null)
    assert.equal(read(undefined), null)
    assert.equal(read({ id: "", label: "x", deadline: 1 }), null)
    assert.equal(read({ id: dell.id, label: "x", deadline: "soon" }), null)
    assert.deepEqual(read({ id: dell.id, deadline: 5 }), { id: dell.id, label: "", deadline: 5 })
})
```

and change the expected state in the first parseState test to include `pending: null` after `monitors`.

- [ ] **Step 2: Implement in the logic**

In `parseState`, return `{ layout: parsed.layout, monitors: monitors, pending: parsePending(parsed.pending) }`, with, above it:

```js
// The change waiting for Keep, from the helper: { id, label, deadline } (deadline in Unix milliseconds), or null
function parsePending(value) {
    if (!isObject(value) || typeof value.id !== "string" || value.id === ""
            || typeof value.deadline !== "number" || !isFinite(value.deadline))
        return null
    return { id: value.id, label: typeof value.label === "string" ? value.label : "", deadline: value.deadline }
}
```

Run `node --test .tests/displays-logic.test.js`: PASS.

- [ ] **Step 3: The state follows the helper**

In `DisplaysState.qml`:

- `pending` becomes `readonly property var pending: state !== null && state.pending !== undefined ? state.pending : null` with the comment `// The change waiting for Keep, as the helper reports it: { id, label, deadline }, or null. The helper keeps it in a file with its own timer, so it outlives YASB restarting on the screen change`.
- Add `property double answered: 0` with the comment `// The deadline of the pending change Keep or Revert was last pressed for, so a second press does nothing`.
- `job` loses `pendingLabel` and `revertArgs`: `makeJob(args, fail)` returns `{ args, fail }`; update every caller. `makePutBack(args, fail)` stays (it sets `putBack`).
- `setMode` runs `run(makeJob(["mode", id, width + "x" + height + "@" + rate, label], Logic.settingError(label)))` when `canChange` (drop the `displayOf` lookup and `revertArgs`). `setRotation` runs `run(makeJob(["rotate", id, String(degrees), label], Logic.settingError(label)))` when `canChange`. Delete `displayOf` if nothing else uses it.
- `keep()`:
  ```qml
  function keep() {
      if (pending === null || answered === pending.deadline)
          return
      answered = pending.deadline
      run(makeJob(["keep", pending.id], qsTr("Windows couldn't save the display settings")))
  }
  ```
- `revert()`:
  ```qml
  function revert() {
      if (pending === null || answered === pending.deadline)
          return
      answered = pending.deadline
      run(makePutBack(["revert", pending.id], qsTr("Windows couldn't put back the display settings")))
  }
  ```
- `recover(failed)`: a failed `mode` or `rotate` no longer queues a put-back (the helper deletes its pending file when applying fails, and its timer reverts a change that was applied); it queues only the `list` (keeping `keepError`). Keep `fallBack` for a failed put-back (`revert`) as it is.
- `onFinished`: delete the `pendingLabel` block (the helper reports `pending`).
- The ticker: no longer reverts. It reads the state each second while a change is pending:
  ```qml
  // While a change waits for Keep: keep the countdown current and read the state each second, so the strip goes when
  // the helper's timer, Keep or Revert ends the change
  property Timer ticker: Timer {
      interval: 1000
      repeat: true
      triggeredOnStart: true
      running: displays.pending !== null
      onTriggered: {
          displays.now = Date.now()
          displays.refresh()
      }
  }
  ```
- Update the file's header comment: the pending change and its timer belong to the helper; the singleton shows them.

- [ ] **Step 4: Check**

Compile check (`OK: 5 QML file(s)`), `node --test .tests/*.test.js` (PASS), raw-glyph check, LF endings. `Displays.qml` should need no change (it reads `pending`, `countdown`, `keep`, `revert`, `canChange`, `openPopups`); if the compile check names something, fix it there.

- [ ] **Step 5: Commit**

Message: `State: the pending change comes from the helper, so Keep and Revert come back after YASB restarts`.

---

### Task 3: Docs and Catelier's copy

**Files:** `README.md`, `.github/yasb-addons-about.md`; Catelier `catelier/widgets/avodahrwx.displays/` (synced).

- [ ] **Step 1: README**

In "Display settings", replace the paragraph that begins "After a change to the resolution" so it says, true to the code: after a resolution, refresh rate or orientation change, the card asks **Keep these display settings?**; **Keep** saves the change; **Revert**, or waiting 15 seconds, puts back what you had. YASB restarts when the screens change, so the popup may show frozen or disappear for a few seconds, then opens again on your main display's bar (when it has the Displays widget) with the seconds left. The 15-second timer runs in its own process, so it puts the old settings back even if YASB doesn't come back. Keep the existing sentences about disabled controls, sliders, Esc, Mirrored and Win+P that are still true; remove any that aren't (Esc no longer matters to the timer: say that closing the popup doesn't stop the timer).

In "How it works", say that a resolution, refresh rate or orientation change writes a small file, `%LOCALAPPDATA%\YASB\avodahrwx.displays.pending.json`, and starts a hidden PowerShell process that waits up to 15 seconds; Keep or Revert deletes the file and the process ends. Replace the old sentence about YASB closing during the wait.

Dash check: `python -c "s=open(r'C:\Users\simsrw73\projects\yasb-addons-displays\README.md',encoding='utf-8').read(); print(s.count(chr(0x2013))+s.count(chr(0x2014)))"` prints 0.

- [ ] **Step 2: About text**

In `.github/yasb-addons-about.md`, "What it runs": add that a resolution, refresh rate or orientation change writes one small file in `%LOCALAPPDATA%\YASB` and starts a hidden PowerShell process for up to 15 seconds, which puts the old settings back unless you keep them. Replace "keeps no files of its own" with wording that's true now. Dash check: 0.

- [ ] **Step 3: Tests and commits**

Addon: `node --test .tests/*.test.js` (PASS), compile check. Commit: `Docs: Keep or Revert survives YASB restarting`. Sync Catelier (`pwsh -NoProfile -File C:\Users\simsrw73\projects\catelier\tools\sync-displays.ps1`), run Catelier's `node --test tests/*.test.js` (PASS), `yasbc reload`, read the new `catelier\yasb.log` lines (the ICC profile warnings are old). Stage only `catelier/widgets/avodahrwx.displays`; commit: `Displays copy synced: Keep or Revert survives YASB restarting`.

- [ ] **Step 4: Stop for the live checks**

Report. The controller resumes the live checks with the user, from the refresh rate step.
