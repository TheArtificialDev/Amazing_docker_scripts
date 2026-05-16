Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Assert-Definition {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$Definition
    )

    $requiredKeys = @('Name', 'Description', 'BaseArgs', 'MinTargets', 'Prerequisite')
    foreach ($requiredKey in $requiredKeys) {
        if (-not $Definition.ContainsKey($requiredKey)) {
            throw [System.ArgumentException]::new(("Definition is missing required key '{0}'." -f $requiredKey))
        }
    }

    if ([string]::IsNullOrWhiteSpace([string]$Definition.Name)) {
        throw [System.ArgumentException]::new('Definition.Name cannot be empty.')
    }

    if ([string]::IsNullOrWhiteSpace([string]$Definition.Description)) {
        throw [System.ArgumentException]::new(("Definition.Description cannot be empty for script '{0}'." -f $Definition.Name))
    }

    if ($Definition.BaseArgs -isnot [System.Array]) {
        throw [System.ArgumentException]::new(("Definition.BaseArgs must be an array for script '{0}'." -f $Definition.Name))
    }

    if ($Definition.BaseArgs.Count -eq 0) {
        throw [System.ArgumentException]::new(("Definition.BaseArgs must contain at least one item for script '{0}'." -f $Definition.Name))
    }

    if ([int]$Definition.MinTargets -lt 0) {
        throw [System.ArgumentException]::new(("Definition.MinTargets cannot be negative for script '{0}'." -f $Definition.Name))
    }
}

function Get-DockerExecutablePath {
    [CmdletBinding()]
    param()

    $dockerCommand = Get-Command -Name docker -ErrorAction SilentlyContinue
    if ($null -eq $dockerCommand) {
        throw [System.InvalidOperationException]::new(
            "Docker CLI was not found on this machine. Install Docker Desktop and ensure 'docker' is available on PATH."
        )
    }

    return $dockerCommand.Source
}

function Invoke-NativeCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,

        [Parameter()]
        [string[]]$Arguments = @(),

        [Parameter()]
        [switch]$IgnoreExitCode
    )

    $stderrFile = [System.IO.Path]::GetTempFileName()
    try {
        $stdoutLines = & $FilePath @Arguments 2> $stderrFile
        $exitCode = if ($null -ne $LASTEXITCODE) { [int]$LASTEXITCODE } else { 0 }

        $stdoutText = ''
        if ($null -ne $stdoutLines) {
            $stdoutText = (($stdoutLines | ForEach-Object { [string]$_ }) -join [Environment]::NewLine)
        }

        $stderrText = ''
        if (Test-Path -Path $stderrFile -PathType Leaf) {
            $stderrText = Get-Content -Path $stderrFile -Raw -ErrorAction SilentlyContinue
        }

        if ((-not $IgnoreExitCode) -and $exitCode -ne 0) {
            throw [System.InvalidOperationException]::new(("Native command failed with exit code {0}." -f $exitCode))
        }

        return [pscustomobject]@{
            ExitCode = $exitCode
            StdOut = $stdoutText
            StdErr = $stderrText
        }
    }
    catch {
        if ($_.Exception -is [System.Management.Automation.CommandNotFoundException]) {
            throw [System.InvalidOperationException]::new(
                ("Executable '{0}' is not available on this machine." -f $FilePath)
            )
        }

        throw
    }
    finally {
        if (Test-Path -Path $stderrFile -PathType Leaf) {
            Remove-Item -Path $stderrFile -Force -ErrorAction SilentlyContinue
        }
    }
}

function Assert-DockerPrerequisite {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$DockerExecutable,

        [Parameter(Mandatory = $true)]
        [string]$Prerequisite
    )

    $normalizedPrerequisite = $Prerequisite.Trim().ToLowerInvariant()
    if ([string]::IsNullOrWhiteSpace($normalizedPrerequisite) -or $normalizedPrerequisite -eq 'none') {
        return
    }

    $probeArgs = @()
    $toolName = ''

    switch ($normalizedPrerequisite) {
        'compose' {
            $probeArgs = @('compose', 'version')
            $toolName = 'Docker Compose plugin (docker compose)'
        }
        'buildx' {
            $probeArgs = @('buildx', 'version')
            $toolName = 'Docker Buildx plugin (docker buildx)'
        }
        default {
            throw [System.ArgumentException]::new(("Unsupported prerequisite '{0}'." -f $Prerequisite))
        }
    }

    $probeResult = Invoke-NativeCommand -FilePath $DockerExecutable -Arguments $probeArgs -IgnoreExitCode
    if ($probeResult.ExitCode -ne 0) {
        $details = if ([string]::IsNullOrWhiteSpace($probeResult.StdErr)) {
            'No additional diagnostic output was returned by Docker.'
        }
        else {
            $probeResult.StdErr.TrimEnd()
        }

        throw [System.InvalidOperationException]::new(
            ("{0} is required for this script but is unavailable. Docker said: {1}" -f $toolName, $details)
        )
    }
}

