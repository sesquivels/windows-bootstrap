#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap - PowerShell Profile Setup v0.5.3

.DESCRIPTION
    Restores PowerShell 7 profile and Oh My Posh theme.

    Simulation by default.
    Installation requires -Install and confirmation.
    TestMode uses isolated directories.

    Compatible with PowerShell 5.1 and 7.
#>

[CmdletBinding()]
param(
    [switch]$Install,
    [switch]$TestMode,
    [string]$TestRoot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot

$TemplatePath = Join-Path $ProjectRoot `
    "profiles\Microsoft.PowerShell_profile.ps1"

$ThemeSelectionTemplate = Join-Path $ProjectRoot `
    "profiles\ohmyposh-theme.txt"

$ThemeFilesRoot = Join-Path $ProjectRoot `
    "profiles\themes"

$ProductionBackupRoot = Join-Path $env:LOCALAPPDATA `
    "WindowsBootstrap\Backups\PowerShellProfile"

$ProductionThemeSelection = Join-Path $env:LOCALAPPDATA `
    "WindowsBootstrap\ohmyposh-theme.txt"

$ProductionThemesRoot = Join-Path $env:LOCALAPPDATA `
    "Programs\oh-my-posh\themes"


function Get-FileHashValue {
    param([string]$Path)

    return (Get-FileHash `
        -LiteralPath $Path `
        -Algorithm SHA256 `
        -ErrorAction Stop).Hash
}


function Get-PowerShell7ProfilePath {

    $Pwsh = Get-Command pwsh.exe -ErrorAction Stop

    $Result = & $Pwsh.Source `
        -NoProfile `
        -NonInteractive `
        -Command '$PROFILE.CurrentUserCurrentHost'

    if ($LASTEXITCODE -ne 0) {
        throw "Unable to resolve PowerShell 7 profile path."
    }

    $Path = ([string]$Result).Trim()

    if ([string]::IsNullOrWhiteSpace($Path)) {
        throw "PowerShell 7 returned an empty profile path."
    }

    return $Path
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
}


try {

    Write-Host "=== Windows Bootstrap - PowerShell v0.5.3 ==="

    # --------------------------------------------------------
    # Validate all source files
    # --------------------------------------------------------

    foreach ($Path in @($TemplatePath, $ThemeSelectionTemplate)) {

        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
            throw "Required source missing: $Path"
        }
    }

    Test-ProfileSyntax -Path $TemplatePath

    $ThemeName = (
        Get-Content -LiteralPath $ThemeSelectionTemplate -Raw
    ).Trim()

    if ($ThemeName -notmatch '^[a-zA-Z0-9_-]+$') {
        throw "Invalid Oh My Posh theme name."
    }

    $ThemeFileName = "$ThemeName.omp.json"
    $ThemeTemplate = Join-Path $ThemeFilesRoot $ThemeFileName

    if (-not (Test-Path -LiteralPath $ThemeTemplate -PathType Leaf)) {
        throw "Theme JSON missing: $ThemeTemplate"
    }

    $ThemeJson = Get-Content -LiteralPath $ThemeTemplate -Raw |
        ConvertFrom-Json -ErrorAction Stop

    if ($null -eq $ThemeJson) {
        throw "Theme JSON is empty."
    }

    Write-Host "[OK] Source files validated." -ForegroundColor Green
    Write-Host "Theme: $ThemeName"

    # --------------------------------------------------------
    # Resolve destinations
    # --------------------------------------------------------

    if ($TestMode) {

        if ([string]::IsNullOrWhiteSpace($TestRoot)) {
            $TestRoot = Join-Path $env:TEMP `
                "WindowsBootstrap-ProfileIntegrationTest"
        }

        $TargetProfile = Join-Path $TestRoot `
            "Microsoft.PowerShell_profile.ps1"

        $TargetSelection = Join-Path $TestRoot `
            "Config\ohmyposh-theme.txt"

        $TargetTheme = Join-Path $TestRoot `
            "Themes\$ThemeFileName"

        $BackupRoot = Join-Path $TestRoot "Backups"

        Write-Host "[TEST MODE] $TestRoot" -ForegroundColor Yellow
    }
    else {

        $TargetProfile = Get-PowerShell7ProfilePath
        $TargetSelection = $ProductionThemeSelection
        $TargetTheme = Join-Path $ProductionThemesRoot $ThemeFileName
        $BackupRoot = $ProductionBackupRoot
    }

    # --------------------------------------------------------
    # Build restoration plan
    # --------------------------------------------------------

    $Items = @(
        [PSCustomObject]@{
            Name = "PowerShell Profile"
            Source = $TemplatePath
            Target = $TargetProfile
        },
        [PSCustomObject]@{
            Name = "Theme Selection"
            Source = $ThemeSelectionTemplate
            Target = $TargetSelection
        },
        [PSCustomObject]@{
            Name = "Theme JSON"
            Source = $ThemeTemplate
            Target = $TargetTheme
        }
    )

    $Pending = @()

    foreach ($Item in $Items) {

        $SourceHash = Get-FileHashValue -Path $Item.Source

        $Exists = Test-Path -LiteralPath $Item.Target -PathType Leaf

        $Matches = $false

        if ($Exists) {
            $TargetHash = Get-FileHashValue -Path $Item.Target
            $Matches = ($SourceHash -eq $TargetHash)
        }

        if ($Matches) {
            Write-Host "[OK] $($Item.Name) already matches."
        }
        else {
            Write-Host "[ATTENTION] $($Item.Name) requires restoration." `
                -ForegroundColor Yellow

            $Pending += $Item
        }
    }

    if ($Pending.Count -eq 0) {

        Write-Host "[OK] All components validated." `
            -ForegroundColor Green

        exit 0
    }

    # --------------------------------------------------------
    # Simulation
    # --------------------------------------------------------

    if (-not $Install) {

        Write-Host ""
        Write-Host "Restoration plan:"

        foreach ($Item in $Pending) {
            Write-Host "[PLAN] Restore $($Item.Name)"
        }

        Write-Host "No changes made."
        exit 0
    }

    # --------------------------------------------------------
    # Confirmation
    # --------------------------------------------------------

    $Answer = Read-Host "Restore PowerShell configuration? [S/N]"

    if ($Answer -notmatch '^[Ss]$') {
        Write-Host "Installation cancelled."
        exit 0
    }

    # --------------------------------------------------------
    # Back up all existing files before modifications
    # --------------------------------------------------------

    $ExistingItems = @(
        $Pending | Where-Object {
            Test-Path -LiteralPath $_.Target -PathType Leaf
        }
    )

    if ($ExistingItems.Count -gt 0) {

        New-Item -ItemType Directory `
            -Path $BackupRoot `
            -Force `
            -ErrorAction Stop | Out-Null

        foreach ($Item in $ExistingItems) {

            $BackupName = "{0}-{1}-{2}.bak" -f `
                ($Item.Name -replace '\s+', '-'), `
                (Get-Date -Format "yyyyMMdd-HHmmss"), `
                ([guid]::NewGuid().ToString("N"))

            $BackupPath = Join-Path $BackupRoot $BackupName

            $OriginalHash = Get-FileHashValue -Path $Item.Target

            Copy-Item -LiteralPath $Item.Target `
                -Destination $BackupPath `
                -ErrorAction Stop

            $BackupHash = Get-FileHashValue -Path $BackupPath

            if ($OriginalHash -ne $BackupHash) {
                throw "Backup verification failed: $($Item.Name)"
            }

            Write-Host "[OK] Backup verified: $($Item.Name)" `
                -ForegroundColor Green
        }
    }

    # --------------------------------------------------------
    # Install pending components
    # --------------------------------------------------------

    foreach ($Item in $Pending) {

        $TargetDirectory = Split-Path -Parent $Item.Target

        if (-not (Test-Path -LiteralPath $TargetDirectory)) {

            New-Item -ItemType Directory `
                -Path $TargetDirectory `
                -Force `
                -ErrorAction Stop | Out-Null
        }

        Copy-Item -LiteralPath $Item.Source `
            -Destination $Item.Target `
            -Force `
            -ErrorAction Stop

        $SourceHash = Get-FileHashValue -Path $Item.Source
        $TargetHash = Get-FileHashValue -Path $Item.Target

        if ($SourceHash -ne $TargetHash) {
            throw "Installation verification failed: $($Item.Name)"
        }

        Write-Host "[OK] Installed: $($Item.Name)" `
            -ForegroundColor Green
    }

    # --------------------------------------------------------
    # Final validation
    # --------------------------------------------------------

    foreach ($Item in $Items) {

        if (-not (Test-Path -LiteralPath $Item.Target -PathType Leaf)) {
            throw "Final validation failed: $($Item.Name)"
        }

        if ((Get-FileHashValue -Path $Item.Source) -ne
            (Get-FileHashValue -Path $Item.Target)) {

            throw "Final SHA256 mismatch: $($Item.Name)"
        }
    }

    Write-Host "[OK] PowerShell configuration restored and validated." `
        -ForegroundColor Green
}
catch {

    Write-Host "[ERROR] $($_.Exception.Message)" `
        -ForegroundColor Red

    exit 1
}