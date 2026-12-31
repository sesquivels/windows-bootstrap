#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap v0.5.3

.DESCRIPTION
    Modular Windows 11 workstation bootstrap.

    Features:
    - Windows and WinGet validation
    - Windows Update diagnostics
    - Package manifest selection
    - Simulation by default
    - Optional WinGet installation
    - Hardware driver profiles
    - Assisted driver configuration
    - OneDrive validation and preparation
    - Google Drive read-only validation
    - PS-ColorScripts setup
    - PowerShell 7 profile restoration
    - Execution logs
    - Stage summary

    Compatible with:
    - Windows PowerShell 5.1
    - PowerShell 7

.NOTES
    Installation requires -Install and confirmation.

    Windows Update is diagnostic only.
    BIOS and firmware are not automatically updated.
    OneDrive files are not automatically moved.
    Google Drive configuration is read-only.

    Existing PowerShell profiles require confirmation
    and verified backups before replacement.
#>

[CmdletBinding()]
param(
    [ValidateSet(
        "Essential",
        "Development",
        "Optional",
        "Full"
    )]
    [string]$Profile = "Essential",

    [switch]$Install,

    [switch]$TestFonts,

    [switch]$TestTerminal,

    [string]$TestRoot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ============================================================
# CONFIGURATION
# ============================================================

$BootstrapVersion = "0.5.3"
$ProjectRoot = $PSScriptRoot

$ManifestNames = @{
    Essential = "essential.json"
    Development = "development.json"
    Optional = "optional.json"
}

$LogRoot = Join-Path $env:LOCALAPPDATA "WindowsBootstrap\Logs"

$AuthorizedRebootFingerprints = @{}

$WindowsUpdateScript = Join-Path $ProjectRoot `
    "scripts\test-windows-update.ps1"

$PendingRebootScript = Join-Path $ProjectRoot `
    "scripts\test-pending-reboot.ps1"

$DriverScript = Join-Path $ProjectRoot `
    "scripts\setup-drivers.ps1"

$OneDriveScript = Join-Path $ProjectRoot `
    "scripts\setup-onedrive.ps1"

$GoogleDriveScript = Join-Path $ProjectRoot `
    "scripts\setup-googledrive.ps1"

$ColorScriptsScript = Join-Path $ProjectRoot `
    "scripts\setup-colorscripts.ps1"

$PowerShellScript = Join-Path $ProjectRoot `
    "scripts\setup-powershell.ps1"

$FontsScript = Join-Path $ProjectRoot `
    "scripts\setup-fonts.ps1"

$TerminalScript = Join-Path $ProjectRoot `
    "scripts\setup-terminal.ps1"

$GetFontsScript = Join-Path $ProjectRoot `
    "scripts\get-fonts.ps1"

$StageResults = @()

$ValidStageStatuses = @(
    'Pending',
    'Running',
    'Completed',
    'Validated',
    'Simulated',
    'Assisted',
    'Attention',
    'Skipped',
    'Failed',
    'RebootRequired'
)

$BlockingStatuses = @(
    'Failed',
    'RebootRequired'
)

$OneDriveReady = $false
$GoogleDriveReady = $false
$WindowsUpdateReady = $false

# ============================================================
# OUTPUT HELPERS
# ============================================================

function Add-StageResult {
    param(
        [Parameter(Mandatory)]
        [string]$Stage,

        [Parameter(Mandatory)]
        [string]$Status,

        [string]$Details = ''
    )

    if ($Status -cnotin $ValidStageStatuses) {
        throw "Invalid stage status '$Status' for '$Stage'."
    }

    $script:StageResults += [PSCustomObject]@{
        Stage   = $Stage
        Status  = $Status
        Details = $Details
    }
}

function Test-StagePolicy {
    param(
        [Parameter(Mandatory)]
        [string]$Stage,

        [Parameter(Mandatory)]
        [string[]]$AllowedStatuses
    )

    $Result = @(
        $script:StageResults |
            Where-Object { $_.Stage -eq $Stage }
    ) | Select-Object -Last 1

    if ($null -eq $Result) {
        Write-Host "[BLOCKED] Stage '$Stage' has no result." `
            -ForegroundColor Yellow

        return $false
    }

    if ($Result.Status -notin $AllowedStatuses) {
        Write-Host "[BLOCKED] Stage '$Stage': $($Result.Status)" `
            -ForegroundColor Yellow

        return $false
    }

    return $true
}

function Write-Section {
    param([string]$Title)

    Write-Host ""
    Write-Host "==================================================" `
        -ForegroundColor Cyan

    Write-Host " $Title" -ForegroundColor Cyan

    Write-Host "==================================================" `
        -ForegroundColor Cyan
}


# ============================================================
# ENVIRONMENT VALIDATION
# ============================================================

function Test-Environment {

    Write-Section "Environment"

    Write-Host "Bootstrap version : $BootstrapVersion"
    Write-Host "PowerShell : $($PSVersionTable.PSVersion)"
    Write-Host "Edition : $($PSVersionTable.PSEdition)"
    Write-Host "Operating system : $([Environment]::OSVersion.VersionString)"
    Write-Host "Project directory : $ProjectRoot"

    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
        throw "Windows Bootstrap requires Windows."
    }

    $Winget = Get-Command winget -ErrorAction SilentlyContinue

    if (-not $Winget) {
        throw "WinGet was not found. Install or repair App Installer first."
    }

    Write-Host ""
    Write-Host "WinGet detected:" -ForegroundColor Green

    & winget --version

    if ($LASTEXITCODE -ne 0) {
        throw "WinGet did not execute successfully."
    }

    Add-StageResult `
        -Stage "Environment" `
        -Status "Completed" `
        -Details "Windows and WinGet detected"
}

# ============================================================
# WINDOWS UPDATE VALIDATION
# ============================================================

function Invoke-WindowsUpdateStage {

    Write-Section "Windows Update Validation"

    if (-not (Test-Path -LiteralPath $WindowsUpdateScript -PathType Leaf)) {
        throw "Windows Update diagnostic not found: $WindowsUpdateScript"
    }

    Write-Host "Running read-only Windows Update diagnostic."

    & $WindowsUpdateScript

    $UpdateExitCode = $LASTEXITCODE

    switch ($UpdateExitCode) {

        0 {
            $script:WindowsUpdateReady = $true

            Add-StageResult `
                -Stage "Windows Update" `
                -Status "Validated" `
                -Details "No pending updates detected"

            Write-Host "[OK] Windows Update validation completed." `
                -ForegroundColor Green
        }

        2 {
            $script:WindowsUpdateReady = $false

            Add-StageResult `
                -Stage "Windows Update" `
                -Status "Attention" `
                -Details "Software updates available"

            Write-Host "[ATTENTION] Windows updates are available." `
                -ForegroundColor Yellow
        }

        3 {
            $script:WindowsUpdateReady = $false

            Add-StageResult `
                -Stage "Windows Update" `
                -Status "RebootRequired" `
                -Details "Pending reboot detected"

            Write-Host "[REBOOT REQUIRED] Restart Windows before installation." `
                -ForegroundColor Yellow
        }

        default {
            $script:WindowsUpdateReady = $false

            Add-StageResult `
                -Stage "Windows Update" `
                -Status "Failed" `
                -Details "Diagnostic exit code: $UpdateExitCode"

            throw "Windows Update diagnostic failed with exit code $UpdateExitCode"
        }
    }
}