function Convert-DockerArgumentsToPreview {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    if ($Arguments.Count -eq 0) {
        return ''
    }

    $renderedParts = foreach ($argument in $Arguments) {
        if ($argument -match '[\s"]') {
            '"{0}"' -f ($argument -replace '"', '`"')
        }
        else {
            $argument
        }
    }

    return ($renderedParts -join ' ')
}

function New-DockerArgumentList {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$Definition,

        [Parameter()]
        [string[]]$Target,

        [Parameter()]
        [string[]]$ExtraArgs
    )

    $arguments = @()
    $arguments += @($Definition.BaseArgs)

    $targetValues = @()
    if ($null -ne $Target) {
        foreach ($targetItem in $Target) {
            if (-not [string]::IsNullOrWhiteSpace($targetItem)) {
                $targetValues += $targetItem.Trim()
            }
        }
    }

    $minTargets = [int]$Definition.MinTargets
    if ($targetValues.Count -lt $minTargets) {
        $argumentLabel = if ($minTargets -eq 1) { 'target argument' } else { 'target arguments' }
        throw [System.ArgumentException]::new(
            ("Script '{0}' requires at least {1} {2}." -f $Definition.Name, $minTargets, $argumentLabel)
        )
    }

    if ($targetValues.Count -gt 0) {
        $arguments += $targetValues
    }

    if ($null -ne $ExtraArgs) {
        foreach ($extraArg in $ExtraArgs) {
            if (-not [string]::IsNullOrWhiteSpace($extraArg)) {
                $arguments += $extraArg
            }
        }
    }

    return ,$arguments
}

function New-FriendlyDockerErrorMessage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$Definition,

        [Parameter(Mandatory = $true)]
        [string]$CommandPreview,

        [Parameter(Mandatory = $true)]
        [int]$ExitCode,

        [Parameter()]
        [string]$StdErr
    )

    $messageLines = @(
        ("Script '{0}' failed." -f $Definition.Name),
        ("Description: {0}" -f $Definition.Description),
        ("Command: {0}" -f $CommandPreview),
        ("Exit code: {0}" -f $ExitCode)
    )

    if ([string]::IsNullOrWhiteSpace($StdErr)) {
        $messageLines += 'Docker did not return stderr output.'
    }
    else {
        $messageLines += 'Docker error output:'
        $messageLines += $StdErr.TrimEnd()
    }

    $messageLines += 'Troubleshooting steps:'
    $messageLines += "1. Ensure Docker Desktop is installed and running."
    $messageLines += "2. Verify your Docker context with 'docker context ls'."
    $messageLines += '3. Use -DryRun to inspect the exact command before execution.'
    $messageLines += '4. Pass additional flags with -ExtraArgs when needed.'

    return ($messageLines -join [Environment]::NewLine)
}

function Invoke-DockerGeneratedScript {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [hashtable]$Definition,

        [Parameter()]
        [string[]]$Target,

        [Parameter()]
        [string[]]$ExtraArgs,

        [Parameter()]
        [switch]$DryRun
    )

    Assert-Definition -Definition $Definition

    $dockerExecutable = Get-DockerExecutablePath
    Assert-DockerPrerequisite -DockerExecutable $dockerExecutable -Prerequisite ([string]$Definition.Prerequisite
    )

    $arguments = New-DockerArgumentList -Definition $Definition -Target $Target -ExtraArgs $ExtraArgs
    $commandPreview = 'docker {0}' -f (Convert-DockerArgumentsToPreview -Arguments $arguments)

    if ($DryRun) {
        Write-Output $commandPreview
        return
    }

    $result = Invoke-NativeCommand -FilePath $dockerExecutable -Arguments $arguments -IgnoreExitCode
    if ($result.ExitCode -ne 0) {
        $message = New-FriendlyDockerErrorMessage -Definition $Definition -CommandPreview $commandPreview -ExitCode $result.ExitCode -StdErr $result.StdErr
        throw [System.InvalidOperationException]::new($message)
    }

    if (-not [string]::IsNullOrWhiteSpace($result.StdOut)) {
        Write-Output $result.StdOut.TrimEnd()
    }

    if (-not [string]::IsNullOrWhiteSpace($result.StdErr)) {
        Write-Warning $result.StdErr.TrimEnd()
    }
}

Export-ModuleMember -Function Invoke-DockerGeneratedScript
