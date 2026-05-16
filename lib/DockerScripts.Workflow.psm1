Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-TrimmedTargets {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target
    )

    $values = @()
    if ($null -ne $Target) {
        foreach ($item in $Target) {
            if (-not [string]::IsNullOrWhiteSpace($item)) {
                $values += $item.Trim()
            }
        }
    }

    return ,$values
}

function Assert-MinimumTargetCount {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$WorkflowName,

        [Parameter()]
        [string[]]$Target,

        [Parameter(Mandatory = $true)]
        [int]$Minimum,

        [Parameter(Mandatory = $true)]
        [string]$Usage
    )

    $values = Get-TrimmedTargets -Target $Target
    if ($values.Count -lt $Minimum) {
        throw [System.ArgumentException]::new(
            ("Workflow '{0}' requires at least {1} target value(s). Usage: {2}" -f $WorkflowName, $Minimum, $Usage)
        )
    }

    return ,$values
}

function Test-ExtraFlag {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$ExtraArgs,

        [Parameter(Mandatory = $true)]
        [string]$Flag
    )

    if ($null -eq $ExtraArgs) {
        return $false
    }

    foreach ($arg in $ExtraArgs) {
        if ($arg -ieq $Flag) {
            return $true
        }
    }

    return $false
}

function Get-ExtraArgOptionValue {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$ExtraArgs,

        [Parameter(Mandatory = $true)]
        [string]$Option,

        [Parameter()]
        [string]$DefaultValue = ''
    )

    if ($null -eq $ExtraArgs) {
        return $DefaultValue
    }

    for ($index = 0; $index -lt $ExtraArgs.Count; $index++) {
        if ($ExtraArgs[$index] -ieq $Option) {
            $valueIndex = $index + 1
            if ($valueIndex -ge $ExtraArgs.Count) {
                throw [System.ArgumentException]::new(("Option '{0}' requires a value." -f $Option))
            }

            return $ExtraArgs[$valueIndex]
        }
    }

    return $DefaultValue
}

function Remove-ExtraArgs {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$ExtraArgs,

        [Parameter()]
        [string[]]$Switches = @(),

        [Parameter()]
        [string[]]$OptionsWithValues = @()
    )

    if ($null -eq $ExtraArgs) {
        return @()
    }

    $switchSet = New-Object System.Collections.Generic.HashSet[string] ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($switchValue in $Switches) {
        [void]$switchSet.Add($switchValue)
    }

    $optionSet = New-Object System.Collections.Generic.HashSet[string] ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($optionValue in $OptionsWithValues) {
        [void]$optionSet.Add($optionValue)
    }

    $filtered = @()
    for ($index = 0; $index -lt $ExtraArgs.Count; $index++) {
        $arg = $ExtraArgs[$index]

        if ($switchSet.Contains($arg)) {
            continue
        }

        if ($optionSet.Contains($arg)) {
            $valueIndex = $index + 1
            if ($valueIndex -ge $ExtraArgs.Count) {
                throw [System.ArgumentException]::new(("Option '{0}' requires a value." -f $arg))
            }

            $index++
            continue
        }

        $filtered += $arg
    }

    return ,$filtered
}

function Convert-DockerArgumentPreview {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    if ($Arguments.Count -eq 0) {
        return ''
    }

    $rendered = foreach ($argument in $Arguments) {
        if ($argument -match '[\s"]') {
            '"{0}"' -f ($argument -replace '"', '`"')
        }
        else {
            $argument
        }
    }

    return ($rendered -join ' ')
}

function Get-DockerExecutablePath {
    [CmdletBinding()]
    param()

    $docker = Get-Command -Name docker -ErrorAction SilentlyContinue
    if ($null -eq $docker) {
        throw [System.InvalidOperationException]::new(
            "Docker CLI was not found. Install Docker Desktop and ensure 'docker' is available on PATH."
        )
    }

    return $docker.Source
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
            throw [System.InvalidOperationException]::new(("Executable '{0}' was not found." -f $FilePath))
        }

        throw
    }
    finally {
        if (Test-Path -Path $stderrFile -PathType Leaf) {
            Remove-Item -Path $stderrFile -Force -ErrorAction SilentlyContinue
        }
    }
}

function Invoke-DockerCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments,

        [Parameter()]
        [switch]$DryRun,

        [Parameter()]
        [switch]$IgnoreExitCode
    )

    $dockerExecutable = Get-DockerExecutablePath
    $commandPreview = 'docker {0}' -f (Convert-DockerArgumentPreview -Arguments $Arguments)

    if ($DryRun) {
        return [pscustomobject]@{
            ExitCode = 0
            StdOut = ''
            StdErr = ''
            Command = $commandPreview
            DryRun = $true
        }
    }

    $result = Invoke-NativeCommand -FilePath $dockerExecutable -Arguments $Arguments -IgnoreExitCode:$IgnoreExitCode
    if ((-not $IgnoreExitCode) -and $result.ExitCode -ne 0) {
        $errorText = if ([string]::IsNullOrWhiteSpace($result.StdErr)) { 'Docker returned no stderr output.' } else { $result.StdErr.TrimEnd() }
        throw [System.InvalidOperationException]::new(
            ("Docker command failed. Command: {0}{1}Exit code: {2}{1}Error output: {3}" -f $commandPreview, [Environment]::NewLine, $result.ExitCode, $errorText)
        )
    }

    return [pscustomobject]@{
        ExitCode = $result.ExitCode
        StdOut = $result.StdOut
        StdErr = $result.StdErr
        Command = $commandPreview
        DryRun = $false
    }
}

function Write-CommandResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Result,

        [Parameter()]
        [switch]$SuppressStdOut
    )

    if ($Result.DryRun) {
        Write-Output $Result.Command
        return
    }

    if ((-not $SuppressStdOut) -and (-not [string]::IsNullOrWhiteSpace($Result.StdOut))) {
        Write-Output $Result.StdOut.TrimEnd()
    }

    if (-not [string]::IsNullOrWhiteSpace($Result.StdErr)) {
        Write-Warning $Result.StdErr.TrimEnd()
    }
}

function Assert-DockerEngineRunning {
    [CmdletBinding()]
    param(
        [Parameter()]
        [switch]$DryRun
    )

    $result = Invoke-DockerCommand -Arguments @('info') -DryRun:$DryRun -IgnoreExitCode
    if ($DryRun) {
        Write-CommandResult -Result $result
        return
    }

    if ($result.ExitCode -ne 0) {
        $details = if ([string]::IsNullOrWhiteSpace($result.StdErr)) { 'No additional details.' } else { $result.StdErr.TrimEnd() }
        throw [System.InvalidOperationException]::new(
            ("Docker engine does not appear to be reachable. Ensure Docker Desktop is running. Docker output: {0}" -f $details)
        )
    }
}

function Assert-ComposePluginAvailable {
    [CmdletBinding()]
    param(
        [Parameter()]
        [switch]$DryRun
    )

    $result = Invoke-DockerCommand -Arguments @('compose', 'version') -DryRun:$DryRun -IgnoreExitCode
    if ($DryRun) {
        Write-CommandResult -Result $result
        return
    }

    if ($result.ExitCode -ne 0) {
        $details = if ([string]::IsNullOrWhiteSpace($result.StdErr)) { 'No additional details.' } else { $result.StdErr.TrimEnd() }
        throw [System.InvalidOperationException]::new(
            ("Docker Compose plugin is required but unavailable. Docker output: {0}" -f $details)
        )
    }
}

