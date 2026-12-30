#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap - Google Drive validation.

.DESCRIPTION
    Read-only validation of Google Drive for desktop.
    Compatible with Windows PowerShell 5.1 and PowerShell 7.

.EXITCODES
    0 - Validated
    1 - Failed
    2 - Attention
#>

[CmdletBinding()]
param(
    [string]$ExpectedMountPath = 'C:\mnt\gdrive'
)

$ErrorActionPreference = 'Stop'

function Write-Section {
    param([string]$Title)

    Write-Host ''
    Write-Host '=============================================='
    Write-Host " $Title"
    Write-Host '=============================================='
}

function Normalize-MountPath {
    param([string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path)) {
        return $null
    }

    return $Path.Trim().TrimEnd('\')
}

Write-Section 'Windows Bootstrap - Google Drive v0.5'

try {
    Write-Section 'Google Drive Process Detection'

    $processes = @(
        Get-Process -Name 'GoogleDriveFS' -ErrorAction SilentlyContinue
    )

    if ($processes.Count -gt 0) {
        Write-Host '[OK] Google Drive process detected'
        Write-Host "Instances: $($processes.Count)"
    }
    else {
        Write-Host '[ATTENTION] Google Drive process not running'
    }

    Write-Section 'Google Drive Configuration'

    $registryPath = 'HKCU:\Software\Google\DriveFS'

    if (-not (Test-Path -LiteralPath $registryPath)) {
        Write-Host '[ATTENTION] Google Drive preferences not found'
        exit 2
    }

    $preferences = Get-ItemProperty `
        -LiteralPath $registryPath `
        -ErrorAction Stop

    if ([string]::IsNullOrWhiteSpace(
        $preferences.PerAccountPreferences
    )) {
        Write-Host '[ATTENTION] Account preferences unavailable'
        exit 2
    }

    $configuration = $preferences.PerAccountPreferences |
        ConvertFrom-Json

    $mountPaths = @(
        foreach ($entry in $configuration.per_account_preferences) {
            if ($null -ne $entry.value.mount_point_path) {
                [string]$entry.value.mount_point_path
            }
        }
    )

    if ($mountPaths.Count -eq 0) {
        Write-Host '[ATTENTION] No configured mount path found'
        exit 2
    }

    Write-Host "Expected mount: $ExpectedMountPath"

    $normalizedExpected = Normalize-MountPath $ExpectedMountPath

    $matchingMount = @(
        $mountPaths | Where-Object {
            (Normalize-MountPath $_) -ieq $normalizedExpected
        }
    )

    if ($matchingMount.Count -eq 0) {
        Write-Host '[ATTENTION] Expected mount path not configured'
        Write-Host 'Configured mount paths:'

        foreach ($path in $mountPaths) {
            Write-Host "  $path"
        }

        exit 2
    }

    Write-Host '[OK] Expected mount path configured'

    Write-Section 'Mount Point Validation'

    if (-not (Test-Path -LiteralPath $ExpectedMountPath -PathType Container)) {
        Write-Host '[ATTENTION] Mount path is not accessible'
        exit 2
    }

    $mountItem = Get-Item `
        -LiteralPath $ExpectedMountPath `
        -Force

    Write-Host '[OK] Mount path accessible'
    Write-Host "Path: $($mountItem.FullName)"
    Write-Host "Attributes: $($mountItem.Attributes)"

    if ($mountItem.LinkType -eq 'Junction') {
        Write-Host '[OK] Junction detected'
    }
    elseif ($mountItem.Attributes -band
        [System.IO.FileAttributes]::ReparsePoint) {
        Write-Host '[OK] Reparse point detected'
    }
    else {
        Write-Host '[ATTENTION] Mount path is not a reparse point'
        exit 2
    }

    Write-Section 'Validation Summary'

    if ($processes.Count -eq 0) {
        Write-Host 'Status: Attention'
        Write-Host 'Reason: Google Drive process not running'
        exit 2
    }

    Write-Host 'Google Drive configuration validated.'
    Write-Host 'No configuration changes were made.'
    Write-Host 'Status: Validated'
    Write-Host 'Exit code: 0'

    exit 0
}
catch {
    Write-Section 'Validation Error'

    Write-Host "[ERROR] $($_.Exception.Message)"
    Write-Host 'Status: Failed'
    Write-Host 'Exit code: 1'

    exit 1
}