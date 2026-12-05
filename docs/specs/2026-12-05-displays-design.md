# Displays: a YASB 3 addon for display layouts, brightness and contrast

Date: 2026-12-05. Status: designed, not built. Addon id `avodahrwx.displays`, repository
`avodahrwx/yasb-addons-displays` (local first, public on GitHub when the user says so).

## Why

Switching between Extended, Mirrored and one monitor alone takes Win+P or Windows Settings, and brightness and
contrast sit in another widget. Displays puts the useful display settings for every monitor in one popup on the bar,
and swaps between two chosen layouts with one right click.

## Scope

First version:

- The layouts Win+P offers: Extended, Mirrored, and each monitor alone.
- With three or more monitors, any combination of monitors, extended, through on/off switches.
- Brightness and contrast for each monitor that supports them.
- A right click that swaps between two layouts chosen in Prefs.

Later, each only if it fits simply: HDR, refresh rate, resolution, which monitor is the main display, and a command to
run after a switch (such as a komorebi retile).

Not covered: mirroring some monitors while others extend. Windows Settings does that.

## The mouse button convention

Written into Catelier's design notes for every widget. It writes down what YASB's own widgets already do (Clock is
the one exception: right click switches its label, middle click is its action):

1. **Left click opens**: the popup, or the main action when the widget has no popup. Enter and Space do the same.
2. **Right click is the one quick thing**: the widget's quick action if it has one, otherwise switching to the
   alternate label. Never both. The tooltip says what a right click does.
3. **The scroll wheel changes a value** when the widget has one: volume, brightness, workspace.
4. **Middle click is for a second action**, only when the widget really has one.

Widgets get no setting for which button does what.

Displays: left click opens the popup, right click swaps the layouts. It has no alternate label and no middle click
or wheel action.

## Feasibility

Measured on a PC with two external DisplayPort monitors and no laptop screen:

- A PowerShell script that declares `QueryDisplayConfig` through `Add-Type` read the topology (`4`, extend) and both
  paths in about 530 ms with Windows PowerShell 5.1, and 840 ms with PowerShell 7.
- `DisplaySwitch.exe` can't report the layout, and its "PC screen only" picks a monitor Windows chooses when there's
  no laptop screen. It isn't used.
- YASB 3's `DisplayBrightness` (`import Yasb`) already reads and sets brightness and contrast, over DDC/CI for
  external monitors. Displays uses it as it is.
- No prior work: yasb-addons has no display widget, and YASB has no issues about switching layouts.

## Files

