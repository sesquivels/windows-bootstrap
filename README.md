# Windows Bootstrap

Personal Windows 11 bootstrap and configuration project.

## Purpose

Automate the installation and configuration of a Windows 11
workstation after a clean operating system installation.

The project is designed to be reusable across multiple Windows
computers.

## Features

- Install applications using WinGet.
- Restore PowerShell 7 configuration.
- Configure Windows Terminal.
- Configure OneDrive folder locations.
- Install PS-ColorScripts.
- Restore Fastfetch and Oh My Posh configuration.
- Support manually installed licensed applications.

## Installation stages

1. Essential applications
2. Development and optional applications
3. OneDrive configuration
4. PowerShell configuration
5. Terminal customization
6. Licensed applications

## Package manifests

- packages/essential.json
- packages/development.json
- packages/optional.json

## Status

Early development.

The bootstrap installer has not been implemented yet.