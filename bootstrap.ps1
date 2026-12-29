#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap v0.2.0

.DESCRIPTION
    Validates Windows and WinGet, reads package manifests,
    previews installations, and optionally installs applications.

    Compatible with Windows PowerShell 5.1 and PowerShell 7.

.EXAMPLE
    .\bootstrap.ps1 -Profile Full

.EXAMPLE
    .\bootstrap.ps1 -Profile Essential -Install
#>

[CmdletBinding()]
param(
    [ValidateSet("Essential", "Development", "Optional", "Full")]
    [string]$Profile = "Essential",

    [switch]$Install
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$BootstrapVersion = "0.2.0"
$ProjectRoot = $PSScriptRoot

$ManifestNames = @{
    Essential   = "essential.json"
    Development = "development.json"
    Optional    = "optional.json"
}

$LogRoot = Join-Path $env:LOCALAPPDATA "WindowsBootstrap\Logs"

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

    $WinGetCommand = Get-Command winget -ErrorAction SilentlyContinue

    if (-not $WinGetCommand) {
        throw "WinGet was not found. Install or repair App Installer first."
    }

    Write-Host ""
    Write-Host "WinGet detected:" -ForegroundColor Green

    & winget --version

    if ($LASTEXITCODE -ne 0) {
        throw "WinGet did not execute successfully."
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

            if (-not $Source.Packages) {
                throw "Manifest source contains no packages: $ManifestPath"
            }

            foreach ($Package in $Source.Packages) {

                if ([string]::IsNullOrWhiteSpace($Package.PackageIdentifier)) {
                    throw "PackageIdentifier missing in $ManifestPath"
                }

                $Package.PackageIdentifier
            }
        }
    )

    return $Packages
}

function Get-InstallationPlan {
    param([string[]]$SelectedProfiles)

    Write-Section "Installation Plan"

    $Plan = @()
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

        $Plan += [PSCustomObject]@{
            Category     = $Selected
            ManifestPath = $ManifestPath
            Packages     = $Packages
        }

        $AllPackages += $Packages
    }

    $UniquePackages = @($AllPackages | Sort-Object -Unique)

    if ($UniquePackages.Count -ne $AllPackages.Count) {
        throw "Duplicate package identifiers detected across selected manifests."
    }

    Write-Section "Summary"

    Write-Host "Selected profile : $Profile"
    Write-Host "Total packages   : $($AllPackages.Count)"
    Write-Host "Unique packages  : $($UniquePackages.Count)"

    if ($Install) {
        Write-Host "Execution mode   : INSTALLATION REQUESTED" -ForegroundColor Yellow
    }
    else {
        Write-Host "Execution mode   : Simulation only" -ForegroundColor Green
    }

    return $Plan
}

function Invoke-PackageInstallation {
    param([object[]]$Plan)

    Write-Section "Installation Confirmation"

    Write-Host "The following categories will be processed:" -ForegroundColor Yellow

    foreach ($Item in $Plan) {
        Write-Host "  $($Item.Category)"
    }

    Write-Host ""
    Write-Host "WinGet may download software and modify Windows." -ForegroundColor Yellow
    Write-Host "Installed applications will not be upgraded."

    $Confirmation = Read-Host "Type INSTALL to continue"

    if ($Confirmation -cne "INSTALL") {
        Write-Host "Installation cancelled." -ForegroundColor Yellow
        return $false
    }

    Write-Section "Installing Applications"

    $Failures = @()

    foreach ($Item in $Plan) {

        Write-Host ""
        Write-Host "Installing category: $($Item.Category)" -ForegroundColor Cyan

        $Arguments = @(
            "import"
            "--import-file"
            $Item.ManifestPath
            "--no-upgrade"
            "--accept-package-agreements"
            "--accept-source-agreements"
        )

        & winget @Arguments

        $ExitCode = $LASTEXITCODE

        if ($ExitCode -eq 0) {
            Write-Host "Category completed: $($Item.Category)" -ForegroundColor Green
        }
        else {
            Write-Host "Category failed: $($Item.Category), exit code: $ExitCode" -ForegroundColor Red

            $Failures += [PSCustomObject]@{
                Category = $Item.Category
                ExitCode = $ExitCode
            }
        }
    }

    Write-Section "Installation Results"

    if ($Failures.Count -gt 0) {

        Write-Host "Some categories failed:" -ForegroundColor Red

        $Failures | Format-Table -AutoSize

        throw "$($Failures.Count) installation categories reported errors."
    }

    Write-Host "All selected categories completed successfully." -ForegroundColor Green

    return $true
}

function Start-BootstrapLogging {

    if (-not (Test-Path -LiteralPath $LogRoot)) {
        New-Item -ItemType Directory -Path $LogRoot -Force |
            Out-Null
    }

    $Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $LogFile = Join-Path $LogRoot "bootstrap-$Timestamp-$PID.log"

    Start-Transcript -Path $LogFile -NoClobber | Out-Null

    return $LogFile
}

$TranscriptStarted = $false
$ExitCode = 0

try {

    $LogFile = Start-BootstrapLogging
    $TranscriptStarted = $true

    Write-Section "Windows Bootstrap v$BootstrapVersion"

    Write-Host "Log file: $LogFile"

    Test-Environment

    $SelectedProfiles = @(
        Get-SelectedProfiles -SelectedProfile $Profile
    )

    $Plan = @(
        Get-InstallationPlan -SelectedProfiles $SelectedProfiles
    )

    if ($Install) {

        $Installed = Invoke-PackageInstallation -Plan $Plan

        if (-not $Installed) {
            Write-Host "No changes were requested."
        }
    }
    else {
        Write-Host ""
        Write-Host "Simulation completed. No applications were installed." -ForegroundColor Green
    }

    Write-Host ""
    Write-Host "Windows Bootstrap v$BootstrapVersion finished."
}
catch {

    Write-Host ""
    Write-Host "Bootstrap failed: $($_.Exception.Message)" -ForegroundColor Red

    $ExitCode = 1
}
finally {

    if ($TranscriptStarted) {
        Stop-Transcript | Out-Null
    }
}

exit $ExitCode