function Assert-BuildxPluginAvailable {
    [CmdletBinding()]
    param(
        [Parameter()]
        [switch]$DryRun
    )

    $result = Invoke-DockerCommand -Arguments @('buildx', 'version') -DryRun:$DryRun -IgnoreExitCode
    if ($DryRun) {
        Write-CommandResult -Result $result
        return
    }

    if ($result.ExitCode -ne 0) {
        $details = if ([string]::IsNullOrWhiteSpace($result.StdErr)) { 'No additional details.' } else { $result.StdErr.TrimEnd() }
        throw [System.InvalidOperationException]::new(
            ("Docker Buildx plugin is required but unavailable. Docker output: {0}" -f $details)
        )
    }
}

function Resolve-ComposeFilePath {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string]$SuggestedPath
    )

    if (-not [string]::IsNullOrWhiteSpace($SuggestedPath)) {
        if (-not (Test-Path -Path $SuggestedPath -PathType Leaf)) {
            throw [System.IO.FileNotFoundException]::new(("Compose file was not found at '{0}'." -f $SuggestedPath))
        }

        return (Resolve-Path -Path $SuggestedPath).Path
    }

    $candidates = @('docker-compose.yml', 'docker-compose.yaml', 'compose.yml', 'compose.yaml')
    foreach ($candidate in $candidates) {
        if (Test-Path -Path $candidate -PathType Leaf) {
            return (Resolve-Path -Path $candidate).Path
        }
    }

    throw [System.IO.FileNotFoundException]::new(
        "No compose file was found in the current directory. Expected one of docker-compose.yml, docker-compose.yaml, compose.yml, or compose.yaml."
    )
}

function New-ComposePrefixArgs {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ComposeFilePath
    )

    return @('compose', '--file', $ComposeFilePath)
}

function Ensure-DirectoryPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    if (-not (Test-Path -Path $Path -PathType Container)) {
        New-Item -Path $Path -ItemType Directory -Force | Out-Null
    }
}

function Read-EnvFileValues {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $values = @{}
    if (-not (Test-Path -Path $Path -PathType Leaf)) {
        return $values
    }

    $lines = Get-Content -Path $Path -ErrorAction Stop
    foreach ($line in $lines) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed)) {
            continue
        }

        if ($trimmed.StartsWith('#')) {
            continue
        }

        $separatorIndex = $trimmed.IndexOf('=')
        if ($separatorIndex -lt 1) {
            continue
        }

        $key = $trimmed.Substring(0, $separatorIndex).Trim()
        $value = $trimmed.Substring($separatorIndex + 1).Trim()

        if ($value.StartsWith('"') -and $value.EndsWith('"') -and $value.Length -ge 2) {
            $value = $value.Substring(1, $value.Length - 2)
        }

        $values[$key] = $value
    }

    return $values
}

function Convert-ToSafeFileNamePart {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Value
    )

    $sanitized = $Value -replace '[^a-zA-Z0-9._-]', '_'
    if ([string]::IsNullOrWhiteSpace($sanitized)) {
        return 'item'
    }

    return $sanitized
}

function Get-DockerHubToken {
    [CmdletBinding()]
    param(
        [Parameter()]
        [switch]$Required
    )

    $token = [Environment]::GetEnvironmentVariable('DOCKER_HUB_TOKEN')
    if ([string]::IsNullOrWhiteSpace($token) -and $Required) {
        throw [System.InvalidOperationException]::new(
            "Docker Hub token is required. Set DOCKER_HUB_TOKEN in your environment before running this workflow."
        )
    }

    return $token
}

function Write-ScaffoldFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,

        [Parameter(Mandatory = $true)]
        [string]$Content,

        [Parameter()]
        [switch]$Force
    )

    if ((Test-Path -Path $Path -PathType Leaf) -and (-not $Force)) {
        throw [System.IO.IOException]::new(("File '{0}' already exists. Re-run with --force in ExtraArgs to overwrite existing files." -f $Path))
    }

    $parentDirectory = Split-Path -Parent $Path
    if (-not [string]::IsNullOrWhiteSpace($parentDirectory)) {
        Ensure-DirectoryPath -Path $parentDirectory
    }

    Set-Content -Path $Path -Value $Content -Encoding ASCII
}

function Save-DockerCommandToFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments,

        [Parameter(Mandatory = $true)]
        [string]$OutputFile,

        [Parameter()]
        [switch]$IgnoreExitCode
    )

    $result = Invoke-DockerCommand -Arguments $Arguments -IgnoreExitCode:$IgnoreExitCode
    $lines = @(
        ("Command: {0}" -f $result.Command),
        ("ExitCode: {0}" -f $result.ExitCode),
        ''
    )

    if (-not [string]::IsNullOrWhiteSpace($result.StdOut)) {
        $lines += 'StdOut:'
        $lines += $result.StdOut.TrimEnd()
        $lines += ''
    }

    if (-not [string]::IsNullOrWhiteSpace($result.StdErr)) {
        $lines += 'StdErr:'
        $lines += $result.StdErr.TrimEnd()
        $lines += ''
    }

    Set-Content -Path $OutputFile -Value ($lines -join [Environment]::NewLine) -Encoding ASCII
}

function Invoke-DockerWorkflowEnvironmentDoctor {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Get-TrimmedTargets -Target $Target
    if ($targets.Count -gt 0) {
        throw [System.ArgumentException]::new("This workflow does not accept target values.")
    }

    $checks = @(
        @{ Name = 'Docker Client Version'; Args = @('version', '--format', '{{.Client.Version}}'); Required = $true },
        @{ Name = 'Docker Server Version'; Args = @('version', '--format', '{{.Server.Version}}'); Required = $true },
        @{ Name = 'Docker Engine Reachability'; Args = @('info', '--format', '{{.ServerVersion}}'); Required = $true },
        @{ Name = 'Active Context'; Args = @('context', 'show'); Required = $true },
        @{ Name = 'Compose Plugin'; Args = @('compose', 'version'); Required = $false },
        @{ Name = 'Buildx Plugin'; Args = @('buildx', 'version'); Required = $false },
        @{ Name = 'Disk Usage Snapshot'; Args = @('system', 'df'); Required = $false }
    )

    foreach ($check in $checks) {
        $result = Invoke-DockerCommand -Arguments $check.Args -DryRun:$DryRun -IgnoreExitCode:(-not $check.Required)
        if ($DryRun) {
            Write-CommandResult -Result $result
            continue
        }

        if ($result.ExitCode -eq 0) {
            $summaryLine = if ([string]::IsNullOrWhiteSpace($result.StdOut)) { 'ok' } else { ($result.StdOut.Split([Environment]::NewLine)[0]).Trim() }
            Write-Output ("{0}: {1}" -f $check.Name, $summaryLine)
        }
        else {
            if ($check.Required) {
                $details = if ([string]::IsNullOrWhiteSpace($result.StdErr)) { 'No additional details.' } else { $result.StdErr.TrimEnd() }
                throw [System.InvalidOperationException]::new(("Health check failed for '{0}'. Docker output: {1}" -f $check.Name, $details))
            }

            Write-Warning ("{0}: unavailable" -f $check.Name)
        }
    }
}

