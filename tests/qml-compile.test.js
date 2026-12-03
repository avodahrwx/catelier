// Compiles every QML file in the config folder against YASB's types. Each addon folder is checked on its own too,
// so its manifest and file names are checked.
const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const { config, check } = require("./helpers/yasb")

function addonFolders() {
    const folders = []
    for (const kind of ["themes", "layouts", "widgets"]) {
        const dir = path.join(config, kind)
        if (!fs.existsSync(dir))
            continue
        for (const name of fs.readdirSync(dir)) {
            const folder = path.join(dir, name)
            if (fs.statSync(folder).isDirectory())
                folders.push(folder)
        }
    }
    return folders
}

test("the config folder compiles", { skip: !fs.existsSync(config) }, () => {
    const result = check(config)
    assert.ok(result.ok, result.output)
})

for (const folder of addonFolders()) {
    test(`${path.relative(config, folder)} compiles and its manifest is valid`, () => {
        const result = check(folder)
        assert.ok(result.ok, result.output)
    })
}
