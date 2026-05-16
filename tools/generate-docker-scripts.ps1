[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$scriptsDir = Join-Path $repoRoot 'scripts'
if (-not (Test-Path -Path $scriptsDir -PathType Container)) {
    New-Item -Path $scriptsDir -ItemType Directory -Force | Out-Null
}

$definitions = New-Object System.Collections.Generic.List[object]

function Add-Definition {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Category,

        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [string]$Description,

        [Parameter(Mandatory = $true)]
        [string[]]$BaseArgs,

        [Parameter()]
        [int]$MinTargets = 0,

        [Parameter()]
        [string]$Prerequisite = 'none'
    )

    $definitions.Add([pscustomobject][ordered]@{
        Category = $Category
        Name = $Name
        Description = $Description
        BaseArgs = $BaseArgs
        MinTargets = $MinTargets
        Prerequisite = $Prerequisite
    })
}

Add-Definition -Category 'Containers' -Name 'docker-container-ls' -Description 'List running containers.' -BaseArgs @('container', 'ls')
Add-Definition -Category 'Containers' -Name 'docker-container-ls-all' -Description 'List all containers, including stopped ones.' -BaseArgs @('container', 'ls', '-a')
Add-Definition -Category 'Containers' -Name 'docker-container-ls-quiet' -Description 'List container IDs only.' -BaseArgs @('container', 'ls', '-q')
Add-Definition -Category 'Containers' -Name 'docker-container-ls-latest' -Description 'Show the latest created container.' -BaseArgs @('container', 'ls', '-l')
Add-Definition -Category 'Containers' -Name 'docker-container-ls-size' -Description 'List containers with disk usage size columns.' -BaseArgs @('container', 'ls', '--size')
Add-Definition -Category 'Containers' -Name 'docker-container-ls-exited' -Description 'List exited containers.' -BaseArgs @('container', 'ls', '-a', '--filter', 'status=exited')
Add-Definition -Category 'Containers' -Name 'docker-container-ls-running' -Description 'List running containers with an explicit status filter.' -BaseArgs @('container', 'ls', '--filter', 'status=running')
Add-Definition -Category 'Containers' -Name 'docker-container-inspect' -Description 'Inspect one or more containers.' -BaseArgs @('container', 'inspect') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-logs' -Description 'Show logs for one container.' -BaseArgs @('container', 'logs') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-logs-follow' -Description 'Follow logs for one container.' -BaseArgs @('container', 'logs', '--follow') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-logs-tail-100' -Description 'Show the last 100 log lines for a container.' -BaseArgs @('container', 'logs', '--tail', '100') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-start' -Description 'Start one or more containers.' -BaseArgs @('container', 'start') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-stop' -Description 'Stop one or more running containers.' -BaseArgs @('container', 'stop') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-kill' -Description 'Send SIGKILL to one or more containers.' -BaseArgs @('container', 'kill') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-restart' -Description 'Restart one or more containers.' -BaseArgs @('container', 'restart') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-pause' -Description 'Pause one or more containers.' -BaseArgs @('container', 'pause') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-unpause' -Description 'Unpause one or more containers.' -BaseArgs @('container', 'unpause') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-rm' -Description 'Remove one or more containers.' -BaseArgs @('container', 'rm') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-rm-force' -Description 'Force remove one or more containers.' -BaseArgs @('container', 'rm', '--force') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-prune' -Description 'Remove all stopped containers.' -BaseArgs @('container', 'prune', '--force')
Add-Definition -Category 'Containers' -Name 'docker-container-rename' -Description 'Rename a container. Provide old name and new name as targets.' -BaseArgs @('container', 'rename') -MinTargets 2
Add-Definition -Category 'Containers' -Name 'docker-container-port' -Description 'List port mappings for a container.' -BaseArgs @('container', 'port') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-top' -Description 'Display running processes in a container.' -BaseArgs @('container', 'top') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-stats' -Description 'Stream resource usage statistics for running containers.' -BaseArgs @('container', 'stats')
Add-Definition -Category 'Containers' -Name 'docker-container-stats-no-stream' -Description 'Show one-time resource stats for containers.' -BaseArgs @('container', 'stats', '--no-stream')
Add-Definition -Category 'Containers' -Name 'docker-container-wait' -Description 'Block until one or more containers stop, then print exit codes.' -BaseArgs @('container', 'wait') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-attach' -Description 'Attach local standard IO to a running container.' -BaseArgs @('container', 'attach') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-diff' -Description 'Show filesystem changes in a container.' -BaseArgs @('container', 'diff') -MinTargets 1
Add-Definition -Category 'Containers' -Name 'docker-container-commit' -Description 'Create an image from a container. Provide container and repository:tag as targets.' -BaseArgs @('container', 'commit') -MinTargets 2
Add-Definition -Category 'Containers' -Name 'docker-container-cp' -Description 'Copy files between container and local filesystem. Provide source and destination as targets.' -BaseArgs @('container', 'cp') -MinTargets 2

