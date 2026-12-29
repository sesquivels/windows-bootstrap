#Requires -Version 7.0

# ============================================================
# WINDOWS BOOTSTRAP - POWERSHELL 7 PROFILE
# ============================================================

# ============================================================
# OH MY POSH
# ============================================================

if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    oh-my-posh init pwsh --config takuya | Invoke-Expression
}

# ============================================================
# PSREADLINE
# ============================================================

if (Get-Module -ListAvailable -Name PSReadLine) {
    Import-Module PSReadLine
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
    if (Get-Command nvim -ErrorAction SilentlyContinue) {
        nvim $PROFILE
    }
}

function reloadtPosh {
    . $PROFILE
}

function setPoshCode {
    if (Get-Command codium -ErrorAction SilentlyContinue) {
        codium $PROFILE
    }
}

# ============================================================
# FASTFETCH
# ============================================================

if (Get-Command fastfetch -ErrorAction SilentlyContinue) {
    fastfetch
}

# ============================================================
# PS-COLORSCRIPTS
# ============================================================

if (Get-Module -ListAvailable -Name PS-ColorScripts) {

    Import-Module PS-ColorScripts -ErrorAction SilentlyContinue

    if (Get-Command colorscript -ErrorAction SilentlyContinue) {
        colorscript random
    }
}