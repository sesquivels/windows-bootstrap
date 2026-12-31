# HAS-002: JSON Schema Draft 2020-12 validation
# PowerShell 7.4+; no user data and no external dependencies.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$schemaDir = Join-Path $root 'schemas'
$cases = @(
    @{ Name = 'machine'; Valid = @{ schemaVersion='1.0'; machineId='thinkpad-t490'; displayName='Synthetic ThinkPad'; packageGroups=@('essential'); configurationSets=@('powershell') }; Invalid = @{ schemaVersion='1.0'; machineId='INVALID ID'; displayName='Synthetic ThinkPad'; packageGroups=@('essential'); configurationSets=@('powershell') } },
    @{ Name = 'backup'; Valid = @{ schemaVersion='1.0'; backupId='synthetic-001'; machineId='thinkpad-t490'; createdAtUtc='2026-12-30T00:00:00Z'; toolVersion='0.0-test'; sourceOS=@{name='Windows 11'}; packages=@(); files=@(@{relativePath='profiles/test.ps1'; sha256=('a' * 64); sizeBytes=5; logicalTarget='powershell-profile'}) }; Invalid = @{ schemaVersion='1.0'; backupId='synthetic-001'; machineId='thinkpad-t490'; createdAtUtc='2026-12-30T00:00:00Z'; toolVersion='0.0-test'; sourceOS=@{name='Windows 11'}; packages=@(); files=@(@{relativePath='../escape.txt'; sha256=('a' * 64); sizeBytes=5; logicalTarget='powershell-profile'}) } },
    @{ Name = 'catalog'; Valid = @{ catalogVersion='1.0'; entries=@(@{backupId='synthetic-001';machineId='thinkpad-t490';createdAtUtc='2026-12-30T00:00:00Z';schemaVersion='1.0';toolVersion='0.0-test';availability='Unknown';integrityStatus='Unknown'}) }; Invalid = @{ catalogVersion='1.0'; entries=@(@{backupId='synthetic-001';machineId='thinkpad-t490';createdAtUtc='2026-12-30T00:00:00Z';schemaVersion='1.0';toolVersion='0.0-test';availability='DefinitelySynced';integrityStatus='Unknown'}) } },
    @{ Name = 'recovery-state'; Valid = @{schemaVersion='1.0';runId='synthetic-run';backupId='synthetic-001';machineId='thinkpad-t490';startedAtUtc='2026-12-30T00:00:00Z';updatedAtUtc='2026-12-30T00:00:00Z';currentStage='prepare';stageStatuses=@{prepare='Pending'};pendingReboot=$false}; Invalid = @{schemaVersion='1.0';runId='synthetic-run';backupId='synthetic-001';machineId='thinkpad-t490';startedAtUtc='2026-12-30T00:00:00Z';updatedAtUtc='2026-12-30T00:00:00Z';currentStage='prepare';stageStatuses=@{prepare='Imaginary'};pendingReboot=$false} }
)
$failures = 0
foreach ($case in $cases) {
    $path = Join-Path $schemaDir ($case.Name + '.schema.json')
    if (-not (Test-Path -LiteralPath $path)) { Write-Host "[FAIL] Missing schema: $path"; $failures++; continue }
    try {
        $schemaText = Get-Content -LiteralPath $path -Raw
        $null = $schemaText | ConvertFrom-Json -ErrorAction Stop
        $validJson = ConvertTo-Json -InputObject $case.Valid -Depth 30 -Compress
        $invalidJson = ConvertTo-Json -InputObject $case.Invalid -Depth 30 -Compress
        $validResult = Test-Json -Json $validJson -SchemaFile $path -ErrorAction Stop -WarningAction SilentlyContinue
        $invalidResult = Test-Json -Json $invalidJson -SchemaFile $path -ErrorAction SilentlyContinue -WarningAction SilentlyContinue
        if ($validResult -eq $true -and $invalidResult -eq $false) {
            Write-Host "[PASS] $($case.Name): valid accepted, invalid rejected" -ForegroundColor Green
        } else {
            Write-Host "[FAIL] $($case.Name): valid=$validResult invalid=$invalidResult" -ForegroundColor Red
            $failures++
        }
    } catch {
        Write-Host "[FAIL] $($case.Name): $($_.Exception.Message)" -ForegroundColor Red
        $failures++
    }
}
if ($failures -gt 0) { Write-Host "HAS-002: FAILED ($failures case(s))"; exit 1 }
Write-Host 'HAS-002: PASS (4 schema cases, 8 assertions)' -ForegroundColor Green
exit 0
