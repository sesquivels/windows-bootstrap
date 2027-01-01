# HAS-003: read-only selector contract tests. Requires .NET 8 SDK.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'app/WindowsBootstrap/WindowsBootstrap.csproj'
$profile = Join-Path $root 'machines/thinkpad-t490.json'
$before = (Get-FileHash -LiteralPath $profile -Algorithm SHA256).Hash
$failures = 0
try {
    dotnet build $project --nologo -v quiet
    if ($LASTEXITCODE -ne 0) { throw 'dotnet build failed' }
    $cases = @(
        @{Name='both selected';Groups='essential,development';Configs='powershell-profile,nerd-fonts';Exit=0;GroupCount=2;ConfigCount=2},
        @{Name='empty selection';Groups='-';Configs='-';Exit=0;GroupCount=0;ConfigCount=0},
        @{Name='invalid group';Groups='unknown';Configs='-';Exit=1},
        @{Name='duplicate configuration';Groups='-';Configs='nerd-fonts,nerd-fonts';Exit=1}
    )
    foreach ($case in $cases) {
        $output = & dotnet run --no-build --project $project -- --plan --groups $case.Groups --configs $case.Configs 2>&1
        $exitCode = $LASTEXITCODE
        try {
            if ($exitCode -ne $case.Exit) { throw "exit=$exitCode expected=$($case.Exit)" }
            if ($exitCode -eq 0) {
                $text = ($output | Out-String)
                $jsonStart = $text.IndexOf('{')
                if ($jsonStart -lt 0) { throw 'missing plan JSON' }
                $plan = $text.Substring($jsonStart) | ConvertFrom-Json
                if (@($plan.selectedPackageGroups).Count -ne $case.GroupCount -or @($plan.selectedConfigurationSets).Count -ne $case.ConfigCount) { throw 'unexpected selection counts' }
            }
            Write-Host "[PASS] $($case.Name)" -ForegroundColor Green
        } catch { $failures++; Write-Host "[FAIL] $($case.Name): $_" -ForegroundColor Red }
    }
} catch { $failures++; Write-Host "[FAIL] build/test setup: $_" -ForegroundColor Red }
$after = (Get-FileHash -LiteralPath $profile -Algorithm SHA256).Hash
if ($before -ne $after) { $failures++; Write-Host '[FAIL] profile modified' -ForegroundColor Red }
else { Write-Host '[PASS] profile unchanged' -ForegroundColor Green }
if ($failures -gt 0) { Write-Host "HAS-003 selector: FAILED ($failures)"; exit 1 }
Write-Host 'HAS-003 selector: PASS (4 cases, profile unchanged)' -ForegroundColor Green
exit 0