Add-Definition -Category 'Images' -Name 'docker-image-ls' -Description 'List local images.' -BaseArgs @('image', 'ls')
Add-Definition -Category 'Images' -Name 'docker-image-ls-all' -Description 'List all local images, including intermediate layers.' -BaseArgs @('image', 'ls', '-a')
Add-Definition -Category 'Images' -Name 'docker-image-ls-quiet' -Description 'List image IDs only.' -BaseArgs @('image', 'ls', '-q')
Add-Definition -Category 'Images' -Name 'docker-image-ls-dangling' -Description 'List dangling images.' -BaseArgs @('image', 'ls', '--filter', 'dangling=true')
Add-Definition -Category 'Images' -Name 'docker-image-inspect' -Description 'Inspect one or more images.' -BaseArgs @('image', 'inspect') -MinTargets 1
Add-Definition -Category 'Images' -Name 'docker-image-history' -Description 'Show image layer history.' -BaseArgs @('image', 'history') -MinTargets 1
Add-Definition -Category 'Images' -Name 'docker-image-pull' -Description 'Pull one or more images.' -BaseArgs @('image', 'pull') -MinTargets 1
Add-Definition -Category 'Images' -Name 'docker-image-push' -Description 'Push one or more images.' -BaseArgs @('image', 'push') -MinTargets 1
Add-Definition -Category 'Images' -Name 'docker-image-rm' -Description 'Remove one or more images.' -BaseArgs @('image', 'rm') -MinTargets 1
Add-Definition -Category 'Images' -Name 'docker-image-rm-force' -Description 'Force remove one or more images.' -BaseArgs @('image', 'rm', '--force') -MinTargets 1
Add-Definition -Category 'Images' -Name 'docker-image-prune' -Description 'Remove dangling images.' -BaseArgs @('image', 'prune', '--force')
Add-Definition -Category 'Images' -Name 'docker-image-prune-all' -Description 'Remove all unused images.' -BaseArgs @('image', 'prune', '--all', '--force')
Add-Definition -Category 'Images' -Name 'docker-image-tag' -Description 'Tag an image. Provide source image and target image as targets.' -BaseArgs @('image', 'tag') -MinTargets 2
Add-Definition -Category 'Images' -Name 'docker-image-save' -Description 'Save one or more images to a tar archive stream.' -BaseArgs @('image', 'save') -MinTargets 1
Add-Definition -Category 'Images' -Name 'docker-image-load' -Description 'Load images from a tar archive stream.' -BaseArgs @('image', 'load')
Add-Definition -Category 'Images' -Name 'docker-image-build' -Description 'Build an image from the current folder context.' -BaseArgs @('image', 'build', '.')
Add-Definition -Category 'Images' -Name 'docker-image-build-no-cache' -Description 'Build an image from current folder without using build cache.' -BaseArgs @('image', 'build', '--no-cache', '.')
Add-Definition -Category 'Images' -Name 'docker-image-build-pull' -Description 'Build an image while always pulling newer base layers.' -BaseArgs @('image', 'build', '--pull', '.')
Add-Definition -Category 'Images' -Name 'docker-image-build-file' -Description 'Build an image using Dockerfile in current folder.' -BaseArgs @('image', 'build', '--file', 'Dockerfile', '.')
Add-Definition -Category 'Images' -Name 'docker-image-import' -Description 'Import an image from a tarball or URL source.' -BaseArgs @('image', 'import') -MinTargets 1
Add-Definition -Category 'Images' -Name 'docker-image-digest' -Description 'Print first repository digest for an image.' -BaseArgs @('image', 'inspect', '--format', '{{index .RepoDigests 0}}') -MinTargets 1
Add-Definition -Category 'Images' -Name 'docker-image-list-by-created' -Description 'List images with creation age for quick review.' -BaseArgs @('image', 'ls', '--format', '{{.Repository}}:{{.Tag}}|{{.CreatedSince}}')
Add-Definition -Category 'Images' -Name 'docker-image-list-by-size' -Description 'List images with size for cleanup analysis.' -BaseArgs @('image', 'ls', '--format', '{{.Repository}}:{{.Tag}}|{{.Size}}')
Add-Definition -Category 'Images' -Name 'docker-image-list-with-id' -Description 'List images with repository, tag, and image ID.' -BaseArgs @('image', 'ls', '--format', '{{.Repository}}:{{.Tag}}|{{.ID}}')

