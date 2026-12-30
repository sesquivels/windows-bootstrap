#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap - Windows Update Diagnostic v0.5

.DESCRIPTION
    Read-only Windows Update diagnostic.

    Checks:
    - Windows version
    - Update services
    - Available software updates
    - Pending reboot indicators

    Exit codes:
      0 = Validated
      1 = Failed
      2 = Attention
      3 = RebootRequired

    Does not install updates or restart Windows.
#>

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Section {
    param([string]$Title)

    Write-Host ""
    Write-Host "==============================================" -ForegroundColor Cyan
    Write-Host " $Title" -ForegroundColor Cyan
    Write-Host "==============================================" -ForegroundColor Cyan
}

$PendingReboot = $false
$UpdateCount = 0
$ScanSucceeded = $false
$ExitCode = 1

try {

    Write-Section "Windows Bootstrap - Windows Update v0.5"

    # --------------------------------------------------------
    # Operating system
    # --------------------------------------------------------

    Write-Section "Operating System"

    $OS = Get-CimInstance Win32_OperatingSystem

    Write-Host "Name    : $($OS.Caption)"
    Write-Host "Version : $($OS.Version)"
    Write-Host "Build   : $($OS.BuildNumber)"

    # --------------------------------------------------------
    # Update services
    # --------------------------------------------------------

    Write-Section "Update Services"

    $Services = @("wuauserv", "UsoSvc", "BITS")

    foreach ($Name in $Services) {

        $Service = Get-Service -Name $Name -ErrorAction SilentlyContinue

        if ($Service) {
            Write-Host "$($Service.Name): $($Service.Status)"
        }
        else {
            Write-Host "[MISSING] $Name" -ForegroundColor Yellow
        }
    }

    # --------------------------------------------------------
    # Pending reboot indicators
    # --------------------------------------------------------

    Write-Section "Pending Reboot"

    $RebootKeys = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired"
    )

    foreach ($Key in $RebootKeys) {

        if (Test-Path -LiteralPath $Key) {

            $PendingReboot = $true

            Write-Host "[PENDING] $Key" -ForegroundColor Yellow
        }
    }

    if (-not $PendingReboot) {

        Write-Host "No pending reboot detected by checked indicators." `
            -ForegroundColor Green
    }

    # --------------------------------------------------------
    # Windows Update scan
    # --------------------------------------------------------

    Write-Section "Available Updates"

    Write-Host "Searching for applicable software updates..."

    $Session = New-Object -ComObject Microsoft.Update.Session
    $Searcher = $Session.CreateUpdateSearcher()

    $Result = $Searcher.Search(
        "IsInstalled=0 and IsHidden=0 and Type='Software'"
    )

    $UpdateCount = $Result.Updates.Count
    $ScanSucceeded = $true

    Write-Host "Available updates: $UpdateCount"

    foreach ($Update in $Result.Updates) {
        Write-Host " - $($Update.Title)"
    }

    # --------------------------------------------------------
    # Determine result
    # --------------------------------------------------------

    if ($PendingReboot) {
        $ExitCode = 3
        $Status = "RebootRequired"
    }
    elseif ($UpdateCount -gt 0) {
        $ExitCode = 2
        $Status = "Attention"
    }
    else {
        $ExitCode = 0
        $Status = "Validated"
    }

    # --------------------------------------------------------
    # Summary
    # --------------------------------------------------------

    Write-Section "Diagnostic Summary"

    Write-Host "Scan completed : $ScanSucceeded"
    Write-Host "Updates found  : $UpdateCount"
    Write-Host "Pending reboot : $PendingReboot"
    Write-Host "Status         : $Status"
    Write-Host "Exit code      : $ExitCode"

    switch ($ExitCode) {

        0 {
            Write-Host "[OK] No pending updates or reboot indicators found." `
                -ForegroundColor Green
        }

        2 {
            Write-Host "[ATTENTION] Software updates are available." `
                -ForegroundColor Yellow
        }

        3 {
            Write-Host "[REBOOT REQUIRED] Pending reboot indicator detected." `
                -ForegroundColor Yellow
        }
    }

    Write-Host ""
    Write-Host "No updates were installed by this script." `
        -ForegroundColor Green
}
catch {

    $ExitCode = 1

    Write-Host ""
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
}

exit $ExitCode