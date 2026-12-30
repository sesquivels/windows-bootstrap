#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap v0.5.1 - Installation Policy Tests

.DESCRIPTION
    Tests Assert-InstallationReady using simulated exit codes.

    No application installations.
    No registry modifications.
    No Windows restart.
    No execution of bootstrap.ps1 main workflow.
#>

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$BootstrapPath = Join-Path $ProjectRoot 'bootstrap.ps1'

$TestRoot = Join-Path $env:TEMP (
    'WindowsBootstrapPolicyTest-' +
    [guid]::NewGuid().ToString('N')
)

$PendingRebootScript = Join-Path $TestRoot 'mock-reboot.ps1'

$Install = $true
$StageResults = @()
$MockAnswer = ''
$ReadHostCalls = 0

$Passed = 0
$Failed = 0

function Write-Section {
    param([string]$Title)

    Write-Host ""
    Write-Host "=== $Title ==="
}

function Add-StageResult {
    param(
        [string]$Stage,
        [string]$Status,
        [string]$Details
    )

    $script:StageResults += [PSCustomObject]@{
        Stage   = $Stage
        Status  = $Status
        Details = $Details
    }
}

function Read-Host {
    param([string]$Prompt)

    $script:ReadHostCalls++

    return $script:MockAnswer
}

function Set-MockExitCode {
    param([int]$Code)

    Set-Content `
        -LiteralPath $PendingRebootScript `
        -Value "exit $Code" `
        -Encoding ASCII
}

function Invoke-PolicyTest {
    param(
        [string]$Name,
        [int]$DiagnosticCode,
        [string]$Answer,
        [bool]$ShouldContinue,
        [string]$ExpectedStatus,
        [int]$ExpectedPrompts
    )

    $script:StageResults = @()
    $script:MockAnswer = $Answer
    $script:ReadHostCalls = 0

    Set-MockExitCode -Code $DiagnosticCode

    $Continued = $false
    $CaughtError = $null

    try {
        Assert-InstallationReady -BeforeStage 'TestCategory'
        $Continued = $true
    }
    catch {
        $CaughtError = $_.Exception.Message
    }

    $ActualStatus = 'None'

    if ($script:StageResults.Count -gt 0) {
        $ActualStatus = $script:StageResults[-1].Status
    }

    $Success = (
        ($Continued -eq $ShouldContinue) -and
        ($ActualStatus -eq $ExpectedStatus) -and
        ($script:ReadHostCalls -eq $ExpectedPrompts)
    )

    if ($Success) {
        $script:Passed++
        Write-Host "[PASS] $Name" -ForegroundColor Green
    }
    else {
        $script:Failed++
        Write-Host "[FAIL] $Name" -ForegroundColor Red
    }

    Write-Host "  Diagnostic code : $DiagnosticCode"
    Write-Host "  Continued       : $Continued"
    Write-Host "  Stage status    : $ActualStatus"
    Write-Host "  Prompts         : $script:ReadHostCalls"

    if ($CaughtError) {
        Write-Host "  Stopped because : $CaughtError"
    }

    Write-Host ""
}

try {

    if (-not (Test-Path -LiteralPath $BootstrapPath -PathType Leaf)) {
        throw "bootstrap.ps1 not found: $BootstrapPath"
    }

    New-Item `
        -ItemType Directory `
        -Path $TestRoot `
        -Force |
        Out-Null

    # --------------------------------------------------------
    # Extract the real function without running bootstrap.ps1
    # --------------------------------------------------------

    $Tokens = $null
    $ParseErrors = $null

    $Ast = [System.Management.Automation.Language.Parser]::ParseFile(
        $BootstrapPath,
        [ref]$Tokens,
        [ref]$ParseErrors
    )

    if ($ParseErrors.Count -gt 0) {
        throw 'bootstrap.ps1 contains syntax errors.'
    }

    $Functions = @(
        $Ast.FindAll({
            param($Node)

            $Node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
            $Node.Name -eq 'Assert-InstallationReady'

        }, $true)
    )

    if ($Functions.Count -ne 1) {
        throw 'Expected exactly one Assert-InstallationReady function.'
    }

    $FunctionSource = $Functions[0].Extent.Text

    . ([scriptblock]::Create($FunctionSource))

    Write-Host ''
    Write-Host '=============================================='
    Write-Host ' Windows Bootstrap - Policy Tests v0.5.1'
    Write-Host '=============================================='
    Write-Host ''
    Write-Host 'Using real Assert-InstallationReady function.'
    Write-Host 'Using simulated pending reboot diagnostics.'
    Write-Host ''

    # --------------------------------------------------------
    # Test cases
    # --------------------------------------------------------

    Invoke-PolicyTest `
        -Name 'Validated allows continuation' `
        -DiagnosticCode 0 `
        -Answer '' `
        -ShouldContinue $true `
        -ExpectedStatus 'None' `
        -ExpectedPrompts 0

    Invoke-PolicyTest `
        -Name 'Attention accepted allows continuation' `
        -DiagnosticCode 2 `
        -Answer 'CONTINUE' `
        -ShouldContinue $true `
        -ExpectedStatus 'Attention' `
        -ExpectedPrompts 1

    Invoke-PolicyTest `
        -Name 'Attention rejected stops installation' `
        -DiagnosticCode 2 `
        -Answer 'NO' `
        -ShouldContinue $false `
        -ExpectedStatus 'Attention' `
        -ExpectedPrompts 1

    Invoke-PolicyTest `
        -Name 'RebootRequired blocks installation' `
        -DiagnosticCode 3 `
        -Answer '' `
        -ShouldContinue $false `
        -ExpectedStatus 'RebootRequired' `
        -ExpectedPrompts 0

    Invoke-PolicyTest `
        -Name 'Diagnostic failure blocks installation' `
        -DiagnosticCode 1 `
        -Answer '' `
        -ShouldContinue $false `
        -ExpectedStatus 'Failed' `
        -ExpectedPrompts 0

    # --------------------------------------------------------
    # Summary
    # --------------------------------------------------------

    Write-Host '=============================================='
    Write-Host ' Test Summary'
    Write-Host '=============================================='

    Write-Host "Passed: $Passed"
    Write-Host "Failed: $Failed"

    if ($Failed -gt 0) {
        exit 1
    }

    Write-Host ''
    Write-Host '[OK] All installation policy tests passed.' `
        -ForegroundColor Green

    exit 0
}
catch {

    Write-Host ''
    Write-Host "[ERROR] $($_.Exception.Message)" `
        -ForegroundColor Red

    exit 1
}
finally {

    if (Test-Path -LiteralPath $TestRoot) {
        Remove-Item `
            -LiteralPath $TestRoot `
            -Recurse `
            -Force `
            -ErrorAction SilentlyContinue
    }
}