Add-Definition -Category 'Volumes' -Name 'docker-volume-ls' -Description 'List Docker volumes.' -BaseArgs @('volume', 'ls')
Add-Definition -Category 'Volumes' -Name 'docker-volume-ls-quiet' -Description 'List volume names only.' -BaseArgs @('volume', 'ls', '-q')
Add-Definition -Category 'Volumes' -Name 'docker-volume-ls-dangling' -Description 'List dangling volumes.' -BaseArgs @('volume', 'ls', '--filter', 'dangling=true')
Add-Definition -Category 'Volumes' -Name 'docker-volume-inspect' -Description 'Inspect one or more volumes.' -BaseArgs @('volume', 'inspect') -MinTargets 1
Add-Definition -Category 'Volumes' -Name 'docker-volume-create' -Description 'Create a volume. If no name is passed, Docker generates one.' -BaseArgs @('volume', 'create')
Add-Definition -Category 'Volumes' -Name 'docker-volume-create-local' -Description 'Create a volume using local driver.' -BaseArgs @('volume', 'create', '--driver', 'local')
Add-Definition -Category 'Volumes' -Name 'docker-volume-rm' -Description 'Remove one or more volumes.' -BaseArgs @('volume', 'rm') -MinTargets 1
Add-Definition -Category 'Volumes' -Name 'docker-volume-prune' -Description 'Remove unused local volumes.' -BaseArgs @('volume', 'prune', '--force')
Add-Definition -Category 'Volumes' -Name 'docker-volume-ls-name' -Description 'List volume names in custom format.' -BaseArgs @('volume', 'ls', '--format', '{{.Name}}')
Add-Definition -Category 'Volumes' -Name 'docker-volume-ls-driver' -Description 'List volumes with driver names.' -BaseArgs @('volume', 'ls', '--format', '{{.Name}}|{{.Driver}}')
Add-Definition -Category 'Volumes' -Name 'docker-volume-ls-label' -Description 'List volumes with labels.' -BaseArgs @('volume', 'ls', '--format', '{{.Name}}|{{.Labels}}')
Add-Definition -Category 'Volumes' -Name 'docker-volume-inspect-mountpoint' -Description 'Inspect a volume and print its mount point.' -BaseArgs @('volume', 'inspect', '--format', '{{.Name}}|{{.Mountpoint}}') -MinTargets 1