The addon folder, installed into `widgets\avodahrwx.displays\`:

| File | Job |
| --- | --- |
| `Displays.qml` | The widget: bar icon, popup, clicks, tooltip, Prefs contract. |
| `DisplaysState.qml` | `pragma Singleton`: the latest state and the one `Process` that runs the helper, shared by every bar. |
| `qmldir` | Declares the singleton. |
| `displays.ps1` | The helper, which talks to Windows. |
| `displays-logic.js` | Pure functions, no Qt: read the helper's output, list layouts, build Prefs choices, find the swap target, pick the icon. |
| `manifest.json` | `id` `avodahrwx.displays`, `type` `widget`, `version` 1. |

Outside the installed files (dot folders are skipped on install): `.tests/`, `.github/yasb-addons-about.md`,
`.github/media/`. Also `README.md`, `LICENSE` (MIT) and `.gitattributes`.

## The helper

Run as a list, without cmd.exe:

```
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File displays.ps1 COMMAND [LAYOUT]
```

The execution policy flag applies to that one run. Every run prints one JSON object and exits with 0, or prints
`{"error": "..."}` and exits with 1. `Process` stops a run after 15 seconds.

### `list`

```json
{
  "layout": "extend",
  "monitors": [
    { "id": "DEL-A1B2-SERIAL1", "name": "DELL S2725QS", "connection": "DisplayPort", "active": true, "main": true },
    { "id": "GSM-5B7F-SERIAL2", "name": "LG ULTRAGEAR", "connection": "DisplayPort", "active": true, "main": false }
  ]
}
```

- `layout` is `extend` (two or more monitors active, extended), `clone` (mirrored), `single` (one active) or
  `other` (anything else, such as a mix of mirrored and extended).
- `monitors` lists every connected monitor, active or not, in Windows' order. Monitors Windows doesn't report as
  connected are left out.
- `id` is built from the EDID: maker, product code and serial, so it survives changing ports and tells two identical
  monitors apart. A monitor without a serial falls back to Windows' device path, which changes with the port.
- `name` is the monitor's own name from the EDID.
- `connection` is the output type Windows reports (`DisplayPort`, `HDMI`, `Internal` and so on), or `""`.
- `hmonitor` is the Windows handle (HMONITOR) of the display an active monitor shows, the same number YASB's
  `DisplayBrightness` rows carry as `monitor`; `0` for an inactive monitor. Mirrored monitors share one.

### `set LAYOUT`

`LAYOUT` is `extend`, `clone`, `only:ID`, `only:main` or `custom:ID,ID,...` (switches; extended). It switches, then
prints the new state as `list` does.

- `extend` and `clone` use Windows' stored layouts (`SetDisplayConfig` with `SDC_TOPOLOGY_EXTEND` or
  `SDC_TOPOLOGY_CLONE` and `SDC_APPLY`), as Win+P does, so returning to Extended restores positions and resolutions.
- `only:ID` and `custom:...` take all paths (`QDC_ALL_PATHS`), keep the chosen monitors' paths active and the others
  inactive, and apply with `SDC_USE_SUPPLIED_DISPLAY_CONFIG | SDC_APPLY | SDC_ALLOW_CHANGES | SDC_SAVE_TO_DATABASE`,
  so Win+P and Windows Settings agree with the bar.
- `only:main` resolves to the main display's id at the moment of the switch.
- An unknown id, an empty `custom` list, or a Windows error code gives `{"error": "..."}` naming the layout and the
  code.

## State and data flow

`DisplaysState` holds `state` (the last good `list` output), `busy`, and `error` (the last error text, or `""`).

- It runs `list` when it's created, when the screens change (Qt's screen list or a screen's geometry), and when a
  popup opens. While a run is in progress the popup shows the last known state.
- `apply(layout)` runs `set`. While it runs, `busy` is true. Its output replaces `state`; on error, `error` is set,
  the text goes to `console.warn` (so to `yasb.log`), and `list` runs again so the popup shows what's really on.
- Bars come and go with the switch: going to one monitor closes the other bar, which YASB handles.

## The bar

An icon only, from Segoe Fluent Icons, written as `\uXXXX` escapes:

- One glyph for Extended, one for Mirrored, one for a single monitor; a plain monitor glyph for `other`, an unknown
  state or an error.
- The tooltip names the layout and the right click's target, for example "Extended. Right click: LG ULTRAGEAR only".
- The widget opts into Taboret's hover highlight (`hoverHighlight: true`), since a left click opens a popup.

## The popup

Layout A from the brainstorm, in Catelier's popup style (`BackdropPopup`, theme colors only):

1. **Layout**: a grid of tiles, three per row: Extended, Mirrored, then one "NAME only" tile per monitor. Each tile has
   a small drawing of the monitors with the active ones lit. The current layout's tile is lit; with `other` or a
   switch combination, none is. The two tiles of the right-click pair carry a small swap mark. Tiles are disabled
   while `busy`, and a `LoadingLine` shows at the top of the popup.
2. **Monitors**: a card per monitor, in Windows' order, with its name, `Monitor N`, the connection type and "Main
   display" when it is. Brightness and contrast sliders come from the `DisplayBrightness` row whose `monitor`
   equals the monitor's `hmonitor` (its Windows handle, which the helper reports), so identical or unnamed monitors
   still match; a monitor without DDC/CI has no sliders. An inactive monitor's card is dimmed and has no sliders.
3. **Switches**: with three or more monitors, each card has an on/off switch, which runs `set custom:...` with the
   monitors left on. The last switch that's on can't be turned off.
4. **Error line**: when `error` is set, one line under the popup's header, above the tiles, such as "Windows
   couldn't switch to Mirrored".

With one monitor there are no tiles and no switch, only its sliders.

## Prefs

The Prefs contract from AUTHORS.md, with values handed over through `userSettings`:

- `settingsId: "avodahrwx.displays"`, `prefsTitle: "Displays"`.
- `prefsItems`, built from `state` on each change: two choice entries, `swapFirst` ("Right click switches between",
  default `extend`) and `swapSecond` ("and", default `only:main`). Choices: Extended (`extend`), Mirrored (`clone`),
  Main display only (`only:main`), and "NAME only" (`only:ID`) for each connected monitor.
- `only:main` follows whichever monitor is the main display, so the default doesn't change with the monitors.
- Prefs writes only the entries the user changed, so a saved pair survives Apply while one of its monitors is
  unplugged.
- Without Prefs the widget uses the default pair.

## The right click

- Current layout equals the first of the pair: switch to the second. Otherwise: switch to the first.
- A pair value naming a monitor that isn't connected: use the default pair, and the tooltip says the saved monitor
  isn't connected.
- Ignored while `busy`.

## Errors

| Case | What happens |
| --- | --- |
| PowerShell can't start, is blocked, or the run passes 15 s | `error` set, reason logged, plain monitor icon until a `list` succeeds. |
| Windows refuses a switch | The popup's error line names the layout; `list` runs again. |
| A layout leaves every screen dark (a monitor off but still connected) | Win+P still works; the README says so. Only connected monitors get tiles, which avoids most cases. No "keep this layout?" countdown. |
| Saved pair names a missing monitor | The default pair, as above. |

## Window managers and other effects

Documented in the README's "What happens when you switch". Displays does nothing about them:

- **komorebi** caches the workspaces of a monitor that goes away and restores them when it returns.
  `display_index_preferences` (recommended by komorebi) keeps monitor indices stable.
  Windows from a monitor that's switched off sit untiled on the remaining screen until it returns.
- **GlazeWM** re-reads the monitors on a display change and sends `monitor_added` and `monitor_removed`.
- **Audio** through a monitor's speakers moves to another output when that monitor turns off.
- **Window positions**: Windows moves windows off a monitor that turns off; Windows 11's "Remember window locations
  based on monitor connection" puts them back.
- **Mirrored** with different resolutions uses one both can show.
- **YASB** closes and recreates the bars itself.

## Tests

- `displays-logic.js` with `node --test .tests/*.test.js`: parsing (good output, error output, missing fields), the
  layouts and Prefs choices for made-up lists of one to four monitors, the current tile, the swap target and its
  fallback, and the icon for each state.
- The helper: a test runs `list` on the PC and checks the JSON shape. It only reads.
- `set`: by hand on the bar. Every switch blanks the screens, so each one is run only after the user agrees.
- `check.py` compiles the QML against YASB; YASB's log shows no errors after a reload.

## Docs

- `README.md` for users: what it does, installing, the clicks, the Prefs settings, "What happens when you switch",
  and recovering with Win+P.
- `.github/yasb-addons-about.md`: the About text, saying the addon runs PowerShell with `-ExecutionPolicy Bypass`,
  calls Windows' display configuration API, and makes no network calls.
- Catelier's README design notes: the mouse button convention.

## Catelier

- A copy in `catelier/widgets/avodahrwx.displays/`, kept in step by `tools/sync-displays.ps1` and checked by a test,
  like the Prefs copy.
- On the bar next to the Prefs button; `build-addons.ps1` learns the new addon.
