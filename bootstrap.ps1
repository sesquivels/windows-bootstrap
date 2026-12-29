#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap v0.1

.DESCRIPTION
    Validates the Windows environment and previews the
    selected WinGet package manifests.

    This version does not install or modify anything.
#>

[CmdletBinding()]
param(
    [ValidateSet("Essential", "Development", "Optional", "Full")]
    [string]$Profile = "Essential"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$BootstrapVersion = "0.1.0"
$ProjectRoot = $PSScriptRoot

$ManifestNames = @{
    Essential   = "essential.json"
    Development = "development.json"
    Optional    = "optional.json"
}

function Write-Section {
    param([string]$Title)

    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host " $Title" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
}

function Test-Environment {
    Write-Section "Environment"

    Write-Host "Bootstrap version : $BootstrapVersion"
    Write-Host "PowerShell        : $($PSVersionTable.PSVersion)"
    Write-Host "Edition           : $($PSVersionTable.PSEdition)"
    Write-Host "Operating system  : $([Environment]::OSVersion.VersionString)"
    Write-Host "Project directory : $ProjectRoot"

    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
    throw "Windows Bootstrap requires Windows."
    }

    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "WinGet was not found. Install or repair App Installer first."
    }

    Write-Host ""
    Write-Host "WinGet detected:" -ForegroundColor Green
    & winget --version

    if ($LASTEXITCODE -ne 0) {
        throw "WinGet is present but did not execute successfully."
    }
}

function Get-SelectedProfiles {
    param([string]$SelectedProfile)

    switch ($SelectedProfile) {
        "Essential" {
            return @("Essential")
        }

        "Development" {
            return @("Essential", "Development")
        }

        "Optional" {
            return @("Essential", "Optional")
        }

        "Full" {
            return @("Essential", "Development", "Optional")
        }
    }
}

function Get-ManifestPackages {
    param([string]$ManifestPath)

    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) {
        throw "Manifest not found: $ManifestPath"
    }

    $Manifest = Get-Content -LiteralPath $ManifestPath -Raw |
        ConvertFrom-Json

    if (-not $Manifest.Sources) {
        throw "Invalid manifest: Sources section is missing."
    }

    $Packages = @(
        foreach ($Source in $Manifest.Sources) {
            foreach ($Package in $Source.Packages) {
                if ([string]::IsNullOrWhiteSpace($Package.PackageIdentifier)) {
                    throw "A package has no PackageIdentifier in $ManifestPath"
                }

                $Package.PackageIdentifier
            }
        }
    )

    return $Packages
}

function Show-InstallationPlan {
    param([string[]]$SelectedProfiles)

    Write-Section "Installation Plan - Simulation"

    $AllPackages = @()

    foreach ($Selected in $SelectedProfiles) {
        $ManifestPath = Join-Path (
            Join-Path $ProjectRoot "packages"
        ) $ManifestNames[$Selected]

        $Packages = @(Get-ManifestPackages -ManifestPath $ManifestPath)

        Write-Host ""
        Write-Host "Category: $Selected" -ForegroundColor Yellow
        Write-Host "Manifest: $ManifestPath"
        Write-Host "Packages: $($Packages.Count)"

        foreach ($Package in $Packages) {
            Write-Host "  [PLAN] $Package"
        }

        $AllPackages += $Packages
    }

    $UniquePackages = @($AllPackages | Sort-Object -Unique)

    Write-Section "Summary"

    Write-Host "Selected profile : $Profile"
    Write-Host "Total packages   : $($AllPackages.Count)"
    Write-Host "Unique packages  : $($UniquePackages.Count)"
    Write-Host "Execution mode   : Simulation only" -ForegroundColor Green

    Write-Host ""
    Write-Host "No applications were installed or modified."
}

try {
    Write-Section "Windows Bootstrap v$BootstrapVersion"

    Test-Environment

    $SelectedProfiles = @(
        Get-SelectedProfiles -SelectedProfile $Profile
    )

    Show-InstallationPlan -SelectedProfiles $SelectedProfiles

    Write-Host ""
    Write-Host "Bootstrap simulation completed successfully." -ForegroundColor Green
}
catch {
    Write-Host ""
    Write-Host "Bootstrap failed: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}