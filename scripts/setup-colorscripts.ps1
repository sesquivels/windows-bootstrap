#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap - PS-ColorScripts Setup v0.4

.DESCRIPTION
    Manages PS-ColorScripts for PowerShell 7.

    Compatible with Windows PowerShell 5.1 and PowerShell 7.
    Simulation by default.
    Installation requires -Install and confirmation.
#>

[CmdletBinding()]
param(
    [switch]$Install
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepositoryUrl = "https://gitlab.com/sesquivels/shell-color-scripts.git"
$RepositoryName = "shell-color-scripts"

$CheckoutRoot = Join-Path $env:LOCALAPPDATA "WindowsBootstrap\Sources"
$RepositoryPath = Join-Path $CheckoutRoot $RepositoryName

function Write-Section {
    param([string]$Title)

    Write-Host ""
    Write-Host "==============================================" -ForegroundColor Cyan
    Write-Host " $Title" -ForegroundColor Cyan
    Write-Host "==============================================" -ForegroundColor Cyan
}

function Test-Dependency {
    param([string]$CommandName)

    $Command = Get-Command $CommandName -ErrorAction SilentlyContinue

    if (-not $Command) {
        throw "Required command not found: $CommandName"
    }

    Write-Host "[OK] $CommandName" -ForegroundColor Green

    return $Command.Source
}

function Get-PSColorScriptsStatus {
    param([string]$PowerShellExecutable)

    $DetectionScript = @'
$Module = Get-Module -ListAvailable -Name PS-ColorScripts |
    Sort-Object Version -Descending |
    Select-Object -First 1

if ($Module) {
    Write-Output "INSTALLED"
    Write-Output $Module.Version.ToString()
    Write-Output $Module.ModuleBase
}
else {
    Write-Output "MISSING"
}
'@

    $EncodedCommand = [Convert]::ToBase64String(
        [Text.Encoding]::Unicode.GetBytes($DetectionScript)
    )

    $Result = @(
        & $PowerShellExecutable `
            -NoProfile `
            -NonInteractive `
            -EncodedCommand $EncodedCommand
    )

    if ($LASTEXITCODE -ne 0) {
        throw "PowerShell 7 module detection failed."
    }

    if ($Result.Count -eq 0) {
        throw "PowerShell 7 returned no module detection results."
    }

    if ($Result[0] -eq "INSTALLED") {

        if ($Result.Count -lt 3) {
            throw "Incomplete module detection results."
        }

        return [PSCustomObject]@{
            Installed = $true
            Version   = $Result[1]
            Path      = $Result[2]
        }
    }

    if ($Result[0] -eq "MISSING") {
        return [PSCustomObject]@{
            Installed = $false
            Version   = $null
            Path      = $null
        }
    }

    throw "Unexpected module detection response: $($Result[0])"
}

try {
    Write-Section "Windows Bootstrap - PS-ColorScripts v0.4"

    $GitExecutable = Test-Dependency -CommandName "git"
    $PwshExecutable = Test-Dependency -CommandName "pwsh.exe"

    Write-Host "Bootstrap PowerShell: $($PSVersionTable.PSVersion)"
    Write-Host "Target PowerShell   : 7"
    Write-Host "Repository          : $RepositoryUrl"
    Write-Host "Checkout            : $RepositoryPath"

    Write-Section "PowerShell 7 Module Detection"

    $ModuleStatus = Get-PSColorScriptsStatus `
        -PowerShellExecutable $PwshExecutable

    if ($ModuleStatus.Installed) {
        Write-Host "[INSTALLED] PS-ColorScripts" -ForegroundColor Green
        Write-Host "Version: $($ModuleStatus.Version)"
        Write-Host "Path: $($ModuleStatus.Path)"
    }
    else {
        Write-Host "[MISSING] PS-ColorScripts" -ForegroundColor Yellow
    }

    if (-not $Install) {
        Write-Section "Simulation"

        Write-Host "[PLAN] Clone repository if missing."
        Write-Host "[PLAN] Run original installer using PowerShell 7."
        Write-Host "[PLAN] Execute installer -WhatIf."
        Write-Host "[PLAN] Request installation confirmation."
        Write-Host "[PLAN] Install PS-ColorScripts for PowerShell 7."
        Write-Host "[PLAN] Verify module using PowerShell 7."

        Write-Host ""
        Write-Host "No changes were made." -ForegroundColor Green
        exit 0
    }

    Write-Section "Repository Preparation"

    if (-not (Test-Path -LiteralPath $CheckoutRoot)) {
        New-Item -ItemType Directory `
            -Path $CheckoutRoot `
            -Force | Out-Null
    }

    if (-not (Test-Path -LiteralPath $RepositoryPath)) {

        Write-Host "Cloning repository..."

        & $GitExecutable clone $RepositoryUrl $RepositoryPath

        if ($LASTEXITCODE -ne 0) {
            throw "Git clone failed."
        }
    }
    else {
        Write-Host "[EXISTS] Repository directory."
        Write-Host "Existing checkout will not be modified."
    }

    $InstallerPath = Join-Path $RepositoryPath "Install-PSColorScripts.ps1"

    if (-not (Test-Path -LiteralPath $InstallerPath -PathType Leaf)) {
        throw "Installer not found: $InstallerPath"
    }

    Write-Section "Installer Simulation"

    & $PwshExecutable `
        -NoProfile `
        -ExecutionPolicy Bypass `
        -File $InstallerPath `
        -Action Install `
        -WhatIf

    if ($LASTEXITCODE -ne 0) {
        throw "Installer simulation failed."
    }

    Write-Section "Installation Confirmation"

    $Answer = Read-Host "Install PS-ColorScripts for PowerShell 7? [S/N]"

    if ($Answer -notmatch '^[Ss]$') {
        Write-Host "Installation cancelled."
        exit 0
    }

    Write-Section "Installing PS-ColorScripts"

    & $PwshExecutable `
        -NoProfile `
        -ExecutionPolicy Bypass `
        -File $InstallerPath `
        -Action Install

    if ($LASTEXITCODE -ne 0) {
        throw "Installer execution failed."
    }

    Write-Section "Installation Verification"

    $ModuleStatus = Get-PSColorScriptsStatus `
        -PowerShellExecutable $PwshExecutable

    if (-not $ModuleStatus.Installed) {
        throw "PS-ColorScripts was not detected after installation."
    }

    Write-Host "[OK] PS-ColorScripts installed." -ForegroundColor Green
    Write-Host "Version: $($ModuleStatus.Version)"
    Write-Host "Path: $($ModuleStatus.Path)"
}
catch {
    Write-Host ""
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}