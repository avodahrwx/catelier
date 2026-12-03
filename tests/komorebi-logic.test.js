const test = require("node:test")
const assert = require("node:assert/strict")
const path = require("node:path")
const { config } = require("./helpers/yasb")

const logic = require(path.join(config, "widgets", "avodahrwx.komorebi", "komorebi-logic.js"))
const auto = { showControl: "auto", showLayout: "auto" }
const running = { installed: true, connected: true, paused: false, tile: true }
const stopped = { installed: true, connected: false, paused: false, tile: false }

test("layout names in komorebic's form", () => {
    assert.equal(logic.layoutKey("VerticalStack"), "vertical-stack")
    assert.equal(logic.layoutKey("UltrawideVerticalStack"), "ultrawide-vertical-stack")
    assert.equal(logic.layoutKey("RightMainVerticalStack"), "right-main-vertical-stack")
    assert.equal(logic.layoutKey("BSP"), "bsp")
    assert.equal(logic.layoutKey("vertical_stack"), "vertical-stack")
    assert.equal(logic.layoutKey(""), "")
})

test("layout labels", () => {
    assert.equal(logic.layoutLabel("VerticalStack", false), "Vertical stack")
    assert.equal(logic.layoutLabel("bsp", false), "BSP")
    assert.equal(logic.layoutLabel("Grid", true), "Monocle")
})

test("each layout draws distinct tiles inside the square", () => {
    const names = ["bsp", "columns", "rows", "grid", "scrolling", "vertical-stack", "horizontal-stack",
        "ultrawide-vertical-stack", "right-main-vertical-stack"]
    const drawings = names.map(name => JSON.stringify(logic.tiles(name, false)))
    assert.equal(new Set(drawings).size, names.length)
    for (const name of names)
        for (const [x, y, w, h] of logic.tiles(name, false)) {
            assert.ok(x >= 0 && y >= 0 && w > 0 && h > 0, name)
            assert.ok(x + w <= 1.0001 && y + h <= 1.0001, name)
        }
    assert.deepEqual(logic.tiles("Columns", true), [[0, 0, 1, 1]])
    assert.equal(logic.tiles("Custom", false).length, 2)
})

test("control state", () => {
    assert.equal(logic.controlState(false, false), "stopped")
    assert.equal(logic.controlState(true, true), "paused")
    assert.equal(logic.controlState(true, false), "running")
})

test("what shows when, with auto", () => {
    assert.deepEqual(logic.parts(stopped, auto), { control: true, layout: false, workspaces: false })
    assert.deepEqual(logic.parts({ ...running, paused: true }, auto), { control: true, layout: false, workspaces: true })
    assert.deepEqual(logic.parts(running, auto), { control: false, layout: true, workspaces: true })
    assert.deepEqual(logic.parts({ ...running, tile: false }, auto), { control: false, layout: false, workspaces: true })
})

test("always and never override auto; the drawing still needs komorebi running", () => {
    assert.deepEqual(logic.parts(running, { showControl: "always", showLayout: "never" }),
        { control: true, layout: false, workspaces: true })
    assert.deepEqual(logic.parts(stopped, { showControl: "never", showLayout: "always" }),
        { control: false, layout: false, workspaces: false })
})

test("not installed hides everything", () => {
    assert.deepEqual(logic.parts({ ...running, installed: false }, { showControl: "always", showLayout: "always" }),
        { control: false, layout: false, workspaces: false })
})