# ============================================================
# INSTALLATION REBOOT GUARD
# ============================================================

# ============================================================
# INSTALLATION PREREQUISITE GUARD
# ============================================================

# ============================================================
# INSTALLATION PREREQUISITE GUARD
# ============================================================

function Assert-InstallationReady {
    param(
        [Parameter(Mandatory)]
        [string]$BeforeStage
    )

    if (-not $Install) {
        return
    }

    Write-Section "Installation Prerequisite Check"

    Write-Host "Checking pending reboot before: $BeforeStage"

    if (-not (Test-Path -LiteralPath $PendingRebootScript -PathType Leaf)) {

        Add-StageResult `
            -Stage "Prerequisite Check" `
            -Status "Failed" `
            -Details "Pending reboot diagnostic missing"

        throw "Pending reboot diagnostic not found: $PendingRebootScript"
    }

    # --------------------------------------------------------
    # Structured diagnostic
    # --------------------------------------------------------

    $DiagnosticOutput = & $PendingRebootScript -Json

    $DiagnosticExitCode = $LASTEXITCODE

    try {
        $Diagnostic = $DiagnosticOutput |
            ConvertFrom-Json -ErrorAction Stop
    }
    catch {

        Add-StageResult `
            -Stage "Prerequisite Check" `
            -Status "Failed" `
            -Details "Invalid diagnostic JSON"

        throw "Pending reboot diagnostic returned invalid JSON."
    }

    if ($null -eq $Diagnostic -or
        $null -eq $Diagnostic.ExitCode -or
        $null -eq $Diagnostic.Status) {

        Add-StageResult `
            -Stage "Prerequisite Check" `
            -Status "Failed" `
            -Details "Incomplete diagnostic response"

        throw "Pending reboot diagnostic returned incomplete data."
    }

    if ($Diagnostic.ExitCode -ne $DiagnosticExitCode) {

        Add-StageResult `
            -Stage "Prerequisite Check" `
            -Status "Failed" `
            -Details "Diagnostic exit code mismatch"

        throw "Pending reboot diagnostic exit code mismatch."
    }

    # --------------------------------------------------------
    # Decision policy
    # --------------------------------------------------------

    switch ($DiagnosticExitCode) {

        0 {
            if ($Diagnostic.Status -ne 'Validated') {
                throw "Unexpected diagnostic status for exit code 0."
            }

            Write-Host "[OK] No pending reboot indicators." `
                -ForegroundColor Green

            return
        }

        2 {
            if ($Diagnostic.Status -ne 'Attention') {
                throw "Unexpected diagnostic status for exit code 2."
            }

            $Fingerprint = [string]$Diagnostic.Fingerprint

            if ($Fingerprint -cnotmatch '^[A-Fa-f0-9]{64}$') {

                Add-StageResult `
                    -Stage "Prerequisite Check" `
                    -Status "Failed" `
                    -Details "Missing or invalid fingerprint"

                throw "Attention requires a valid SHA256 fingerprint."
            }

            # ------------------------------------------------
            # Already authorized during this execution
            # ------------------------------------------------

            if ($script:AuthorizedRebootFingerprints.ContainsKey(
                $Fingerprint
            )) {

                Write-Host "[AUTHORIZED] Pending operations unchanged." `
                    -ForegroundColor Green

                Write-Host "Previous authorization reused."

                return
            }

            # ------------------------------------------------
            # New fingerprint requires confirmation
            # ------------------------------------------------

            Write-Host ""
            Write-Host "[ATTENTION] Pending file operations detected." `
                -ForegroundColor Yellow

            Write-Host "Operations: $($Diagnostic.PendingOperations)"
            Write-Host "A new pending-operation state requires authorization."
            Write-Host ""

            $Confirmation = Read-Host "Type CONTINUE to proceed"

            if ($Confirmation -cne "CONTINUE") {

                Add-StageResult `
                    -Stage "Prerequisite Check" `
                    -Status "Attention" `
                    -Details "User declined continuation before $BeforeStage"

                throw "Installation stopped by user before $BeforeStage."
            }

            # Authorization exists only in memory.

            $script:AuthorizedRebootFingerprints[$Fingerprint] = $true

            Add-StageResult `
                -Stage "Prerequisite Check" `
                -Status "Attention" `
                -Details "New pending-operation fingerprint authorized"

            Write-Host "[CONFIRMED] Authorization recorded for this execution." `
                -ForegroundColor Green

            return
        }

        3 {
            if ($Diagnostic.Status -ne 'RebootRequired') {
                throw "Unexpected diagnostic status for exit code 3."
            }

            Add-StageResult `
                -Stage "Prerequisite Check" `
                -Status "RebootRequired" `
                -Details "Restart required before $BeforeStage"

            Write-Host ""
            Write-Host "[REBOOT REQUIRED]" `
                -ForegroundColor Yellow

            Write-Host "Restart Windows manually."
            Write-Host "Run Windows Bootstrap again after restarting."

            throw "Installation stopped: Windows restart required."
        }

        default {
            Add-StageResult `
                -Stage "Prerequisite Check" `
                -Status "Failed" `
                -Details "Diagnostic exit code: $DiagnosticExitCode"

            throw "Pending reboot diagnostic failed: $DiagnosticExitCode"
        }
    }
}

# ============================================================
# PROFILE SELECTION
# ============================================================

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
            return @(
                "Essential",
                "Development",
                "Optional"
            )
        }
    }
}