function Invoke-DockerWorkflowContextSafeSwitch {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'context-safe-switch' -Target $Target -Minimum 1 -Usage 'Target[0]=context-name, ExtraArgs optional: --force-risky'
    $contextName = $targets[0]
    $forceRisky = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--force-risky'

    if ($contextName -match '(?i)(prod|production|live)') {
        if (-not $forceRisky) {
            throw [System.InvalidOperationException]::new(
                "Refusing to switch to a production-like context without explicit override. Re-run with -ExtraArgs '--force-risky' if this is intentional."
            )
        }
    }

    Assert-DockerEngineRunning -DryRun:$DryRun

    $inspectResult = Invoke-DockerCommand -Arguments @('context', 'inspect', $contextName) -DryRun:$DryRun
    Write-CommandResult -Result $inspectResult -SuppressStdOut

    $useResult = Invoke-DockerCommand -Arguments @('context', 'use', $contextName) -DryRun:$DryRun
    Write-CommandResult -Result $useResult

    $showResult = Invoke-DockerCommand -Arguments @('context', 'show') -DryRun:$DryRun
    Write-CommandResult -Result $showResult

    if (-not $DryRun) {
        $activeContext = $showResult.StdOut.Trim()
        if ($activeContext -ne $contextName) {
            throw [System.InvalidOperationException]::new(
                ("Context verification failed. Expected '{0}' but active context is '{1}'." -f $contextName, $activeContext)
            )
        }
    }
}

function Invoke-DockerWorkflowComposeReset {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Get-TrimmedTargets -Target $Target
    $composeFile = if ($targets.Count -ge 1) { Resolve-ComposeFilePath -SuggestedPath $targets[0] } else { Resolve-ComposeFilePath }

    Assert-ComposePluginAvailable -DryRun:$DryRun

    $includeVolumes = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--volumes'
    $skipPull = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--skip-pull'
    $noBuild = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--no-build'

    $upExtraArgs = Remove-ExtraArgs -ExtraArgs $ExtraArgs -Switches @('--volumes', '--skip-pull', '--no-build')

    $prefix = New-ComposePrefixArgs -ComposeFilePath $composeFile
    $downArgs = $prefix + @('down', '--remove-orphans')
    if ($includeVolumes) {
        $downArgs += '--volumes'
    }

    $downResult = Invoke-DockerCommand -Arguments $downArgs -DryRun:$DryRun
    Write-CommandResult -Result $downResult

    if (-not $skipPull) {
        $pullResult = Invoke-DockerCommand -Arguments ($prefix + @('pull')) -DryRun:$DryRun -IgnoreExitCode
        Write-CommandResult -Result $pullResult
    }

    $upArgs = $prefix + @('up', '-d', '--remove-orphans')
    if (-not $noBuild) {
        $upArgs += '--build'
    }

    if ($upExtraArgs.Count -gt 0) {
        $upArgs += $upExtraArgs
    }

    $upResult = Invoke-DockerCommand -Arguments $upArgs -DryRun:$DryRun
    Write-CommandResult -Result $upResult

    if (-not $DryRun) {
        Write-Output ("Compose stack reset complete using file: {0}" -f $composeFile)
    }
}

