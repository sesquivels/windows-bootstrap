#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap - Pending Reboot v0.5.2

.DESCRIPTION
    Read-only pending reboot diagnostic.

    Checks:
    - Component-Based Servicing
    - Windows Update
    - Pending file rename operations

    Supports human-readable and JSON output.

    Compatible with:
    - Windows PowerShell 5.1
    - PowerShell 7

.PARAMETER Json
    Returns a structured JSON diagnostic.

.EXITCODES
    0 - Validated
    1 - Failed
    2 - Attention
    3 - RebootRequired

.NOTES
    Pending file operations alone produce Attention.

    No registry modifications.
    No automatic restarts.
    No file paths included in JSON output.
#>

[CmdletBinding()]
param(
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ============================================================
# OUTPUT HELPERS
# ============================================================

function Write-Section {
    param([string]$Title)

    if ($Json) {
        return
    }

    Write-Host ''
    Write-Host '=============================================='
    Write-Host " $Title"
    Write-Host '=============================================='
}

function Write-Diagnostic {
    param([string]$Message)

    if (-not $Json) {
        Write-Host $Message
    }
}

# ============================================================
# FINGERPRINT
# ============================================================

function Get-PendingOperationsFingerprint {
    param(
        [string[]]$Entries
    )

    if ($null -eq $Entries -or $Entries.Count -eq 0) {
        return $null
    }

    $Sha256 = [System.Security.Cryptography.SHA256]::Create()

    try {
        $Builder = New-Object System.Text.StringBuilder

        foreach ($Entry in $Entries) {

            if ($null -eq $Entry) {
                $Entry = ''
            }

            [void]$Builder.Append($Entry.Length)
            [void]$Builder.Append(':')
            [void]$Builder.Append($Entry)
        }

        $Bytes = [System.Text.Encoding]::UTF8.GetBytes(
            $Builder.ToString()
        )

        $Hash = $Sha256.ComputeHash($Bytes)

        return [BitConverter]::ToString($Hash).Replace('-', '')
    }
    finally {
        $Sha256.Dispose()
    }
}

# ============================================================
# RESULT OUTPUT
# ============================================================

function Write-DiagnosticResult {
    param(
        [string]$Status,
        [int]$ExitCode,
        [string[]]$Indicators,
        [int]$PendingOperations,
        [string]$Fingerprint,
        [string]$Message
    )

    if ($Json) {

        $Result = [PSCustomObject]@{
            Status            = $Status
            ExitCode          = $ExitCode
            Indicators        = @($Indicators)
            PendingOperations = $PendingOperations
            Fingerprint       = $Fingerprint
        }

        $Result |
            ConvertTo-Json -Depth 5 -Compress |
            Write-Output

        return
    }

    Write-Section 'Diagnostic Summary'

    Write-Host $Message

    if ($Indicators.Count -gt 0) {
        Write-Host "Indicators: $($Indicators -join ', ')"
    }

    if ($PendingOperations -gt 0) {
        Write-Host "Operations: $PendingOperations"
    }

    Write-Host "Status: $Status"
    Write-Host "Exit code: $ExitCode"
    Write-Host ''
    Write-Host 'No changes were made.'
}

# ============================================================
# MAIN DIAGNOSTIC
# ============================================================

$Indicators = @()
$PendingOperationCount = 0
$PendingFingerprint = $null

try {

    Write-Section 'Windows Bootstrap - Pending Reboot v0.5.2'

    if ([Environment]::OSVersion.Platform -ne
        [PlatformID]::Win32NT) {

        throw 'This diagnostic requires Windows.'
    }

    Write-Section 'Reboot Indicators'

    # --------------------------------------------------------
    # Component-Based Servicing
    # --------------------------------------------------------

    $CbsPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'

    $CbsPending = Test-Path -LiteralPath $CbsPath

    if ($CbsPending) {
        Write-Diagnostic '[PENDING] Component-Based Servicing'
        $Indicators += 'CBS'
    }
    else {
        Write-Diagnostic '[OK] Component-Based Servicing'
    }

    # --------------------------------------------------------
    # Windows Update
    # --------------------------------------------------------

    $WuPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'

    $WuPending = Test-Path -LiteralPath $WuPath

    if ($WuPending) {
        Write-Diagnostic '[PENDING] Windows Update'
        $Indicators += 'WindowsUpdate'
    }
    else {
        Write-Diagnostic '[OK] Windows Update'
    }

    # --------------------------------------------------------
    # Pending file rename operations
    # --------------------------------------------------------

    $SessionManagerPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'

    $SessionManager = Get-ItemProperty `
        -LiteralPath $SessionManagerPath `
        -ErrorAction Stop

    $PendingRenames = @()

    $RenameProperty = $SessionManager.PSObject.Properties[
        'PendingFileRenameOperations'
    ]

    if ($null -ne $RenameProperty -and
        $null -ne $RenameProperty.Value) {

        $PendingRenames = @($RenameProperty.Value)
    }

    $PendingEntryCount = $PendingRenames.Count

    if ($PendingEntryCount -gt 0) {

        if (($PendingEntryCount % 2) -ne 0) {
            throw "Unexpected pending rename entry count: $PendingEntryCount"
        }

        $PendingOperationCount = [int]($PendingEntryCount / 2)

        $PendingFingerprint = Get-PendingOperationsFingerprint `
            -Entries $PendingRenames

        Write-Diagnostic '[ATTENTION] Pending file operations'
        Write-Diagnostic "Registry entries: $PendingEntryCount"
        Write-Diagnostic "Operations: $PendingOperationCount"

        $Indicators += 'PendingFileRenameOperations'
    }
    else {
        Write-Diagnostic '[OK] Pending file operations'
    }

    # --------------------------------------------------------
    # Status evaluation
    # --------------------------------------------------------

    $RebootRequired = $CbsPending -or $WuPending
    $FileOperationsPending = $PendingOperationCount -gt 0

    if ($RebootRequired) {

        Write-DiagnosticResult `
            -Status 'RebootRequired' `
            -ExitCode 3 `
            -Indicators $Indicators `
            -PendingOperations $PendingOperationCount `
            -Fingerprint $PendingFingerprint `
            -Message 'Reboot indicators detected.'

        exit 3
    }

    if ($FileOperationsPending) {

        Write-DiagnosticResult `
            -Status 'Attention' `
            -ExitCode 2 `
            -Indicators $Indicators `
            -PendingOperations $PendingOperationCount `
            -Fingerprint $PendingFingerprint `
            -Message 'Pending file operations detected.'

        exit 2
    }

    Write-DiagnosticResult `
        -Status 'Validated' `
        -ExitCode 0 `
        -Indicators $Indicators `
        -PendingOperations 0 `
        -Fingerprint $null `
        -Message 'No pending reboot indicators detected.'

    exit 0
}
catch {

    if ($Json) {

        $Result = [PSCustomObject]@{
            Status            = 'Failed'
            ExitCode          = 1
            Indicators        = @()
            PendingOperations = 0
            Fingerprint       = $null
        }

        $Result |
            ConvertTo-Json -Depth 5 -Compress |
            Write-Output
    }
    else {

        Write-Section 'Diagnostic Error'

        Write-Host "[ERROR] $($_.Exception.Message)"
        Write-Host 'Status: Failed'
        Write-Host 'Exit code: 1'
    }

    exit 1
}