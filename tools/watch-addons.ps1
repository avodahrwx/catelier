<#
.SYNOPSIS
    Keeps Catelier's copies of Prefs, Displays and Drives live: copies each file saved in an addon's repository
    into catelier\widgets\<addon id>, until Ctrl+C.

.DESCRIPTION
    The bar loads Catelier's copies, which otherwise change only when a sync script runs. Links to the repositories
    don't work: YASB resolves a widget's folder to where it really is, and a DataFolder works only inside the config
    folder, so a linked addon can't keep its data. This copies instead, the files the sync scripts copy: the ones at the
    top of each repository, without README.md, CHANGELOG.md, LICENSE or a name starting with a dot. A file deleted in
    the repository is deleted from the copy.

    YASB reloads a widget by itself only when its main QML file changes, such as Displays.qml. Its other QML files,
    its JavaScript and its pragma Singleton files, such as DisplaysState.qml, load again only when YASB starts. So
    after a copy of any of those, once saves have stopped for a second, this runs `yasbc reload`.

    It starts by running the three sync scripts, so the copies match the repositories, including files saved while it
    wasn't running. The repositories are the sync scripts' own: tools\local.json's prefsRepo, displaysRepo and
    drivesRepo, or the folders of those names next to this repository.
.EXAMPLE
    .\tools\watch-addons.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repo = Split-Path -Parent $PSScriptRoot
$projects = Split-Path -Parent $repo
$addons = [ordered]@{
    prefs = @{ Key = 'prefsRepo'; Default = 'yasb-addons-prefs'; Id = 'avodahrwx.prefs' }
    displays = @{ Key = 'displaysRepo'; Default = 'yasb-addons-displays'; Id = 'avodahrwx.displays' }
    drives = @{ Key = 'drivesRepo'; Default = 'yasb-addons-drives'; Id = 'avodahrwx.drives' }
}
$localFile = Join-Path $PSScriptRoot 'local.json'
$local = if (Test-Path $localFile) { Get-Content $localFile -Raw | ConvertFrom-Json } else { $null }
$skipped = 'README.md', 'CHANGELOG.md', 'LICENSE'

foreach ($name in $addons.Keys) {
    & (Join-Path $PSScriptRoot "sync-$name.ps1")
}

# Each repository's changes queue up as events, so a save in one isn't missed while another is looked at. Only the
# files at the top of each repository are copied, as the sync scripts do
$watchers = @()
foreach ($name in $addons.Keys) {
    $addon = $addons[$name]
    $source = if ($null -ne $local -and $local.PSObject.Properties[$addon.Key]) { $local.($addon.Key) }
              else { Join-Path $projects $addon.Default }
    $watcher = [IO.FileSystemWatcher]::new((Resolve-Path $source).Path)
    $watcher.IncludeSubdirectories = $false
    $watcher.NotifyFilter = [IO.NotifyFilters]'FileName, LastWrite'
    $data = @{ Source = $watcher.Path; Target = Join-Path $repo "catelier\widgets\$($addon.Id)" }
    foreach ($kind in 'Changed', 'Created', 'Deleted', 'Renamed') {
        Register-ObjectEvent -InputObject $watcher -EventName $kind -SourceIdentifier "addon-$name-$kind" `
            -MessageData $data | Out-Null
    }
    $watcher.EnableRaisingEvents = $true
    $watchers += $watcher
}

# A path the copies leave out: a dot file or folder, the repository's docs, or an editor's temporary file
function Test-Skipped([string]$Relative) {
    $parts = $Relative -split '[\\/]'
    return ($parts | Where-Object { $_ -like '.*' }) -or $Relative -in $skipped -or $Relative -match '~$|\.tmp$|\.swp$'
}

"Watching $($watchers.Count) addon repositories; Ctrl+C stops."
# Editors save in bursts, often a temporary file and a rename: each file is copied once it has been quiet a moment
$pending = @{}
# When to restart YASB, once a copy it can't load by itself has settled; $null when there's none
$reloadAt = $null
try {
    while ($true) {
        $null = Wait-Event -Timeout 1
        foreach ($event in @(Get-Event | Where-Object SourceIdentifier -like 'addon-*')) {
            $data = $event.MessageData
            $names = @($event.SourceEventArgs.Name)
            if ($event.SourceEventArgs -is [IO.RenamedEventArgs]) { $names += $event.SourceEventArgs.OldName }
            foreach ($relative in $names) {
                if ($relative -and -not (Test-Skipped $relative)) {
                    $pending["$($data.Source)|$relative"] = @{ Data = $data; Relative = $relative; At = Get-Date }
                }
            }
            Remove-Event -EventIdentifier $event.EventIdentifier
        }
        foreach ($key in @($pending.Keys)) {
            $entry = $pending[$key]
            if (((Get-Date) - $entry.At).TotalMilliseconds -lt 400) { continue }
            $pending.Remove($key)
            $path = Join-Path $entry.Data.Source $entry.Relative
            $copy = Join-Path $entry.Data.Target $entry.Relative
            $label = "$(Split-Path -Leaf $entry.Data.Target)\$($entry.Relative)"
            if (Test-Path -LiteralPath $path -PathType Leaf) {
                New-Item -ItemType Directory -Force (Split-Path -Parent $copy) | Out-Null
                Copy-Item -LiteralPath $path -Destination $copy -Force
                "$(Get-Date -Format HH:mm:ss) copied $label"
            } elseif (Test-Path -LiteralPath $copy -PathType Leaf) {
                Remove-Item -LiteralPath $copy -Confirm:$false
                "$(Get-Date -Format HH:mm:ss) removed $label"
            } else {
                continue
            }
            # The addon's main QML file, named after its id, is the one YASB reloads by itself
            $main = ($entry.Data.Target -split '\.')[-1] + '.qml'
            if ($entry.Relative -ne $main) {
                $reloadAt = (Get-Date).AddSeconds(1)
            }
        }
        if ($null -ne $reloadAt -and $pending.Count -eq 0 -and (Get-Date) -ge $reloadAt) {
            $reloadAt = $null
            yasbc reload | Out-Null
            "$(Get-Date -Format HH:mm:ss) restarted YASB"
        }
    }
} finally {
    Get-EventSubscriber | Where-Object SourceIdentifier -like 'addon-*' | Unregister-Event
    foreach ($watcher in $watchers) { $watcher.Dispose() }
}
