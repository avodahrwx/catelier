<#
.SYNOPSIS
    Builds the ZIP files for yasb-addons in dist\.

.DESCRIPTION
    One ZIP for each addon: the config (the whole catelier folder), the theme, the layout and the three widgets. Each
    holds its files at the top, as yasb-addons expects. Only files Git tracks go in, because the catelier folder is
    also the live config and holds logs, keys and other local files. Files or folders whose names start with a dot,
    and YASB's logs, are left out too. The build stops if a tracked file in an addon's folder is modified, so a dirty
    working copy can't ship: commit first. Run the tests first: node --test

    Before zipping, each manifest is checked: the title is 50 characters or fewer, the description is one line of 200
    characters or fewer, the version is a whole number from 1, the release date is YYYY-MM-DD and not in the future,
    and the id is <login>.<name> in lower case and matches the manifest's place. A theme, layout or widget needs a
    <Name>.qml next to its manifest (Name being the part of the id after the dot, in any case), and a theme folder
    holds nothing else. Then the yasb skill's check.py runs once on the whole catelier folder, which compiles every
    QML file against a YASB source checkout. The checkout is tools\local.json's yasbSource, or ~\src\yasb; the
    script is tools\local.json's checkPy, or the newest one in the yasb skill's plugin cache.

.PARAMETER SkipCheck
    Skips check.py, for a machine without the YASB checkout. The manifest checks still run.
