// Catelier's copy of the Tasks widget must match its repository, yasb-addons-tasks, when that is checked out next to
// this one (or at tools/local.json's tasksRepo). tools/sync-tasks.ps1 makes the copy. Tasks has a backends folder, so
// unlike the other copies this one keeps subfolders; dot folders, such as .github with the specs and plans, aren't copied
const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const { execFileSync } = require("node:child_process")
const { repo, config } = require("./helpers/yasb")

const localFile = path.join(repo, "tools", "local.json")
const local = fs.existsSync(localFile) ? JSON.parse(fs.readFileSync(localFile, "utf8")) : {}
const source = local.tasksRepo ?? path.join(repo, "..", "yasb-addons-tasks")
const copy = path.join(config, "widgets", "avodahrwx.tasks")
const skipped = ["README.md", "CHANGELOG.md", "LICENSE"]

function copied(name) {
    return name !== "" && !skipped.includes(name)
        && !name.split("/").some(part => part.startsWith("."))
}

function filesIn(folder, prefix = "") {
    return fs.readdirSync(folder, { withFileTypes: true }).flatMap(entry => entry.isDirectory()
        ? filesIn(path.join(folder, entry.name), prefix + entry.name + "/")
        : [prefix + entry.name])
}

test("the Tasks copy matches its repository", { skip: !fs.existsSync(path.join(source, "Tasks.qml")) }, () => {
    const files = execFileSync("git", ["-C", source, "ls-files"], { encoding: "utf8" }).split("\n").filter(copied)
    assert.ok(fs.existsSync(copy), "run tools/sync-tasks.ps1")
    assert.deepEqual(filesIn(copy).sort(), files.sort(), "run tools/sync-tasks.ps1")
    for (const name of files)
        assert.ok(fs.readFileSync(path.join(copy, name)).equals(fs.readFileSync(path.join(source, name))),
            `${name} differs from ${source}; run tools/sync-tasks.ps1`)
})