# ============================================================
# MANIFEST READING
# ============================================================

function Get-ManifestPackages {
    param([string]$ManifestPath)

    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) {
        throw "Manifest not found: $ManifestPath"
    }

    $Manifest = Get-Content `
        -LiteralPath $ManifestPath `
        -Raw |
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

                if ([string]::IsNullOrWhiteSpace(
                    $Package.PackageIdentifier
                )) {
                    throw "PackageIdentifier missing in $ManifestPath"
                }

                $Package.PackageIdentifier
            }
        }
    )

    return $Packages
}

# ============================================================
# INSTALLATION PLAN
# ============================================================

function Get-InstallationPlan {
    param([string[]]$SelectedProfiles)

    Write-Section "Installation Plan"

    $Plan = @()
    $AllPackages = @()

    foreach ($Selected in $SelectedProfiles) {

        $ManifestPath = Join-Path (
            Join-Path $ProjectRoot "packages"
        ) $ManifestNames[$Selected]

        $Packages = @(
            Get-ManifestPackages -ManifestPath $ManifestPath
        )

        Write-Host ""
        Write-Host "Category: $Selected" -ForegroundColor Yellow
        Write-Host "Manifest: $ManifestPath"
        Write-Host "Packages: $($Packages.Count)"

        foreach ($Package in $Packages) {
            Write-Host " [PLAN] $Package"
        }

        $Plan += [PSCustomObject]@{
            Category = $Selected
            ManifestPath = $ManifestPath
            Packages = $Packages
        }

        $AllPackages += $Packages
    }

    $UniquePackages = @(
        $AllPackages | Sort-Object -Unique
    )

    if ($UniquePackages.Count -ne $AllPackages.Count) {
        throw "Duplicate package identifiers detected."
    }

    Write-Section "Summary"

    Write-Host "Selected profile : $Profile"
    Write-Host "Total packages : $($AllPackages.Count)"
    Write-Host "Unique packages : $($UniquePackages.Count)"

    if ($Install) {
        Write-Host "Execution mode : INSTALLATION REQUESTED" `
            -ForegroundColor Yellow
    }
    else {
        Write-Host "Execution mode : Simulation only" `
            -ForegroundColor Green
    }

    return $Plan
}

