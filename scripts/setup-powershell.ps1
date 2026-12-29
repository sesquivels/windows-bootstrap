#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap - PowerShell Profile Setup v0.4

.DESCRIPTION
    Installs a reusable PowerShell 7 profile template.

    Compatible with Windows PowerShell 5.1 and PowerShell 7.

    Simulation by default.
    Installation requires -Install and confirmation.

    TestMode uses an isolated directory under TEMP.

    Existing profiles are backed up and verified before
    replacement.
#>

[CmdletBinding()]
param(
    [switch]$Install,
    [switch]$TestMode
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot

$TemplatePath = Join-Path $ProjectRoot `
    "profiles\Microsoft.PowerShell_profile.ps1"

$ProductionBackupRoot = "C:\mnt\oneDrive\DOM\Backups\PowerShellProfile"

function Write-Section {
    param([string]$Title)

    Write-Host ""
    Write-Host "==============================================" -ForegroundColor Cyan
    Write-Host " $Title" -ForegroundColor Cyan
    Write-Host "==============================================" -ForegroundColor Cyan
}

function Get-PowerShell7ProfilePath {

    $Pwsh = Get-Command pwsh.exe -ErrorAction SilentlyContinue

    if (-not $Pwsh) {
        throw "PowerShell 7 was not found."
    }

    $ProfilePath = & $Pwsh.Source `
        -NoProfile `
        -NonInteractive `
        -Command '$PROFILE.CurrentUserCurrentHost'

    if ($LASTEXITCODE -ne 0) {
        throw "Unable to resolve PowerShell 7 profile path."
    }

    if ([string]::IsNullOrWhiteSpace($ProfilePath)) {
        throw "PowerShell 7 returned an empty profile path."
    }

    return $ProfilePath.Trim()
}

function Test-ProfileSyntax {
    param([string]$Path)

    $Tokens = $null
    $ParseErrors = $null

    [System.Management.Automation.Language.Parser]::ParseFile(
        $Path,
        [ref]$Tokens,
        [ref]$ParseErrors
    ) | Out-Null

    if ($ParseErrors.Count -gt 0) {
        throw "Profile template contains syntax errors."
    }

    Write-Host "[OK] Template syntax valid" -ForegroundColor Green
}

function Get-FileHashValue {
    param([string]$Path)

    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}

try {

    Write-Section "Windows Bootstrap - PowerShell Profile v0.4"

    if (-not (Test-Path -LiteralPath $TemplatePath -PathType Leaf)) {
        throw "Profile template not found: $TemplatePath"
    }

    Test-ProfileSyntax -Path $TemplatePath

    # --------------------------------------------------------
    # Resolve target and backup paths
    # --------------------------------------------------------

    if ($TestMode) {

        $TestRoot = Join-Path $env:TEMP "WindowsBootstrap-ProfileTest"

        $TargetPath = Join-Path $TestRoot `
            "Microsoft.PowerShell_profile.ps1"

        $BackupRoot = Join-Path $TestRoot "Backups"

        Write-Host "[TEST MODE] Using isolated profile path." `
            -ForegroundColor Yellow
    }
    else {

        $TargetPath = Get-PowerShell7ProfilePath
        $BackupRoot = $ProductionBackupRoot
    }

    Write-Host "Template : $TemplatePath"
    Write-Host "Target   : $TargetPath"
    Write-Host "Backup   : $BackupRoot"

    # --------------------------------------------------------
    # Detect current profile
    # --------------------------------------------------------

    Write-Section "Profile Detection"

    $TargetExists = Test-Path -LiteralPath $TargetPath -PathType Leaf

    if ($TargetExists) {

        Write-Host "[EXISTS] PowerShell 7 profile" -ForegroundColor Green

        $TemplateHash = Get-FileHashValue -Path $TemplatePath
        $TargetHash = Get-FileHashValue -Path $TargetPath

        if ($TemplateHash -eq $TargetHash) {
            Write-Host "[OK] Profile already matches template." `
                -ForegroundColor Green
            exit 0
        }

        Write-Host "[DIFFERENT] Existing profile differs from template." `
            -ForegroundColor Yellow
    }
    else {
        Write-Host "[MISSING] PowerShell 7 profile" -ForegroundColor Yellow
    }

    # --------------------------------------------------------
    # Simulation
    # --------------------------------------------------------

    if (-not $Install) {

        Write-Section "Simulation"

        if ($TargetExists) {
            Write-Host "[PLAN] Back up existing profile."
            Write-Host "[PLAN] Verify backup SHA256."
            Write-Host "[PLAN] Replace profile with template."
        }
        else {
            Write-Host "[PLAN] Create profile directory if necessary."
            Write-Host "[PLAN] Install profile template."
        }

        Write-Host "[PLAN] Verify installed profile SHA256."

        Write-Host ""
        Write-Host "No changes were made." -ForegroundColor Green

        exit 0
    }

    # --------------------------------------------------------
    # Confirmation
    # --------------------------------------------------------

    Write-Section "Installation Confirmation"

    Write-Host "Target: $TargetPath"

    if ($TargetExists) {
        Write-Host "An existing profile will be replaced." `
            -ForegroundColor Yellow
    }

    $Answer = Read-Host "Install PowerShell profile template? [S/N]"

    if ($Answer -notmatch '^[Ss]$') {
        Write-Host "Installation cancelled."
        exit 0
    }

    # --------------------------------------------------------
    # Prepare target directory
    # --------------------------------------------------------

    $TargetDirectory = Split-Path -Parent $TargetPath

    if (-not (Test-Path -LiteralPath $TargetDirectory -PathType Container)) {

        New-Item -ItemType Directory `
            -Path $TargetDirectory `
            -Force | Out-Null
    }

    # --------------------------------------------------------
    # Backup existing profile
    # --------------------------------------------------------

    if ($TargetExists) {

        Write-Section "Profile Backup"

        if (-not (Test-Path -LiteralPath $BackupRoot -PathType Container)) {

            if ($TestMode) {

                New-Item -ItemType Directory `
                    -Path $BackupRoot `
                    -Force | Out-Null
            }
            else {
                throw "Backup directory not found: $BackupRoot"
            }
        }

        $Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"

        $BackupName = "Microsoft.PowerShell_profile-$Timestamp-$([guid]::NewGuid().ToString('N')).ps1"

        $BackupPath = Join-Path $BackupRoot $BackupName

        $OriginalHash = Get-FileHashValue -Path $TargetPath

        Copy-Item -LiteralPath $TargetPath `
            -Destination $BackupPath `
            -ErrorAction Stop

        $BackupHash = Get-FileHashValue -Path $BackupPath

        if ($OriginalHash -ne $BackupHash) {
            throw "Backup verification failed. Profile will not be replaced."
        }

        Write-Host "[OK] Backup created and verified" `
            -ForegroundColor Green

        Write-Host "Backup: $BackupPath"
    }

    # --------------------------------------------------------
    # Install profile template
    # --------------------------------------------------------

    Write-Section "Profile Installation"

    Copy-Item -LiteralPath $TemplatePath `
        -Destination $TargetPath `
        -Force `
        -ErrorAction Stop

    $InstalledHash = Get-FileHashValue -Path $TargetPath
    $TemplateHash = Get-FileHashValue -Path $TemplatePath

    if ($InstalledHash -ne $TemplateHash) {
        throw "Installed profile hash does not match template."
    }

    Write-Host "[OK] PowerShell 7 profile installed." `
        -ForegroundColor Green

    Write-Host "Target: $TargetPath"
}
catch {

    Write-Host ""
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red

    exit 1
}