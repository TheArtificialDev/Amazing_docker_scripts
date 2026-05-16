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
    Name = 'docker-container-cp'
    Description = 'Copy files between container and local filesystem. Provide source and destination as targets.'
    BaseArgs = @('container', 'cp')
    MinTargets = 2
    Prerequisite = 'none'
}

try {
    Invoke-DockerGeneratedScript -Definition $definition -Target $Target -ExtraArgs $ExtraArgs -DryRun:$DryRun
}
catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