# ============================================================
# WINGET INSTALLATION
# ============================================================

function Invoke-PackageCategory {
    param([object]$Item)

    Write-Host ""
    Write-Host "Processing category: $($Item.Category)" `
        -ForegroundColor Cyan

    # --------------------------------------------------------
    # Simulation mode
    # --------------------------------------------------------

    if (-not $Install) {

        Write-Host "[SIMULATION] No packages installed." `
            -ForegroundColor Green

        Add-StageResult `
            -Stage $Item.Category `
            -Status "Simulated" `
            -Details "$($Item.Packages.Count) packages"

        return
    }

    # --------------------------------------------------------
    # Pre-installation prerequisite validation
    # --------------------------------------------------------

    Assert-InstallationReady -BeforeStage $Item.Category

    # --------------------------------------------------------
    # WinGet installation
    # --------------------------------------------------------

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

        Add-StageResult `
            -Stage $Item.Category `
            -Status "Failed" `
            -Details "WinGet exit code: $WingetExitCode"

        throw "WinGet failed for category $($Item.Category): $WingetExitCode"
    }

    # --------------------------------------------------------
    # Post-installation prerequisite validation
    # --------------------------------------------------------

    Assert-InstallationReady `
        -BeforeStage "next stage after $($Item.Category)"

    # --------------------------------------------------------
    # Installation completed
    # --------------------------------------------------------

    Write-Host "Category completed: $($Item.Category)" `
        -ForegroundColor Green

    Add-StageResult `
        -Stage $Item.Category `
        -Status "Completed" `
        -Details "WinGet completed successfully"
}

# ============================================================
# DRIVER CONFIGURATION
# ============================================================

function Invoke-DriverStage {

    Write-Section "Driver Configuration"

    if (-not (Test-Path -LiteralPath $DriverScript -PathType Leaf)) {
        throw "Driver setup script not found: $DriverScript"
    }

    if (-not $Install) {

        Write-Host "Running driver detection in simulation mode."

        & $DriverScript

        $DriverExitCode = $LASTEXITCODE

        if ($DriverExitCode -ne 0) {

            Add-StageResult `
                -Stage "Drivers" `
                -Status "Failed" `
                -Details "Driver simulation returned an error"

            throw "Driver simulation failed."
        }

        Add-StageResult `
            -Stage "Drivers" `
            -Status "Simulated" `
            -Details "Hardware detection only"

        return
    }

    Write-Host "Driver configuration is optional."
    Write-Host "BIOS and firmware updates are not automated."

    $Answer = Read-Host "Configure drivers for this computer? [S/N]"

    if ($Answer -notmatch '^[Ss]$') {

        Write-Host "Driver configuration skipped."

        Add-StageResult `
            -Stage "Drivers" `
            -Status "Skipped" `
            -Details "User declined"

        return
    }

    & $DriverScript -Install

    $DriverExitCode = $LASTEXITCODE

    if ($DriverExitCode -ne 0) {

        Add-StageResult `
            -Stage "Drivers" `
            -Status "Failed" `
            -Details "Driver setup exit code: $DriverExitCode"

        throw "Driver setup failed."
    }

    Add-StageResult `
        -Stage "Drivers" `
        -Status "Assisted" `
        -Details "Manual driver review may be required"
}

