#Requires -Version 5.1
<#
.SYNOPSIS
    Windows Bootstrap - Fonts v0.5.3
.DESCRIPTION
    Validates MesloLGL Nerd Font Mono styles; installs for current user on request.
    -TestMode uses isolated files and JSON simulated registry, never HKCU.
.EXITCODES
    0 Validated, 1 Failed, 2 Attention.
#>
[CmdletBinding()]
param(
    [switch]$Install,
    [switch]$TestMode,
    [string]$SourceDirectory,
    [string]$TestRoot = (Join-Path $env:TEMP 'WindowsBootstrap-FontsTest')
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$RegistryPath = 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
$FontDirectory = if ($TestMode) { Join-Path $TestRoot 'Fonts' } else { Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts' }
$MockRegistryPath = Join-Path $TestRoot 'font-registry.json'
$Fonts = @(
    @{ Style='Regular'; File='MesloLGLNerdFontMono-Regular.ttf'; Label='MesloLGL Nerd Font Mono Regular (TrueType)' },
    @{ Style='Bold'; File='MesloLGLNerdFontMono-Bold.ttf'; Label='MesloLGL Nerd Font Mono Bold (TrueType)' },
    @{ Style='Italic'; File='MesloLGLNerdFontMono-Italic.ttf'; Label='MesloLGL Nerd Font Mono Italic (TrueType)' },
    @{ Style='BoldItalic'; File='MesloLGLNerdFontMono-BoldItalic.ttf'; Label='MesloLGL Nerd Font Mono Bold Italic (TrueType)' }
)
function Get-Registration {
    param([string]$Name)
    if ($TestMode) {
        if (-not (Test-Path -LiteralPath $MockRegistryPath -PathType Leaf)) { return $null }
        $Data = Get-Content -LiteralPath $MockRegistryPath -Raw | ConvertFrom-Json
        $Property = $Data.PSObject.Properties[$Name]
        if ($null -eq $Property) { return $null }
        return [string]$Property.Value
    }
    if (-not (Test-Path -LiteralPath $RegistryPath)) { return $null }
    $Data = Get-ItemProperty -LiteralPath $RegistryPath -ErrorAction Stop
    $Property = $Data.PSObject.Properties[$Name]
    if ($null -eq $Property) { return $null }
    return [string]$Property.Value
}
function Set-Registration {
    param([string]$Name, [string]$Value)
    if ($TestMode) {
        $Map = @{}
        if (Test-Path -LiteralPath $MockRegistryPath -PathType Leaf) {
            $Old = Get-Content -LiteralPath $MockRegistryPath -Raw | ConvertFrom-Json
            foreach ($Property in $Old.PSObject.Properties) { $Map[$Property.Name] = [string]$Property.Value }
        }
        $Map[$Name] = $Value
        $Json = $Map | ConvertTo-Json -Depth 3
        [System.IO.File]::WriteAllText($MockRegistryPath, $Json, (New-Object System.Text.UTF8Encoding($false)))
        return
    }
    if (-not (Test-Path -LiteralPath $RegistryPath)) { New-Item -Path $RegistryPath -Force | Out-Null }
    New-ItemProperty -LiteralPath $RegistryPath -Name $Name -Value $Value -PropertyType String -Force -ErrorAction Stop | Out-Null
}
function Get-FontState {
    param($Font)
    $Target = Join-Path $FontDirectory $Font.File
    $Exists = Test-Path -LiteralPath $Target -PathType Leaf
    $RegisteredPath = Get-Registration -Name $Font.Label
    $Registered = $null -ne $RegisteredPath -and $RegisteredPath -ieq $Target
    [pscustomobject]@{ Style=$Font.Style; File=$Font.File; Target=$Target; Exists=$Exists; Registered=$Registered; Ready=($Exists -and $Registered) }
}
try {
    Write-Host '=== Windows Bootstrap - Fonts v0.5.3 ==='
    if ($TestMode) { Write-Host "[TEST MODE] Isolated directory: $TestRoot" }
    $States = @($Fonts | ForEach-Object { Get-FontState $_ })
    $States | Format-Table Style, Exists, Registered, Ready -AutoSize
    $Missing = @($States | Where-Object { -not $_.Ready })
    if ($Missing.Count -eq 0) { Write-Host '[OK] All four fonts validated.'; exit 0 }
    if (-not $Install) { Write-Host '[ATTENTION] Missing font installation or registration. No changes made.'; exit 2 }
    if ([string]::IsNullOrWhiteSpace($SourceDirectory) -or -not (Test-Path -LiteralPath $SourceDirectory -PathType Container)) {
        Write-Host '[ATTENTION] Supply -SourceDirectory with extracted official Meslo files.'; exit 2
    }
    # Preflight every source and refuse conflicts before any writes.
    foreach ($State in $Missing) {
        $Source = Join-Path $SourceDirectory $State.File
        if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) { throw "Source missing: $($State.File)" }
        if ((Get-Item -LiteralPath $Source).Length -le 0) { throw "Source empty: $($State.File)" }
        if ($State.Exists -and (Get-FileHash -LiteralPath $State.Target -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash) {
            throw "Existing file differs; refusing overwrite: $($State.File)"
        }
    }
    $Answer = Read-Host 'Install missing fonts for current user? [S/N]'
    if ($Answer -notmatch '^[Ss]$') { Write-Host 'Cancelled.'; exit 2 }
    if (-not (Test-Path -LiteralPath $FontDirectory)) { New-Item -ItemType Directory -Path $FontDirectory -Force | Out-Null }
    foreach ($State in $Missing) {
        $Font = @($Fonts | Where-Object { $_.Style -eq $State.Style })[0]
        $Source = Join-Path $SourceDirectory $Font.File
        if (-not $State.Exists) {
            Copy-Item -LiteralPath $Source -Destination $State.Target -ErrorAction Stop
            if ((Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $State.Target -Algorithm SHA256).Hash) { throw "Copy hash mismatch: $($Font.File)" }
        }
        Set-Registration -Name $Font.Label -Value $State.Target
    }
    $Final = @($Fonts | ForEach-Object { Get-FontState $_ })
    if (@($Final | Where-Object { -not $_.Ready }).Count -gt 0) { throw 'Verification incomplete.' }
    Write-Host '[OK] Four styles validated.'
    exit 0
}
catch { Write-Host "[ERROR] $($_.Exception.Message)"; exit 1 }