Add-Definition -Category 'Networks' -Name 'docker-network-ls' -Description 'List Docker networks.' -BaseArgs @('network', 'ls')
Add-Definition -Category 'Networks' -Name 'docker-network-ls-quiet' -Description 'List network IDs only.' -BaseArgs @('network', 'ls', '-q')
Add-Definition -Category 'Networks' -Name 'docker-network-ls-custom' -Description 'List custom Docker networks.' -BaseArgs @('network', 'ls', '--filter', 'type=custom')
Add-Definition -Category 'Networks' -Name 'docker-network-inspect' -Description 'Inspect one or more networks.' -BaseArgs @('network', 'inspect') -MinTargets 1
Add-Definition -Category 'Networks' -Name 'docker-network-create' -Description 'Create a network with provided name.' -BaseArgs @('network', 'create') -MinTargets 1
Add-Definition -Category 'Networks' -Name 'docker-network-create-bridge' -Description 'Create a bridge network with provided name.' -BaseArgs @('network', 'create', '--driver', 'bridge') -MinTargets 1
Add-Definition -Category 'Networks' -Name 'docker-network-create-overlay' -Description 'Create an overlay network with provided name.' -BaseArgs @('network', 'create', '--driver', 'overlay') -MinTargets 1
Add-Definition -Category 'Networks' -Name 'docker-network-create-internal' -Description 'Create an internal network with provided name.' -BaseArgs @('network', 'create', '--internal') -MinTargets 1
Add-Definition -Category 'Networks' -Name 'docker-network-rm' -Description 'Remove one or more networks.' -BaseArgs @('network', 'rm') -MinTargets 1
Add-Definition -Category 'Networks' -Name 'docker-network-prune' -Description 'Remove unused networks.' -BaseArgs @('network', 'prune', '--force')
Add-Definition -Category 'Networks' -Name 'docker-network-connect' -Description 'Connect a container to a network. Provide network and container as targets.' -BaseArgs @('network', 'connect') -MinTargets 2
Add-Definition -Category 'Networks' -Name 'docker-network-disconnect' -Description 'Disconnect a container from a network. Provide network and container as targets.' -BaseArgs @('network', 'disconnect') -MinTargets 2
Add-Definition -Category 'Networks' -Name 'docker-network-ls-bridge' -Description 'List bridge driver networks.' -BaseArgs @('network', 'ls', '--filter', 'driver=bridge')
Add-Definition -Category 'Networks' -Name 'docker-network-ls-overlay' -Description 'List overlay driver networks.' -BaseArgs @('network', 'ls', '--filter', 'driver=overlay')

Add-Definition -Category 'Compose' -Name 'docker-compose-version' -Description 'Show Docker Compose plugin version.' -BaseArgs @('compose', 'version') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-ps' -Description 'List services managed by compose project.' -BaseArgs @('compose', 'ps') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-ps-all' -Description 'List all compose services, including stopped ones.' -BaseArgs @('compose', 'ps', '--all') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-up' -Description 'Create and start compose services in foreground.' -BaseArgs @('compose', 'up') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-up-detached' -Description 'Create and start compose services in background.' -BaseArgs @('compose', 'up', '-d') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-down' -Description 'Stop and remove compose services.' -BaseArgs @('compose', 'down') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-down-volumes' -Description 'Stop compose services and remove named volumes.' -BaseArgs @('compose', 'down', '--volumes') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-start' -Description 'Start existing compose services.' -BaseArgs @('compose', 'start') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-stop' -Description 'Stop compose services without removing them.' -BaseArgs @('compose', 'stop') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-restart' -Description 'Restart compose services.' -BaseArgs @('compose', 'restart') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-logs' -Description 'Show compose service logs.' -BaseArgs @('compose', 'logs') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-logs-follow' -Description 'Follow compose service logs.' -BaseArgs @('compose', 'logs', '--follow') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-pull' -Description 'Pull service images for compose project.' -BaseArgs @('compose', 'pull') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-push' -Description 'Push service images for compose project.' -BaseArgs @('compose', 'push') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-build' -Description 'Build or rebuild compose services.' -BaseArgs @('compose', 'build') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-build-no-cache' -Description 'Build compose services without cache.' -BaseArgs @('compose', 'build', '--no-cache') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-config' -Description 'Validate and view resolved compose configuration.' -BaseArgs @('compose', 'config') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-images' -Description 'List images used by compose services.' -BaseArgs @('compose', 'images') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-top' -Description 'Display running processes in compose services.' -BaseArgs @('compose', 'top') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-events' -Description 'Stream compose project events.' -BaseArgs @('compose', 'events') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-run' -Description 'Run a one-off command on a compose service. Provide service name as target.' -BaseArgs @('compose', 'run') -MinTargets 1 -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-exec' -Description 'Run command in existing compose service container. Provide service name as target.' -BaseArgs @('compose', 'exec') -MinTargets 1 -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-rm' -Description 'Remove stopped compose service containers.' -BaseArgs @('compose', 'rm', '--force') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-kill' -Description 'Force stop compose services.' -BaseArgs @('compose', 'kill') -Prerequisite 'compose'
Add-Definition -Category 'Compose' -Name 'docker-compose-watch' -Description 'Watch source files and sync changes to compose services.' -BaseArgs @('compose', 'watch') -Prerequisite 'compose'