function Invoke-DockerWorkflowComposeHealthWait {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Get-TrimmedTargets -Target $Target
    $composeHint = $null
    $timeoutSeconds = 180

    if ($targets.Count -ge 1) {
        if (Test-Path -Path $targets[0] -PathType Leaf) {
            $composeHint = $targets[0]
            if ($targets.Count -ge 2) {
                if (-not [int]::TryParse($targets[1], [ref]$timeoutSeconds)) {
                    throw [System.ArgumentException]::new(("Timeout value '{0}' is not a valid integer." -f $targets[1]))
                }
            }
        }
        else {
            if (-not [int]::TryParse($targets[0], [ref]$timeoutSeconds)) {
                $composeHint = $targets[0]
            }
            elseif ($targets.Count -ge 2) {
                $composeHint = $targets[1]
            }
        }
    }

    if ($timeoutSeconds -lt 1) {
        throw [System.ArgumentException]::new('Timeout must be greater than zero seconds.')
    }

    $composeFile = if ($null -ne $composeHint) { Resolve-ComposeFilePath -SuggestedPath $composeHint } else { Resolve-ComposeFilePath }
    Assert-ComposePluginAvailable -DryRun:$DryRun

    $serviceFilters = Get-TrimmedTargets -Target $ExtraArgs

    $prefix = New-ComposePrefixArgs -ComposeFilePath $composeFile
    $psArgs = $prefix + @('ps', '-q')
    if ($serviceFilters.Count -gt 0) {
        $psArgs += $serviceFilters
    }

    $psResult = Invoke-DockerCommand -Arguments $psArgs -DryRun:$DryRun
    if ($DryRun) {
        Write-CommandResult -Result $psResult
        Write-Output 'docker inspect --format "{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}" <container-id>'
        return
    }

    $containerIds = @($psResult.StdOut -split '\r?\n' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    if ($containerIds.Count -eq 0) {
        throw [System.InvalidOperationException]::new(
            ("No containers were found for compose file '{0}'. Start the stack before waiting for health." -f $composeFile)
        )
    }

    $deadline = (Get-Date).AddSeconds($timeoutSeconds)
    $lastStatuses = @()

    do {
        $allReady = $true
        $statusLines = @()

        foreach ($containerId in $containerIds) {
            $inspectArgs = @('inspect', '--format', '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}', $containerId)
            $inspectResult = Invoke-DockerCommand -Arguments $inspectArgs
            $status = $inspectResult.StdOut.Trim().ToLowerInvariant()

            if ($status -in @('exited', 'dead', 'removing')) {
                throw [System.InvalidOperationException]::new(
                    ("Container '{0}' entered terminal status '{1}' while waiting for health." -f $containerId, $status)
                )
            }

            if ($status -notin @('healthy', 'running')) {
                $allReady = $false
            }

            $statusLines += ("{0}:{1}" -f $containerId, $status)
        }

        $lastStatuses = $statusLines
        if ($allReady) {
            Write-Output ("All containers are healthy or running: {0}" -f ($statusLines -join ', '))
            return
        }

        Start-Sleep -Seconds 3
    }
    while ((Get-Date) -lt $deadline)

    throw [System.TimeoutException]::new(
        ("Timed out after {0} seconds waiting for compose services. Last statuses: {1}" -f $timeoutSeconds, ($lastStatuses -join ', '))
    )
}

function Invoke-DockerWorkflowCollectLogBundle {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    Assert-DockerEngineRunning -DryRun:$DryRun

    $targets = Get-TrimmedTargets -Target $Target
    $outputRoot = if ($targets.Count -ge 1) { $targets[0] } else { Join-Path (Get-Location) 'artifacts\log-bundles' }
    $composeHint = if ($targets.Count -ge 2) { $targets[1] } else { $null }

    $composeFile = $null
    if ($null -ne $composeHint) {
        $composeFile = Resolve-ComposeFilePath -SuggestedPath $composeHint
    }
    else {
        try {
            $composeFile = Resolve-ComposeFilePath
        }
        catch {
            $composeFile = $null
        }
    }

    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $bundleDir = Join-Path $outputRoot ("bundle-{0}" -f $stamp)
    $archivePath = Join-Path $outputRoot ("docker-log-bundle-{0}.zip" -f $stamp)

    if ($DryRun) {
        Write-Output ("Create directory: {0}" -f $bundleDir)
        Write-Output ("Archive output: {0}" -f $archivePath)
        Write-Output 'docker info'
        Write-Output 'docker context ls'
        Write-Output 'docker ps -a'
        Write-Output 'docker system df'
        if ($null -ne $composeFile) {
            Write-Output ("docker compose --file {0} logs --no-color" -f $composeFile)
        }

        return
    }

    Ensure-DirectoryPath -Path $outputRoot
    Ensure-DirectoryPath -Path $bundleDir

    Save-DockerCommandToFile -Arguments @('info') -OutputFile (Join-Path $bundleDir 'docker-info.txt')
    Save-DockerCommandToFile -Arguments @('context', 'ls') -OutputFile (Join-Path $bundleDir 'docker-contexts.txt')
    Save-DockerCommandToFile -Arguments @('ps', '-a') -OutputFile (Join-Path $bundleDir 'docker-containers.txt')
    Save-DockerCommandToFile -Arguments @('system', 'df') -OutputFile (Join-Path $bundleDir 'docker-disk-usage.txt')

    if ($null -ne $composeFile) {
        $composeArgs = @('compose', '--file', $composeFile, 'logs', '--no-color')
        Save-DockerCommandToFile -Arguments $composeArgs -OutputFile (Join-Path $bundleDir 'compose-logs.txt') -IgnoreExitCode
    }

    Compress-Archive -Path (Join-Path $bundleDir '*') -DestinationPath $archivePath -Force
    Write-Output ("Log bundle created: {0}" -f $archivePath)
}

function Invoke-DockerWorkflowFindPortConflicts {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Get-TrimmedTargets -Target $Target
    $composeFile = if ($targets.Count -ge 1) { Resolve-ComposeFilePath -SuggestedPath $targets[0] } else { Resolve-ComposeFilePath }

    if ($DryRun) {
        Write-Output ("Inspect compose ports in: {0}" -f $composeFile)
        return
    }

    $content = Get-Content -Path $composeFile -Raw -ErrorAction Stop
    $regexes = @(
        '(?m)^\s*-\s*[''\"]?(?:\d+\.\d+\.\d+\.\d+:)?(?<host>\d{2,5}):\d{2,5}',
        '(?m)^\s*published:\s*(?<host>\d{2,5})\s*$'
    )

    $ports = New-Object System.Collections.Generic.HashSet[int]
    foreach ($pattern in $regexes) {
        $matches = [System.Text.RegularExpressions.Regex]::Matches($content, $pattern)
        foreach ($match in $matches) {
            $hostPortText = $match.Groups['host'].Value
            $hostPort = 0
            if ([int]::TryParse($hostPortText, [ref]$hostPort)) {
                [void]$ports.Add($hostPort)
            }
        }
    }

    if ($ports.Count -eq 0) {
        Write-Output ("No published host ports were detected in {0}." -f $composeFile)
        return
    }

    $conflicts = New-Object System.Collections.Generic.List[string]
    $orderedPorts = $ports.ToArray() | Sort-Object
    foreach ($port in $orderedPorts) {
        $tcpListeners = @(Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue)
        $udpListeners = @(Get-NetUDPEndpoint -LocalPort $port -ErrorAction SilentlyContinue)

        if (($tcpListeners.Count -gt 0) -or ($udpListeners.Count -gt 0)) {
            $conflicts.Add(("Port {0} is already in use (TCP listeners: {1}, UDP listeners: {2})." -f $port, $tcpListeners.Count, $udpListeners.Count))
        }
    }

    if ($conflicts.Count -gt 0) {
        throw [System.InvalidOperationException]::new(
            ("Port conflicts detected:{0}{1}" -f [Environment]::NewLine, ($conflicts -join [Environment]::NewLine))
        )
    }

    Write-Output ("No host port conflicts detected for {0}." -f ($composeFile))
}

function Invoke-DockerWorkflowValidateEnvironment {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $requiredVariables = Assert-MinimumTargetCount -WorkflowName 'validate-env' -Target $Target -Minimum 1 -Usage 'Target=<required-env-var> [more vars], ExtraArgs optional: --env-file <path>'
    $envFilePath = Get-ExtraArgOptionValue -ExtraArgs $ExtraArgs -Option '--env-file' -DefaultValue '.env'

    if ($DryRun) {
        Write-Output ("Validate environment variables: {0}" -f ($requiredVariables -join ', '))
        Write-Output ("Using env file path: {0}" -f $envFilePath)
        return
    }

    $envFileValues = Read-EnvFileValues -Path $envFilePath
    $missing = New-Object System.Collections.Generic.List[string]

    foreach ($variableName in $requiredVariables) {
        $value = [Environment]::GetEnvironmentVariable($variableName)
        if ([string]::IsNullOrWhiteSpace($value) -and $envFileValues.ContainsKey($variableName)) {
            $value = [string]$envFileValues[$variableName]
        }

        if ([string]::IsNullOrWhiteSpace($value)) {
            $missing.Add($variableName)
        }
    }

    if ($missing.Count -gt 0) {
        throw [System.InvalidOperationException]::new(
            ("Missing required environment variables: {0}" -f ($missing -join ', '))
        )
    }

    Write-Output ("Environment validation passed for variables: {0}" -f ($requiredVariables -join ', '))
}

function Invoke-DockerWorkflowReleaseBuildPush {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'release-build-push' -Target $Target -Minimum 2 -Usage 'Target[0]=image-name, Target[1]=version, Target[2]=context(optional), ExtraArgs optional: --latest and docker build flags'
    $imageName = $targets[0]
    $version = $targets[1]
    $contextPath = if ($targets.Count -ge 3) { $targets[2] } else { '.' }

    if (-not (Test-Path -Path $contextPath -PathType Container)) {
        throw [System.IO.DirectoryNotFoundException]::new(("Build context path was not found: {0}" -f $contextPath))
    }

    $publishLatest = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--latest'
    $buildExtraArgs = Remove-ExtraArgs -ExtraArgs $ExtraArgs -Switches @('--latest')

    Assert-DockerEngineRunning -DryRun:$DryRun

    $versionTag = ('{0}:{1}' -f $imageName, $version)

    $buildArgs = @('build', '--pull', '-t', $versionTag)
    if ($buildExtraArgs.Count -gt 0) {
        $buildArgs += $buildExtraArgs
    }

    $buildArgs += $contextPath

    $buildResult = Invoke-DockerCommand -Arguments $buildArgs -DryRun:$DryRun
    Write-CommandResult -Result $buildResult

    $pushVersionResult = Invoke-DockerCommand -Arguments @('push', $versionTag) -DryRun:$DryRun
    Write-CommandResult -Result $pushVersionResult

    if ($publishLatest) {
        $latestTag = ('{0}:latest' -f $imageName)
        $tagResult = Invoke-DockerCommand -Arguments @('tag', $versionTag, $latestTag) -DryRun:$DryRun
        Write-CommandResult -Result $tagResult

        $pushLatestResult = Invoke-DockerCommand -Arguments @('push', $latestTag) -DryRun:$DryRun
        Write-CommandResult -Result $pushLatestResult
    }

    if (-not $DryRun) {
        Write-Output ("Release workflow complete for image {0}." -f $versionTag)
    }
}

function Invoke-DockerWorkflowReleaseMultiArchPush {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'release-multiarch-push' -Target $Target -Minimum 2 -Usage 'Target[0]=image-name, Target[1]=version, Target[2]=context(optional), ExtraArgs optional: --latest --platforms value --builder value'
    $imageName = $targets[0]
    $version = $targets[1]
    $contextPath = if ($targets.Count -ge 3) { $targets[2] } else { '.' }

    if (-not (Test-Path -Path $contextPath -PathType Container)) {
        throw [System.IO.DirectoryNotFoundException]::new(("Build context path was not found: {0}" -f $contextPath))
    }

    $publishLatest = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--latest'
    $platforms = Get-ExtraArgOptionValue -ExtraArgs $ExtraArgs -Option '--platforms' -DefaultValue 'linux/amd64,linux/arm64'
    $builderName = Get-ExtraArgOptionValue -ExtraArgs $ExtraArgs -Option '--builder' -DefaultValue 'docker-scripts-builder'
    $buildExtraArgs = Remove-ExtraArgs -ExtraArgs $ExtraArgs -Switches @('--latest') -OptionsWithValues @('--platforms', '--builder')

    Assert-DockerEngineRunning -DryRun:$DryRun
    Assert-BuildxPluginAvailable -DryRun:$DryRun

    $inspectBuilderResult = Invoke-DockerCommand -Arguments @('buildx', 'inspect', $builderName) -DryRun:$DryRun -IgnoreExitCode
    if ($DryRun) {
        Write-CommandResult -Result $inspectBuilderResult
        Write-Output ("docker buildx create --name {0} --use" -f $builderName)
    }
    elseif ($inspectBuilderResult.ExitCode -ne 0) {
        $createBuilderResult = Invoke-DockerCommand -Arguments @('buildx', 'create', '--name', $builderName, '--use')
        Write-CommandResult -Result $createBuilderResult
    }

    $useBuilderResult = Invoke-DockerCommand -Arguments @('buildx', 'use', $builderName) -DryRun:$DryRun
    Write-CommandResult -Result $useBuilderResult

    $buildArgs = @('buildx', 'build', '--platform', $platforms, '-t', ('{0}:{1}' -f $imageName, $version))
    if ($publishLatest) {
        $buildArgs += @('-t', ('{0}:latest' -f $imageName))
    }

    if ($buildExtraArgs.Count -gt 0) {
        $buildArgs += $buildExtraArgs
    }

    $buildArgs += @('--push', $contextPath)

    $multiArchResult = Invoke-DockerCommand -Arguments $buildArgs -DryRun:$DryRun
    Write-CommandResult -Result $multiArchResult
}

function Invoke-DockerWorkflowCleanupLocalArtifacts {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Get-TrimmedTargets -Target $Target
    if ($targets.Count -gt 0) {
        throw [System.ArgumentException]::new('This workflow does not use target values. Use ExtraArgs flags only.')
    }

    $includeVolumes = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--include-volumes'
    $includeBuildCache = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--include-build-cache'
    $allImages = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--all-images'

    Assert-DockerEngineRunning -DryRun:$DryRun

    $containerPruneResult = Invoke-DockerCommand -Arguments @('container', 'prune', '--force') -DryRun:$DryRun
    Write-CommandResult -Result $containerPruneResult

    $networkPruneResult = Invoke-DockerCommand -Arguments @('network', 'prune', '--force') -DryRun:$DryRun
    Write-CommandResult -Result $networkPruneResult

    if ($allImages) {
        $imagePruneResult = Invoke-DockerCommand -Arguments @('image', 'prune', '--all', '--force') -DryRun:$DryRun
        Write-CommandResult -Result $imagePruneResult
    }
    else {
        $imagePruneResult = Invoke-DockerCommand -Arguments @('image', 'prune', '--force') -DryRun:$DryRun
        Write-CommandResult -Result $imagePruneResult
    }

    if ($includeVolumes) {
        $volumePruneResult = Invoke-DockerCommand -Arguments @('volume', 'prune', '--force') -DryRun:$DryRun
        Write-CommandResult -Result $volumePruneResult
    }

    if ($includeBuildCache) {
        $buildCachePruneResult = Invoke-DockerCommand -Arguments @('builder', 'prune', '--all', '--force') -DryRun:$DryRun
        Write-CommandResult -Result $buildCachePruneResult
    }
}

function Invoke-DockerWorkflowSaveImageBackup {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'save-image-backup' -Target $Target -Minimum 1 -Usage 'Target[0]=image, Target[1]=output-file(optional)'
    $imageName = $targets[0]
    $outputFile = if ($targets.Count -ge 2) {
        $targets[1]
    }
    else {
        $safeName = Convert-ToSafeFileNamePart -Value $imageName
        Join-Path (Join-Path (Get-Location) 'backups') ("{0}-{1}.tar" -f $safeName, (Get-Date -Format 'yyyyMMdd-HHmmss'))
    }

    $outputDirectory = Split-Path -Parent $outputFile
    if (-not [string]::IsNullOrWhiteSpace($outputDirectory)) {
        Ensure-DirectoryPath -Path $outputDirectory
    }

    $saveResult = Invoke-DockerCommand -Arguments @('image', 'save', '--output', $outputFile, $imageName) -DryRun:$DryRun
    Write-CommandResult -Result $saveResult

    if (-not $DryRun) {
        Write-Output ("Image backup created: {0}" -f $outputFile)
    }
}

function Invoke-DockerWorkflowLoadImageBackup {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'load-image-backup' -Target $Target -Minimum 1 -Usage 'Target[0]=input-backup-file'
    $inputFile = $targets[0]

    if (-not (Test-Path -Path $inputFile -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new(("Backup archive was not found: {0}" -f $inputFile))
    }

    $loadResult = Invoke-DockerCommand -Arguments @('image', 'load', '--input', $inputFile) -DryRun:$DryRun
    Write-CommandResult -Result $loadResult
}

function Invoke-DockerWorkflowVolumeBackup {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'volume-backup' -Target $Target -Minimum 1 -Usage 'Target[0]=volume-name, Target[1]=output-file(optional)'
    $volumeName = $targets[0]
    $outputFile = if ($targets.Count -ge 2) {
        $targets[1]
    }
    else {
        Join-Path (Join-Path (Get-Location) 'backups') ("volume-{0}-{1}.tar.gz" -f (Convert-ToSafeFileNamePart -Value $volumeName), (Get-Date -Format 'yyyyMMdd-HHmmss'))
    }

    $outputDirectory = Split-Path -Parent $outputFile
    if (-not [string]::IsNullOrWhiteSpace($outputDirectory)) {
        Ensure-DirectoryPath -Path $outputDirectory
    }

    $volumeInspectResult = Invoke-DockerCommand -Arguments @('volume', 'inspect', $volumeName) -DryRun:$DryRun
    Write-CommandResult -Result $volumeInspectResult -SuppressStdOut

    $resolvedOutputDirectory = if ([string]::IsNullOrWhiteSpace($outputDirectory)) { (Get-Location).Path } else { (Resolve-Path -Path $outputDirectory).Path }
    $outputFileName = Split-Path -Leaf $outputFile

    $runArgs = @(
        'run', '--rm',
        '-v', ("{0}:/volume" -f $volumeName),
        '-v', ("{0}:/backup" -f $resolvedOutputDirectory),
        'busybox',
        'sh',
        '-c',
        ("tar czf /backup/{0} -C /volume ." -f $outputFileName)
    )

    $backupResult = Invoke-DockerCommand -Arguments $runArgs -DryRun:$DryRun
    Write-CommandResult -Result $backupResult

    if (-not $DryRun) {
        Write-Output ("Volume backup created: {0}" -f $outputFile)
    }
}

function Invoke-DockerWorkflowVolumeRestore {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'volume-restore' -Target $Target -Minimum 2 -Usage 'Target[0]=volume-name, Target[1]=backup-file'
    $volumeName = $targets[0]
    $inputFile = $targets[1]

    if (-not (Test-Path -Path $inputFile -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new(("Backup file was not found: {0}" -f $inputFile))
    }

    $inspectResult = Invoke-DockerCommand -Arguments @('volume', 'inspect', $volumeName) -DryRun:$DryRun -IgnoreExitCode
    if ($DryRun) {
        Write-CommandResult -Result $inspectResult
        Write-Output ("docker volume create {0}" -f $volumeName)
    }
    elseif ($inspectResult.ExitCode -ne 0) {
        $createVolumeResult = Invoke-DockerCommand -Arguments @('volume', 'create', $volumeName)
        Write-CommandResult -Result $createVolumeResult
    }

    $resolvedInput = Resolve-Path -Path $inputFile
    $inputDirectory = Split-Path -Parent $resolvedInput.Path
    $inputFileName = Split-Path -Leaf $resolvedInput.Path

    $runArgs = @(
        'run', '--rm',
        '-v', ("{0}:/volume" -f $volumeName),
        '-v', ("{0}:/backup" -f $inputDirectory),
        'busybox',
        'sh',
        '-c',
        ("tar xzf /backup/{0} -C /volume" -f $inputFileName)
    )

    $restoreResult = Invoke-DockerCommand -Arguments $runArgs -DryRun:$DryRun
    Write-CommandResult -Result $restoreResult

    if (-not $DryRun) {
        Write-Output ("Volume restore complete from: {0}" -f $resolvedInput.Path)
    }
}

function Invoke-DockerWorkflowHubListTags {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'hub-list-tags' -Target $Target -Minimum 2 -Usage 'Target[0]=namespace, Target[1]=repository, ExtraArgs optional: --page-size <int>'
    $namespace = $targets[0]
    $repository = $targets[1]

    $pageSizeText = Get-ExtraArgOptionValue -ExtraArgs $ExtraArgs -Option '--page-size' -DefaultValue '100'
    $pageSize = 0
    if (-not [int]::TryParse($pageSizeText, [ref]$pageSize) -or $pageSize -lt 1) {
        throw [System.ArgumentException]::new(("Invalid --page-size value '{0}'." -f $pageSizeText))
    }

    $token = Get-DockerHubToken

    $uri = "https://hub.docker.com/v2/repositories/{0}/{1}/tags?page_size={2}" -f $namespace, $repository, $pageSize
    if ($DryRun) {
        Write-Output ("GET {0}" -f $uri)
        return
    }

    $headers = @{}
    if (-not [string]::IsNullOrWhiteSpace($token)) {
        $headers['Authorization'] = ("Bearer {0}" -f $token)
    }

    $tagNames = New-Object System.Collections.Generic.List[string]
    $pageCounter = 0

    while ((-not [string]::IsNullOrWhiteSpace($uri)) -and $pageCounter -lt 20) {
        $response = $null
        try {
            $response = Invoke-RestMethod -Method Get -Uri $uri -Headers $headers -ErrorAction Stop
        }
        catch {
            throw [System.InvalidOperationException]::new(
                ("Failed to query Docker Hub tags for {0}/{1}. Error: {2}" -f $namespace, $repository, $_.Exception.Message)
            )
        }

        foreach ($item in @($response.results)) {
            if ($null -ne $item -and -not [string]::IsNullOrWhiteSpace([string]$item.name)) {
                $tagNames.Add([string]$item.name)
            }
        }

        $uri = [string]$response.next
        $pageCounter++
    }

    if ($tagNames.Count -eq 0) {
        Write-Output ("No tags found for {0}/{1}." -f $namespace, $repository)
        return
    }

    $tagNames | Sort-Object -Unique | ForEach-Object { Write-Output $_ }
}

function Invoke-DockerWorkflowHubDeleteTags {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'hub-delete-tags' -Target $Target -Minimum 3 -Usage 'Target[0]=namespace, Target[1]=repository, Target[2..]=tag names'
    $namespace = $targets[0]
    $repository = $targets[1]
    $tags = $targets[2..($targets.Count - 1)]

    $token = Get-DockerHubToken -Required
    $headers = @{ Authorization = ("Bearer {0}" -f $token) }

    $failures = New-Object System.Collections.Generic.List[string]

    foreach ($tag in $tags) {
        $encodedTag = [System.Uri]::EscapeDataString($tag)
        $uri = "https://hub.docker.com/v2/repositories/{0}/{1}/tags/{2}/" -f $namespace, $repository, $encodedTag

        if ($DryRun) {
            Write-Output ("DELETE {0}" -f $uri)
            continue
        }

        try {
            Invoke-RestMethod -Method Delete -Uri $uri -Headers $headers -ErrorAction Stop | Out-Null
            Write-Output ("Deleted tag: {0}" -f $tag)
        }
        catch {
            $failures.Add(("{0} ({1})" -f $tag, $_.Exception.Message))
        }
    }

    if ($failures.Count -gt 0) {
        throw [System.InvalidOperationException]::new(
            ("One or more tags could not be deleted: {0}" -f ($failures -join '; '))
        )
    }
}

function Invoke-DockerWorkflowEnsureLogin {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Get-TrimmedTargets -Target $Target
    $registry = if ($targets.Count -ge 1) { $targets[0] } else { 'https://index.docker.io/v1/' }

    $dockerConfigPath = Join-Path $env:USERPROFILE '.docker\config.json'
    if ($DryRun) {
        Write-Output ("Check login config file: {0}" -f $dockerConfigPath)
        return
    }

    if (-not (Test-Path -Path $dockerConfigPath -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new(
            ("Docker credential file was not found: {0}. Run 'docker login' first." -f $dockerConfigPath)
        )
    }

    $configObject = $null
    try {
        $configObject = Get-Content -Path $dockerConfigPath -Raw | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        throw [System.InvalidOperationException]::new(
            ("Docker credential file is invalid JSON: {0}" -f $_.Exception.Message)
        )
    }

    if ($null -eq $configObject.auths) {
        throw [System.InvalidOperationException]::new("Docker credential file does not contain an 'auths' section. Run 'docker login'.")
    }

    $authEntries = @($configObject.auths.PSObject.Properties.Name)
    if ($authEntries.Count -eq 0) {
        throw [System.InvalidOperationException]::new("No registry authentication entries were found. Run 'docker login'.")
    }

    $normalizedRegistry = $registry.Trim().ToLowerInvariant().TrimEnd('/')
    $knownDockerHubEntries = @('https://index.docker.io/v1/', 'index.docker.io', 'registry-1.docker.io')

    $matchFound = $false
    foreach ($entry in $authEntries) {
        $normalizedEntry = $entry.Trim().ToLowerInvariant().TrimEnd('/')

        if ($normalizedEntry -eq $normalizedRegistry) {
            $matchFound = $true
            break
        }

        if (($normalizedRegistry -eq 'https://index.docker.io/v1') -or ($normalizedRegistry -eq 'index.docker.io') -or ($normalizedRegistry -eq 'registry-1.docker.io')) {
            if ($knownDockerHubEntries -contains $normalizedEntry) {
                $matchFound = $true
                break
            }
        }
    }

    if (-not $matchFound) {
        throw [System.InvalidOperationException]::new(
            ("You are not logged into registry '{0}'. Run: docker login {0}" -f $registry)
        )
    }

    Write-Output ("Docker registry login is present for: {0}" -f $registry)
}

function Invoke-DockerWorkflowBootstrapNode {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'bootstrap-node' -Target $Target -Minimum 1 -Usage 'Target[0]=project-directory, ExtraArgs optional: --force'
    $projectDirectory = $targets[0]
    $force = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--force'

    if ($DryRun) {
        Write-Output ("Create Node Docker scaffold in: {0}" -f $projectDirectory)
        return
    }

    Ensure-DirectoryPath -Path $projectDirectory

    $existingEntries = @(Get-ChildItem -Path $projectDirectory -Force -ErrorAction SilentlyContinue)
    if (($existingEntries.Count -gt 0) -and (-not $force)) {
        throw [System.IO.IOException]::new(
            ("Project directory '{0}' is not empty. Re-run with -ExtraArgs '--force' to overwrite scaffold files." -f $projectDirectory)
        )
    }

    $packageJson = @'
{
  "name": "node-docker-app",
  "version": "1.0.0",
  "private": true,
  "scripts": {
    "start": "node src/index.js",
    "test": "node --test"
  }
}
'@

    $indexJs = @'
const http = require("http");

const port = process.env.PORT || 3000;
const server = http.createServer((req, res) => {
  res.writeHead(200, { "Content-Type": "application/json" });
  res.end(JSON.stringify({ status: "ok", service: "node-docker-app" }));
});

server.listen(port, () => {
  console.log(`Node service listening on ${port}`);
});
'@

    $dockerfile = @'
FROM node:20-alpine
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
EXPOSE 3000
CMD ["npm", "start"]
'@

    $compose = @'
services:
  app:
    build: .
    ports:
      - "3000:3000"
'@

    $dockerignore = @'
node_modules
npm-debug.log
Dockerfile*
docker-compose*
.git
.gitignore
'@

    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'package.json') -Content $packageJson -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'src\index.js') -Content $indexJs -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'Dockerfile') -Content $dockerfile -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'docker-compose.yml') -Content $compose -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory '.dockerignore') -Content $dockerignore -Force:$force

    Write-Output ("Node Docker scaffold created in {0}" -f (Resolve-Path -Path $projectDirectory).Path)
}

