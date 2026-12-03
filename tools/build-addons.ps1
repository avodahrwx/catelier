<#
.SYNOPSIS
    Builds the ZIP files for yasb-addons in dist\.

.DESCRIPTION
    One ZIP for each addon: the config (the whole catelier folder), the theme, the layout and the three widgets. Each
    holds its files at the top, as yasb-addons expects. YASB's logs, and files or folders whose names start with a
    dot (such as .env), are left out. Run the tests first: node --test
#>
[CmdletBinding()]
param()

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
}

if (Test-Path $dist) {
    Remove-Item $dist -Recurse -Force
}
New-Item -ItemType Directory $dist | Out-Null

foreach ($id in $addons.Keys) {
    $source = $addons[$id]
    $manifest = Get-Content (Join-Path $source 'manifest.json') -Raw | ConvertFrom-Json
    if ($manifest.id -ne $id) {
        throw "$source\manifest.json has the id $($manifest.id), not $id"
    }
    if ([datetime]::ParseExact($manifest.released, 'yyyy-MM-dd', $null) -gt (Get-Date)) {
        throw "$source\manifest.json is released in the future: $($manifest.released)"
    }

    $files = @(Get-ChildItem $source -Recurse -File | Where-Object {
            $relative = $_.FullName.Substring($source.Length + 1)
            $hidden = @($relative -split '\\' | Where-Object { $_.StartsWith('.') })
            $hidden.Count -eq 0 -and $_.Name -notlike '*.log' -and $_.Name -notlike '*.log.*'
        })

    $stage = Join-Path $dist $id
    foreach ($file in $files) {
        $target = Join-Path $stage $file.FullName.Substring($source.Length + 1)
        New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
        Copy-Item $file.FullName $target
    }
    $zip = Join-Path $dist "$id.zip"
    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip
    Remove-Item $stage -Recurse -Force
    '{0,-26} version {1}  {2,3} files  {3}' -f $id, $manifest.version, $files.Count, $zip
}
