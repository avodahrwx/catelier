<#
.SYNOPSIS
    Copies the Drives widget from its repository into catelier\widgets\avodahrwx.drives.

.DESCRIPTION
    Drives is developed in its own repository, yasb-addons-drives. Catelier carries a copy of its widget: the
    files Git tracks at the top of that repository, without README.md, CHANGELOG.md, LICENSE or anything whose name starts with a
    dot. The repository is tools\local.json's drivesRepo, or yasb-addons-drives next to this repository.
    tests\drives-copy.test.js checks that the copy still matches.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repo = Split-Path -Parent $PSScriptRoot
$source = Join-Path (Split-Path -Parent $repo) 'yasb-addons-drives'
$localFile = Join-Path $PSScriptRoot 'local.json'
if (Test-Path $localFile) {
    $local = Get-Content $localFile -Raw | ConvertFrom-Json
    if ($local.PSObject.Properties['drivesRepo']) {
        $source = $local.drivesRepo
    }
}
if (-not (Test-Path (Join-Path $source 'Drives.qml'))) {
    throw "No Drives repository at $source; set drivesRepo in tools\local.json"
}

$skipped = 'README.md', 'CHANGELOG.md', 'LICENSE'
$files = @(git -C $source ls-files | Where-Object { $_ -notmatch '[\\/]' -and $_ -notlike '.*' -and $_ -notin $skipped })
if ($LASTEXITCODE -ne 0 -or $files.Count -eq 0) {
    throw "Couldn't list the files Git tracks in $source"
}

$target = Join-Path $repo 'catelier\widgets\avodahrwx.drives'
if (Test-Path $target) {
    Remove-Item $target -Recurse -Force
}
New-Item -ItemType Directory $target | Out-Null
foreach ($file in $files) {
    Copy-Item (Join-Path $source $file) (Join-Path $target $file)
}
"Copied $($files.Count) files from $source to $target"
