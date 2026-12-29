#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap - Driver Setup v0.3

.DESCRIPTION
    Detects the computer model and selects a compatible
    driver profile.

    Lenovo ThinkPad T490 support:
    - Hardware identification
    - Lenovo Vantage detection
    - Assisted driver installation

    BIOS and firmware updates are not automated.
#>

[CmdletBinding()]
param(
    [switch]$Install
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$ProfilesRoot = Join-Path $ProjectRoot "drivers\profiles"

function Write-Section {
    param([string]$Title)

    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host " $Title" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
}

function Get-HardwareInformation {

    $Computer = Get-CimInstance Win32_ComputerSystem
    $Product = Get-CimInstance Win32_ComputerSystemProduct

    return [PSCustomObject]@{
        Manufacturer = $Computer.Manufacturer
        Model        = $Computer.Model
        ProductName  = $Product.Name
        Version      = $Product.Version
    }
}

function Get-CompatibleDriverProfile {
    param([object]$Hardware)

    $ProfileFiles = Get-ChildItem `
        -LiteralPath $ProfilesRoot `
        -Filter "*.json" `
        -File

    foreach ($File in $ProfileFiles) {

        $Profile = Get-Content $File.FullName -Raw |
            ConvertFrom-Json

        if ($Hardware.Manufacturer -ne $Profile.Manufacturer) {
            continue
        }

        foreach ($MachineType in $Profile.MachineTypes) {

            if ($Hardware.Model.StartsWith($MachineType)) {
                return $Profile
            }
        }
    }

    return $null
}

function Test-LenovoVantage {

    Write-Section "Lenovo Vantage Detection"

    $Vantage = Get-AppxPackage -Name "E046963F.LenovoCompanion" `
        -ErrorAction SilentlyContinue

    $Service = Get-Service -Name "LenovoVantageService" `
        -ErrorAction SilentlyContinue

    if ($Vantage) {
        Write-Host "[OK] Lenovo Vantage installed" -ForegroundColor Green
        Write-Host "Version: $($Vantage.Version)"
    }
    else {
        Write-Host "[MISSING] Lenovo Vantage" -ForegroundColor Yellow
    }

    if ($Service) {
        Write-Host "Service: $($Service.Name)"
        Write-Host "Status : $($Service.Status)"
    }
    else {
        Write-Host "[MISSING] Lenovo Vantage Service" -ForegroundColor Yellow
    }

    return [PSCustomObject]@{
        VantageInstalled = [bool]$Vantage
        ServiceInstalled = [bool]$Service
    }
}

try {

    Write-Section "Windows Bootstrap - Driver Setup v0.3"

    $Hardware = Get-HardwareInformation

    Write-Host "Manufacturer : $($Hardware.Manufacturer)"
    Write-Host "Model        : $($Hardware.Model)"
    Write-Host "Product      : $($Hardware.ProductName)"
    Write-Host "Version      : $($Hardware.Version)"

    Write-Section "Driver Profile Detection"

    $Profile = Get-CompatibleDriverProfile -Hardware $Hardware

    if (-not $Profile) {
        Write-Host "No compatible driver profile found." -ForegroundColor Yellow
        Write-Host "No changes were made."
        exit 0
    }

    Write-Host "[OK] Compatible profile found" -ForegroundColor Green
    Write-Host "Profile: $($Profile.ProfileName)"
    Write-Host "Method : $($Profile.UpdateMethod)"

    if ($Profile.UpdateMethod -ne "LenovoVantage") {
        throw "Unsupported driver update method."
    }

    $VantageStatus = Test-LenovoVantage

    Write-Section "Driver Installation"

    if (-not $Install) {
        Write-Host "Simulation mode." -ForegroundColor Green
        Write-Host "No driver installation was requested."
        exit 0
    }

    if (-not $VantageStatus.VantageInstalled) {
        Write-Host "Lenovo Vantage must be installed first." -ForegroundColor Yellow
        Write-Host "Automatic installation is not implemented yet."
        exit 1
    }

    if (-not $VantageStatus.ServiceInstalled) {
        Write-Host "Lenovo Vantage Service was not detected." -ForegroundColor Yellow
        Write-Host "Driver installation cannot continue."
        exit 1
    }

    $Confirmation = Read-Host "Open Lenovo Vantage and check for driver updates? [S/N]"

    if ($Confirmation -ne "S") {
        Write-Host "Driver setup cancelled."
        exit 0
    }

    Write-Host ""
    Write-Host "Open Lenovo Vantage from the Start menu."
    Write-Host "Navigate to System Update."
    Write-Host "Check for available updates."
    Write-Host ""
    Write-Host "Review driver updates before installing."
    Write-Host "Do not select BIOS or firmware updates automatically." -ForegroundColor Yellow

    Write-Host ""
    Write-Host "Driver setup requires manual completion." -ForegroundColor Cyan
    Write-Host "No drivers were installed by this script."
}
catch {
    Write-Host ""
    Write-Host "Driver setup failed: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
