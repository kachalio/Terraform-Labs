#requires -Version 7.0
$ErrorActionPreference = 'Stop'
$repository = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$initializeScript = Join-Path $repository 'modules\vm_windows\scripts\Initialize-DataDisks.ps1'

function Assert-DiskTest {
    param([bool] $Condition, [string] $Message)
    if (-not $Condition) { throw "FAILED: $Message" }
}

function Update-HostStorageCache {
    $script:Refreshed = $true
}

function Get-Disk {
    Assert-DiskTest $script:Refreshed 'Refresh storage before enumerating disks.'
    return $script:Disks
}

function Set-Disk {
    param([int] $Number, [bool] $IsOffline)
    Assert-DiskTest (-not $IsOffline) 'Only bring disks online.'
    $script:Onlined += $Number
    ($script:Disks | Where-Object Number -eq $Number).IsOffline = $IsOffline
}

function Initialize-Disk {
    param([int] $Number, [string] $PartitionStyle)
    Assert-DiskTest ($PartitionStyle -eq 'GPT') 'Initialize using GPT.'
    if ($script:FailInitialization) { throw 'Simulated initialization failure.' }
    $script:Initialized += $Number
    ($script:Disks | Where-Object Number -eq $Number).PartitionStyle = 'GPT'
}

function Get-Partition {
    param([int] $DiskNumber)
    if ($script:Partitions.ContainsKey($DiskNumber)) {
        return $script:Partitions[$DiskNumber]
    }
}

function Get-Volume {
    foreach ($letter in $script:VolumeLetters) {
        [pscustomobject]@{ DriveLetter = $letter }
    }
}

function Get-PSDrive {
    param([string] $PSProvider)
    [pscustomobject]@{ Name = 'G' }
}

function New-Partition {
    param([int] $DiskNumber, [switch] $UseMaximumSize, [char] $DriveLetter)
    Assert-DiskTest $UseMaximumSize.IsPresent 'Use all available disk capacity.'
    $partition = [pscustomobject]@{ DiskNumber = $DiskNumber; Type = 'Basic'; DriveLetter = $DriveLetter }
    $script:Partitions[$DiskNumber] = @($partition)
    $script:Created += $partition
    return $partition
}

function Format-Volume {
    param(
        [Parameter(ValueFromPipeline)] $Partition,
        [string] $FileSystem,
        [string] $NewFileSystemLabel,
        [switch] $Confirm
    )
    process {
        Assert-DiskTest ($FileSystem -eq 'NTFS' -and -not $Confirm) 'Format as NTFS without prompting.'
        if ($script:FailFormatting) { throw 'Simulated formatting failure.' }
        $script:Formatted += $Partition.DiskNumber
        $script:VolumeLetters += [string] $Partition.DriveLetter
    }
}

