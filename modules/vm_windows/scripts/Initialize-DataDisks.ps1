$ErrorActionPreference = 'Stop'

Update-HostStorageCache

$disks = Get-Disk | Where-Object {
    -not $_.IsBoot -and
    -not $_.IsSystem
} | Sort-Object Number

foreach ($disk in $disks) {
    $number = $disk.Number

    if ($disk.IsReadOnly) {
        throw "Disk $number is read-only. Verify its purpose before modifying it."
    }

    if ($disk.IsOffline) {
        Set-Disk -Number $number -IsOffline $false
    }

    if ($disk.PartitionStyle -eq 'RAW') {
        Initialize-Disk -Number $number -PartitionStyle GPT
        Write-Output "Disk $number initialized as GPT."
    }

    Write-Output "Disk $number is online."

    $partitions = @(Get-Partition -DiskNumber $number | Where-Object {
        $_.Type -ne 'Reserved'
    })
    if ($partitions.Count -gt 0) {
        Write-Output "Disk $number already has partitions; leaving them unchanged."
        continue
    }

    $usedLetters = @((Get-Volume).DriveLetter) + @((Get-PSDrive -PSProvider FileSystem).Name)
    $driveLetter = 69..90 | ForEach-Object { [string][char]$_ } |
        Where-Object { $_ -notin $usedLetters } |
        Select-Object -First 1

    if (-not $driveLetter) {
        throw "No available drive letters from E through Z for disk $number."
    }

    $partition = New-Partition -DiskNumber $number -UseMaximumSize -DriveLetter $driveLetter
    $partition | Format-Volume -FileSystem NTFS -NewFileSystemLabel "Data$number" -Confirm:$false | Out-Null
    Write-Output "Disk $number formatted as NTFS using all available capacity at ${driveLetter}:."
}
