# HAS-003: validate machine profiles and package group references.
# PowerShell 7.4+; read-only, synthetic negative tests.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$schemaPath = Join-Path $root 'schemas/machine.schema.json'
$machinesDir = Join-Path $root 'machines'
$packagesDir = Join-Path $root 'packages'
$failures = 0
$tested = 0

function Assert-PackageGroups {
    param([string[]]$Groups, [string]$PackageDirectory)
    foreach ($group in $Groups) {
        $manifestPath = Join-Path $PackageDirectory ($group + '.json')
        if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "Missing package group: $group" }
        $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json -ErrorAction Stop
        $ids = @($manifest.Sources | ForEach-Object { $_.Packages } | ForEach-Object { $_.PackageIdentifier })
        if ($ids.Count -eq 0) { throw "Package group has no packages: $group" }
        if (@($ids | Where-Object { [string]::IsNullOrWhiteSpace($_) }).Count -gt 0) { throw "Empty package identifier in $group" }
    }
}

$profiles = @(Get-ChildItem -LiteralPath $machinesDir -Filter '*.json' -File)
if ($profiles.Count -eq 0) { Write-Host '[FAIL] No machine profiles'; exit 1 }
foreach ($file in $profiles) {
    try {
        $json = Get-Content -LiteralPath $file.FullName -Raw
        if (-not (Test-Json -Json $json -SchemaFile $schemaPath -ErrorAction Stop)) { throw 'Schema validation returned false' }
        $profile = $json | ConvertFrom-Json -ErrorAction Stop
        if ($file.BaseName -ne $profile.machineId) { throw 'Filename and machineId differ' }
        Assert-PackageGroups -Groups @($profile.packageGroups) -PackageDirectory $packagesDir
        Write-Host "[PASS] $($profile.machineId): schema and package groups" -ForegroundColor Green
        $tested++
    } catch {
        Write-Host "[FAIL] $($file.Name): $($_.Exception.Message)" -ForegroundColor Red
        $failures++
    }
}

try {
    $known = Get-Content -LiteralPath $profiles[0].FullName -Raw | ConvertFrom-Json -ErrorAction Stop
    $known.machineId = 'INVALID ID'
    $badJson = ConvertTo-Json -InputObject $known -Depth 20 -Compress
    $invalidAccepted = Test-Json -Json $badJson -SchemaFile $schemaPath -ErrorAction SilentlyContinue
    if ($invalidAccepted -ne $false) { throw 'Invalid machineId was not rejected' }
    Write-Host '[PASS] invalid machineId rejected' -ForegroundColor Green
} catch {
    Write-Host "[FAIL] negative schema test: $($_.Exception.Message)" -ForegroundColor Red
    $failures++
}

try {
    $rejected = $false
    try {
        Assert-PackageGroups -Groups @('group-that-does-not-exist') -PackageDirectory $packagesDir
    } catch {
        if ($_.Exception.Message -like '*Missing package group:*') { $rejected = $true }
        else { throw }
    }
    if (-not $rejected) { throw 'Unknown package group was not rejected' }
    Write-Host '[PASS] missing package group rejected' -ForegroundColor Green
} catch {
    Write-Host "[FAIL] missing group test: $($_.Exception.Message)" -ForegroundColor Red
    $failures++
}

if ($failures -gt 0) { Write-Host "HAS-003: FAILED ($failures failures)"; exit 1 }
Write-Host "HAS-003: PASS ($tested machine profile(s), 2 negative checks)" -ForegroundColor Green
exit 0
