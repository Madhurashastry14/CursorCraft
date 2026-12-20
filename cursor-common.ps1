$script:CursorDesignRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$script:CursorDataRoot = Join-Path $env:LOCALAPPDATA 'CursorDesign'
$script:CursorInstalledPacksRoot = Join-Path $script:CursorDataRoot 'Design'
$script:CursorBackupPath = Join-Path $script:CursorDataRoot 'original-cursors.json'
$script:CursorRegistryPath = 'Control Panel\Cursors'
$script:CursorRequiredFiles = @(
    [pscustomobject]@{ FileName = 'pointer.ani'; RegistryName = 'Arrow' }
    [pscustomobject]@{ FileName = 'link.ani'; RegistryName = 'Hand' }
    [pscustomobject]@{ FileName = 'text.ani'; RegistryName = 'IBeam' }
    [pscustomobject]@{ FileName = 'busy.ani'; RegistryName = 'Wait' }
    [pscustomobject]@{ FileName = 'working.ani'; RegistryName = 'AppStarting' }
)

if (-not ('CursorDesignNative' -as [type])) {
    $nativeSource = @'
using System;
using System.Runtime.InteropServices;

public static class CursorDesignNative
{
    [DllImport("user32.dll", EntryPoint = "SystemParametersInfoW", ExactSpelling = true, SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool SystemParametersInfo(
        uint uiAction, uint uiParam, IntPtr pvParam, uint fWinIni);
}
'@
    Add-Type -TypeDefinition $nativeSource -ErrorAction Stop
}

function Get-CursorRegistrySnapshot {
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($script:CursorRegistryPath, $false)
    $values = New-Object 'System.Collections.Generic.List[object]'
    if ($null -eq $key) {
        return [pscustomobject]@{ KeyExisted = $false; Values = @() }
    }

    try {
        foreach ($name in $key.GetValueNames()) {
            $kind = $key.GetValueKind($name)
            if ($kind -eq [Microsoft.Win32.RegistryValueKind]::Unknown) {
                throw "Cannot safely back up registry value '$name' because its type is unknown."
            }

            $value = $key.GetValue(
                $name,
                $null,
                [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames
            )
            $values.Add([pscustomobject]@{
                Name = $name
                Kind = $kind.ToString()
                Value = $value
            })
        }
    }
    finally {
        $key.Close()
    }

    return [pscustomobject]@{ KeyExisted = $true; Values = @($values.ToArray()) }
}

function ConvertTo-CursorBackupValue {
    param([Parameter(Mandatory = $true)]$Entry)

    $kind = [Microsoft.Win32.RegistryValueKind]$Entry.Kind
    $value = $Entry.Value
    if ($kind -eq [Microsoft.Win32.RegistryValueKind]::Binary -or
        $kind -eq [Microsoft.Win32.RegistryValueKind]::None) {
        $value = [Convert]::ToBase64String([byte[]]$value)
    }

    return [pscustomobject]@{
        Name = $Entry.Name
        Kind = $kind.ToString()
        Value = $value
    }
}

function ConvertFrom-CursorBackupValue {
    param([Parameter(Mandatory = $true)]$Entry)

    try {
        $kind = [Microsoft.Win32.RegistryValueKind]$Entry.Kind
    }
    catch {
        throw "The cursor backup contains an unsupported registry value type '$($Entry.Kind)'."
    }

    $value = $Entry.Value
    switch ($kind) {
        ([Microsoft.Win32.RegistryValueKind]::String) {
            if ($null -eq $value) { throw "The cursor backup has an invalid string value '$($Entry.Name)'." }
            $value = [string]$value
        }
        ([Microsoft.Win32.RegistryValueKind]::ExpandString) {
            if ($null -eq $value) { throw "The cursor backup has an invalid string value '$($Entry.Name)'." }
            $value = [string]$value
        }
        ([Microsoft.Win32.RegistryValueKind]::DWord) {
            $value = [int]$value
        }
        ([Microsoft.Win32.RegistryValueKind]::QWord) {
            $value = [long]$value
        }
        ([Microsoft.Win32.RegistryValueKind]::MultiString) {
            $value = [string[]]@($value)
        }
        ([Microsoft.Win32.RegistryValueKind]::Binary) {
            $value = [Convert]::FromBase64String([string]$value)
        }
        ([Microsoft.Win32.RegistryValueKind]::None) {
            $value = [Convert]::FromBase64String([string]$value)
        }
        default {
            throw "The cursor backup contains unsupported registry value type '$kind'."
        }
    }

    return [pscustomobject]@{ Name = [string]$Entry.Name; Kind = $kind; Value = $value }
}

function Read-CursorBackup {
    if (-not (Test-Path -LiteralPath $script:CursorBackupPath -PathType Leaf)) {
        throw 'No original cursor backup was found. Install a cursor pack before restoring.'
    }

    try {
        $backup = Get-Content -LiteralPath $script:CursorBackupPath -Raw -ErrorAction Stop |
            ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        throw "The original cursor backup could not be read: $($_.Exception.Message)"
    }

    if ($backup.SchemaVersion -ne 1 -or $null -eq $backup.Values -or
        $null -eq $backup.PSObject.Properties['KeyExisted']) {
        throw 'The original cursor backup is invalid or uses an unsupported format.'
    }

    $values = New-Object 'System.Collections.Generic.List[object]'
    foreach ($entry in @($backup.Values)) {
        if ($null -eq $entry.Name -or $null -eq $entry.Kind -or
            $null -eq $entry.PSObject.Properties['Value']) {
            throw 'The original cursor backup contains an incomplete registry value.'
        }
        $values.Add((ConvertFrom-CursorBackupValue -Entry $entry))
    }

    return [pscustomobject]@{
        KeyExisted = [bool]$backup.KeyExisted
        Values = @($values.ToArray())
    }
}

function Save-CursorBackup {
    if (Test-Path -LiteralPath $script:CursorBackupPath) {
        $null = Read-CursorBackup
        return
    }

    $snapshot = Get-CursorRegistrySnapshot
    $entries = @($snapshot.Values | ForEach-Object { ConvertTo-CursorBackupValue -Entry $_ })
    $backup = [pscustomobject]@{
        SchemaVersion = 1
        KeyExisted = $snapshot.KeyExisted
        Values = $entries
    }

    New-Item -ItemType Directory -Path $script:CursorDataRoot -Force -ErrorAction Stop | Out-Null
    $temporaryPath = Join-Path $script:CursorDataRoot ([Guid]::NewGuid().ToString() + '.tmp')
    try {
        $json = ConvertTo-Json -InputObject $backup -Depth 8
        [System.IO.File]::WriteAllText(
            $temporaryPath,
            $json,
            (New-Object System.Text.UTF8Encoding($false))
        )
        [System.IO.File]::Move($temporaryPath, $script:CursorBackupPath)
    }
    catch {
        if (Test-Path -LiteralPath $temporaryPath) {
            Remove-Item -LiteralPath $temporaryPath -Force -ErrorAction SilentlyContinue
        }
        throw "The original cursor configuration could not be backed up: $($_.Exception.Message)"
    }
}

function Restore-CursorRegistrySnapshot {
    param([Parameter(Mandatory = $true)]$Snapshot)

    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($script:CursorRegistryPath)
    if ($null -eq $key) {
        throw 'The Windows cursor registry key could not be opened for writing.'
    }

    try {
        foreach ($name in $key.GetValueNames()) {
            $key.DeleteValue($name, $false)
        }
        foreach ($entry in @($Snapshot.Values)) {
            $kind = [Microsoft.Win32.RegistryValueKind]$entry.Kind
            $key.SetValue([string]$entry.Name, $entry.Value, $kind)
        }
        $key.Flush()
    }
    finally {
        $key.Close()
    }

    if (-not $Snapshot.KeyExisted) {
        [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKey($script:CursorRegistryPath, $false)
    }
}

function Refresh-SystemCursors {
    $success = [CursorDesignNative]::SystemParametersInfo(0x0057, 0, [IntPtr]::Zero, 0)
    if (-not $success) {
        $code = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
        if ($code -eq 0) {
            throw 'SystemParametersInfo(SPI_SETCURSORS) returned FALSE without setting a Windows error code.'
        }
        $message = (New-Object System.ComponentModel.Win32Exception($code)).Message
        throw "Windows could not refresh the system cursors: $message"
    }
}

function Get-DisplayName {
    param([Parameter(Mandatory = $true)][string]$Name)

    $words = $Name -replace '[-_]+', ' '
    return (Get-Culture).TextInfo.ToTitleCase($words)
}

function Get-CursorPacks {
    $packsRoot = Join-Path $script:CursorDesignRoot 'Design'
    if (-not (Test-Path -LiteralPath $packsRoot -PathType Container)) {
        throw "The cursor packs directory was not found: $packsRoot"
    }

    return @(Get-ChildItem -LiteralPath $packsRoot -Directory -Force -ErrorAction Stop |
        Sort-Object -Property Name)
}

function Assert-CursorPackFiles {
    param([Parameter(Mandatory = $true)][System.IO.DirectoryInfo]$Pack)

    $missing = @()
    foreach ($required in $script:CursorRequiredFiles) {
        $path = Join-Path $Pack.FullName $required.FileName
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            $missing += $required.FileName
            continue
        }
        if ((Get-Item -LiteralPath $path -ErrorAction Stop).Length -le 0) {
            $missing += "$($required.FileName) (empty)"
        }
    }

    if ($missing.Count -gt 0) {
        throw "Pack '$($Pack.Name)' is missing required cursor files: $($missing -join ', ')."
    }
}

function Remove-InstalledCursorFiles {
    if (-not (Test-Path -LiteralPath $script:CursorInstalledPacksRoot -PathType Container)) {
        return
    }

    foreach ($packDirectory in Get-ChildItem -LiteralPath $script:CursorInstalledPacksRoot -Directory -Force -ErrorAction Stop) {
        foreach ($required in $script:CursorRequiredFiles) {
            $path = Join-Path $packDirectory.FullName $required.FileName
            if (Test-Path -LiteralPath $path -PathType Leaf) {
                Remove-Item -LiteralPath $path -Force -ErrorAction Stop
            }
        }
        if (@(Get-ChildItem -LiteralPath $packDirectory.FullName -Force -ErrorAction Stop).Count -eq 0) {
            Remove-Item -LiteralPath $packDirectory.FullName -Force -ErrorAction Stop
        }
    }

    if (@(Get-ChildItem -LiteralPath $script:CursorInstalledPacksRoot -Force -ErrorAction Stop).Count -eq 0) {
        Remove-Item -LiteralPath $script:CursorInstalledPacksRoot -Force -ErrorAction Stop
    }
}
