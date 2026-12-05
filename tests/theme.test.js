// Creates Purrlescence for real, with YASB's types, and checks the values it gives YASB
const test = require("node:test")
const assert = require("node:assert/strict")
const path = require("node:path")
const { config, repo, yasbSource, runPython } = require("./helpers/yasb")

const ACCENTS = ["rosewater", "flamingo", "pink", "mauve", "red", "maroon", "peach", "yellow", "green", "teal", "sky",
    "sapphire", "blue", "lavender"]

const SECTION = "avodahrwx.purrlescence"
// A settings file with these options in Purrlescence's section
const purr = options => JSON.stringify({ [SECTION]: options })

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
    borderAccent: { flavor: "mocha", accent: "blue", barBorder: "accent" },
    borderNone: { flavor: "mocha", barBorder: "none" },
    borderBogus: { flavor: "mocha", barBorder: "nonsense" },
    fromFile: {
        scheme: "dark",
        settingsJson: purr({ darkFlavor: "macchiato", accent: "blue", radius: 4, barBorder: "none" }),
    },
    fileWrongTypes: { flavor: "mocha", settingsJson: purr({ accent: 5, radius: "big", barBorder: null }) },
    fileNotJson: { flavor: "mocha", settingsJson: "{ accent: blue" },
    fileArray: { flavor: "mocha", settingsJson: '["blue"]' },
    fileMissing: { flavor: "mocha", settingsFile: "C:/catelier-probe/nowhere/catelier.json" },
    // Options outside Purrlescence's section, at the top as the first design had them or in another addon's section
    fileOldFlat: { flavor: "mocha", settingsJson: '{ "accent": "blue", "radius": 12 }' },
    fileOtherSection: { flavor: "mocha", settingsJson: JSON.stringify({ "john.weather": { accent: "blue" } }) },
    fileSectionNotObject: { flavor: "mocha", settingsJson: JSON.stringify({ [SECTION]: "blue" }) },
    qmlWins: { flavor: "mocha", accent: "red", settingsJson: purr({ accent: "blue", radius: 12 }) },
    fileEdited: { flavor: "mocha", settingsJson: purr({ accent: "blue" }), rewriteJson: purr({ accent: "green" }) },
    fileEmptied: { flavor: "mocha", settingsJson: purr({ accent: "blue" }), rewriteJson: "" },
    fileEditedNoReload: {
        flavor: "mocha", settingsJson: purr({ accent: "blue" }), rewriteJson: purr({ accent: "green" }), reload: false,
    },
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

test("bar border: muted by default, the accent, or none", () => {
    assert.equal(results.mocha.bar.border, "#ff45475a")
    assert.equal(results.mocha.purrlescence.barBorderWidth, 1)
    assert.equal(results.borderAccent.bar.border, "#ff89b4fa")
    assert.equal(results.borderAccent.purrlescence.barBorderWidth, 1)
    assert.equal(results.borderNone.purrlescence.barBorderWidth, 0)
    assert.equal(results.borderBogus.bar.border, "#ff45475a")
    assert.equal(results.borderBogus.purrlescence.barBorderWidth, 1)
})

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

test("settings file: a wrong type, a broken file, no file or options outside its section leave the defaults", () => {
    for (const name of ["fileWrongTypes", "fileNotJson", "fileArray", "fileMissing", "fileOldFlat", "fileOtherSection",
        "fileSectionNotObject"]) {
        assert.equal(results[name].colors.accent, "#ffcba6f7", name)
        assert.equal(results[name].popup.radius, 8, name)
        assert.equal(results[name].purrlescence.barBorderWidth, 1, name)
    }
})

test("settings file: what a theme sets in QML wins over it", () => {
    assert.equal(results.qmlWins.colors.accent, "#fff38ba8")
    assert.equal(results.qmlWins.popup.radius, 12)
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

test("the entries Purrlescence offers Prefs pass Prefs' own checks, and follow the flavor", () => {
    const logic = require(path.join(config, "widgets", "avodahrwx.prefs", "prefs-logic.js"))
    const mocha = results.mocha
    assert.equal(mocha.settingsId, SECTION)
    const { items, names } = logic.gatherItems([], [{ addon: SECTION, title: "Purrlescence", items: mocha.prefsItems }])
    const { entries, problems } = logic.checkEntries(items, names)
    assert.deepEqual(problems, [])
    assert.deepEqual(entries.map(entry => entry.key),
        ["flavor", "darkFlavor", "accent", "translucency", "radius", "density", "barBorder"])
    const accent = flavor => results[flavor].prefsItems.find(item => item.key === "accent").choices
        .find(choice => choice.value === "blue").color
    assert.equal(accent("mocha"), "#89b4fa")
    assert.equal(accent("latte"), "#1e66f5")
})
