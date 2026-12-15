$DownloadURI = "https://github.com/Microsoft/sql-server-samples/releases/download/adventureworks/AdventureWorksLT2022.bak"
$databaseName = "AdventureWorksLT2022"
$destination = "C:\Program Files\Microsoft SQL Server\MSSQL16.MSSQLSERVER\MSSQL\Backup\$databaseName.bak"
$destDir = Split-Path -Path $destination -Parent
if (-not (Test-Path -Path $destDir)) {
    New-Item -Path $destDir -ItemType Directory -Force | Out-Null
}

Write-Output "Downloading $DownloadURI to $destination..."
try {
    Invoke-WebRequest -Uri $DownloadURI -OutFile $destination -UseBasicParsing -ErrorAction Stop
    Write-Output "Download complete."
} catch {
    Write-Error "Failed to download file: $_"
    throw
}
Write-Output "Restoring $databaseName database..."
try {
    # Import-Module SqlServer -ErrorAction Stop
    $serverInstance = 'localhost'

    Restore-SqlDatabase -ServerInstance $serverInstance -Database $databaseName -BackupFile $destination -ReplaceDatabase -ErrorAction Stop
    Write-Output "Database restored successfully."
} catch {
    Write-Error "Failed to restore database: $_"
    throw
}
