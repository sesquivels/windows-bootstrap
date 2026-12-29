#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap - OneDrive Setup v0.3

.DESCRIPTION
    Validates OneDrive and Windows known folder locations.

    Read-only validation.
    No files or registry settings are modified.
#>

[CmdletBinding()]
param(
    [string]$OneDriveRoot = "C:\mnt\oneDrive",

    [string]$PersonalFolder = "Default"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Check {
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
    Write-Host "  Actual:   $Actual"

    return $Matches
}

Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host " Windows Bootstrap - OneDrive Validation" -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan

$ExpectedDocuments = Join-Path $OneDriveRoot "$PersonalFolder\Documentos"
$ExpectedDesktop   = Join-Path $OneDriveRoot "$PersonalFolder\Desktop"
$ExpectedPictures  = Join-Path $OneDriveRoot "$PersonalFolder\Imágenes"

$ActualOneDrive = $env:OneDrive
$ActualDocuments = [Environment]::GetFolderPath("MyDocuments")
$ActualDesktop = [Environment]::GetFolderPath("Desktop")
$ActualPictures = [Environment]::GetFolderPath("MyPictures")

$Results = @()

$Results += Write-Check `
    -Name "OneDrive Root" `
    -Expected $OneDriveRoot `
    -Actual $ActualOneDrive

$Results += Write-Check `
    -Name "Documents" `
    -Expected $ExpectedDocuments `
    -Actual $ActualDocuments

$Results += Write-Check `
    -Name "Desktop" `
    -Expected $ExpectedDesktop `
    -Actual $ActualDesktop

$Results += Write-Check `
    -Name "Pictures" `
    -Expected $ExpectedPictures `
    -Actual $ActualPictures

Write-Host ""
Write-Host "Directory checks:" -ForegroundColor Cyan

$Paths = @(
    $OneDriveRoot,
    $ExpectedDocuments,
    $ExpectedDesktop,
    $ExpectedPictures
)

foreach ($Path in $Paths) {
    if (Test-Path -LiteralPath $Path -PathType Container) {
        Write-Host "[EXISTS] $Path" -ForegroundColor Green
    }
    else {
        Write-Host "[MISSING] $Path" -ForegroundColor Yellow
        $Results += $false
    }
}

Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host " Validation Summary" -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan

if ($Results -contains $false) {
    Write-Host "Configuration requires attention." -ForegroundColor Yellow
    exit 1
}

Write-Host "OneDrive folder locations match the expected configuration." -ForegroundColor Green
Write-Host "No changes were made."