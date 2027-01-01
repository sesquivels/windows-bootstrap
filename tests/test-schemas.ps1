# HAS-002 regression / HAS-003 configuration selection contract.
# PowerShell 7.4+; synthetic cases only.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$schemaDir = Join-Path $root 'schemas'
$baseBackup = @{schemaVersion='1.0';backupId='synthetic-001';machineId='thinkpad-t490';createdAtUtc='2026-12-30T00:00:00Z';toolVersion='0.0-test';sourceOS=@{name='Windows 11'};selectedPackageGroups=@('essential','development');selectedConfigurationSets=@('powershell-profile','windows-terminal');packages=@();files=@(@{relativePath='profiles/test.ps1';sha256=('a' * 64);sizeBytes=5;logicalTarget='powershell-profile'})}
function Copy-Case($value) { return (ConvertFrom-Json -InputObject (ConvertTo-Json -InputObject $value -Depth 30) -AsHashtable) }
$invalidBackup = Copy-Case $baseBackup
$invalidBackup.selectedPackageGroups = @('essential','unknown')
$cases = @(
    @{Name='machine';Valid=@{schemaVersion='1.0';machineId='thinkpad-t490';displayName='Synthetic ThinkPad';packageGroups=@('essential');configurationSets=@('powershell')};Invalid=@{schemaVersion='1.0';machineId='INVALID ID';displayName='Synthetic ThinkPad';packageGroups=@('essential');configurationSets=@('powershell')}},
    @{Name='backup';Valid=$baseBackup;Invalid=$invalidBackup},
    @{Name='catalog';Valid=@{catalogVersion='1.0';entries=@(@{backupId='synthetic-001';machineId='thinkpad-t490';createdAtUtc='2026-12-30T00:00:00Z';schemaVersion='1.0';toolVersion='0.0-test';availability='Unknown';integrityStatus='Unknown'})};Invalid=@{catalogVersion='1.0';entries=@(@{backupId='synthetic-001';machineId='thinkpad-t490';createdAtUtc='2026-12-30T00:00:00Z';schemaVersion='1.0';toolVersion='0.0-test';availability='DefinitelySynced';integrityStatus='Unknown'})}},
    @{Name='recovery-state';Valid=@{schemaVersion='1.0';runId='synthetic-run';backupId='synthetic-001';machineId='thinkpad-t490';startedAtUtc='2026-12-30T00:00:00Z';updatedAtUtc='2026-12-30T00:00:00Z';currentStage='prepare';stageStatuses=@{prepare='Pending'};pendingReboot=$false};Invalid=@{schemaVersion='1.0';runId='synthetic-run';backupId='synthetic-001';machineId='thinkpad-t490';startedAtUtc='2026-12-30T00:00:00Z';updatedAtUtc='2026-12-30T00:00:00Z';currentStage='prepare';stageStatuses=@{prepare='Imaginary'};pendingReboot=$false}}
)
$failures = 0
foreach ($case in $cases) {
    $path = Join-Path $schemaDir ($case.Name + '.schema.json')
    try {
        $null = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -ErrorAction Stop
        $accepted = Test-Json -Json (ConvertTo-Json -InputObject $case.Valid -Depth 30 -Compress) -SchemaFile $path -ErrorAction Stop -WarningAction SilentlyContinue
        $rejected = Test-Json -Json (ConvertTo-Json -InputObject $case.Invalid -Depth 30 -Compress) -SchemaFile $path -ErrorAction SilentlyContinue -WarningAction SilentlyContinue
        if ($accepted -ne $true -or $rejected -ne $false) { throw "valid=$accepted invalid=$rejected" }
        Write-Host "[PASS] $($case.Name): valid accepted, invalid rejected" -ForegroundColor Green
    } catch { Write-Host "[FAIL] $($case.Name): $($_.Exception.Message)" -ForegroundColor Red; $failures++ }
}
$backupSchema = Join-Path $schemaDir 'backup.schema.json'
$negativeVariants = @('unknown', 'duplicate', 'missing', 'wrong-type')
foreach ($variant in $negativeVariants) {
    try {
        $candidate = Copy-Case $baseBackup
        switch ($variant) {
            'unknown' { $candidate.selectedConfigurationSets = @('powershell-profile','not-a-configuration') }
            'duplicate' { $candidate.selectedConfigurationSets = @('powershell-profile','powershell-profile') }
            'missing' { $candidate.Remove('selectedConfigurationSets') }
            'wrong-type' { $candidate.selectedConfigurationSets = 'powershell-profile' }
        }
        $result = Test-Json -Json (ConvertTo-Json -InputObject $candidate -Depth 30 -Compress) -SchemaFile $backupSchema -ErrorAction SilentlyContinue -WarningAction SilentlyContinue
        if ($result -ne $false) { throw "unexpected result=$result" }
        Write-Host "[PASS] selectedConfigurationSets: $variant rejected" -ForegroundColor Green
    } catch { Write-Host "[FAIL] selectedConfigurationSets: $variant - $($_.Exception.Message)" -ForegroundColor Red; $failures++ }
}
try {
    $empty = Copy-Case $baseBackup
    $empty.selectedConfigurationSets = @()
    $result = Test-Json -Json (ConvertTo-Json -InputObject $empty -Depth 30 -Compress) -SchemaFile $backupSchema -ErrorAction Stop -WarningAction SilentlyContinue
    if ($result -ne $true) { throw 'empty selection rejected' }
    Write-Host '[PASS] selectedConfigurationSets: empty selection accepted' -ForegroundColor Green
} catch { Write-Host "[FAIL] selectedConfigurationSets: empty - $($_.Exception.Message)" -ForegroundColor Red; $failures++ }
if ($failures -gt 0) { Write-Host "HAS-003 schema regression: FAILED ($failures)"; exit 1 }
Write-Host 'HAS-003 schema regression: PASS (4 schema cases, 5 configuration checks)' -ForegroundColor Green
exit 0
