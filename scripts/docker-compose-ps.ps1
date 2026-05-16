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
    Name = 'docker-compose-ps'
    Description = 'List services managed by compose project.'
    BaseArgs = @('compose', 'ps')
    MinTargets = 0
    Prerequisite = 'compose'
}

try {
    Invoke-DockerGeneratedScript -Definition $definition -Target $Target -ExtraArgs $ExtraArgs -DryRun:$DryRun
}
catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
