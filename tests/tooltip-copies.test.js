// Each custom widget carries its own copies of shared files, since an addon must hold every file it needs. They must
// match their source: CatelierTooltip.qml from catelier/lib, LayoutGlyph.qml from the Komorebi widget. Prefs, Displays,
// Drives and Tasks are made in their own repositories and have their own tooltips, so their own copy tests check them
// instead.
const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const { config } = require("./helpers/yasb")

const widgets = path.join(config, "widgets")
const external = ["avodahrwx.prefs", "avodahrwx.displays", "avodahrwx.drives", "avodahrwx.tasks"]
const custom = fs.existsSync(widgets)
    ? fs.readdirSync(widgets).filter(name => name.startsWith("avodahrwx.") && !external.includes(name))
    : []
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

// Prefs and Displays carry the same section component under their own names
test("Prefs and Displays have the same section component", () => {
    assertSame(path.join(widgets, "avodahrwx.prefs", "PrefsSection.qml"),
        path.join(widgets, "avodahrwx.displays", "DisplaysSection.qml"))
})
