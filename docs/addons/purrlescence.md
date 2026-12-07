Catppuccin for YASB 3, in Latte, Frappe, Macchiato and Mocha, with any of the 14 accents.

With `flavor: "auto"` it follows Windows: your dark flavor (Mocha unless you pick another) in dark mode, Latte in light mode. Latte is adjusted for contrast, with each text level a step darker than Catppuccin's grays.

Your settings go in your config's settings file, `<config id>.json` in Prefs' data folder, `%LOCALAPPDATA%\YASB\data\avodahrwx.prefs`, outside the config folder, so updates keep them. The config id is the `id` in your config folder's `manifest.json`, or `config` when there isn't one. Purrlescence reads its own section of the file, such as `{ "avodahrwx.purrlescence": { "accent": "blue" } }`; put in only the settings you change. The theme reads the file when it loads. With the [Prefs](https://github.com/avodahrwx/yasb-addons-prefs) widget on your bar, Purrlescence's settings show in its panel, and changes apply at once.

A theme of your own that wraps Purrlescence can still set them in QML. Make it next to Purrlescence, such as `themes\mine.qml`, and set `theme: mine` in config.yaml:

    import "avodahrwx.purrlescence"

    Purrlescence {
        flavor: "auto"
        darkFlavor: "mocha"
        accent: "mauve"
        translucency: "off"
        radius: 8
        density: "relaxed"
    }

`translucency` is off, subtle, medium or strong, and needs `backdrop: true` on the bar. `radius` sets every corner: 0 is square, and 16 or more is very round. `density` is relaxed or compact.

Corners inside YASB's own popups are fixed in its widgets, so they keep their shape for now.