function Invoke-DockerWorkflowBootstrapPython {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'bootstrap-python' -Target $Target -Minimum 1 -Usage 'Target[0]=project-directory, ExtraArgs optional: --force'
    $projectDirectory = $targets[0]
    $force = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--force'

    if ($DryRun) {
        Write-Output ("Create Python Docker scaffold in: {0}" -f $projectDirectory)
        return
    }

    Ensure-DirectoryPath -Path $projectDirectory

    $existingEntries = @(Get-ChildItem -Path $projectDirectory -Force -ErrorAction SilentlyContinue)
    if (($existingEntries.Count -gt 0) -and (-not $force)) {
        throw [System.IO.IOException]::new(
            ("Project directory '{0}' is not empty. Re-run with -ExtraArgs '--force' to overwrite scaffold files." -f $projectDirectory)
        )
    }

    $requirements = @'
flask==3.0.3
'@

    $appPy = @'
from flask import Flask, jsonify

app = Flask(__name__)


@app.get("/")
def root():
    return jsonify({"status": "ok", "service": "python-docker-app"})


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
'@

    $dockerfile = @'
FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
EXPOSE 8000
CMD ["python", "app.py"]
'@

    $compose = @'
services:
  app:
    build: .
    ports:
      - "8000:8000"
'@

    $dockerignore = @'
__pycache__
*.pyc
*.pyo
*.pyd
.venv
.env
.git
.gitignore
'@

    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'requirements.txt') -Content $requirements -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'app.py') -Content $appPy -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'Dockerfile') -Content $dockerfile -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'docker-compose.yml') -Content $compose -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory '.dockerignore') -Content $dockerignore -Force:$force

    Write-Output ("Python Docker scaffold created in {0}" -f (Resolve-Path -Path $projectDirectory).Path)
}

