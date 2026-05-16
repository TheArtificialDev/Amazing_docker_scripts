[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string[]]$Target,
    [string[]]$ExtraArgs,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Validate environment, verify compose config, bring stack up, and wait for health.
# Usage: Target[0]=compose-file(optional), Target[1..]=required env vars(optional). ExtraArgs optional: --timeout <seconds> --env-file <path> and service filters

$repoRoot = Split-Path -Parent $PSScriptRoot
$modulePath = Join-Path $repoRoot 'lib\DockerScripts.Workflow.psm1'
if (-not (Test-Path -Path $modulePath -PathType Leaf)) {
    Write-Error ('Required workflow module was not found at {0}.' -f $modulePath)
    exit 1
}

Import-Module -Name $modulePath -Force

try {
    Invoke-DockerWorkflowStackUpWithChecks -Target $Target -ExtraArgs $ExtraArgs -DryRun:$DryRun
}
catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
