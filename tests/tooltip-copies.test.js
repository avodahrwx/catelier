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
