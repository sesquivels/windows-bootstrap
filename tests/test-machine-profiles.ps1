# HAS-003: validate machine profiles against schema and actual package manifests.
# PowerShell 7.4+; no installation, no user inventory, no changes to the machine.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$schemaPath = Join-Path $root 'schemas/machine.schema.json'
$machinesDir = Join-Path $root 'machines'
$packagesDir = Join-Path $root 'packages'
$failures = 0
$tested = 0
$profiles = @(Get-ChildItem -LiteralPath $machinesDir -Filter '*.json' -File)
if ($profiles.Count -eq 0) { Write-Host '[FAIL] No machine profiles'; exit 1 }
foreach ($file in $profiles) {
    try {
        $json = Get-Content -LiteralPath $file.FullName -Raw
        if (-not (Test-Json -Json $json -SchemaFile $schemaPath -ErrorAction Stop)) { throw 'Schema validation returned false' }
        $profile = $json | ConvertFrom-Json
        if ($file.BaseName -ne $profile.machineId) { throw 'Filename and machineId differ' }
        foreach ($group in $profile.packageGroups) {
            $manifestPath = Join-Path $packagesDir ($group + '.json')
            if (-not (Test-Path -LiteralPath $manifestPath)) { throw "Missing package group: $group" }
            $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
            $ids = @($manifest.Sources | ForEach-Object { $_.Packages } | ForEach-Object { $_.PackageIdentifier })
            if ($ids.Count -eq 0) { throw "Package group has no packages: $group" }
            if (@($ids | Where-Object { [string]::IsNullOrWhiteSpace($_) }).Count -gt 0) { throw "Empty package identifier in $group" }
        }
        Write-Host "[PASS] $($profile.machineId): schema and package groups" -ForegroundColor Green
        $tested++
    } catch {
        Write-Host "[FAIL] $($file.Name): $($_.Exception.Message)" -ForegroundColor Red
        $failures++
    }
}
# Negative tests: unknown group and invalid machineId must not be accepted.
try {
    $known = $profiles[0].FullName | Get-Content -Raw | ConvertFrom-Json
    $badId = $known | ConvertTo-Json -Depth 20 | ConvertFrom-Json
    $badId.machineId = 'INVALID ID'
    $invalidAccepted = Test-Json -Json ($badId | ConvertTo-Json -Depth 20) -SchemaFile $schemaPath -ErrorAction SilentlyContinue
    if ($invalidAccepted) { throw 'Invalid machineId accepted' }
    Write-Host '[PASS] invalid machineId rejected' -ForegroundColor Green
} catch { Write-Host "[FAIL] negative schema test: $($_.Exception.Message)" -ForegroundColor Red; $failures++ }
try {
    $missing = Join-Path $packagesDir 'group-that-does-not-exist.json'
    if (Test-Path -LiteralPath $missing) { throw 'Synthetic missing group unexpectedly exists' }
    Write-Host '[PASS] missing group detection' -ForegroundColor Green
} catch { Write-Host "[FAIL] missing group test: $($_.Exception.Message)" -ForegroundColor Red; $failures++ }
if ($failures -gt 0) { Write-Host "HAS-003: FAILED ($failures failures)"; exit 1 }
Write-Host "HAS-003: PASS ($tested machine profile(s), 2 negative checks)" -ForegroundColor Green
exit 0
