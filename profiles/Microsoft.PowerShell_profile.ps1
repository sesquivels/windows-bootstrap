# ============================================================
# SERGUEI - POWERSHELL 7 PROFILE
# Windows Bootstrap v0.5.3
# ============================================================


# ============================================================
# CONFIGURATION
# ============================================================

$PoshDefaultTheme = "dracula"

$PoshThemesDir = Join-Path `
    $env:LOCALAPPDATA `
    "Programs\oh-my-posh\themes"

$BootstrapConfigDir = Join-Path `
    $env:LOCALAPPDATA `
    "WindowsBootstrap"

$PoshThemeConfig = Join-Path `
    $BootstrapConfigDir `
    "ohmyposh-theme.txt"


# ============================================================
# OH MY POSH - THEME CONFIGURATION
# ============================================================

function Get-PoshTheme {

    if (Test-Path -LiteralPath $PoshThemeConfig) {

        $SavedTheme = (
            Get-Content -LiteralPath $PoshThemeConfig -Raw
        ).Trim()

        if ($SavedTheme -match '^[a-zA-Z0-9_-]+$') {
            return $SavedTheme
        }
    }

    return $PoshDefaultTheme
}


function Get-PoshThemePath {

    param(
        [Parameter(Mandatory)]
        [string]$Theme
    )

    return Join-Path `
        $PoshThemesDir `
        "$Theme.omp.json"
}


function Initialize-PoshTheme {

    param(
        [Parameter(Mandatory)]
        [string]$Theme
    )

    if (-not (Get-Command oh-my-posh -ErrorAction SilentlyContinue)) {
        Write-Host "[ATTENTION] Oh My Posh is not installed." `
            -ForegroundColor Yellow
        return $false
    }

    $ThemePath = Get-PoshThemePath -Theme $Theme

    if (-not (Test-Path -LiteralPath $ThemePath -PathType Leaf)) {

        Write-Host "[ATTENTION] Theme not found: $Theme" `
            -ForegroundColor Yellow

        return $false
    }

    try {

        $InitScript = & oh-my-posh init pwsh --config $ThemePath

        if ($LASTEXITCODE -ne 0) {
            throw "Oh My Posh initialization failed."
        }

        $InitScript | Invoke-Expression

        return $true
    }
    catch {

        Write-Host "[ERROR] $($_.Exception.Message)" `
            -ForegroundColor Red

        return $false
    }
}


# ============================================================
# OH MY POSH - INITIALIZATION
# ============================================================

$PoshTheme = Get-PoshTheme

$null = Initialize-PoshTheme -Theme $PoshTheme


# ============================================================
# PSREADLINE
# ============================================================

if (Get-Module -ListAvailable -Name PSReadLine) {

    Set-PSReadLineOption -EditMode Vi
}


# ============================================================
# ALIASES
# ============================================================

if (Get-Command edit -ErrorAction SilentlyContinue) {

    Set-Alias -Name e -Value edit
}


# ============================================================
# FUNCTIONS
# ============================================================

function ll {

    Get-ChildItem -Force @args
}


function .. {

    Set-Location ..
}


function ... {

    Set-Location ../..
}


function setPoshED {

    nvim $PROFILE
}


function reloadtPosh {

    . $PROFILE
}


function setPoshCode {

    code $PROFILE
}


# ============================================================
# SYNTAX TEST
# ============================================================

function syntaxTest {

    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Path,

        [switch]$Unblock
    )

    try {

        $ResolvedPath = (
            Resolve-Path -LiteralPath $Path -ErrorAction Stop
        ).Path

        $Tokens = $null
        $Errors = $null

        [System.Management.Automation.Language.Parser]::ParseFile(
            $ResolvedPath,
            [ref]$Tokens,
            [ref]$Errors
        ) | Out-Null

        if ($Errors.Count -gt 0) {

            foreach ($ParseError in $Errors) {

                Write-Host (
                    "[ERROR] Line {0}: {1}" -f
                    $ParseError.Extent.StartLineNumber,
                    $ParseError.Message
                ) -ForegroundColor Red
            }

            return
        }

        Write-Host "[OK] Syntax valid: $ResolvedPath" `
            -ForegroundColor Green

        if (-not $Unblock) {
            return
        }

        $Zone = Get-Item `
            -LiteralPath $ResolvedPath `
            -Stream 'Zone.Identifier' `
            -ErrorAction SilentlyContinue

        if ($null -eq $Zone) {

            Write-Host "[OK] No Internet security mark found." `
                -ForegroundColor Green

            return
        }

        Write-Host "[ATTENTION] File has an Internet security mark." `
            -ForegroundColor Yellow

        $Answer = Read-Host "Remove security mark? [S/N]"

        if ($Answer -notmatch '^[Ss]$') {

            Write-Host "Unblock cancelled."
            return
        }

        Unblock-File `
            -LiteralPath $ResolvedPath `
            -ErrorAction Stop

        Write-Host "[OK] File unblocked: $ResolvedPath" `
            -ForegroundColor Green
    }
    catch {

        Write-Host "[ERROR] $($_.Exception.Message)" `
            -ForegroundColor Red
    }
}


# ============================================================
# OH MY POSH - THEME MANAGEMENT
# ============================================================

function ohmyposh {

    [CmdletBinding()]
    param(
        [string]$changetheme
    )

    if (-not $changetheme) {

        Write-Host "Uso: ohmyposh -changetheme dracula" `
            -ForegroundColor Yellow

        return
    }

    if ($changetheme -notmatch '^[a-zA-Z0-9_-]+$') {

        Write-Host "[ERROR] Invalid theme name." `
            -ForegroundColor Red

        return
    }

    if (-not (Get-Command oh-my-posh -ErrorAction SilentlyContinue)) {

        Write-Host "[ERROR] Oh My Posh is not installed." `
            -ForegroundColor Red

        return
    }

    $ThemeUrl = (
        "https://raw.githubusercontent.com/" +
        "JanDeDobbeleer/oh-my-posh/" +
        "main/themes/$changetheme.omp.json"
    )

    $LocalThemePath = Get-PoshThemePath -Theme $changetheme

    try {

        if (-not (Test-Path -LiteralPath $PoshThemesDir)) {

            New-Item `
                -Path $PoshThemesDir `
                -ItemType Directory `
                -Force | Out-Null
        }

        $TempThemePath = "$LocalThemePath.download"

        try {

            Invoke-WebRequest `
                -Uri $ThemeUrl `
                -OutFile $TempThemePath `
                -ErrorAction Stop

            # Validate JSON before replacing any existing theme.

            $null = Get-Content `
                -LiteralPath $TempThemePath `
                -Raw `
                -ErrorAction Stop |
                ConvertFrom-Json -ErrorAction Stop

            Move-Item `
                -LiteralPath $TempThemePath `
                -Destination $LocalThemePath `
                -Force `
                -ErrorAction Stop
        }
        finally {

            if (Test-Path -LiteralPath $TempThemePath) {

                Remove-Item `
                    -LiteralPath $TempThemePath `
                    -Force
            }
        }

        # Apply the downloaded theme.

        $Applied = Initialize-PoshTheme -Theme $changetheme

        if (-not $Applied) {
            throw "Theme could not be initialized."
        }

        # Persist selection without modifying $PROFILE.

        if (-not (Test-Path -LiteralPath $BootstrapConfigDir)) {

            New-Item `
                -Path $BootstrapConfigDir `
                -ItemType Directory `
                -Force | Out-Null
        }

        Set-Content `
            -LiteralPath $PoshThemeConfig `
            -Value $changetheme `
            -Encoding UTF8 `
            -ErrorAction Stop

        $global:PoshTheme = $changetheme

        Write-Host "[OK] Theme '$changetheme' applied and saved." `
            -ForegroundColor Green
    }
    catch {

        Write-Host "[ERROR] $($_.Exception.Message)" `
            -ForegroundColor Red
    }
}