# ============================================================
# ONEDRIVE CONFIGURATION
# ============================================================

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
            $script:OneDriveReady = $true

            Add-StageResult `
                -Stage "OneDrive" `
                -Status "Validated" `
                -Details "Folder locations match expected configuration"
        }

        2 {
            $script:OneDriveReady = $false

            Add-StageResult `
                -Stage "OneDrive" `
                -Status "Attention" `
                -Details "Manual OneDrive configuration required"

            Write-Host ""
            Write-Host "OneDrive requires manual configuration." `
                -ForegroundColor Yellow
        }

        default {
            $script:OneDriveReady = $false

            Add-StageResult `
                -Stage "OneDrive" `
                -Status "Failed" `
                -Details "Setup exit code: $OneDriveExitCode"

            throw "OneDrive setup failed with exit code $OneDriveExitCode"
        }
    }
}

# ============================================================
# GOOGLE DRIVE CONFIGURATION
# ============================================================

function Invoke-GoogleDriveStage {

    Write-Section "Google Drive Configuration"

    if (-not (Test-Path -LiteralPath $GoogleDriveScript -PathType Leaf)) {

        Add-StageResult `
            -Stage "Google Drive" `
            -Status "Failed" `
            -Details "Diagnostic script not found"

        throw "Google Drive diagnostic not found: $GoogleDriveScript"
    }

    Write-Host "Running read-only Google Drive validation."

    if (-not $Install) {
        Write-Host "Simulation mode: no configuration changes."
    }
    else {
        Write-Host "Installation mode: Google Drive validation only."
        Write-Host "Mount point configuration remains manual."
    }

    & $GoogleDriveScript

    $GoogleDriveExitCode = $LASTEXITCODE

    switch ($GoogleDriveExitCode) {

        0 {
            $script:GoogleDriveReady = $true

            Add-StageResult `
                -Stage "Google Drive" `
                -Status "Validated" `
                -Details "Mount point matches expected configuration"

            Write-Host "[OK] Google Drive validation completed." `
                -ForegroundColor Green
        }

        2 {
            $script:GoogleDriveReady = $false

            Add-StageResult `
                -Stage "Google Drive" `
                -Status "Attention" `
                -Details "Manual Google Drive configuration required"

            Write-Host "[ATTENTION] Google Drive requires configuration." `
                -ForegroundColor Yellow

            Write-Host "Expected mount point: C:\mnt\gdrive"
            Write-Host "Configure the location using Google Drive settings."
        }

        default {
            $script:GoogleDriveReady = $false

            Add-StageResult `
                -Stage "Google Drive" `
                -Status "Failed" `
                -Details "Diagnostic exit code: $GoogleDriveExitCode"

            throw "Google Drive diagnostic failed with exit code $GoogleDriveExitCode"
        }
    }
}

# ============================================================
# FONT CONFIGURATION
# ============================================================