Add-Definition -Category 'SystemAndTooling' -Name 'docker-version' -Description 'Show Docker client and server version information.' -BaseArgs @('version')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-version-format' -Description 'Show Docker version information as JSON.' -BaseArgs @('version', '--format', '{{json .}}')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-info' -Description 'Show detailed Docker system information.' -BaseArgs @('info')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-info-format' -Description 'Show detailed Docker system information as JSON.' -BaseArgs @('info', '--format', '{{json .}}')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-system-df' -Description 'Show Docker disk usage summary.' -BaseArgs @('system', 'df')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-system-df-verbose' -Description 'Show verbose Docker disk usage details.' -BaseArgs @('system', 'df', '-v')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-system-events' -Description 'Stream Docker daemon events.' -BaseArgs @('system', 'events')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-system-prune' -Description 'Remove unused data from Docker host.' -BaseArgs @('system', 'prune', '--force')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-system-prune-all' -Description 'Remove all unused data including images.' -BaseArgs @('system', 'prune', '--all', '--force')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-system-prune-volumes' -Description 'Remove unused data including volumes.' -BaseArgs @('system', 'prune', '--volumes', '--force')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-context-ls' -Description 'List Docker contexts.' -BaseArgs @('context', 'ls')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-context-show' -Description 'Print active Docker context.' -BaseArgs @('context', 'show')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-context-inspect' -Description 'Inspect one or more Docker contexts.' -BaseArgs @('context', 'inspect') -MinTargets 1
Add-Definition -Category 'SystemAndTooling' -Name 'docker-context-use' -Description 'Switch active Docker context.' -BaseArgs @('context', 'use') -MinTargets 1
Add-Definition -Category 'SystemAndTooling' -Name 'docker-context-create' -Description 'Create Docker context with provided name.' -BaseArgs @('context', 'create') -MinTargets 1
Add-Definition -Category 'SystemAndTooling' -Name 'docker-context-rm' -Description 'Remove one or more Docker contexts.' -BaseArgs @('context', 'rm') -MinTargets 1
Add-Definition -Category 'SystemAndTooling' -Name 'docker-context-update' -Description 'Update a Docker context. Provide context name as target and options via extra args.' -BaseArgs @('context', 'update') -MinTargets 1
Add-Definition -Category 'SystemAndTooling' -Name 'docker-login' -Description 'Authenticate to a Docker registry.' -BaseArgs @('login')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-logout' -Description 'Sign out from a Docker registry.' -BaseArgs @('logout')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-search' -Description 'Search Docker Hub for images. Provide query as target.' -BaseArgs @('search') -MinTargets 1
Add-Definition -Category 'SystemAndTooling' -Name 'docker-manifest-inspect' -Description 'Inspect Docker image manifest from registry.' -BaseArgs @('manifest', 'inspect') -MinTargets 1
Add-Definition -Category 'SystemAndTooling' -Name 'docker-builder-prune' -Description 'Remove build cache.' -BaseArgs @('builder', 'prune', '--force')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-builder-prune-all' -Description 'Remove all build cache including in-use records where possible.' -BaseArgs @('builder', 'prune', '--all', '--force')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-buildx-version' -Description 'Show buildx plugin version.' -BaseArgs @('buildx', 'version') -Prerequisite 'buildx'
Add-Definition -Category 'SystemAndTooling' -Name 'docker-buildx-ls' -Description 'List buildx builders.' -BaseArgs @('buildx', 'ls') -Prerequisite 'buildx'
Add-Definition -Category 'SystemAndTooling' -Name 'docker-buildx-inspect' -Description 'Inspect current or target buildx builder.' -BaseArgs @('buildx', 'inspect') -Prerequisite 'buildx'
Add-Definition -Category 'SystemAndTooling' -Name 'docker-buildx-create' -Description 'Create a new buildx builder.' -BaseArgs @('buildx', 'create') -Prerequisite 'buildx'
Add-Definition -Category 'SystemAndTooling' -Name 'docker-buildx-use' -Description 'Switch active buildx builder. Provide builder name as target.' -BaseArgs @('buildx', 'use') -MinTargets 1 -Prerequisite 'buildx'
Add-Definition -Category 'SystemAndTooling' -Name 'docker-buildx-rm' -Description 'Remove buildx builder. Provide builder name as target.' -BaseArgs @('buildx', 'rm') -MinTargets 1 -Prerequisite 'buildx'
Add-Definition -Category 'SystemAndTooling' -Name 'docker-buildx-prune' -Description 'Remove buildx cache.' -BaseArgs @('buildx', 'prune', '--force') -Prerequisite 'buildx'
Add-Definition -Category 'SystemAndTooling' -Name 'docker-buildx-stop' -Description 'Stop one or more buildx builders.' -BaseArgs @('buildx', 'stop') -MinTargets 1 -Prerequisite 'buildx'
Add-Definition -Category 'SystemAndTooling' -Name 'docker-buildx-build' -Description 'Run buildx build using current folder context.' -BaseArgs @('buildx', 'build', '.') -Prerequisite 'buildx'
Add-Definition -Category 'SystemAndTooling' -Name 'docker-buildx-bake' -Description 'Run buildx bake for multi-target build definitions.' -BaseArgs @('buildx', 'bake') -Prerequisite 'buildx'
Add-Definition -Category 'SystemAndTooling' -Name 'docker-pull' -Description 'Pull one or more images from registry.' -BaseArgs @('pull') -MinTargets 1
Add-Definition -Category 'SystemAndTooling' -Name 'docker-push' -Description 'Push one or more images to registry.' -BaseArgs @('push') -MinTargets 1
Add-Definition -Category 'SystemAndTooling' -Name 'docker-tag' -Description 'Tag an image. Provide source and target image tags as targets.' -BaseArgs @('tag') -MinTargets 2
Add-Definition -Category 'SystemAndTooling' -Name 'docker-ps' -Description 'List running containers using top-level docker command.' -BaseArgs @('ps')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-ps-all' -Description 'List all containers using top-level docker command.' -BaseArgs @('ps', '-a')
Add-Definition -Category 'SystemAndTooling' -Name 'docker-inspect' -Description 'Inspect one or more Docker objects.' -BaseArgs @('inspect') -MinTargets 1
Add-Definition -Category 'SystemAndTooling' -Name 'docker-stop' -Description 'Stop one or more containers using top-level docker command.' -BaseArgs @('stop') -MinTargets 1