# ============================================================
# OH MY POSH - LIST THEMES
# ============================================================

function ohmyposh-themes {

    [CmdletBinding()]
    param(
        [string]$Filter = "*"
    )

    if (-not (Get-Command oh-my-posh -ErrorAction SilentlyContinue)) {

        Write-Host "[ERROR] Oh My Posh is not installed." `
            -ForegroundColor Red

        return
    }

    Write-Host "Consultando lista de temas..." `
        -ForegroundColor Yellow

    $ApiUrl = (
        "https://api.github.com/repos/" +
        "JanDeDobbeleer/oh-my-posh/contents/themes"
    )

    try {

        $Files = Invoke-RestMethod `
            -Uri $ApiUrl `
            -Headers @{ "User-Agent" = "WindowsBootstrap" } `
            -ErrorAction Stop
    }
    catch {

        Write-Host "[ERROR] Unable to retrieve theme list." `
            -ForegroundColor Red

        return
    }

    $Themes = @(
        $Files |
            Where-Object {
                $_.name -like "$Filter.omp.json"
            } |
            Sort-Object name
    )

    if ($Themes.Count -eq 0) {

        Write-Host "No se encontraron temas con el filtro '$Filter'." `
            -ForegroundColor Yellow

        return
    }

    Write-Host "Se encontraron $($Themes.Count) temas." `
        -ForegroundColor Green

    foreach ($Theme in $Themes) {

        $Name = $Theme.name -replace '\.omp\.json$', ''

        Write-Host ""
        Write-Host "--------------------------------------------------" `
            -ForegroundColor DarkGray

        Write-Host "Tema: $Name" `
            -ForegroundColor Cyan

        Write-Host "--------------------------------------------------" `
            -ForegroundColor DarkGray

        # Preview without changing the saved theme.

        & oh-my-posh print primary --config $Theme.download_url

        Write-Host ""

        $Choice = Read-Host `
            "[Enter] Siguiente | [S] Aplicar | [Q] Salir"

        switch ($Choice.ToLowerInvariant()) {

            "s" {

                ohmyposh -changetheme $Name
                return
            }

            "q" {

                Write-Host "Saliendo sin aplicar cambios." `
                    -ForegroundColor Yellow

                return
            }

            default {
                continue
            }
        }
    }
}


# ============================================================
# STARTUP - SYSTEM INFO & COLORSCRIPTS
# ============================================================

if (Get-Command fastfetch -ErrorAction SilentlyContinue) {

    fastfetch
}


if (Get-Command colorscript -ErrorAction SilentlyContinue) {

    colorscript show batman-compact
}