function Invoke-FontsStage {

    Write-Section "Font Configuration"

    if (-not (Test-Path -LiteralPath $FontsScript -PathType Leaf)) {

        Add-StageResult `
            -Stage "Fonts" `
            -Status "Failed" `
            -Details "Font setup script missing"

        throw "Font setup script not found: $FontsScript"
    }

    # Initial read-only validation
    & $FontsScript
    $FontsExitCode = $LASTEXITCODE

    if ($FontsExitCode -eq 0) {

        Add-StageResult `
            -Stage "Fonts" `
            -Status "Validated" `
            -Details "MesloLGL Nerd Font Mono already installed"

        Write-Host "[OK] Fonts already validated." `
            -ForegroundColor Green

        return
    }

    if ($FontsExitCode -ne 2) {

        Add-StageResult `
            -Stage "Fonts" `
            -Status "Failed" `
            -Details "Font validation failed: $FontsExitCode"

        throw "Font validation failed: $FontsExitCode"
    }

    # Missing fonts in simulation mode
    if (-not $Install) {

        Add-StageResult `
            -Stage "Fonts" `
            -Status "Attention" `
            -Details "Font installation required"

        Write-Host "[ATTENTION] Fonts require installation." `
            -ForegroundColor Yellow

        return
    }

    # Installation explicitly requested
    if (-not (Test-Path -LiteralPath $GetFontsScript -PathType Leaf)) {

        Add-StageResult `
            -Stage "Fonts" `
            -Status "Failed" `
            -Details "Font acquisition script missing"

        throw "Font acquisition script not found: $GetFontsScript"
    }

    Write-Host "Acquiring verified Nerd Fonts package..."

    & $GetFontsScript -Download
    $AcquireExitCode = $LASTEXITCODE

    if ($AcquireExitCode -ne 0) {

        Add-StageResult `
            -Stage "Fonts" `
            -Status "Failed" `
            -Details "Font acquisition failed: $AcquireExitCode"

        throw "Font acquisition failed: $AcquireExitCode"
    }

    $SourceDirectory = Join-Path `
        $env:LOCALAPPDATA `
        "WindowsBootstrap\Cache\Fonts\Meslo-v3.5.1"

    if (-not (Test-Path -LiteralPath $SourceDirectory -PathType Container)) {

        throw "Verified font source directory missing: $SourceDirectory"
    }

    Write-Host "Starting assisted font installation..."

    & $FontsScript `
        -Install `
        -SourceDirectory $SourceDirectory

    $InstallExitCode = $LASTEXITCODE

    if ($InstallExitCode -ne 0) {

        Add-StageResult `
            -Stage "Fonts" `
            -Status "Failed" `
            -Details "Font installation failed: $InstallExitCode"

        throw "Font installation failed: $InstallExitCode"
    }

    # Repeat & Validate
    Write-Host "Revalidating installed fonts..."

    & $FontsScript
    $ValidateExitCode = $LASTEXITCODE

    if ($ValidateExitCode -ne 0) {

        Add-StageResult `
            -Stage "Fonts" `
            -Status "Failed" `
            -Details "Post-install validation failed: $ValidateExitCode"

        throw "Post-install validation failed: $ValidateExitCode"
    }

    Add-StageResult `
        -Stage "Fonts" `
        -Status "Validated" `
        -Details "Font installation completed and verified"

    Write-Host "[OK] Font installation validated." `
        -ForegroundColor Green
}

# ============================================================
# WINDOWS TERMINAL CONFIGURATION
# ============================================================

function Invoke-TerminalStage {

    Write-Section "Windows Terminal Configuration"

    if (-not (Test-Path -LiteralPath $TerminalScript -PathType Leaf)) {

        Add-StageResult `
            -Stage "Windows Terminal" `
            -Status "Failed" `
            -Details "Terminal setup script missing"

        throw "Terminal setup script not found: $TerminalScript"
    }

    # Initial read-only validation
    Write-Host "Validating Windows Terminal configuration..."

    & $TerminalScript
    $TerminalExitCode = $LASTEXITCODE

    if ($TerminalExitCode -eq 0) {

        Add-StageResult `
            -Stage "Windows Terminal" `
            -Status "Validated" `
            -Details "Terminal configuration already valid"

        Write-Host "[OK] Windows Terminal already configured." `
            -ForegroundColor Green

        return
    }

    if ($TerminalExitCode -ne 2) {

        Add-StageResult `
            -Stage "Windows Terminal" `
            -Status "Failed" `
            -Details "Initial validation failed: $TerminalExitCode"

        throw "Windows Terminal validation failed: $TerminalExitCode"
    }

    # Missing configuration in simulation mode
    if (-not $Install) {

        Add-StageResult `
            -Stage "Windows Terminal" `
            -Status "Attention" `
            -Details "Terminal configuration required"

        Write-Host "[ATTENTION] Windows Terminal requires configuration." `
            -ForegroundColor Yellow

        return
    }

    # Installation explicitly requested
    Write-Host "Starting assisted Windows Terminal configuration..."

    & $TerminalScript -Install
    $InstallExitCode = $LASTEXITCODE

    if ($InstallExitCode -ne 0) {

        Add-StageResult `
            -Stage "Windows Terminal" `
            -Status "Failed" `
            -Details "Terminal installation failed: $InstallExitCode"

        throw "Windows Terminal installation failed: $InstallExitCode"
    }

    # Repeat & Validate
    Write-Host "Revalidating Windows Terminal configuration..."

    & $TerminalScript
    $ValidateExitCode = $LASTEXITCODE

    if ($ValidateExitCode -ne 0) {

        Add-StageResult `
            -Stage "Windows Terminal" `
            -Status "Failed" `
            -Details "Post-install validation failed: $ValidateExitCode"

        throw "Windows Terminal post-install validation failed: $ValidateExitCode"
    }

    Add-StageResult `
        -Stage "Windows Terminal" `
        -Status "Validated" `
        -Details "Terminal configuration installed and verified"

    Write-Host "[OK] Windows Terminal configuration validated." `
        -ForegroundColor Green
}

# ============================================================
# PS-COLORSCRIPTS
# ============================================================