$duplicateNames = $definitions | Group-Object -Property Name | Where-Object { $_.Count -gt 1 }
if (@($duplicateNames).Count -gt 0) {
    $nameList = ($duplicateNames | Select-Object -ExpandProperty Name) -join ', '
    throw ("Script definition names must be unique. Duplicates: {0}" -f $nameList)
}

if ($definitions.Count -lt 100 -or $definitions.Count -gt 150) {
    throw ("Script count must be between 100 and 150. Current count: {0}" -f $definitions.Count)
}

function Convert-ToSingleQuotedLiteral {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Value
    )

    return ("'{0}'" -f ($Value -replace "'", "''"))
}

function Convert-ToArgLiteral {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Values
    )

    return (($Values | ForEach-Object { Convert-ToSingleQuotedLiteral -Value $_ }) -join ', ')
}

function New-ScriptContent {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [PSCustomObject]$Definition
    )

    $baseArgsLiteral = Convert-ToArgLiteral -Values $Definition.BaseArgs

    $lines = @(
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
        '$repoRoot = Split-Path -Parent $PSScriptRoot',
        '$modulePath = Join-Path $repoRoot ''lib\DockerScripts.Common.psm1''',
        'if (-not (Test-Path -Path $modulePath -PathType Leaf)) {',
        '    Write-Error (''Required module was not found at {0}.'' -f $modulePath)',
        '    exit 1',
        '}',
        '',
        'Import-Module -Name $modulePath -Force',
        '',
        '$definition = @{',
        ('    Name = {0}' -f (Convert-ToSingleQuotedLiteral -Value $Definition.Name)),
        ('    Description = {0}' -f (Convert-ToSingleQuotedLiteral -Value $Definition.Description)),
        ('    BaseArgs = @({0})' -f $baseArgsLiteral),
        ('    MinTargets = {0}' -f ([int]$Definition.MinTargets)),
        ('    Prerequisite = {0}' -f (Convert-ToSingleQuotedLiteral -Value $Definition.Prerequisite)),
        '}',
        '',
        'try {',
        '    Invoke-DockerGeneratedScript -Definition $definition -Target $Target -ExtraArgs $ExtraArgs -DryRun:$DryRun',
        '}',
        'catch {',
        '    Write-Host $_.Exception.Message -ForegroundColor Red',
        '    exit 1',
        '}'
    )

    return ($lines -join [Environment]::NewLine)
}

