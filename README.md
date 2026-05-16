# Docker Scripts Toolkit (Windows First)

This project provides a large, practical set of Windows-ready PowerShell scripts for common Docker and Docker Hub workflows.

The script set is generated from one source of truth and includes strong error handling, prerequisite checks, and human-readable failure output.

## What Is Included

- 145 command-focused PowerShell scripts across common Docker and Docker Hub use cases.
- 25 workflow-focused PowerShell scripts for multi-step automations.
- Shared reliability modules for consistent error and exception handling.
- Script catalogs and indexes in Markdown and JSON formats.

## Quick Start

1. Open PowerShell in the repository root.
2. Generate or refresh all scripts:

```powershell
.\tools\generate-docker-scripts.ps1
.\tools\generate-workflow-scripts.ps1
```

3. Run any script in the scripts folder:

```powershell
.\scripts\docker-container-ls-all.ps1
.\scripts\docker-image-pull.ps1 -Target nginx:latest
.\scripts\docker-compose-up-detached.ps1
```

## Common Parameters

Every generated script supports the same parameters:

- -Target: one or more target values required by the underlying command.
- -ExtraArgs: extra raw Docker arguments appended to the generated command.
- -DryRun: prints the exact Docker command instead of executing it.

Examples:

```powershell
.\scripts\docker-container-stop.ps1 -Target my-api
.\scripts\docker-image-build.ps1 -ExtraArgs @('-t', 'my-app:dev')
.\scripts\docker-compose-run.ps1 -Target web -ExtraArgs @('npm', 'test')
.\scripts\docker-system-prune-all.ps1 -DryRun
```

## Workflow Scripts

Workflow scripts are in the workflows folder and handle common multi-step tasks such as diagnostics, release pipelines, backups, and compose recovery.

Examples:

```powershell
.\workflows\docker-workflow-env-doctor.ps1
.\workflows\docker-workflow-compose-reset.ps1 -Target .\docker-compose.yml -ExtraArgs @('--volumes')
.\workflows\docker-workflow-release-build-push.ps1 -Target myuser/myapp 1.4.0 -ExtraArgs @('--latest')
.\workflows\docker-workflow-volume-backup.ps1 -Target my_db_volume .\backups\my_db_volume.tar.gz
.\workflows\docker-workflow-stack-up-with-checks.ps1 -Target .\docker-compose.yml DB_PASSWORD API_KEY -ExtraArgs @('--env-file', '.env', '--timeout', '240')
```

Workflow index:

- workflows/WORKFLOW_INDEX.md

## Error and Exception Management

The shared modules in lib/DockerScripts.Common.psm1 and lib/DockerScripts.Workflow.psm1 add:

- Strict mode and fail-fast behavior.
- Docker CLI availability checks.
- Compose and buildx prerequisite checks where needed.
- Required argument validation for each script.
- Captured stderr and exit code handling for native command execution.
- Actionable troubleshooting guidance in every failure message.

## Script Catalog

- Human-friendly index: scripts/SCRIPT_INDEX.md
- Machine-readable catalog: scripts/catalog.json

## Notes for Windows

- These scripts are designed for Windows PowerShell and PowerShell 7.
- Docker Desktop should be installed and running.
- If script execution is blocked, run this once per session:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```
