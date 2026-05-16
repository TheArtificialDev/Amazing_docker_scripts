[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string[]]$Target,
    [string[]]$ExtraArgs,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$modulePath = Join-Path $repoRoot 'lib\DockerScripts.Common.psm1'
if (-not (Test-Path -Path $modulePath -PathType Leaf)) {
    Write-Error ('Required module was not found at {0}.' -f $modulePath)
    exit 1
}

Import-Module -Name $modulePath -Force

$definition = @{
    Name = 'docker-builder-prune-all'
    Description = 'Remove all build cache including in-use records where possible.'
    BaseArgs = @('builder', 'prune', '--all', '--force')
    MinTargets = 0
    Prerequisite = 'none'
}

try {
    Invoke-DockerGeneratedScript -Definition $definition -Target $Target -ExtraArgs $ExtraArgs -DryRun:$DryRun
}
catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
