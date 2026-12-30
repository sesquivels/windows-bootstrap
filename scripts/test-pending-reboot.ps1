#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap - Pending Reboot v0.5.1

.DESCRIPTION
    Read-only Windows pending reboot diagnostic.

    Checks:
    - Component-Based Servicing
    - Windows Update
    - Pending file rename operations

    Compatible with:
    - Windows PowerShell 5.1
    - PowerShell 7

.EXITCODES
    0 - Validated
    1 - Failed
    2 - Attention
    3 - RebootRequired

.NOTES
    PendingFileRenameOperations alone produces Attention.

    This is a bootstrap policy decision, not a guarantee
    that a restart is unnecessary.

    No registry modifications or automatic restarts.
#>

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Write-Section {
    param([string]$Title)

    Write-Host ''
    Write-Host '=============================================='
    Write-Host " $Title"
    Write-Host '=============================================='
}

Write-Section 'Windows Bootstrap - Pending Reboot v0.5.1'

try {

    if ([Environment]::OSVersion.Platform -ne
        [PlatformID]::Win32NT) {

        throw 'This diagnostic requires Windows.'
    }

    $Indicators = @()

    Write-Section 'Reboot Indicators'

    # --------------------------------------------------------
    # Component-Based Servicing
    # --------------------------------------------------------

    $CbsPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'

    $CbsPending = Test-Path -LiteralPath $CbsPath

    if ($CbsPending) {
        Write-Host '[PENDING] Component-Based Servicing'
        $Indicators += 'CBS'
    }
    else {
        Write-Host '[OK] Component-Based Servicing'
    }

    # --------------------------------------------------------
    # Windows Update
    # --------------------------------------------------------

    $WuPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'

    $WuPending = Test-Path -LiteralPath $WuPath

    if ($WuPending) {
        Write-Host '[PENDING] Windows Update'
        $Indicators += 'WindowsUpdate'
    }
    else {
        Write-Host '[OK] Windows Update'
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
    $PendingOperationCount = 0

    if ($PendingEntryCount -gt 0) {

        # REG_MULTI_SZ contains source/destination pairs.
        # An empty destination commonly indicates deletion.

        if (($PendingEntryCount % 2) -ne 0) {
            throw "Unexpected PendingFileRenameOperations entry count: $PendingEntryCount"
        }

        $PendingOperationCount = [int]($PendingEntryCount / 2)

        Write-Host '[ATTENTION] Pending file operations'
        Write-Host "Registry entries: $PendingEntryCount"
        Write-Host "Operations: $PendingOperationCount"

        $Indicators += 'PendingFileRenameOperations'
    }
    else {
        Write-Host '[OK] Pending file operations'
    }

    # --------------------------------------------------------
    # Diagnostic summary
    # --------------------------------------------------------

    Write-Section 'Diagnostic Summary'

    $RebootRequired = $CbsPending -or $WuPending
    $FileOperationsPending = $PendingOperationCount -gt 0

    if ($RebootRequired) {

        Write-Host 'Reboot indicators detected.'
        Write-Host "Indicators: $($Indicators -join ', ')"
        Write-Host 'Status: RebootRequired'
        Write-Host 'Exit code: 3'
        Write-Host ''
        Write-Host 'Restart Windows manually before continuing.'
        Write-Host 'No changes were made.'

        exit 3
    }

    if ($FileOperationsPending) {

        Write-Host 'Pending file operations detected.'
        Write-Host "Operations: $PendingOperationCount"
        Write-Host 'Status: Attention'
        Write-Host 'Exit code: 2'
        Write-Host ''
        Write-Host 'Review pending operations if necessary.'
        Write-Host 'No changes were made.'

        exit 2
    }

    Write-Host 'No pending reboot indicators detected.'
    Write-Host 'Status: Validated'
    Write-Host 'Exit code: 0'
    Write-Host ''
    Write-Host 'No changes were made.'

    exit 0
}
catch {

    Write-Section 'Diagnostic Error'

    Write-Host "[ERROR] $($_.Exception.Message)"
    Write-Host 'Status: Failed'
    Write-Host 'Exit code: 1'

    exit 1
}