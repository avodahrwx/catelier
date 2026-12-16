# Catelier

![The Catelier bar: launcher, workspaces and window pills on the left, the time in the center, and media, metrics, controls, status and power pills on the right](.github/media/full/bar-primary-full.png)

Catelier is a [Catppuccin](https://catppuccin.com/) bar for [YASB](https://github.com/amnweb/yasb) 3 on Windows: a theme, a layout and the widgets to fill it. It's compact, shows a lot at a glance, and stays out of your way while you work. It comes in all four flavors with your choice of accent, and works with [komorebi](https://github.com/LGUG2Z/komorebi), [GlazeWM](https://github.com/glzr-io/glazewm), or neither.

For YASB 2, use the [yasb2 branch](https://github.com/avodahrwx/catelier/tree/yasb2). YASB 3 can't read YASB 2 configs.

The name is Catppuccin plus *atelier*, French for an artist's studio. The Taboret layout is the stand that holds the tools, and the Purrlescence theme is the finish. This is not an official Catppuccin port.

## Design

The bar should be quick to scan and easy to ignore.

Widgets sit in rounded pills: launcher, window manager, active window, time, media, metrics, controls, status and power. Related things share a pill, and a pill with nothing to show disappears. The time stays pinned to the middle of the screen.

Text and icons come in three levels of emphasis. The time, focused workspace and window title are brightest. Media, controls and status icons are a step dimmer, and metrics are dimmest, since you read them only when you look for them. An icon keeps its level whatever its state.

Color is kept for a few meanings. The accent marks focus. Peach means something is waiting for you, as a dot on notifications, updates and GitHub, or as the binding mode's text. Red is for a critical reading and the power button. Everything else is neutral.

Numbers use tabular figures and keep their width as they change, so the icons beside them don't move.

Every widget uses the mouse the same way. Left click opens its popup, right click runs its one quick action (muting the volume, say), the scroll wheel changes its value, and middle click does something extra on the few widgets that have it. Anything you can click lights up under the pointer, and every widget but the audio visualizer has a tooltip.

The primary monitor gets the full bar. Other monitors get a slim one with the launcher, workspaces, window and time.

<p>
  <img src=".github/media/drives.png" height="300" alt="The Drives popup: each disk with its health, temperature and wear, and a usage bar for each of its volumes">
  <img src=".github/media/displays.png" height="300" alt="The Displays popup: layout tiles for Extended, Mirrored and each monitor alone, and each monitor's brightness and display settings">
  <img src=".github/media/prefs.png" height="300" alt="The Prefs panel: flavor, accent and translucency, the bar's corners, density and border, and collapsed sections for Displays and Drives">
  <img src=".github/media/control-center.png" height="300" alt="The control center: quick settings, volume and brightness sliders, and the power plan">
</p>

## Install

You need YASB 3.0 or later. [Inter](https://rsms.me/inter/) is optional; without it the bar uses Segoe UI Variable.

Open **YASB Addons** from YASB's tray menu, then **Browse**, **Configs**, **Catelier**, and **Install**. Or run:

```powershell
yasbc addons install avodahrwx.catelier
```

This replaces your config folder. YASB saves the old one first, as a ZIP in `%USERPROFILE%\.config\yasb-backups`.

## Make it yours

Start with Prefs, the dots button at the right end of the bar. It holds the flavor, accent, translucency, corners, spacing and border, and the settings of widgets that support it, such as [Drives](https://github.com/avodahrwx/yasb-addons-drives) and [Displays](https://github.com/avodahrwx/yasb-addons-displays). Your choices are saved in `%LOCALAPPDATA%\YASB\data\avodahrwx.prefs`, where updates never touch them.

To rearrange the bar, edit `config.yaml`. Each pill lists its widgets by name, so you can move a widget to another pill or delete it. The `wm` pill holds `avodahrwx.komorebi`; on both bars, put `avodahrwx.glazewm` there for GlazeWM, or `WindowsDesktops` for neither. The komorebi and GlazeWM widgets hide themselves when their window manager isn't running. I use komorebi, so the GlazeWM widget hasn't been tested with GlazeWM running; expect rough edges.

To change a widget's options, wrap it in a widget of your own that overrides only what you change. Updating Catelier replaces its files but leaves yours alone. To give the launcher a hotkey, for example, save this as `widgets\MyLaunchpad\MyLaunchpad.qml` and put `MyLaunchpad` in place of `Launchpad` in `config.yaml`:

```qml
import "../Launchpad" as Catelier

Catelier.Launchpad {
    settings {
        hotkey: "win+a"
    }
}
```

The same works for any widget in the `widgets` folder, including the komorebi and GlazeWM widgets, whose options are listed at the top of their QML files.

YASB's docs cover the rest: [configuration](https://docs.yasb.dev/preview/configuration), [widgets and their options](https://docs.yasb.dev/preview/widgets), [themes](https://docs.yasb.dev/preview/themes), [layouts](https://docs.yasb.dev/preview/layouts) and [writing your own widgets](https://docs.yasb.dev/preview/writing-widgets). [How Catelier fits together](docs/how-it-fits-together.md) shows how Catelier uses those pieces.

## My other YASB projects

- [Prefs](https://github.com/avodahrwx/yasb-addons-prefs): one settings panel for your theme, layout and widgets, kept in a file updates never touch.
- [Displays](https://github.com/avodahrwx/yasb-addons-displays): switch between Extended, Mirrored and one monitor alone, and set each monitor's brightness, resolution and HDR.
- [Drives](https://github.com/avodahrwx/yasb-addons-drives): how full your drives are and how healthy each disk is.
- [yasb-uxlint](https://github.com/avodahrwx/yasb-uxlint): renders an addon in other themes, light and dark, on every bar edge and display scale, and flags what its users would run into.

## Related

Catelier is the bar in my own desktop setup. These are the projects around it:

- [dotfiles-windows](https://github.com/avodahrwx/dotfiles-windows): My whole Windows setup, managed with chezmoi: `~/.config`, the PowerShell profile, apps, keys and secrets. The other projects here are either used by it or published from it.
- [w11dwm-config](https://github.com/avodahrwx/w11dwm-config): The keyboard-driven tiling desktop (komorebi, AutoHotkey, yasb, Flow Launcher, wpm), copied out of dotfiles-windows to share and discuss. Its key bindings, app launcher and window switcher are built on Legend.ahk.
- [Legend.ahk](https://github.com/avodahrwx/Legend.ahk): An AutoHotkey v2 library: an Alt+/ overlay of the shortcuts for the app you're in, which-key style chord menus, pickers and a window switcher. It runs the keys in w11dwm-config and dotfiles-windows.
- [DotForge](https://github.com/avodahrwx/DotForge): A PowerShell module that installs and configures command-line tools: XDG paths, fzf pickers, completions, shell hooks. The PowerShell profile in dotfiles-windows loads it, and it sets up Starship to read the starship-p9cat config.
- [starship-p9cat](https://github.com/avodahrwx/starship-p9cat): A Starship prompt in the powerlevel9k style, in Catppuccin colors. It's the prompt in dotfiles-windows, and a port of the CatPow theme from poshcat.omp.
- [poshcat.omp](https://github.com/avodahrwx/poshcat.omp): Catppuccin themes for Oh My Posh, including CatPow, a powerlevel10k-style theme. It was my prompt before Starship; starship-p9cat carries CatPow over.
- [zenppuccin](https://github.com/avodahrwx/zenppuccin): A Catppuccin theme for Zen Browser, in all four flavors with your choice of accent and optional translucency.

My other projects are on [my GitHub profile](https://github.com/avodahrwx).

## Credits

Colors are from [Catppuccin](https://github.com/catppuccin/catppuccin), which is MIT-licensed. The control center is amnweb's [Control Center](https://github.com/amnweb/yasb-addons) addon, MIT-licensed; its license is in `catelier\widgets\amnweb.controlcenter`. See [LICENSE](LICENSE).