function Invoke-DockerWorkflowBootstrapDotnet {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'bootstrap-dotnet' -Target $Target -Minimum 1 -Usage 'Target[0]=project-directory, ExtraArgs optional: --force'
    $projectDirectory = $targets[0]
    $force = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--force'

    if ($DryRun) {
        Write-Output ("Create .NET Docker scaffold in: {0}" -f $projectDirectory)
        return
    }

    Ensure-DirectoryPath -Path $projectDirectory

    $existingEntries = @(Get-ChildItem -Path $projectDirectory -Force -ErrorAction SilentlyContinue)
    if (($existingEntries.Count -gt 0) -and (-not $force)) {
        throw [System.IO.IOException]::new(
            ("Project directory '{0}' is not empty. Re-run with -ExtraArgs '--force' to overwrite scaffold files." -f $projectDirectory)
        )
    }

    $csproj = @'
<Project Sdk="Microsoft.NET.Sdk.Web">
  <PropertyGroup>
    <TargetFramework>net8.0</TargetFramework>
    <Nullable>enable</Nullable>
    <ImplicitUsings>enable</ImplicitUsings>
  </PropertyGroup>
</Project>
'@

    $programCs = @'
var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();

app.MapGet("/", () => Results.Json(new { status = "ok", service = "dotnet-docker-app" }));

app.Run("http://0.0.0.0:8080");
'@

    $dockerfile = @'
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src
COPY . .
RUN dotnet publish -c Release -o /app/publish

FROM mcr.microsoft.com/dotnet/aspnet:8.0
WORKDIR /app
COPY --from=build /app/publish .
EXPOSE 8080
ENTRYPOINT ["dotnet", "DockerApp.dll"]
'@

    $compose = @'
services:
  app:
    build: .
    ports:
      - "8080:8080"
'@

    $dockerignore = @'
bin
obj
.git
.gitignore
.vs
'@

    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'DockerApp.csproj') -Content $csproj -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'Program.cs') -Content $programCs -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'Dockerfile') -Content $dockerfile -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory 'docker-compose.yml') -Content $compose -Force:$force
    Write-ScaffoldFile -Path (Join-Path $projectDirectory '.dockerignore') -Content $dockerignore -Force:$force

    Write-Output (".NET Docker scaffold created in {0}" -f (Resolve-Path -Path $projectDirectory).Path)
}

