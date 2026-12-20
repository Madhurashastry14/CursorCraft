$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'cursor-common.ps1')

try {
    $packs = @(Get-CursorPacks)
    if ($packs.Count -eq 0) {
        throw 'No cursor packs were found in the Design directory.'
    }

    Write-Host ''
    Write-Host 'CursorDesign - Choose a cursor pack'
    Write-Host '----------------------------------'
    for ($index = 0; $index -lt $packs.Count; $index++) {
        Write-Host ('  {0}. {1}' -f ($index + 1), (Get-DisplayName -Name $packs[$index].Name))
    }
    Write-Host '  Q. Quit'

    while ($true) {
        $selection = (Read-Host 'Enter a number or Q').Trim()
        if ($selection -match '^[Qq]$') {
            exit 0
        }

        $choice = 0
        if (-not [int]::TryParse($selection, [ref]$choice) -or
            $choice -lt 1 -or $choice -gt $packs.Count) {
            Write-Host 'Invalid selection. Choose one of the listed numbers, or Q to quit.' -ForegroundColor Yellow
            continue
        }
        break
    }

    $pack = $packs[$choice - 1]
    Assert-CursorPackFiles -Pack $pack

    Save-CursorBackup

    $destination = Join-Path $script:CursorInstalledPacksRoot $pack.Name
    New-Item -ItemType Directory -Path $destination -Force -ErrorAction Stop | Out-Null
    foreach ($required in $script:CursorRequiredFiles) {
        Copy-Item -LiteralPath (Join-Path $pack.FullName $required.FileName) `
            -Destination (Join-Path $destination $required.FileName) -Force -ErrorAction Stop
    }

    $beforeInstall = Get-CursorRegistrySnapshot
    try {
        $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($script:CursorRegistryPath)
        if ($null -eq $key) {
            throw 'The Windows cursor registry key could not be opened for writing.'
        }

        try {
            foreach ($required in $script:CursorRequiredFiles) {
                $cursorPath = Join-Path $destination $required.FileName
                $key.SetValue($required.RegistryName, $cursorPath, [Microsoft.Win32.RegistryValueKind]::String)
            }
            $key.SetValue('', (Get-DisplayName -Name $pack.Name), [Microsoft.Win32.RegistryValueKind]::String)
            $key.Flush()
        }
        finally {
            $key.Close()
        }

        Refresh-SystemCursors
    }
    catch {
        $installError = $_.Exception.Message
        $registryRollbackError = $null
        try {
            Restore-CursorRegistrySnapshot -Snapshot $beforeInstall
        }
        catch {
            $registryRollbackError = $_.Exception.Message
        }

        if ($registryRollbackError) {
            throw "Installation failed: $installError Registry rollback failed: $registryRollbackError"
        }

        $rollbackRefreshError = $null
        try {
            Refresh-SystemCursors
        }
        catch {
            $rollbackRefreshError = $_.Exception.Message
        }

        if ($rollbackRefreshError) {
            throw "Installation failed: $installError Registry changes were successfully rolled back, but refreshing the restored cursors failed: $rollbackRefreshError"
        }
        throw "Installation failed; registry changes were rolled back and the original cursors were refreshed: $installError"
    }

    Write-Host ''
    Write-Host ("{0} is installed." -f (Get-DisplayName -Name $pack.Name)) -ForegroundColor Green
}
catch {
    Write-Error -Message $_.Exception.Message
    exit 1
}
