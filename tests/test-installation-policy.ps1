#Requires -Version 5.1

<#
.SYNOPSIS
    Windows Bootstrap v0.5.2 - Installation Policy Tests

.DESCRIPTION
    Automated tests for Assert-InstallationReady.

    Uses simulated JSON diagnostics and user responses.

    No software installation.
    No registry modification.
    No Windows restart.

    Compatible with PowerShell 5.1 and 7.
#>

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ============================================================
# CONFIGURATION
# ============================================================

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$BootstrapPath = Join-Path $ProjectRoot 'bootstrap.ps1'

$TestRoot = Join-Path $env:TEMP (
    'WindowsBootstrapPolicyTest-' +
    [guid]::NewGuid().ToString('N')
)

$PendingRebootScript = Join-Path $TestRoot 'mock-reboot.ps1'

$Install = $true
$StageResults = @()
$AuthorizedRebootFingerprints = @{}

$MockAnswer = ''
$ReadHostCalls = 0

$Passed = 0
$Failed = 0

$FingerprintA = 'A' * 64
$FingerprintB = 'B' * 64

# ============================================================
# MOCKED BOOTSTRAP HELPERS
# ============================================================

function Write-Section {
    param([string]$Title)

    Write-Host ''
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

# ============================================================
# MOCK DIAGNOSTIC
# ============================================================

function Set-MockDiagnostic {
    param(
        [int]$Code,
        [string]$Status,
        [string]$Fingerprint = ''
    )

    $Indicators = @()
    $Operations = 0

    if ($Code -eq 2) {
        $Indicators = @('PendingFileRenameOperations')
        $Operations = 9
    }

    if ($Code -eq 3) {
        $Indicators = @('WindowsUpdate')
    }

    $Diagnostic = [PSCustomObject]@{
        Status            = $Status
        ExitCode          = $Code
        Indicators        = $Indicators
        PendingOperations = $Operations
        Fingerprint       = $Fingerprint
    }

    $JsonText = $Diagnostic |
        ConvertTo-Json -Depth 5 -Compress

    $EncodedJson = [Convert]::ToBase64String(
        [System.Text.Encoding]::UTF8.GetBytes($JsonText)
    )

    $MockScript = @'
param([switch]$Json)

$Payload = [System.Text.Encoding]::UTF8.GetString(
    [Convert]::FromBase64String('__PAYLOAD__')
)

Write-Output $Payload

exit __EXITCODE__
'@

    $MockScript = $MockScript.Replace(
        '__PAYLOAD__',
        $EncodedJson
    )

    $MockScript = $MockScript.Replace(
        '__EXITCODE__',
        [string]$Code
    )

    Set-Content `
        -LiteralPath $PendingRebootScript `
        -Value $MockScript `
        -Encoding ASCII
}

# ============================================================
# TEST EXECUTION
# ============================================================

function Invoke-PolicyTest {
    param(
        [string]$Name,
        [int]$DiagnosticCode,
        [string]$DiagnosticStatus,
        [string]$Fingerprint,
        [string]$Answer,
        [bool]$ShouldContinue,
        [string]$ExpectedStatus,
        [int]$ExpectedPrompts,
        [bool]$ResetAuthorization = $false
    )

    $script:StageResults = @()
    $script:MockAnswer = $Answer
    $script:ReadHostCalls = 0

    if ($ResetAuthorization) {
        $script:AuthorizedRebootFingerprints = @{}
    }

    Set-MockDiagnostic `
        -Code $DiagnosticCode `
        -Status $DiagnosticStatus `
        -Fingerprint $Fingerprint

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
        Write-Host "  Reason          : $CaughtError"
    }

    Write-Host ''
}

# ============================================================
# MAIN
# ============================================================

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
    # Extract the real function from bootstrap.ps1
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
    Write-Host ' Windows Bootstrap - Policy Tests v0.5.2'
    Write-Host '=============================================='
    Write-Host ''

    # --------------------------------------------------------
    # Test 1: Validated
    # --------------------------------------------------------

    Invoke-PolicyTest `
        -Name 'Validated allows continuation' `
        -DiagnosticCode 0 `
        -DiagnosticStatus 'Validated' `
        -Fingerprint '' `
        -Answer '' `
        -ShouldContinue $true `
        -ExpectedStatus 'None' `
        -ExpectedPrompts 0 `
        -ResetAuthorization $true

    # --------------------------------------------------------
    # Test 2: New fingerprint accepted
    # --------------------------------------------------------

    Invoke-PolicyTest `
        -Name 'New fingerprint requires authorization' `
        -DiagnosticCode 2 `
        -DiagnosticStatus 'Attention' `
        -Fingerprint $FingerprintA `
        -Answer 'CONTINUE' `
        -ShouldContinue $true `
        -ExpectedStatus 'Attention' `
        -ExpectedPrompts 1

    # --------------------------------------------------------
    # Test 3: Same fingerprint reused
    # --------------------------------------------------------

    Invoke-PolicyTest `
        -Name 'Authorized fingerprint skips confirmation' `
        -DiagnosticCode 2 `
        -DiagnosticStatus 'Attention' `
        -Fingerprint $FingerprintA `
        -Answer '' `
        -ShouldContinue $true `
        -ExpectedStatus 'None' `
        -ExpectedPrompts 0

    # --------------------------------------------------------
    # Test 4: Different fingerprint
    # --------------------------------------------------------

    Invoke-PolicyTest `
        -Name 'Changed fingerprint requires authorization' `
        -DiagnosticCode 2 `
        -DiagnosticStatus 'Attention' `
        -Fingerprint $FingerprintB `
        -Answer 'CONTINUE' `
        -ShouldContinue $true `
        -ExpectedStatus 'Attention' `
        -ExpectedPrompts 1

    # --------------------------------------------------------
    # Test 5: Attention rejected
    # --------------------------------------------------------

    Invoke-PolicyTest `
        -Name 'Rejected Attention blocks installation' `
        -DiagnosticCode 2 `
        -DiagnosticStatus 'Attention' `
        -Fingerprint $FingerprintA `
        -Answer 'NO' `
        -ShouldContinue $false `
        -ExpectedStatus 'Attention' `
        -ExpectedPrompts 1 `
        -ResetAuthorization $true

    # --------------------------------------------------------
    # Test 6: RebootRequired
    # --------------------------------------------------------

    Invoke-PolicyTest `
        -Name 'RebootRequired blocks installation' `
        -DiagnosticCode 3 `
        -DiagnosticStatus 'RebootRequired' `
        -Fingerprint '' `
        -Answer '' `
        -ShouldContinue $false `
        -ExpectedStatus 'RebootRequired' `
        -ExpectedPrompts 0

    # --------------------------------------------------------
    # Test 7: Failed diagnostic
    # --------------------------------------------------------

    Invoke-PolicyTest `
        -Name 'Diagnostic failure blocks installation' `
        -DiagnosticCode 1 `
        -DiagnosticStatus 'Failed' `
        -Fingerprint '' `
        -Answer '' `
        -ShouldContinue $false `
        -ExpectedStatus 'Failed' `
        -ExpectedPrompts 0

    # --------------------------------------------------------
    # Test 8: New execution
    # --------------------------------------------------------

    Invoke-PolicyTest `
        -Name 'New execution requires new authorization' `
        -DiagnosticCode 2 `
        -DiagnosticStatus 'Attention' `
        -Fingerprint $FingerprintA `
        -Answer 'CONTINUE' `
        -ShouldContinue $true `
        -ExpectedStatus 'Attention' `
        -ExpectedPrompts 1 `
        -ResetAuthorization $true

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