function Invoke-DockerWorkflowLocalCiParity {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'local-ci-parity' -Target $Target -Minimum 1 -Usage 'Target[0]=compose-service, Target[1]=compose-file(optional), ExtraArgs optional: test command tokens'
    $service = $targets[0]
    $composeFile = if ($targets.Count -ge 2) { Resolve-ComposeFilePath -SuggestedPath $targets[1] } else { Resolve-ComposeFilePath }

    Assert-ComposePluginAvailable -DryRun:$DryRun

    $testCommand = Get-TrimmedTargets -Target $ExtraArgs
    if ($testCommand.Count -eq 0) {
        $testCommand = @('npm', 'test')
    }

    $prefix = New-ComposePrefixArgs -ComposeFilePath $composeFile

    $buildResult = Invoke-DockerCommand -Arguments ($prefix + @('build', $service)) -DryRun:$DryRun
    Write-CommandResult -Result $buildResult

    $runResult = Invoke-DockerCommand -Arguments ($prefix + @('run', '--rm', $service) + $testCommand) -DryRun:$DryRun
    Write-CommandResult -Result $runResult
}

function Invoke-DockerWorkflowBuildAndTestContainer {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'build-and-test-container' -Target $Target -Minimum 1 -Usage 'Target[0]=image-name, Target[1]=context(optional), ExtraArgs required: command tokens to run in container'
    $imageName = $targets[0]
    $contextPath = if ($targets.Count -ge 2) { $targets[1] } else { '.' }

    if (-not (Test-Path -Path $contextPath -PathType Container)) {
        throw [System.IO.DirectoryNotFoundException]::new(("Build context path was not found: {0}" -f $contextPath))
    }

    $testCommand = Get-TrimmedTargets -Target $ExtraArgs
    if ($testCommand.Count -eq 0) {
        throw [System.ArgumentException]::new(
            "You must provide a container test command through -ExtraArgs. Example: -ExtraArgs @('pytest','-q')"
        )
    }

    $testTag = ('{0}:test' -f $imageName)

    $buildResult = Invoke-DockerCommand -Arguments @('build', '-t', $testTag, $contextPath) -DryRun:$DryRun
    Write-CommandResult -Result $buildResult

    $runResult = Invoke-DockerCommand -Arguments (@('run', '--rm', $testTag) + $testCommand) -DryRun:$DryRun
    Write-CommandResult -Result $runResult
}

