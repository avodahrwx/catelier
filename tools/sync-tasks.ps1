<#
.SYNOPSIS
    Copies the Tasks widget from its repository into catelier\widgets\avodahrwx.tasks.

.DESCRIPTION
    Tasks is developed in its own repository, yasb-addons-tasks. Catelier carries a copy of its widget: the files Git
    tracks in that repository, with their folders (Tasks has a backends folder), without README.md, CHANGELOG.md, LICENSE, or
    anything in or named with a leading dot, such as .github with the specs and plans. The repository is tools\local.json's tasksRepo, or
    yasb-addons-tasks next to this repository. tests\tasks-copy.test.js checks that the copy still matches.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repo = Split-Path -Parent $PSScriptRoot
$source = Join-Path (Split-Path -Parent $repo) 'yasb-addons-tasks'
$localFile = Join-Path $PSScriptRoot 'local.json'
if (Test-Path $localFile) {
    $local = Get-Content $localFile -Raw | ConvertFrom-Json
    if ($local.PSObject.Properties['tasksRepo']) {
        $source = $local.tasksRepo
    }
}
if (-not (Test-Path (Join-Path $source 'Tasks.qml'))) {
    throw "No Tasks repository at $source; set tasksRepo in tools\local.json"
}

$skipped = 'README.md', 'CHANGELOG.md', 'LICENSE'
$files = @(git -C $source ls-files | Where-Object {
        $_ -notin $skipped -and -not ($_ -split '/' | Where-Object { $_ -like '.*' })
    })
if ($LASTEXITCODE -ne 0 -or $files.Count -eq 0) {
    throw "Couldn't list the files Git tracks in $source"
}

$target = Join-Path $repo 'catelier\widgets\avodahrwx.tasks'
if (Test-Path $target) {
    Remove-Item $target -Recurse -Force
}
New-Item -ItemType Directory $target | Out-Null
foreach ($file in $files) {
    $destination = Join-Path $target $file
    New-Item -ItemType Directory -Force (Split-Path -Parent $destination) | Out-Null
    Copy-Item (Join-Path $source $file) $destination
}
"Copied $($files.Count) files from $source to $target"
