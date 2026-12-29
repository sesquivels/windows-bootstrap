#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap - OneDrive Setup v0.4

.DESCRIPTION
    Validates OneDrive folder locations and optionally
    prepares the parent directory for a fresh installation.

    Does not configure OneDrive automatically.
    Does not move personal files or modify the registry.
#>

[CmdletBinding()]
param(
    [switch]$Prepare
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ExpectedRoot = "C:\mnt\oneDrive"
$ParentDirectory = Split-Path -Parent $ExpectedRoot

function Write-Section {
    param([string]$Title)

    Write-Host ""
    Write-Host "==============================================" -ForegroundColor Cyan
    Write-Host " $Title" -ForegroundColor Cyan
    Write-Host "==============================================" -ForegroundColor Cyan
}

function Test-FolderLocation {
    param(
        [string]$Name,
        [string]$Expected,
        [string]$Actual
    )

    $Matches = [string]::Equals(
        $Expected.TrimEnd('\'),
        $Actual.TrimEnd('\'),
        [StringComparison]::OrdinalIgnoreCase
    )

    if ($Matches) {
        Write-Host "[OK] $Name" -ForegroundColor Green
    }
    else {
        Write-Host "[MISMATCH] $Name" -ForegroundColor Yellow
    }

    Write-Host "  Expected: $Expected"
    Write-Host "  Actual: $Actual"

    return $Matches
}

try {
    Write-Section "Windows Bootstrap - OneDrive Setup v0.4"

    if ($Prepare) {
        Write-Section "Directory Preparation"

        if (Test-Path -LiteralPath $ParentDirectory -PathType Container) {
            Write-Host "[EXISTS] $ParentDirectory" -ForegroundColor Green
        }
        else {
            Write-Host "Required parent directory: $ParentDirectory"

            $Answer = Read-Host "Create this directory? [S/N]"

            if ($Answer -match '^[Ss]$') {
                New-Item -ItemType Directory `
                    -Path $ParentDirectory `
                    -Force | Out-Null

                Write-Host "[CREATED] $ParentDirectory" -ForegroundColor Green
            }
            else {
                Write-Host "[SKIPPED] Directory creation" -ForegroundColor Yellow
            }
        }
    }

    Write-Section "OneDrive Validation"

    $ActualRoot = [Environment]::GetEnvironmentVariable(
        "OneDrive",
        "User"
    )

    $Documents = [Environment]::GetFolderPath(
        [Environment+SpecialFolder]::MyDocuments
    )

    $Desktop = [Environment]::GetFolderPath(
        [Environment+SpecialFolder]::DesktopDirectory
    )

    $Pictures = [Environment]::GetFolderPath(
        [Environment+SpecialFolder]::MyPictures
    )

    $ExpectedFolders = @(
        [PSCustomObject]@{
            Name = "OneDrive Root"
            Expected = $ExpectedRoot
            Actual = $ActualRoot
        },
        [PSCustomObject]@{
            Name = "Documents"
            Expected = Join-Path $ExpectedRoot "Default\Documentos"
            Actual = $Documents
        },
        [PSCustomObject]@{
            Name = "Desktop"
            Expected = Join-Path $ExpectedRoot "Default\Desktop"
            Actual = $Desktop
        },
        [PSCustomObject]@{
            Name = "Pictures"
            Expected = Join-Path $ExpectedRoot "Default\Imágenes"
            Actual = $Pictures
        }
    )

    $AllValid = $true

    foreach ($Folder in $ExpectedFolders) {
        $Result = Test-FolderLocation `
            -Name $Folder.Name `
            -Expected $Folder.Expected `
            -Actual $Folder.Actual

        if (-not $Result) {
            $AllValid = $false
        }
    }

    Write-Section "Directory Checks"

    foreach ($Folder in $ExpectedFolders) {
        if (Test-Path -LiteralPath $Folder.Expected -PathType Container) {
            Write-Host "[EXISTS] $($Folder.Expected)" -ForegroundColor Green
        }
        else {
            Write-Host "[MISSING] $($Folder.Expected)" -ForegroundColor Yellow
            $AllValid = $false
        }
    }

    Write-Section "Validation Summary"

    if ($AllValid) {
        Write-Host "OneDrive folder locations match the expected configuration." `
            -ForegroundColor Green
        Write-Host "No configuration changes were made."
        exit 0
    }

    Write-Host "OneDrive configuration requires attention." `
        -ForegroundColor Yellow

    Write-Host ""
    Write-Host "For a fresh installation:"
    Write-Host "1. Open OneDrive."
    Write-Host "2. Sign in with your Microsoft account."
    Write-Host "3. Select the option to change the OneDrive folder location."
    Write-Host "4. Choose the intended location under C:\mnt."
    Write-Host "5. Complete OneDrive setup."
    Write-Host "6. Verify Documents, Desktop and Pictures locations."
    Write-Host "7. Run this script again."

    exit 2
}
catch {
    Write-Host ""
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}