function Invoke-ColorScriptsStage {

    Write-Section "PS-ColorScripts Configuration"

    if (-not (Test-Path -LiteralPath $ColorScriptsScript -PathType Leaf)) {
        throw "PS-ColorScripts setup script not found: $ColorScriptsScript"
    }

    if (-not $Install) {

        & $ColorScriptsScript
    }
    else {

        if (-not $script:OneDriveReady) {

            Write-Host "OneDrive configuration requires attention." `
                -ForegroundColor Yellow

            Write-Host "PS-ColorScripts installation deferred."

            Add-StageResult `
                -Stage "PS-ColorScripts" `
                -Status "Skipped" `
                -Details "OneDrive dependency not ready"

            return
        }

        & $ColorScriptsScript -Install
    }

    $StageExitCode = $LASTEXITCODE

    if ($StageExitCode -ne 0) {

        Add-StageResult `
            -Stage "PS-ColorScripts" `
            -Status "Failed" `
            -Details "Exit code: $StageExitCode"

        throw "PS-ColorScripts setup failed."
    }

    if ($Install) {

        Add-StageResult `
            -Stage "PS-ColorScripts" `
            -Status "Assisted" `
            -Details "Installer executed; review module status"
    }
    else {

        Add-StageResult `
            -Stage "PS-ColorScripts" `
            -Status "Simulated" `
            -Details "Module detection completed"
    }
}

# ============================================================
# POWERSHELL 7 PROFILE
# ============================================================

function Invoke-PowerShellStage {

    Write-Section "PowerShell Profile Configuration"

    if (-not (Test-Path -LiteralPath $PowerShellScript -PathType Leaf)) {
        throw "PowerShell setup script not found: $PowerShellScript"
    }

    if ($Install -and -not $script:OneDriveReady) {

        Write-Host "PowerShell profile restoration deferred." `
            -ForegroundColor Yellow

        Write-Host "Configure OneDrive before restoring the profile."

        Add-StageResult `
            -Stage "PowerShell Profile" `
            -Status "Skipped" `
            -Details "OneDrive dependency not ready"

        return
    }

    if (-not $Install) {
        & $PowerShellScript
    }
    else {
        & $PowerShellScript -Install
    }

    $StageExitCode = $LASTEXITCODE

    if ($StageExitCode -ne 0) {

        Add-StageResult `
            -Stage "PowerShell Profile" `
            -Status "Failed" `
            -Details "Exit code: $StageExitCode"

        throw "PowerShell profile setup failed."
    }

    if ($Install) {

        Add-StageResult `
            -Stage "PowerShell Profile" `
            -Status "Assisted" `
            -Details "Profile installer executed"
    }
    else {

        Add-StageResult `
            -Stage "PowerShell Profile" `
            -Status "Simulated" `
            -Details "Profile detection and comparison completed"
    }
}

# ============================================================
# FINAL SUMMARY
# ============================================================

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

# ============================================================
# LOGGING
# ============================================================

