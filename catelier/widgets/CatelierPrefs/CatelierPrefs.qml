import QtQuick
import "../avodahrwx.prefs" as Addon

// The Prefs widget (github.com/avodahrwx/yasb-addons-prefs) with Catelier's settings: the theme's flavor, accent,
// translucency, corners, spacing and bar border, all kept in Purrlescence's settings file. Updating the addon leaves
// this file alone
Addon.Prefs {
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
