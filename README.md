# Windows Bootstrap

Modular PowerShell automation project for rebuilding and configuring Windows 11 workstations.

**Current version:** v0.5.3  
**Development policy:** Repeat & Validate  
**PowerShell compatibility:** Windows PowerShell 5.1 and PowerShell 7

## Purpose

Windows Bootstrap is designed to simplify rebuilding a Windows 11 workstation after a clean operating system installation.

The primary development environment is a Lenovo ThinkPad T490.

The project aims to provide repeatable installation, configuration restoration, diagnostics, and validation while minimizing unnecessary changes to an existing system.

## Features

- Windows and WinGet environment validation.
- Application installation using WinGet manifests.
- Essential, Development, Optional, and Full profiles.
- Windows Update diagnostics.
- Pending reboot detection.
- Assisted hardware driver configuration.
- OneDrive validation and preparation.
- Google Drive read-only validation.
- MesloLGL Nerd Font Mono installation and verification.
- Windows Terminal configuration.
- PowerShell profile restoration.
- Oh My Posh theme restoration.
- PS-ColorScripts configuration.
- Execution logging and stage summaries.
- Isolated testing capabilities.

## Usage

Run commands from the repository root.

### Simulation

Simulation is the default behavior.

**PowerShell 7:**

`pwsh.exe -NoProfile -File .\bootstrap.ps1 -Profile Full`

**Windows PowerShell 5.1:**

`powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 -Profile Full`

### Installation

Installation requires the explicit `-Install` parameter.

`pwsh.exe -NoProfile -File .\bootstrap.ps1 -Profile Full -Install`

**Warning:** Installation may modify applications, user configuration files, fonts, and Windows Terminal settings.

Do not execute a complete installation until the reconstruction procedure and prerequisites have been reviewed.

## Package manifests

- `packages/essential.json`
- `packages/development.json`
- `packages/optional.json`

## Safety

Windows Bootstrap follows these principles:

1. Simulation by default.
2. Explicit installation requests.
3. Validation before configuration changes.
4. Confirmation where required.
5. Configuration backups where implemented.
6. Post-installation verification.
7. Isolated testing when supported.

## Known limitations

- Complete automatic rollback is not implemented.
- Some installation stages require user interaction.
- OneDrive preparation remains an intentional prerequisite for PowerShell profile restoration.
- Full workstation reconstruction has not yet been validated after a clean Windows installation.
- Personal data backup and complete disaster recovery are outside the current implementation.

## Documentation

PowerShell profile restoration and validation:

`docs/powershell-profile-v0.5.3.md`

## Project status

**v0.5.3: Final validation and publication in progress.**

Completed module-level tests include PowerShell 5.1 and PowerShell 7 compatibility checks, simulations, configuration restoration tests, and selected failure scenarios.

The project is not yet considered ready for unattended workstation reconstruction.

## Next phase

- Inventory installed applications and configurations.
- Identify required personal backups.
- Document the complete Windows reconstruction procedure.
- Validate the end-to-end installation workflow.
- Prepare the ThinkPad T490 for eventual reinstallation.