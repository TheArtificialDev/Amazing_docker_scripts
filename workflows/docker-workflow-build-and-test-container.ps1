[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string[]]$Target,
    [string[]]$ExtraArgs,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Build an image and run an explicit test command inside it.
# Usage: Target[0]=image, Target[1]=context(optional). ExtraArgs required: test command tokens

$repoRoot = Split-Path -Parent $PSScriptRoot
$modulePath = Join-Path $repoRoot 'lib\DockerScripts.Workflow.psm1'
if (-not (Test-Path -Path $modulePath -PathType Leaf)) {
    Write-Error ('Required workflow module was not found at {0}.' -f $modulePath)
    exit 1
}

Import-Module -Name $modulePath -Force

try {
    Invoke-DockerWorkflowBuildAndTestContainer -Target $Target -ExtraArgs $ExtraArgs -DryRun:$DryRun
}
catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
