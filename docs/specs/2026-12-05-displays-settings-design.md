# Displays: display settings, drawn layout icons and collapsible sections

Date: 2026-12-05. Status: designed, not built. Addon `avodahrwx.displays`, repository `avodahrwx/yasb-addons-displays`;
Catelier carries the synced copy as before. Builds on [the first Displays spec](2026-12-05-displays-design.md).

## Why

The popup switches layouts and sets brightness and contrast, but resolution, refresh rate, HDR, orientation and the
main display still need Windows Settings. The Extended icon (Fluent's DualScreen2) doesn't read as two monitors.
More settings make the popup long, so its parts need to collapse.

## Scope

In this piece:

- For each active monitor: resolution, refresh rate, HDR on or off (when supported), orientation, and making it the
  main display.
- Resolution, refresh rate and orientation changes ask "Keep these display settings?" and revert after 15 seconds,
  as Windows Settings does.
- Drawn icons for the three layouts on the bar.
- A collapsible section component, used for each monitor card's display settings.

Not in this piece:

- Scale and Night light: Windows has no documented API for them.
- Collapsible sections in Prefs: a later spec that copies this piece's section component.

## Feasibility

Measured on this PC (two DisplayPort monitors, Windows 11 build 26300), read-only:

- `QueryDisplayConfig` gives each active path's source mode (resolution), target refresh rate and rotation.
- `DisplayConfigGetDeviceInfo` with `DISPLAYCONFIG_DEVICE_INFO_GET_ADVANCED_COLOR_INFO` (9) reports HDR supported and
  enabled: both monitors support it, both off.
- `EnumDisplaySettingsW` on each source's GDI name lists its modes: 508 for the Dell, 306 for the LG. The Dell runs at
  59.94 Hz and offers up to 120 Hz at 3840x2160.
- None of these, nor the calls that change them, need admin rights.

## The helper

`displays.ps1` keeps one run per command (about 1 s each). Every command prints the new state as `list` does, or
`{"error": "..."}` with exit code 1. `check` validates a command without applying it: `check mode ID WxH@RATE` and so
on. For `mode`, `rotate` and `main` it asks Windows with `CDS_TEST`; for `hdr`, `keep` and `revert` it checks the id,
the monitor's support and the saved settings.

### `list`, extended

Each active monitor gains:

```json
{
  "mode": { "width": 3840, "height": 2160, "hz": 59.94, "rate": 59 },
  "rotation": 0,
  "hdr": { "supported": true, "on": false },
  "modes": [ { "width": 3840, "height": 2160, "rates": [ 120, 119, 100, 75, 60, 59, 48, 30, 29, 25, 24, 23 ] } ],
  "native": { "width": 3840, "height": 2160 }
}
```

- `mode.rate` is the whole number Windows' mode list uses; `mode.hz` is the exact rate from the path, for display.
- `modes` lists each resolution once, largest area first, with its whole-number rates, highest first. Modes for
  other color depths, scaling or interlacing are folded together.
- `native` is the monitor's preferred mode from Windows (`DisplayConfigGetDeviceInfo` target preferred mode), or the
  largest resolution when Windows doesn't say.
- `rotation` is 0, 90, 180 or 270.
- An inactive monitor has none of these fields.

### New commands

| Command | Does | Saved |
| --- | --- | --- |
| `mode ID WxH@RATE` | Sets resolution and refresh rate with `ChangeDisplaySettingsExW` and no registry flag | No: pending until `keep` |
| `rotate ID 0\|90\|180\|270` | Sets orientation the same way, swapping width and height for 90 and 270 | No: pending until `keep` |
| `keep ID` | Saves the monitor's current settings (`CDS_UPDATEREGISTRY`) | Yes |
| `revert ID` | Applies the monitor's saved settings again (`EnumDisplaySettingsW` with `ENUM_REGISTRY_SETTINGS`) | Yes, unchanged |
| `hdr ID on\|off` | `DisplayConfigSetDeviceInfo` with `SET_HDR_STATE` (16, Windows 11 24H2 and later), falling back to `SET_ADVANCED_COLOR_STATE` (10) | Yes, by Windows |
| `main ID` | Makes the monitor the main display: it moves to 0,0 and the others shift by the same amount, applied together with `CDS_SET_PRIMARY` | Yes |

- `ID` is the monitor id from `list`; the monitor must be active.
- `RATE` must be one of `modes`' rates for that resolution; anything else is an error naming it.
- In Mirrored, monitors share one source, so a mode change on one applies to all of them.
- Errors name the change and Windows' code, such as "Windows couldn't set 3840 × 2160 at 120 Hz (code -2)".

## The popup

The layout tiles stay at the top. Each active monitor card keeps its header and its brightness and contrast sliders.
Under them, a section titled **Display settings** opens with a chevron and holds:

1. **Resolution**: a drop-down of `modes`' resolutions, written "3840 × 2160", with " (recommended)" after `native`.
2. **Refresh rate**: a drop-down of that resolution's rates. A rate one below another on the list (23, 29, 59, 119) is
   written as that rate over 1.001, so 59 reads "59.94 Hz" and 60 reads "60 Hz", as in Windows Settings. Picking a
   new resolution keeps the current rate if it's offered, otherwise the highest.
3. **HDR**: a switch, only when `hdr.supported`.
4. **Orientation**: Landscape (0), Portrait (90), Landscape (flipped) (180), Portrait (flipped) (270).
5. **Make main display**: a button, only on a monitor that isn't the main display.

Inactive monitors have no Display settings section. Every control is disabled while a helper run is a switch or a
pending change waits (below).

### The section component

`DisplaysSection.qml`: a header row (title, chevron) that toggles its content with a short height animation. The
header takes keyboard focus, and Enter or Space toggles it. Colors and fonts come from the widget's settings, which
come from the theme. Its `open` state is bound by the caller.

Open or closed is kept in `DisplaysState` by monitor id for as long as YASB runs. Every section starts closed.

## Keep or Revert

- HDR and Make main display apply and are saved at once; no question.
- A resolution, refresh rate or orientation change applies as pending. `DisplaysState` records
  `pending: { id, label, deadline }`, where `label` names the change ("3840 × 2160 at 120 Hz", "Portrait").
- The pending monitor's card shows a strip in place of its section: "Keep these display settings?", **Keep**, and
  **Revert (15)** counting down each second. Keep runs `keep ID`; Revert, Esc in the popup, or reaching 0 runs
  `revert ID`. Either clears `pending`.
- While a change is pending, the other cards' controls, the layout tiles and the right-click swap are disabled.
- The countdown runs in `DisplaysState`, so it keeps going when the popup closes or a bar is rebuilt. When `pending`
  is set and no popup is open, the Displays widget on the main display's bar opens its popup.
- If YASB quits while a change is pending, nothing was saved; Windows uses the saved settings at the next sign-in or
  restart.
- A refused change was never applied: the card's error line names it, `list` runs again, and nothing is pending.

## Drawn layout icons

`LayoutIcon.qml` draws the bar icon with `QtQuick.Shapes` paths in a 24-unit box scaled to `settings.iconSize`, with
a 1.5-unit stroke in the icon color:

| Layout | Drawing |
| --- | --- |
| `extend` | Two monitors, one behind and up-right of the other, the back one's hidden edges left out |
| `clone` | Two monitors side by side, each with the same filled picture |
| `single` | One monitor on a stand |
| `other` or error | One monitor with a small question mark |

The `Icons` settings default to `""`, which means drawn; a wrapper that sets a glyph gets the glyph instead. The
icon color is the bar text color, or the warning color while `DisplaysState.error` is set.

## Logic and tests

`displays-logic.js` gains pure functions, each tested with made-up monitors in `.tests/displays-logic.test.js`:

- `modeTable(monitor)`: resolutions with labels and the recommended mark.
- `rateLabel(rate, rates)`: "59.94 Hz" or "60 Hz".
- `rateFor(resolution, currentRate)`: the rate kept or chosen after a resolution change.
- `orientations()`, `controlsFor(monitor)`: which controls show.
- `pendingState(pending, now)`: seconds left, expired or none.
- `iconShape(layout, error)`: which drawing the bar shows.

`.tests/helper.test.js` checks `list`'s new fields on this PC, and runs `check` for `mode`, `rotate`, `hdr` and `main`
on each active monitor. No test applies a change. `check.py` compiles the QML; Catelier's copy and sync tests keep
passing.

Live checks, each only with the user's OK: the Dell to 120 Hz and Keep; a lower resolution left to revert; the LG to
portrait and Revert; HDR on and off; the LG as main display and back.

## Docs

- README: a "Display settings" section (what each control does, Keep or Revert, Esc), the new commands under "How it
  works", and the Mirrored note.
- About text: the script also changes resolution, refresh rate, orientation, HDR and the main display through
  Windows' display settings API.
