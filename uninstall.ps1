$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'cursor-common.ps1')

try {
    if (-not (Test-Path -LiteralPath $script:CursorBackupPath -PathType Leaf)) {
        throw 'No original cursor backup was found. Cursor files were not removed.'
    }

    $null = Read-CursorBackup
    Write-Host 'This restores the cursor configuration captured before the first installation.'
    $confirmation = (Read-Host 'Restore the original cursors and remove installed cursor files? (Y/N)').Trim()
    if ($confirmation -notmatch '^[Yy]$') {
        Write-Host 'Uninstallation cancelled. No changes were made.'
        exit 0
    }

    $original = Read-CursorBackup
    $beforeRestore = Get-CursorRegistrySnapshot
    $restoreRegistryError = $null
    try {
        Restore-CursorRegistrySnapshot -Snapshot $original
    }
    catch {
        $restoreRegistryError = $_.Exception.Message
    }

    $restoreRefreshError = $null
    if (-not $restoreRegistryError) {
        try {
            Refresh-SystemCursors
        }
        catch {
            $restoreRefreshError = $_.Exception.Message
        }
    }

    if ($restoreRegistryError -or $restoreRefreshError) {
        $rollbackRegistryError = $null
        try {
            Restore-CursorRegistrySnapshot -Snapshot $beforeRestore
        }
        catch {
            $rollbackRegistryError = $_.Exception.Message
        }

        if ($rollbackRegistryError) {
            $restoreError = $restoreRegistryError
            if (-not $restoreError) {
                $restoreError = $restoreRefreshError
            }
            throw "Restoring the original cursors failed: $restoreError Registry rollback failed: $rollbackRegistryError"
        }

        $rollbackRefreshError = $null
        try {
            Refresh-SystemCursors
        }
        catch {
            $rollbackRefreshError = $_.Exception.Message
        }

        if ($restoreRegistryError) {
            if ($rollbackRefreshError) {
                throw "Restoring the original cursors failed during the registry update: $restoreRegistryError The prior registry values were restored, but refreshing them failed: $rollbackRefreshError"
            }
            throw "Restoring the original cursors failed during the registry update; the prior registry values were restored and refreshed: $restoreRegistryError"
        }

        if ($rollbackRefreshError) {
            throw "The original registry values were written, but refreshing the original cursors failed: $restoreRefreshError The prior registry values were restored, but refreshing them also failed: $rollbackRefreshError"
        }
        throw "The original registry values were written, but refreshing them failed; the prior registry values were restored and refreshed: $restoreRefreshError"
    }

    Remove-InstalledCursorFiles
    Remove-Item -LiteralPath $script:CursorBackupPath -Force -ErrorAction Stop
    Write-Host 'Original cursor settings restored and installed cursor files removed.' -ForegroundColor Green
}
catch {
    Write-Error -Message $_.Exception.Message
    exit 1
}
