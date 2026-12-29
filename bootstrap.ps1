#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap v0.4.0

.DESCRIPTION
    Windows 11 workstation bootstrap.

    Features:
    - Windows and WinGet validation
    - Package manifest selection
    - Simulation by default
    - Optional WinGet installation
    - Hardware profile detection
    - Assisted driver configuration
    - OneDrive folder validation
    - Local execution logs

    Compatible with Windows PowerShell 5.1 and PowerShell 7.
#>

[CmdletBinding()]
param(
    [ValidateSet("Essential", "Development", "Optional", "Full")]
    [string]$Profile = "Essential",

    [switch]$Install
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$BootstrapVersion = "0.4.0"
$ProjectRoot = $PSScriptRoot

$ManifestNames = @{
    Essential   = "essential.json"
    Development = "development.json"
    Optional    = "optional.json"
}

$LogRoot = Join-Path $env:LOCALAPPDATA "WindowsBootstrap\Logs"

$DriverScript = Join-Path $ProjectRoot "scripts\setup-drivers.ps1"
$OneDriveScript = Join-Path $ProjectRoot "scripts\setup-onedrive.ps1"

$StageResults = @()

function Write-Section {
    param([string]$Title)

    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host " $Title" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
}

function Add-StageResult {
    param(
        [string]$Stage,
        [string]$Status,
        [string]$Details
    )

    $script:StageResults += [PSCustomObject]@{
        Stage   = $Stage
        Status  = $Status
        Details = $Details
    }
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
        throw "WinGet did not execute successfully."
    }

    Add-StageResult -Stage "Environment" -Status "Completed" `
        -Details "Windows and WinGet detected"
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
        throw "Duplicate package identifiers detected."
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

function Invoke-PackageCategory {
    param([object]$Item)

    Write-Host ""
    Write-Host "Processing category: $($Item.Category)" -ForegroundColor Cyan

    if (-not $Install) {

        Write-Host "[SIMULATION] No packages installed." -ForegroundColor Green

        Add-StageResult -Stage $Item.Category -Status "Simulated" `
            -Details "$($Item.Packages.Count) packages"

        return
    }

    $Arguments = @(
        "import"
        "--import-file"
        $Item.ManifestPath
        "--no-upgrade"
        "--accept-package-agreements"
        "--accept-source-agreements"
    )

    & winget @Arguments

    $WingetExitCode = $LASTEXITCODE

    if ($WingetExitCode -ne 0) {

        Add-StageResult -Stage $Item.Category -Status "Failed" `
            -Details "WinGet exit code: $WingetExitCode"

        throw "WinGet failed for category $($Item.Category): $WingetExitCode"
    }

    Write-Host "Category completed: $($Item.Category)" -ForegroundColor Green

    Add-StageResult -Stage $Item.Category -Status "Completed" `
        -Details "WinGet completed successfully"
}

