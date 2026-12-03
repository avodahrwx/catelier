// Finds the YASB source checkout and the yasb skill's check.py, and runs them for the tests.
// Defaults: the checkout in ~/projects/yasb with its packages in .venv, and the newest check.py in the yasb plugin's
// cache. tools/local.json (see tools/local.example.json) can name others.
const fs = require("node:fs")
const os = require("node:os")
const path = require("node:path")
const { spawnSync } = require("node:child_process")

const repo = path.resolve(__dirname, "..", "..")
const config = path.join(repo, "catelier")
const localFile = path.join(repo, "tools", "local.json")
const local = fs.existsSync(localFile) ? JSON.parse(fs.readFileSync(localFile, "utf8")) : {}

const yasbSource = local.yasbSource ?? path.join(os.homedir(), "projects", "yasb")
const python = path.join(yasbSource, ".venv", "Scripts", "python.exe")

function findCheckPy() {
    if (local.checkPy)
        return local.checkPy
    const cache = path.join(os.homedir(), ".config", "claude", "plugins", "cache", "yasb-skills", "yasb")
    const versions = fs.existsSync(cache) ? fs.readdirSync(cache).sort() : []
    for (const version of versions.reverse()) {
        const file = path.join(cache, version, "skills", "yasb", "scripts", "check.py")
        if (fs.existsSync(file))
            return file
    }
    throw new Error(`check.py not found under ${cache}; set checkPy in tools/local.json`)
}

const checkPy = findCheckPy()

function runPython(args) {
    const result = spawnSync(python, args, { encoding: "utf8", timeout: 120000 })
    if (result.error)
        throw result.error
    return { status: result.status, stdout: result.stdout, stderr: result.stderr }
}

// Compiles every QML file in target (a folder or a file) against YASB's types, and checks its manifest
function check(target) {
    const result = runPython([checkPy, target, "--yasb", yasbSource])
    return { ok: result.status === 0, output: `${result.stdout}${result.stderr}`.trim() }
}

module.exports = { repo, config, yasbSource, python, checkPy, check, runPython }