function Invoke-DockerWorkflowRebuildRestartService {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'rebuild-restart-service' -Target $Target -Minimum 1 -Usage 'Target[0]=service, Target[1]=compose-file(optional)'
    $service = $targets[0]
    $composeFile = if ($targets.Count -ge 2) { Resolve-ComposeFilePath -SuggestedPath $targets[1] } else { Resolve-ComposeFilePath }

    Assert-ComposePluginAvailable -DryRun:$DryRun

    $prefix = New-ComposePrefixArgs -ComposeFilePath $composeFile

    $buildResult = Invoke-DockerCommand -Arguments ($prefix + @('build', $service)) -DryRun:$DryRun
    Write-CommandResult -Result $buildResult

    $upResult = Invoke-DockerCommand -Arguments ($prefix + @('up', '-d', '--no-deps', $service)) -DryRun:$DryRun
    Write-CommandResult -Result $upResult

    $psResult = Invoke-DockerCommand -Arguments ($prefix + @('ps', $service)) -DryRun:$DryRun
    Write-CommandResult -Result $psResult
}

function Invoke-DockerWorkflowRecreateNetwork {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Assert-MinimumTargetCount -WorkflowName 'recreate-network' -Target $Target -Minimum 1 -Usage 'Target[0]=network-name, ExtraArgs optional: --force and docker network create flags'
    $networkName = $targets[0]

    $force = Test-ExtraFlag -ExtraArgs $ExtraArgs -Flag '--force'
    $createExtraArgs = Remove-ExtraArgs -ExtraArgs $ExtraArgs -Switches @('--force')

    $inspectResult = Invoke-DockerCommand -Arguments @('network', 'inspect', $networkName) -DryRun:$DryRun -IgnoreExitCode
    if ($DryRun) {
        Write-CommandResult -Result $inspectResult
        Write-Output ("docker network rm {0}" -f $networkName)
    }
    elseif ($inspectResult.ExitCode -eq 0) {
        if (-not $force) {
            throw [System.InvalidOperationException]::new(
                ("Network '{0}' already exists. Re-run with -ExtraArgs '--force' to remove and recreate." -f $networkName)
            )
        }

        $removeResult = Invoke-DockerCommand -Arguments @('network', 'rm', $networkName)
        Write-CommandResult -Result $removeResult
    }

    $hasDriver = $false
    foreach ($arg in $createExtraArgs) {
        if ($arg -ieq '--driver') {
            $hasDriver = $true
            break
        }
    }

    $createArgs = @('network', 'create')
    if (-not $hasDriver) {
        $createArgs += @('--driver', 'bridge')
    }

    $createArgs += $createExtraArgs
    $createArgs += $networkName

    $createResult = Invoke-DockerCommand -Arguments $createArgs -DryRun:$DryRun
    Write-CommandResult -Result $createResult
}

function Invoke-DockerWorkflowStackUpWithChecks {
    [CmdletBinding()]
    param(
        [Parameter()]
        [string[]]$Target,
        [Parameter()]
        [string[]]$ExtraArgs,
        [Parameter()]
        [switch]$DryRun
    )

    $targets = Get-TrimmedTargets -Target $Target

    $composeHint = $null
    $requiredEnvVars = @()

    if ($targets.Count -gt 0 -and (Test-Path -Path $targets[0] -PathType Leaf)) {
        $composeHint = $targets[0]
        if ($targets.Count -gt 1) {
            $requiredEnvVars = $targets[1..($targets.Count - 1)]
        }
    }
    else {
        $requiredEnvVars = $targets
    }

    $timeoutText = Get-ExtraArgOptionValue -ExtraArgs $ExtraArgs -Option '--timeout' -DefaultValue '180'
    $timeoutSeconds = 0
    if (-not [int]::TryParse($timeoutText, [ref]$timeoutSeconds) -or $timeoutSeconds -lt 1) {
        throw [System.ArgumentException]::new(("Invalid --timeout value '{0}'." -f $timeoutText))
    }

    $remainingArgs = Remove-ExtraArgs -ExtraArgs $ExtraArgs -OptionsWithValues @('--timeout')

    if ($requiredEnvVars.Count -gt 0) {
        Invoke-DockerWorkflowValidateEnvironment -Target $requiredEnvVars -ExtraArgs $remainingArgs -DryRun:$DryRun
    }

    $composeFile = if ($null -ne $composeHint) { Resolve-ComposeFilePath -SuggestedPath $composeHint } else { Resolve-ComposeFilePath }

    Assert-ComposePluginAvailable -DryRun:$DryRun

    $prefix = New-ComposePrefixArgs -ComposeFilePath $composeFile

    $configResult = Invoke-DockerCommand -Arguments ($prefix + @('config')) -DryRun:$DryRun
    Write-CommandResult -Result $configResult

    $upResult = Invoke-DockerCommand -Arguments ($prefix + @('up', '-d', '--remove-orphans')) -DryRun:$DryRun
    Write-CommandResult -Result $upResult

    $serviceFilters = Remove-ExtraArgs -ExtraArgs $remainingArgs -OptionsWithValues @('--env-file')
    Invoke-DockerWorkflowComposeHealthWait -Target @($composeFile, [string]$timeoutSeconds) -ExtraArgs $serviceFilters -DryRun:$DryRun
}

Export-ModuleMember -Function @(
    'Invoke-DockerWorkflowEnvironmentDoctor',
    'Invoke-DockerWorkflowContextSafeSwitch',
    'Invoke-DockerWorkflowComposeReset',
    'Invoke-DockerWorkflowComposeHealthWait',
    'Invoke-DockerWorkflowCollectLogBundle',
    'Invoke-DockerWorkflowFindPortConflicts',
    'Invoke-DockerWorkflowValidateEnvironment',
    'Invoke-DockerWorkflowReleaseBuildPush',
    'Invoke-DockerWorkflowReleaseMultiArchPush',
    'Invoke-DockerWorkflowCleanupLocalArtifacts',
    'Invoke-DockerWorkflowSaveImageBackup',
    'Invoke-DockerWorkflowLoadImageBackup',
    'Invoke-DockerWorkflowVolumeBackup',
    'Invoke-DockerWorkflowVolumeRestore',
    'Invoke-DockerWorkflowHubListTags',
    'Invoke-DockerWorkflowHubDeleteTags',
    'Invoke-DockerWorkflowEnsureLogin',
    'Invoke-DockerWorkflowBootstrapNode',
    'Invoke-DockerWorkflowBootstrapPython',
    'Invoke-DockerWorkflowBootstrapDotnet',
    'Invoke-DockerWorkflowLocalCiParity',
    'Invoke-DockerWorkflowBuildAndTestContainer',
    'Invoke-DockerWorkflowRebuildRestartService',
    'Invoke-DockerWorkflowRecreateNetwork',
    'Invoke-DockerWorkflowStackUpWithChecks'
)
