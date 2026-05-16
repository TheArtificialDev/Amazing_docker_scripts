[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $repoRoot 'workflow-definitions\workflow-manifest.json'
$outputDirectory = Join-Path $repoRoot 'workflows'

if (-not (Test-Path -Path $manifestPath -PathType Leaf)) {
    throw ("Workflow manifest was not found at {0}." -f $manifestPath)
}

$manifestItems = Get-Content -Path $manifestPath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
$workflowItems = @($manifestItems)

if ($workflowItems.Count -ne 25) {
    throw ("Expected exactly 25 workflow definitions. Current count: {0}." -f $workflowItems.Count)
}

if (-not (Test-Path -Path $outputDirectory -PathType Container)) {
    New-Item -Path $outputDirectory -ItemType Directory -Force | Out-Null
}

$duplicateNames = $workflowItems | Group-Object -Property Name | Where-Object { $_.Count -gt 1 }
if (@($duplicateNames).Count -gt 0) {
    $duplicateList = ($duplicateNames | Select-Object -ExpandProperty Name) -join ', '
    throw ("Workflow names must be unique. Duplicates: {0}" -f $duplicateList)
}

$duplicateFunctions = $workflowItems | Group-Object -Property Function | Where-Object { $_.Count -gt 1 }
if (@($duplicateFunctions).Count -gt 0) {
    $duplicateFunctionList = ($duplicateFunctions | Select-Object -ExpandProperty Name) -join ', '
    throw ("Workflow functions must be unique. Duplicates: {0}" -f $duplicateFunctionList)
}

foreach ($workflow in $workflowItems) {
    if ([string]::IsNullOrWhiteSpace([string]$workflow.Name)) {
        throw 'Each workflow definition requires a non-empty Name.'
    }

    if ([string]::IsNullOrWhiteSpace([string]$workflow.Function)) {
        throw ("Workflow '{0}' is missing Function." -f [string]$workflow.Name)
    }

    if ([string]::IsNullOrWhiteSpace([string]$workflow.Description)) {
        throw ("Workflow '{0}' is missing Description." -f [string]$workflow.Name)
    }

    if ([string]::IsNullOrWhiteSpace([string]$workflow.Usage)) {
        throw ("Workflow '{0}' is missing Usage." -f [string]$workflow.Name)
    }

    $scriptPath = Join-Path $outputDirectory ("{0}.ps1" -f [string]$workflow.Name)

    $contentLines = @(
        '[CmdletBinding()]',
        'param(',
        '    [Parameter(Position = 0)]',
        '    [string[]]$Target,',
        '    [string[]]$ExtraArgs,',
        '    [switch]$DryRun',
        ')',
        '',
        'Set-StrictMode -Version Latest',
        '$ErrorActionPreference = ''Stop''',
        '',
        ('# {0}' -f [string]$workflow.Description),
        ('# Usage: {0}' -f [string]$workflow.Usage),
        '',
        '$repoRoot = Split-Path -Parent $PSScriptRoot',
        '$modulePath = Join-Path $repoRoot ''lib\DockerScripts.Workflow.psm1''',
        'if (-not (Test-Path -Path $modulePath -PathType Leaf)) {',
        '    Write-Error (''Required workflow module was not found at {0}.'' -f $modulePath)',
        '    exit 1',
        '}',
        '',
        'Import-Module -Name $modulePath -Force',
        '',
        'try {',
        ('    {0} -Target $Target -ExtraArgs $ExtraArgs -DryRun:$DryRun' -f [string]$workflow.Function),
        '}',
        'catch {',
        '    Write-Host $_.Exception.Message -ForegroundColor Red',
        '    exit 1',
        '}'
    )

    Set-Content -Path $scriptPath -Value ($contentLines -join [Environment]::NewLine) -Encoding ASCII
}

$indexLines = @(
    '# Docker Workflow Index',
    '',
    ('Total workflow scripts: {0}' -f $workflowItems.Count),
    ''
)

foreach ($workflow in ($workflowItems | Sort-Object -Property Name)) {
    $indexLines += ('- {0}.ps1 - {1}' -f [string]$workflow.Name, [string]$workflow.Description)
    $indexLines += ('  Usage: {0}' -f [string]$workflow.Usage)
}

Set-Content -Path (Join-Path $outputDirectory 'WORKFLOW_INDEX.md') -Value ($indexLines -join [Environment]::NewLine) -Encoding ASCII

Write-Host ("Generated {0} workflow scripts in {1}." -f $workflowItems.Count, $outputDirectory) -ForegroundColor Green
