# Windows Bootstrap - Nerd Fonts acquisition v0.5.3
# PowerShell 5.1 / 7; no installation or registry changes.
[CmdletBinding()]
param(
    [switch]$Download,
    [ValidatePattern('^[a-fA-F0-9]{64}$')]
    [string]$ExpectedSHA256 = 'fb104893ecd8f57e8afacbc0a7086b42657120448d056d6093c728a9afb8e237',
    [string]$CacheRoot = (Join-Path $env:LOCALAPPDATA 'WindowsBootstrap\Cache\Fonts')
)

$ErrorActionPreference = 'Stop'
$Version = 'v3.5.1'
$Archive = Join-Path $CacheRoot ('Meslo-' + $Version + '.zip')
$Destination = Join-Path $CacheRoot ('Meslo-' + $Version)
$Url = 'https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/Meslo.zip'
$Names = @('MesloLGLNerdFontMono-Regular.ttf', 'MesloLGLNerdFontMono-Bold.ttf', 'MesloLGLNerdFontMono-Italic.ttf', 'MesloLGLNerdFontMono-BoldItalic.ttf')

try {
    Write-Host '=== Windows Bootstrap - Get Fonts v0.5.3 ==='
    Write-Host "Release: $Version"
    Write-Host "Cache: $CacheRoot"
    if (-not $ExpectedSHA256) {
        Write-Host '[ATTENTION] Expected SHA-256 is required to trust an archive.' -ForegroundColor Yellow
        Write-Host 'Find the Meslo.zip SHA-256 in the official GitHub release assets.'
        exit 2
    }
    if (-not (Test-Path -LiteralPath $Archive -PathType Leaf)) {
        if (-not $Download) {
            Write-Host '[ATTENTION] Archive not cached. No download requested.' -ForegroundColor Yellow
            exit 2
        }
        New-Item -ItemType Directory -Path $CacheRoot -Force | Out-Null
        $TempArchive = $Archive + '.partial'
        try {
            Invoke-WebRequest -Uri $Url -OutFile $TempArchive -UseBasicParsing
            $Actual = (Get-FileHash -LiteralPath $TempArchive -Algorithm SHA256).Hash
            if ($Actual -ine $ExpectedSHA256) { throw 'Downloaded archive SHA-256 mismatch. Archive rejected.' }
            Move-Item -LiteralPath $TempArchive -Destination $Archive -Force
        } finally {
            if (Test-Path -LiteralPath $TempArchive) { Remove-Item -LiteralPath $TempArchive -Force }
        }
    }
    $Actual = (Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash
    if ($Actual -ine $ExpectedSHA256) { throw 'Cached archive SHA-256 mismatch. Archive rejected.' }
    Write-Host '[OK] Archive SHA-256 verified.' -ForegroundColor Green

    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $Zip = [System.IO.Compression.ZipFile]::OpenRead($Archive)
    try {
        $Entries = @()
        foreach ($Name in $Names) {
            $Matches = @($Zip.Entries | Where-Object { $_.Name -ceq $Name })
            if ($Matches.Count -ne 1) { throw "Expected exactly one archive entry for $Name; found $($Matches.Count)." }
            $Entries += $Matches[0]
        }
        New-Item -ItemType Directory -Path $Destination -Force | Out-Null
        foreach ($Index in 0..($Names.Count - 1)) {
            $Target = Join-Path $Destination $Names[$Index]
            $InputStream = $Entries[$Index].Open()
            try {
                $OutputStream = [System.IO.File]::Create($Target + '.partial')
                try { $InputStream.CopyTo($OutputStream) } finally { $OutputStream.Dispose() }
            } finally { $InputStream.Dispose() }
            Move-Item -LiteralPath ($Target + '.partial') -Destination $Target -Force
        }
    } finally { $Zip.Dispose() }
    foreach ($Name in $Names) {
        if (-not (Test-Path -LiteralPath (Join-Path $Destination $Name) -PathType Leaf)) { throw "Missing extracted font: $Name" }
    }
    Write-Host '[OK] Four font files extracted and validated.' -ForegroundColor Green
    Write-Host "SourceDirectory: $Destination"
    exit 0
} catch {
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
