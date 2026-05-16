[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string[]]$Target,
    [string[]]$ExtraArgs,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Run local compose build plus test command to mimic CI behavior.
# Usage: Target[0]=service, Target[1]=compose-file(optional). ExtraArgs optional: test command tokens

$repoRoot = Split-Path -Parent $PSScriptRoot
$modulePath = Join-Path $repoRoot 'lib\DockerScripts.Workflow.psm1'
if (-not (Test-Path -Path $modulePath -PathType Leaf)) {
    Write-Error ('Required workflow module was not found at {0}.' -f $modulePath)
    exit 1
}

Import-Module -Name $modulePath -Force

try {
    Invoke-DockerWorkflowLocalCiParity -Target $Target -ExtraArgs $ExtraArgs -DryRun:$DryRun
}
catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