#>
[CmdletBinding()]
param(
    [switch]$SkipCheck
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repo = Split-Path -Parent $PSScriptRoot
$config = Join-Path $repo 'catelier'
$dist = Join-Path $repo 'dist'

$addons = [ordered]@{
    'avodahrwx.catelier'     = $config
    'avodahrwx.purrlescence' = Join-Path $config 'themes\avodahrwx.purrlescence'
    'avodahrwx.taboret'      = Join-Path $config 'layouts\avodahrwx.taboret'
    'avodahrwx.komorebi'     = Join-Path $config 'widgets\avodahrwx.komorebi'
    'avodahrwx.glazewm'      = Join-Path $config 'widgets\avodahrwx.glazewm'
    'avodahrwx.drives'       = Join-Path $config 'widgets\avodahrwx.drives'
    'avodahrwx.prefs'        = Join-Path $config 'widgets\avodahrwx.prefs'
    'avodahrwx.displays'     = Join-Path $config 'widgets\avodahrwx.displays'
}

if (Test-Path $dist) {
    Remove-Item $dist -Recurse -Force
}
New-Item -ItemType Directory $dist | Out-Null

function Test-Manifest {
    param([string]$Id, [string]$Source)

    $file = Join-Path $Source 'manifest.json'
    $m = Get-Content $file -Raw | ConvertFrom-Json
    function Get-Field([string]$name) {
        if ($m.PSObject.Properties.Name -contains $name) { $m.$name } else { $null }
    }
    $title = Get-Field 'title'
    $description = Get-Field 'description'
    $version = Get-Field 'version'
    $released = Get-Field 'released'
    $manifestId = Get-Field 'id'

    if ($manifestId -ne $Id) {
        throw "$file has the id $manifestId, not $Id"
    }
    if ($Id -cnotmatch '^[a-z0-9][a-z0-9-]*\.[a-z][a-z0-9]*$') {
        throw "${file}: the id $Id must be <login>.<name> in lower case, the name a letter then letters or digits"
    }
    if ($title -isnot [string] -or $title.Length -eq 0) {
        throw "$file has no title"
    }
    if ($title.Length -gt 50) {
        throw "${file}: the title is $($title.Length) characters, over the limit of 50"
    }
    if ($description -isnot [string] -or $description.Length -eq 0) {
        throw "$file has no description"
    }
    if ($description -match '[\r\n]') {
        throw "${file}: the description has a line break"
    }
    if ($description.Length -gt 200) {
        throw "${file}: the description is $($description.Length) characters, over the limit of 200"
    }
    if (($version -isnot [int] -and $version -isnot [long]) -or $version -lt 1) {
        throw "${file}: the version must be a whole number from 1, not '$version'"
    }
    $date = [datetime]::MinValue
    if ($released -isnot [string] -or $released -notmatch '^\d{4}-\d{2}-\d{2}$' -or
        -not [datetime]::TryParseExact($released, 'yyyy-MM-dd', [cultureinfo]::InvariantCulture, 'None', [ref]$date)) {
        throw "${file}: released must be YYYY-MM-DD, not '$released'"
    }
    if ($date -gt (Get-Date)) {
        throw "$file is released in the future: $released"
    }

    $type = Get-Field 'type'
    if ($type -in 'theme', 'layout', 'widget') {
        $name = $Id.Substring($Id.IndexOf('.') + 1)
        $qml = @(Get-ChildItem $Source -File -Filter '*.qml' | Where-Object { $_.Name -ieq "$name.qml" })
        if ($qml.Count -eq 0) {
            throw "$Source has no $name.qml next to manifest.json"
        }
        if ($type -eq 'theme') {
            $extra = @(Get-ChildItem $Source -Force | Where-Object { $_.Name -ne 'manifest.json' -and $_.Name -ine "$name.qml" })
            if ($extra.Count -gt 0) {
                throw "$Source is a theme folder and may hold only $name.qml and manifest.json, but also has $($extra.Name -join ', ')"
            }
        }
    }
}

function Find-CheckTool {
    $local = @{}
    $localFile = Join-Path $PSScriptRoot 'local.json'
    if (Test-Path $localFile) {
        $json = Get-Content $localFile -Raw | ConvertFrom-Json
        foreach ($p in $json.PSObject.Properties) { $local[$p.Name] = $p.Value }
    }
    $yasb = if ($local.ContainsKey('yasbSource')) { $local['yasbSource'] } else { Join-Path $HOME 'src\yasb' }
    $python = Join-Path $yasb '.venv\Scripts\python.exe'
    if (-not (Test-Path $python)) {
        throw "No YASB checkout with a .venv at $yasb. Set yasbSource in tools\local.json, or use -SkipCheck"
    }
    if ($local.ContainsKey('checkPy')) {
        $checkPy = $local['checkPy']
    }
    else {
        $cache = Join-Path $HOME '.config\claude\plugins\cache\yasb-skills\yasb'
        $found = @(Get-ChildItem (Join-Path $cache '*\skills\yasb\scripts\check.py') -ErrorAction SilentlyContinue |
                Sort-Object { $_.Directory.Parent.Parent.Parent.Name } -Descending)
        if ($found.Count -eq 0) {
            throw "check.py not found under $cache. Set checkPy in tools\local.json, or use -SkipCheck"
        }
        $checkPy = $found[0].FullName
    }
    if (-not (Test-Path $checkPy)) {
        throw "check.py not found at $checkPy. Fix checkPy in tools\local.json, or use -SkipCheck"
    }
    [pscustomobject]@{ Python = $python; CheckPy = $checkPy; Yasb = $yasb }
}

function Get-TrackedFile {
    param([string]$Source)

    $relative = $Source.Substring($repo.Length + 1).Replace('\', '/')
    $dirty = @(git -C $repo status --porcelain -- $relative)
    if ($LASTEXITCODE -ne 0) {
        throw "git status failed for $relative"
    }
    if ($dirty.Count -gt 0) {
        throw "$relative has uncommitted changes, so it can't be built:`n$($dirty -join "`n")"
    }
    $listed = git -C $repo ls-files -z -- $relative
    if ($LASTEXITCODE -ne 0) {
        throw "git ls-files failed for $relative"
    }
    foreach ($path in @(($listed -join '') -split "`0" | Where-Object { $_ })) {
        $full = Join-Path $repo ($path -replace '/', '\')
        $inside = $full.Substring($Source.Length + 1)
        $hidden = @($inside -split '\\' | Where-Object { $_.StartsWith('.') })
        $name = Split-Path $full -Leaf
        if ($hidden.Count -eq 0 -and $name -notlike '*.log' -and $name -notlike '*.log.*') {
            Get-Item -LiteralPath $full
        }
    }
}

foreach ($id in $addons.Keys) {
    Test-Manifest -Id $id -Source $addons[$id]
}

if ($SkipCheck) {
    'Skipping check.py (-SkipCheck): the QML files are not compiled.'
}
else {
    $tool = Find-CheckTool
    "Running check.py on $config"
    & $tool.Python $tool.CheckPy $config --yasb $tool.Yasb
    if ($LASTEXITCODE -ne 0) {
        throw "check.py failed on $config (exit code $LASTEXITCODE)"
    }
}

foreach ($id in $addons.Keys) {
    $source = $addons[$id]
    $manifest = Get-Content (Join-Path $source 'manifest.json') -Raw | ConvertFrom-Json

    $files = @(Get-TrackedFile $source)

    $stage = Join-Path $dist $id
    $zip = Join-Path $dist "$id.zip"
    try {
        foreach ($file in $files) {
            $target = Join-Path $stage $file.FullName.Substring($source.Length + 1)
            New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
            Copy-Item $file.FullName $target
        }
        Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip
    }
    finally {
        if (Test-Path $stage) {
            Remove-Item $stage -Recurse -Force
        }
    }
    '{0,-26} version {1}  {2,3} files  {3}' -f $id, $manifest.version, $files.Count, $zip
}
