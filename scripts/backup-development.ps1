#Requires -Version 5.1
<# Windows Bootstrap 6.2 - Development backup and restore.
Default: read-only plan. -Backup writes to agreed OneDrive DOM location.
-Restore only restores missing files; refuses to overwrite existing files.
Do not commit the backup directory to Git.
#>
[CmdletBinding()]
param(
    [switch]$Backup,
    [switch]$Restore,
    [string]$BackupRoot = 'C:\mnt\oneDrive\DOM\Backups\PowerShellProfile'
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
function HashFile([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256 -ErrorAction Stop).Hash
}
try {
    if ($Backup -and $Restore) { throw 'Choose -Backup or -Restore, not both.' }
    $Destination = Join-Path $BackupRoot 'Development'
    $items = @(
        [pscustomobject]@{ Name='GitConfig'; Source=(Join-Path $HOME '.gitconfig'); Relative='Git/.gitconfig' },
        [pscustomobject]@{ Name='VSCodeSettings'; Source=(Join-Path $env:APPDATA 'Code/User/settings.json'); Relative='VSCode/settings.json' },
        [pscustomobject]@{ Name='VSCodeKeybindings'; Source=(Join-Path $env:APPDATA 'Code/User/keybindings.json'); Relative='VSCode/keybindings.json' },
        [pscustomobject]@{ Name='VSCodiumSettings'; Source=(Join-Path $env:APPDATA 'VSCodium/User/settings.json'); Relative='VSCodium/settings.json' },
        [pscustomobject]@{ Name='VSCodiumKeybindings'; Source=(Join-Path $env:APPDATA 'VSCodium/User/keybindings.json'); Relative='VSCodium/keybindings.json' },
        [pscustomobject]@{ Name='SSHKnownHosts'; Source=(Join-Path $HOME '.ssh/known_hosts'); Relative='SSH/known_hosts' },
        [pscustomobject]@{ Name='SSHKnownHostsOld'; Source=(Join-Path $HOME '.ssh/known_hosts.old'); Relative='SSH/known_hosts.old' }
    )
    if (-not $Backup -and -not $Restore) {
        Write-Host '[PLAN] Read-only. No files changed.'
        Write-Host "Backup destination: $Destination"
        foreach ($item in $items) {
            Write-Host ("{0}: {1}" -f $item.Name, (Test-Path -LiteralPath $item.Source -PathType Leaf))
        }
        Write-Host 'SSH private keys are intentionally excluded.'
        exit 0
    }
    if ($Backup) {
        if (-not (Test-Path -LiteralPath $BackupRoot -PathType Container)) {
            throw "Backup root unavailable: $BackupRoot. Connect OneDrive DOM first."
        }
        if (Test-Path -LiteralPath $Destination) {
            throw "Destination already exists: $Destination. Existing backup will not be overwritten."
        }
        $answer = Read-Host "Create private development backup at $Destination ? [S/N]"
        if ($answer -notmatch '^[Ss]$') { Write-Host 'Cancelled.'; exit 2 }
        New-Item -ItemType Directory -Path $Destination -ErrorAction Stop | Out-Null
        $manifest = @()
        foreach ($item in $items) {
            if (-not (Test-Path -LiteralPath $item.Source -PathType Leaf)) { continue }
            $target = Join-Path $Destination $item.Relative
            New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force -ErrorAction Stop | Out-Null
            Copy-Item -LiteralPath $item.Source -Destination $target -ErrorAction Stop
            $hash = HashFile $item.Source
            if ((HashFile $target) -ne $hash) { throw "SHA256 mismatch: $($item.Name)" }
            $manifest += [pscustomobject]@{ Name=$item.Name; Relative=$item.Relative; SHA256=$hash }
            Write-Host "[OK] $($item.Name)"
        }
        foreach ($editor in @(@{Exe='code.cmd'; Relative='VSCode/extensions.txt'}, @{Exe='codium.cmd'; Relative='VSCodium/extensions.txt'})) {
            $cmd = Get-Command $editor.Exe -ErrorAction SilentlyContinue
            if ($null -eq $cmd) { Write-Host "[SKIP] $($editor.Exe) not in PATH"; continue }
            $extensions = @(& $cmd.Source --list-extensions 2>$null)
            if ($LASTEXITCODE -ne 0) { throw "Extension listing failed: $($editor.Exe)" }
            $target = Join-Path $Destination $editor.Relative
            New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force | Out-Null
            [System.IO.File]::WriteAllLines($target, [string[]]$extensions, (New-Object System.Text.UTF8Encoding($false)))
            $manifest += [pscustomobject]@{ Name=$editor.Exe; Relative=$editor.Relative; SHA256=(HashFile $target) }
        }
        $manifestPath = Join-Path $Destination 'manifest.json'
        $manifest | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
        Write-Host '[OK] Backup complete. Verify OneDrive synchronization separately.'
        exit 0
    }
    $manifestPath = Join-Path $Destination 'manifest.json'
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "Manifest missing: $manifestPath" }
    $entries = @(Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json)
    foreach ($entry in $entries) {
        if ($entry.Relative -notin @('Git/.gitconfig','VSCode/settings.json','VSCode/keybindings.json','VSCodium/settings.json','VSCodium/keybindings.json','SSH/known_hosts','SSH/known_hosts.old','VSCode/extensions.txt','VSCodium/extensions.txt')) { throw 'Unknown manifest entry.' }
        $source = Join-Path $Destination $entry.Relative
        if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "Backup file missing: $($entry.Relative)" }
        if ((HashFile $source) -ne $entry.SHA256) { throw "Backup integrity failed: $($entry.Relative)" }
    }
    $answer = Read-Host 'Restore only missing configuration files? Existing files will NOT be overwritten. [S/N]'
    if ($answer -notmatch '^[Ss]$') { Write-Host 'Cancelled.'; exit 2 }
    foreach ($item in $items) {
        $source = Join-Path $Destination $item.Relative
        if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { continue }
        if (Test-Path -LiteralPath $item.Source -PathType Leaf) { Write-Host "[SKIP] Existing: $($item.Name)"; continue }
        New-Item -ItemType Directory -Path (Split-Path -Parent $item.Source) -Force -ErrorAction Stop | Out-Null
        Copy-Item -LiteralPath $source -Destination $item.Source -ErrorAction Stop
        if ((HashFile $source) -ne (HashFile $item.Source)) { throw "Restore verification failed: $($item.Name)" }
        Write-Host "[OK] Restored $($item.Name)"
    }
    Write-Host 'Extension lists are saved for manual review, not automatically installed.'
    exit 0
}
catch {
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