& {
    $script:Refreshed = $false
    $script:Onlined = @()
    $script:Initialized = @()
    $script:FailInitialization = $false
    $script:FailFormatting = $false
    $script:Created = @()
    $script:Formatted = @()
    $script:VolumeLetters = @('C', 'D', 'F')
    $script:Partitions = @{
        2 = @([pscustomobject]@{ Type = 'Basic' })
        3 = @([pscustomobject]@{ Type = 'Reserved' })
        6 = @([pscustomobject]@{ Type = 'IFS' })
    }
    $script:Disks = @(
        [pscustomobject]@{ Number = 0; IsBoot = $true; IsSystem = $false; PartitionStyle = 'RAW'; IsOffline = $true; IsReadOnly = $false }
        [pscustomobject]@{ Number = 1; IsBoot = $false; IsSystem = $true; PartitionStyle = 'RAW'; IsOffline = $true; IsReadOnly = $false }
        [pscustomobject]@{ Number = 2; IsBoot = $false; IsSystem = $false; PartitionStyle = 'GPT'; IsOffline = $true; IsReadOnly = $false }
        [pscustomobject]@{ Number = 3; IsBoot = $false; IsSystem = $false; PartitionStyle = 'RAW'; IsOffline = $true; IsReadOnly = $false }
        [pscustomobject]@{ Number = 4; IsBoot = $false; IsSystem = $false; PartitionStyle = 'RAW'; IsOffline = $false; IsReadOnly = $false }
        [pscustomobject]@{ Number = 6; IsBoot = $false; IsSystem = $false; PartitionStyle = 'MBR'; IsOffline = $true; IsReadOnly = $false }
        [pscustomobject]@{ Number = 7; IsBoot = $false; IsSystem = $false; PartitionStyle = 'GPT'; IsOffline = $false; IsReadOnly = $false }
    )

    . $initializeScript | Out-Null
    Assert-DiskTest (($script:Onlined -join ',') -eq '2,3,6') 'Bring offline RAW, GPT, and MBR data disks online, but not OS disks.'
    Assert-DiskTest (($script:Initialized -join ',') -eq '3,4') 'Skip boot, system, and initialized disks.'
    Assert-DiskTest ($script:Disks[2].PartitionStyle -eq 'GPT' -and $script:Disks[5].PartitionStyle -eq 'MBR') 'Preserve existing partition tables.'
    Assert-DiskTest (($script:Created.DiskNumber -join ',') -eq '3,4,7') 'Create volumes on empty RAW and initialized disks, ignoring GPT reserved partitions.'
    Assert-DiskTest (($script:Created.DriveLetter -join ',') -eq 'E,H,I') 'Start at E and skip occupied volume and filesystem drive letters.'
    Assert-DiskTest (($script:Formatted -join ',') -eq '3,4,7') 'Format only newly created partitions.'

    . $initializeScript | Out-Null
    Assert-DiskTest (($script:Initialized -join ',') -eq '3,4') 'Rerunning must not reinitialize disks.'
    Assert-DiskTest (($script:Onlined -join ',') -eq '2,3,6') 'Do not online disks that are already online.'
    Assert-DiskTest (($script:Formatted -join ',') -eq '3,4,7') 'Rerunning must not format existing partitions.'

    $script:Disks = @()
    . $initializeScript | Out-Null

    $script:Disks = @(
        [pscustomobject]@{ Number = 5; IsBoot = $false; IsSystem = $false; PartitionStyle = 'RAW'; IsOffline = $true; IsReadOnly = $true }
    )
    $failure = $null
    try { . $initializeScript | Out-Null }
    catch { $failure = $_ }
    Assert-DiskTest ($null -ne $failure -and $failure.ToString() -like '*read-only*') 'Report read-only disks as failures.'
    Assert-DiskTest (($script:Onlined -join ',') -eq '2,3,6') 'Do not modify read-only disks.'

    $script:Disks[0].IsReadOnly = $false
    $script:FailInitialization = $true
    $failure = $null
    try { . $initializeScript | Out-Null }
    catch { $failure = $_ }
    Assert-DiskTest ($null -ne $failure -and $failure.ToString() -like '*Simulated initialization failure*') 'Propagate initialization failures.'

    $script:FailInitialization = $false
    $script:Disks[0].PartitionStyle = 'GPT'
    $script:VolumeLetters = @(69..90 | ForEach-Object { [string][char]$_ })
    $failure = $null
    try { . $initializeScript | Out-Null }
    catch { $failure = $_ }
    Assert-DiskTest ($null -ne $failure -and $failure.ToString() -like '*No available drive letters*') 'Fail explicitly when drive letters are exhausted.'
    Assert-DiskTest ($script:Created.Count -eq 3) 'Do not partition a disk when no letter is available.'

    $script:VolumeLetters = @('C', 'D')
    $script:FailFormatting = $true
    $failure = $null
    try { . $initializeScript | Out-Null }
    catch { $failure = $_ }
    Assert-DiskTest ($null -ne $failure -and $failure.ToString() -like '*Simulated formatting failure*') 'Propagate formatting failures.'

    Write-Output 'All data disk initialization tests passed (mocked storage commands).'
}