function Start-BootstrapLogging {

    if (-not (Test-Path -LiteralPath $LogRoot)) {

        New-Item `
            -ItemType Directory `
            -Path $LogRoot `
            -Force |
            Out-Null
    }

    $Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"

    $LogFile = Join-Path $LogRoot `
        "bootstrap-$Timestamp-$PID.log"

    Start-Transcript -Path $LogFile -NoClobber |
        Out-Null

    return $LogFile
}

# ============================================================
# MAIN EXECUTION
# ============================================================

# ============================================================
# ISOLATED FONT TEST
# ============================================================

if ($TestFonts) {

    Write-Host "=== Windows Bootstrap - Isolated Fonts Test ==="

    if (-not $TestRoot) {

        $TestRoot = Join-Path `
            $env:TEMP `
            "WindowsBootstrap-FontsIntegrationTest"
    }

    if (-not (Test-Path -LiteralPath $GetFontsScript -PathType Leaf)) {
        Write-Host "[ERROR] Font acquisition script missing." `
            -ForegroundColor Red
        exit 1
    }

    if (-not (Test-Path -LiteralPath $FontsScript -PathType Leaf)) {
        Write-Host "[ERROR] Font setup script missing." `
            -ForegroundColor Red
        exit 1
    }

    # Acquire only when installation was requested.
    if ($Install) {

        & $GetFontsScript
        $AcquireExitCode = $LASTEXITCODE

        if ($AcquireExitCode -ne 0) {
            Write-Host "[ERROR] Font acquisition failed." `
                -ForegroundColor Red
            exit 1
        }
    }

    $SourceDirectory = Join-Path `
        $env:LOCALAPPDATA `
        "WindowsBootstrap\Cache\Fonts\Meslo-v3.5.1"

    $FontArguments = @{
        TestMode = $true
        TestRoot = $TestRoot
    }

    if ($Install) {

        $FontArguments.Install = $true
        $FontArguments.SourceDirectory = $SourceDirectory
    }

    & $FontsScript @FontArguments

    exit $LASTEXITCODE
}

# ============================================================
# ISOLATED TERMINAL TEST
# ============================================================

if ($TestTerminal) {

    Write-Host "=== Windows Bootstrap - Isolated Terminal Test ==="

    if (-not $TestRoot) {

        $TestRoot = Join-Path `
            $env:TEMP `
            "WindowsBootstrap-TerminalIntegrationTest"
    }

    if (-not (Test-Path -LiteralPath $TerminalScript -PathType Leaf)) {

        Write-Host "[ERROR] Terminal setup script missing." `
            -ForegroundColor Red

        exit 1
    }

    $TerminalArguments = @{
        TestMode = $true
        TestRoot = $TestRoot
    }

    if ($Install) {
        $TerminalArguments.Install = $true
    }

    & $TerminalScript @TerminalArguments

    exit $LASTEXITCODE
}

$TranscriptStarted = $false
$ExitCode = 0

try {

    $LogFile = Start-BootstrapLogging
    $TranscriptStarted = $true

    Write-Section "Windows Bootstrap v$BootstrapVersion"

    Write-Host "Log file: $LogFile"

    # --------------------------------------------------------
    # Stage 1: Environment validation
    # --------------------------------------------------------

    Test-Environment

    # --------------------------------------------------------
    # Stage 2: Windows Update validation
    # --------------------------------------------------------

    Invoke-WindowsUpdateStage

    # --------------------------------------------------------
    # Installation plan
    # --------------------------------------------------------

    $SelectedProfiles = @(
        Get-SelectedProfiles -SelectedProfile $Profile
    )

    $Plan = @(
        Get-InstallationPlan -SelectedProfiles $SelectedProfiles
    )

    # --------------------------------------------------------
    # Installation confirmation
    # --------------------------------------------------------

    $Proceed = $true

    if ($Install) {

        if (-not (Test-StagePolicy `
            -Stage 'Windows Update' `
            -AllowedStatuses @('Validated'))) {

            Write-Section "Installation Blocked"

            Write-Host "Windows Update requires attention." `
                -ForegroundColor Yellow

            Write-Host "Resolve pending updates or reboot requirements."
            Write-Host "No application installations will be started."

            Add-StageResult `
                -Stage "Installation" `
                -Status "Skipped" `
                -Details "Windows Update prerequisite not satisfied"

            $Proceed = $false
        }
        else {

            Write-Section "Installation Confirmation"

            Write-Host "WinGet may download software and modify Windows."
            Write-Host "Existing applications will not be upgraded."

            $Confirmation = Read-Host "Type INSTALL to continue"

            if ($Confirmation -cne "INSTALL") {

                $Proceed = $false

                Write-Host "Installation cancelled." `
                    -ForegroundColor Yellow

                Add-StageResult `
                    -Stage "Installation" `
                    -Status "Skipped" `
                    -Details "User cancelled"
            }
        }
    }

    # --------------------------------------------------------
    # Execution stages
    # --------------------------------------------------------

    if ($Proceed) {

        # Stage 3: Essential applications

        foreach ($Item in $Plan) {

            if ($Item.Category -eq "Essential") {
                Invoke-PackageCategory -Item $Item
            }
        }

        # Stage 4: Hardware drivers

        Invoke-DriverStage

        # Stage 5: Remaining applications

        foreach ($Item in $Plan) {

            if ($Item.Category -ne "Essential") {
                Invoke-PackageCategory -Item $Item
            }
        }

        # Stage 6: OneDrive
        Invoke-OneDriveStage

        # Stage 7: Google Drive
        Invoke-GoogleDriveStage

        # Stage 8: Fonts
        Invoke-FontsStage

        # Stage 9: Windows Terminal
        Invoke-TerminalStage

        # Stage 10: PS-ColorScripts
        Invoke-ColorScriptsStage

        # Stage 11: PowerShell 7 profile
        Invoke-PowerShellStage
    }

    # --------------------------------------------------------
    # Final summary
    # --------------------------------------------------------

    Show-FinalSummary

    Write-Host ""
    Write-Host "Windows Bootstrap v$BootstrapVersion finished."
}
catch {

    Write-Host ""
    Write-Host "Bootstrap failed: $($_.Exception.Message)" `
        -ForegroundColor Red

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