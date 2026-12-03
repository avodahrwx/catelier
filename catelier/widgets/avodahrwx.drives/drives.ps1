# Prints this PC's physical disks and lettered volumes as one line of JSON, for Catelier's Drives widget.
# Needs no admin rights. Runs in Windows PowerShell 5.1 and PowerShell 7.
$ErrorActionPreference = 'Stop'
$storage = 'root/Microsoft/Windows/Storage'

# MSFT_PhysicalDisk's numbers, as the names Get-PhysicalDisk shows
$mediaTypes = @{ 0 = 'Unspecified'; 3 = 'HDD'; 4 = 'SSD'; 5 = 'SCM' }
$busTypes = @{
    1 = 'SCSI'; 3 = 'ATA'; 6 = 'Fibre Channel'; 7 = 'USB'; 8 = 'RAID'; 9 = 'iSCSI'; 10 = 'SAS'; 11 = 'SATA'
    12 = 'SD'; 13 = 'MMC'; 15 = 'File Backed Virtual'; 16 = 'Storage Spaces'; 17 = 'NVMe'
}
$healthStates = @{ 0 = 'Healthy'; 1 = 'Warning'; 2 = 'Unhealthy'; 5 = 'Unknown' }

function Get-EnumName([hashtable] $Table, $Value) {
    if ($null -ne $Value -and $Table.ContainsKey([int]$Value)) { $Table[[int]$Value] } else { "$Value" }
}

$disks = @(Get-CimInstance -Namespace $storage -ClassName MSFT_PhysicalDisk | ForEach-Object {
        [pscustomobject]@{
            number    = [int]$_.DeviceId
            model     = "$($_.FriendlyName)".Trim()
            mediaType = Get-EnumName $mediaTypes $_.MediaType
            busType   = Get-EnumName $busTypes $_.BusType
            health    = Get-EnumName $healthStates $_.HealthStatus
            size      = [int64]$_.Size
        }
    })

# Which disk each drive letter is on
$diskOfLetter = @{}
Get-CimInstance -Namespace $storage -ClassName MSFT_Partition |
    Where-Object { [int]$_.DriveLetter -ne 0 } |
    ForEach-Object { $diskOfLetter["$($_.DriveLetter)"] = [int]$_.DiskNumber }

$volumes = @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType = 3' | ForEach-Object {
        $letter = "$($_.DeviceID)".TrimEnd(':')
        if ($diskOfLetter.ContainsKey($letter)) {
            [pscustomobject]@{
                letter = $letter
                label  = "$($_.VolumeName)"
                size   = [int64]$_.Size
                free   = [int64]$_.FreeSpace
                disk   = $diskOfLetter[$letter]
            }
        }
    })

[pscustomobject]@{ disks = $disks; volumes = $volumes } | ConvertTo-Json -Depth 4 -Compress
