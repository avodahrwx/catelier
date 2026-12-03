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
