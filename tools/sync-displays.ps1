<#
.SYNOPSIS
    Copies the Displays widget from its repository into catelier\widgets\avodahrwx.displays.

.DESCRIPTION
    Displays is developed in its own repository, yasb-addons-displays. Catelier carries a copy of its widget: the
    files Git tracks at the top of that repository, without README.md, CHANGELOG.md, LICENSE or anything whose name starts with a
    dot. The repository is tools\local.json's displaysRepo, or yasb-addons-displays next to this repository.
    tests\displays-copy.test.js checks that the copy still matches.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repo = Split-Path -Parent $PSScriptRoot
$source = Join-Path (Split-Path -Parent $repo) 'yasb-addons-displays'
$localFile = Join-Path $PSScriptRoot 'local.json'
if (Test-Path $localFile) {
    $local = Get-Content $localFile -Raw | ConvertFrom-Json
    if ($local.PSObject.Properties['displaysRepo']) {
        $source = $local.displaysRepo
    }
}
if (-not (Test-Path (Join-Path $source 'Displays.qml'))) {
    throw "No Displays repository at $source; set displaysRepo in tools\local.json"
}

$skipped = 'README.md', 'CHANGELOG.md', 'LICENSE'
$files = @(git -C $source ls-files | Where-Object { $_ -notmatch '[\\/]' -and $_ -notlike '.*' -and $_ -notin $skipped })
if ($LASTEXITCODE -ne 0 -or $files.Count -eq 0) {
    throw "Couldn't list the files Git tracks in $source"
}

$target = Join-Path $repo 'catelier\widgets\avodahrwx.displays'
if (Test-Path $target) {
    Remove-Item $target -Recurse -Force
}
New-Item -ItemType Directory $target | Out-Null
foreach ($file in $files) {
    Copy-Item (Join-Path $source $file) (Join-Path $target $file)
}
"Copied $($files.Count) files from $source to $target"
