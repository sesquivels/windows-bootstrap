#Requires -Version 5.1
<#
.SYNOPSIS
    Windows Bootstrap - Windows Terminal Setup v0.5.3
.DESCRIPTION
    Validates and optionally personalizes Windows Terminal Stable.
    -TestMode operates only on an isolated fixture under TEMP.
    No production settings or registry changes in TestMode.
.EXITCODES
    0 Validated; 1 Failed; 2 Attention.
#>
[CmdletBinding()]
param(
    [switch]$Install,
    [switch]$TestMode,
    [string]$TestRoot = (Join-Path $env:TEMP 'WindowsBootstrap-TerminalTest')
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$SettingsPath = if ($TestMode) { Join-Path $TestRoot 'settings.json' } else {
    Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
}
$BackupRoot = if ($TestMode) { Join-Path $TestRoot 'Backups' } else {
    Join-Path $env:LOCALAPPDATA 'WindowsBootstrap\Backups\WindowsTerminal'
}
$PwshGuid = '{574e775e-4f2a-5b96-ac1e-a2962a402336}'
$FontFace = 'MesloLGL Nerd Font Mono'
$ExpectedKeys = @(
    @{ id='Terminal.CopyToClipboard'; keys='ctrl+c' },
    @{ id='Terminal.PasteFromClipboard'; keys='ctrl+v' },
    @{ id='Terminal.DuplicatePaneAuto'; keys='alt+shift+d' }
)
function Get-Config {
    return (Get-Content -LiteralPath $SettingsPath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop)
}
function Get-PwshProfile {
    param($Config)
    if ($null -eq $Config -or $null -eq $Config.PSObject.Properties['profiles']) { return $null }
    if ($null -eq $Config.profiles -or $null -eq $Config.profiles.PSObject.Properties['list']) { return $null }
    foreach ($Profile in @($Config.profiles.list)) {
        if ($null -eq $Profile) { continue }
        $Guid = $null
        $Source = $null
        if ($null -ne $Profile.PSObject.Properties['guid']) { $Guid = [string]$Profile.guid }
        if ($null -ne $Profile.PSObject.Properties['source']) { $Source = [string]$Profile.source }
        if ($Guid -eq $PwshGuid -or $Source -eq 'Windows.Terminal.PowershellCore') { return $Profile }
    }
    return $null
}
function Test-Configuration {
    param($Config)
    if ($null -eq $Config) { return $false }
    $Profile = Get-PwshProfile $Config
    if ($null -eq $Profile) { return $false }
    if ($null -eq $Config.PSObject.Properties['defaultProfile'] -or $Config.defaultProfile -ne $Profile.guid) { return $false }
    if ($null -eq $Profile.PSObject.Properties['font'] -or $null -eq $Profile.font) { return $false }
    if ($null -eq $Profile.font.PSObject.Properties['face'] -or $Profile.font.face -ne $FontFace) { return $false }
    if ($null -eq $Config.PSObject.Properties['keybindings']) { return $false }
    foreach ($Binding in $ExpectedKeys) {
        if (@($Config.keybindings | Where-Object {
            $null -ne $_.PSObject.Properties['id'] -and $null -ne $_.PSObject.Properties['keys'] -and
            $_.id -eq $Binding.id -and $_.keys -eq $Binding.keys
        }).Count -eq 0) { return $false }
    }
    return $true
}
try {
    Write-Host '=== Windows Bootstrap - Windows Terminal v0.5.3 ==='
    if ($TestMode) {
        Write-Host "[TEST MODE] Isolated directory: $TestRoot"
        if (-not (Test-Path -LiteralPath $TestRoot -PathType Container)) {
            New-Item -ItemType Directory -Path $TestRoot -Force | Out-Null
        }
        if (-not (Test-Path -LiteralPath $SettingsPath -PathType Leaf)) {
            # A minimal synthetic Windows Terminal configuration, deliberately incomplete.
            $Fixture = [ordered]@{
                defaultProfile = '{61c54bbd-c2c6-5271-96e7-009a87ff44bf}'
                profiles = [ordered]@{
                    defaults = @{}
                    list = @(
                        [ordered]@{ guid='{61c54bbd-c2c6-5271-96e7-009a87ff44bf}'; name='Windows PowerShell'; commandline='powershell.exe' },
                        [ordered]@{ guid=$PwshGuid; name='PowerShell'; source='Windows.Terminal.PowershellCore' }
                    )
                }
                keybindings = @()
                schemes = @()
            }
            [System.IO.File]::WriteAllText($SettingsPath, ($Fixture | ConvertTo-Json -Depth 20), (New-Object System.Text.UTF8Encoding($false)))
            Write-Host '[TEST MODE] Synthetic settings.json created.'
        }
    }
    if (-not (Test-Path -LiteralPath $SettingsPath -PathType Leaf)) {
        Write-Host '[ATTENTION] Windows Terminal settings not found. Launch Terminal once.'
        exit 2
    }
    $Config = Get-Config
    $Profile = Get-PwshProfile $Config
    if ($null -eq $Profile) {
        Write-Host '[ATTENTION] PowerShell 7 profile not found.'
        exit 2
    }
    Write-Host "Settings: $SettingsPath"
    Write-Host "PowerShell profile: $($Profile.guid)"
    Write-Host "Expected font: $FontFace"
    if (Test-Configuration $Config) { Write-Host '[OK] Terminal configuration validated.'; exit 0 }
    if (-not $Install) { Write-Host '[ATTENTION] Configuration differs. No settings modified.'; exit 2 }
    $Answer = Read-Host 'Back up and update Windows Terminal settings? [S/N]'
    if ($Answer -notmatch '^[Ss]$') { Write-Host 'Cancelled.'; exit 2 }
    if (-not (Test-Path -LiteralPath $BackupRoot -PathType Container)) { New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null }
    $OriginalHash = (Get-FileHash -LiteralPath $SettingsPath -Algorithm SHA256).Hash
    $Backup = Join-Path $BackupRoot ('settings-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N') + '.json')
    Copy-Item -LiteralPath $SettingsPath -Destination $Backup -ErrorAction Stop
    if ((Get-FileHash -LiteralPath $Backup -Algorithm SHA256).Hash -ne $OriginalHash) { throw 'Backup SHA256 mismatch.' }
    if ($null -eq $Config.PSObject.Properties['defaultProfile']) { $Config | Add-Member -NotePropertyName defaultProfile -NotePropertyValue $Profile.guid }
    else { $Config.defaultProfile = $Profile.guid }
    if ($null -eq $Profile.PSObject.Properties['font']) { $Profile | Add-Member -NotePropertyName font -NotePropertyValue ([pscustomobject]@{face=$FontFace}) }
    elseif ($null -eq $Profile.font) { $Profile.font = [pscustomobject]@{face=$FontFace} }
    elseif ($null -eq $Profile.font.PSObject.Properties['face']) { $Profile.font | Add-Member -NotePropertyName face -NotePropertyValue $FontFace }
    else { $Profile.font.face = $FontFace }
    if ($null -eq $Config.PSObject.Properties['keybindings']) { $Config | Add-Member -NotePropertyName keybindings -NotePropertyValue @() }
    foreach ($Binding in $ExpectedKeys) {
        $Same = @($Config.keybindings | Where-Object {
            $null -ne $_.PSObject.Properties['id'] -and $null -ne $_.PSObject.Properties['keys'] -and $_.id -eq $Binding.id -and $_.keys -eq $Binding.keys
        })
        if ($Same.Count -gt 0) { continue }
        $Conflicts = @($Config.keybindings | Where-Object { $null -ne $_.PSObject.Properties['id'] -and $_.id -eq $Binding.id })
        if ($Conflicts.Count -gt 0) { throw "Conflicting shortcut for $($Binding.id). Original preserved in backup." }
        $Config.keybindings = @($Config.keybindings) + @([pscustomobject]@{id=$Binding.id;keys=$Binding.keys})
    }
    $NewText = $Config | ConvertTo-Json -Depth 30
    $TempPath = Join-Path (Split-Path -Parent $SettingsPath) ('settings-' + [guid]::NewGuid().ToString('N') + '.tmp')
    try {
        [System.IO.File]::WriteAllText($TempPath, $NewText, (New-Object System.Text.UTF8Encoding($false)))
        $Check = Get-Content -LiteralPath $TempPath -Raw | ConvertFrom-Json
        if (-not (Test-Configuration $Check)) { throw 'Generated settings failed validation.' }
        if ((Get-FileHash -LiteralPath $SettingsPath -Algorithm SHA256).Hash -ne $OriginalHash) { throw 'Settings changed concurrently; aborting.' }
        Copy-Item -LiteralPath $TempPath -Destination $SettingsPath -Force -ErrorAction Stop
        if (-not (Test-Configuration (Get-Config))) { throw 'Post-install validation failed; restore backup.' }
    }
    finally { if (Test-Path -LiteralPath $TempPath) { Remove-Item -LiteralPath $TempPath -Force } }
    Write-Host "[OK] Terminal settings installed and validated. Backup: $Backup"
    exit 0
}
catch { Write-Host "[ERROR] $($_.Exception.Message)"; exit 1 }