function Invoke-DriverStage {

    Write-Section "Driver Configuration"

    if (-not (Test-Path -LiteralPath $DriverScript -PathType Leaf)) {
        throw "Driver setup script not found: $DriverScript"
    }

    if (-not $Install) {

        Write-Host "Running driver detection in simulation mode."

        & $DriverScript

        if ($LASTEXITCODE -ne 0) {
            Add-StageResult -Stage "Drivers" -Status "Failed" `
                -Details "Driver simulation returned an error"

            throw "Driver simulation failed."
        }

        Add-StageResult -Stage "Drivers" -Status "Simulated" `
            -Details "Hardware detection only"

        return
    }

    Write-Host "Driver configuration is optional."
    Write-Host "BIOS and firmware updates are not automated."

    $Answer = Read-Host "Configure drivers for this computer? [S/N]"

    if ($Answer -notmatch '^[Ss]$') {

        Write-Host "Driver configuration skipped."

        Add-StageResult -Stage "Drivers" -Status "Skipped" `
            -Details "User declined"

        return
    }

    & $DriverScript -Install

    $DriverExitCode = $LASTEXITCODE

    if ($DriverExitCode -ne 0) {

        Add-StageResult -Stage "Drivers" -Status "Failed" `
            -Details "Driver setup exit code: $DriverExitCode"

        throw "Driver setup failed."
    }

    Add-StageResult -Stage "Drivers" -Status "Assisted" `
        -Details "Manual driver review required"
}

function Invoke-OneDriveStage {

    Write-Section "OneDrive Configuration"

    if (-not (Test-Path -LiteralPath $OneDriveScript -PathType Leaf)) {
        throw "OneDrive setup script not found: $OneDriveScript"
    }

    $Arguments = @()

    if ($Install) {

        Write-Host ""
        Write-Host "OneDrive configuration is optional."
        Write-Host "The setup can prepare C:\mnt if necessary."
        Write-Host "It will not move files or modify the registry."

        $Answer = Read-Host "Prepare OneDrive directory? [S/N]"

        if ($Answer -match '^[Ss]$') {
            $Arguments += "-Prepare"
        }
        else {
            Write-Host "Directory preparation skipped."
        }
    }
    else {
        Write-Host "Simulation mode: validating existing OneDrive configuration."
    }

    & $OneDriveScript @Arguments

    $OneDriveExitCode = $LASTEXITCODE

    switch ($OneDriveExitCode) {

        0 {
            Add-StageResult `
                -Stage "OneDrive" `
                -Status "Validated" `
                -Details "Folder locations match expected configuration"
        }

        2 {
            Add-StageResult `
                -Stage "OneDrive" `
                -Status "Attention" `
                -Details "Manual OneDrive configuration required"

            Write-Host ""
            Write-Host "OneDrive requires manual configuration." `
                -ForegroundColor Yellow
        }

        default {
            Add-StageResult `
                -Stage "OneDrive" `
                -Status "Failed" `
                -Details "Setup exit code: $OneDriveExitCode"

            throw "OneDrive setup failed with exit code $OneDriveExitCode"
        }
    }
}

function Show-FinalSummary {

    Write-Section "Bootstrap Execution Summary"

    $StageResults |
        Format-Table Stage, Status, Details -AutoSize

    Write-Host ""
    Write-Host "Bootstrap version: $BootstrapVersion"

    if ($Install) {
        Write-Host "Mode: Installation requested"
    }
    else {
        Write-Host "Mode: Simulation"
    }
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

    $Proceed = $true

    if ($Install) {

        Write-Section "Installation Confirmation"

        Write-Host "WinGet may download software and modify Windows."
        Write-Host "Existing applications will not be upgraded."

        $Confirmation = Read-Host "Type INSTALL to continue"

        if ($Confirmation -cne "INSTALL") {
            $Proceed = $false

            Write-Host "Installation cancelled." -ForegroundColor Yellow

            Add-StageResult -Stage "Installation" -Status "Skipped" `
                -Details "User cancelled"
        }
    }

    if ($Proceed) {

        # Stage 1: Essential applications
        foreach ($Item in $Plan) {
            if ($Item.Category -eq "Essential") {
                Invoke-PackageCategory -Item $Item
            }
        }

        # Stage 2: Hardware drivers
        Invoke-DriverStage

        # Stage 3: Remaining applications
        foreach ($Item in $Plan) {
            if ($Item.Category -ne "Essential") {
                Invoke-PackageCategory -Item $Item
            }
        }

        # Stage 4: OneDrive validation
        Invoke-OneDriveStage
    }

    Show-FinalSummary

    Write-Host ""
    Write-Host "Windows Bootstrap v$BootstrapVersion finished."
}
catch {

    Write-Host ""
    Write-Host "Bootstrap failed: $($_.Exception.Message)" -ForegroundColor Red

    if ($StageResults.Count -gt 0) {
        Show-FinalSummary
    }

    $ExitCode = 1
}
finally {

    if ($TranscriptStarted) {
        Stop-Transcript | Out-Null
    }
}

exit $ExitCode