foreach ($definition in $definitions) {
    $scriptPath = Join-Path $scriptsDir ("{0}.ps1" -f $definition.Name)
    $scriptContent = New-ScriptContent -Definition $definition
    Set-Content -Path $scriptPath -Value $scriptContent -Encoding ASCII
}

$catalogPath = Join-Path $scriptsDir 'catalog.json'
$definitions | ConvertTo-Json -Depth 5 | Set-Content -Path $catalogPath -Encoding ASCII

$indexLines = @(
    '# Docker Script Index',
    '',
    ('Total scripts: {0}' -f $definitions.Count),
    ''
)

$grouped = $definitions | Group-Object -Property Category | Sort-Object -Property Name
foreach ($group in $grouped) {
    $indexLines += ('## {0}' -f $group.Name)
    $indexLines += ''

    foreach ($definition in ($group.Group | Sort-Object -Property Name)) {
        $targetHint = if ([int]$definition.MinTargets -gt 0) {
            (' Requires at least {0} target value(s).' -f [int]$definition.MinTargets)
        }
        else {
            ''
        }

        $prerequisiteHint = if ($definition.Prerequisite -ne 'none') {
            (' Prerequisite: {0}.' -f $definition.Prerequisite)
        }
        else {
            ''
        }

        $indexLines += ('- {0}.ps1 - {1}{2}{3}' -f $definition.Name, $definition.Description, $targetHint, $prerequisiteHint)
    }

    $indexLines += ''
}

Set-Content -Path (Join-Path $scriptsDir 'SCRIPT_INDEX.md') -Value ($indexLines -join [Environment]::NewLine) -Encoding ASCII

Write-Host ("Generated {0} scripts in {1}." -f $definitions.Count, $scriptsDir) -ForegroundColor Green
