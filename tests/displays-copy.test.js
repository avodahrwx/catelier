// Catelier's copy of the Displays widget must match its repository, yasb-addons-displays, when that is checked out
// next to this one (or at tools/local.json's displaysRepo). tools/sync-displays.ps1 makes the copy.
const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const { execFileSync } = require("node:child_process")
const { repo, config } = require("./helpers/yasb")

const localFile = path.join(repo, "tools", "local.json")
const local = fs.existsSync(localFile) ? JSON.parse(fs.readFileSync(localFile, "utf8")) : {}
const source = local.displaysRepo ?? path.join(repo, "..", "yasb-addons-displays")
const copy = path.join(config, "widgets", "avodahrwx.displays")
const skipped = ["README.md", "CHANGELOG.md", "LICENSE"]

test("the Displays copy matches its repository", { skip: !fs.existsSync(path.join(source, "Displays.qml")) }, () => {
    const files = execFileSync("git", ["-C", source, "ls-files"], { encoding: "utf8" }).split("\n")
        .filter(name => name !== "" && !name.includes("/") && !name.startsWith(".") && !skipped.includes(name))
    assert.ok(fs.existsSync(copy), "run tools/sync-displays.ps1")
    assert.deepEqual(fs.readdirSync(copy).sort(), files.sort(), "run tools/sync-displays.ps1")
    for (const name of files)
        assert.ok(fs.readFileSync(path.join(copy, name)).equals(fs.readFileSync(path.join(source, name))),
            `${name} differs from ${source}; run tools/sync-displays.ps1`)
})
