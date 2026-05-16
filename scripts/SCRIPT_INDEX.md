# Docker Script Index

Total scripts: 145

## Compose

- docker-compose-build.ps1 - Build or rebuild compose services. Prerequisite: compose.
- docker-compose-build-no-cache.ps1 - Build compose services without cache. Prerequisite: compose.
- docker-compose-config.ps1 - Validate and view resolved compose configuration. Prerequisite: compose.
- docker-compose-down.ps1 - Stop and remove compose services. Prerequisite: compose.
- docker-compose-down-volumes.ps1 - Stop compose services and remove named volumes. Prerequisite: compose.
- docker-compose-events.ps1 - Stream compose project events. Prerequisite: compose.
- docker-compose-exec.ps1 - Run command in existing compose service container. Provide service name as target. Requires at least 1 target value(s). Prerequisite: compose.
- docker-compose-images.ps1 - List images used by compose services. Prerequisite: compose.
- docker-compose-kill.ps1 - Force stop compose services. Prerequisite: compose.
- docker-compose-logs.ps1 - Show compose service logs. Prerequisite: compose.
- docker-compose-logs-follow.ps1 - Follow compose service logs. Prerequisite: compose.
- docker-compose-ps.ps1 - List services managed by compose project. Prerequisite: compose.
- docker-compose-ps-all.ps1 - List all compose services, including stopped ones. Prerequisite: compose.
- docker-compose-pull.ps1 - Pull service images for compose project. Prerequisite: compose.
- docker-compose-push.ps1 - Push service images for compose project. Prerequisite: compose.
- docker-compose-restart.ps1 - Restart compose services. Prerequisite: compose.
- docker-compose-rm.ps1 - Remove stopped compose service containers. Prerequisite: compose.
- docker-compose-run.ps1 - Run a one-off command on a compose service. Provide service name as target. Requires at least 1 target value(s). Prerequisite: compose.
- docker-compose-start.ps1 - Start existing compose services. Prerequisite: compose.
- docker-compose-stop.ps1 - Stop compose services without removing them. Prerequisite: compose.
- docker-compose-top.ps1 - Display running processes in compose services. Prerequisite: compose.
- docker-compose-up.ps1 - Create and start compose services in foreground. Prerequisite: compose.
- docker-compose-up-detached.ps1 - Create and start compose services in background. Prerequisite: compose.
- docker-compose-version.ps1 - Show Docker Compose plugin version. Prerequisite: compose.
- docker-compose-watch.ps1 - Watch source files and sync changes to compose services. Prerequisite: compose.

## Containers

- docker-container-attach.ps1 - Attach local standard IO to a running container. Requires at least 1 target value(s).
- docker-container-commit.ps1 - Create an image from a container. Provide container and repository:tag as targets. Requires at least 2 target value(s).
- docker-container-cp.ps1 - Copy files between container and local filesystem. Provide source and destination as targets. Requires at least 2 target value(s).
- docker-container-diff.ps1 - Show filesystem changes in a container. Requires at least 1 target value(s).
- docker-container-inspect.ps1 - Inspect one or more containers. Requires at least 1 target value(s).
- docker-container-kill.ps1 - Send SIGKILL to one or more containers. Requires at least 1 target value(s).
- docker-container-logs.ps1 - Show logs for one container. Requires at least 1 target value(s).
- docker-container-logs-follow.ps1 - Follow logs for one container. Requires at least 1 target value(s).
- docker-container-logs-tail-100.ps1 - Show the last 100 log lines for a container. Requires at least 1 target value(s).
- docker-container-ls.ps1 - List running containers.
- docker-container-ls-all.ps1 - List all containers, including stopped ones.
- docker-container-ls-exited.ps1 - List exited containers.
- docker-container-ls-latest.ps1 - Show the latest created container.
- docker-container-ls-quiet.ps1 - List container IDs only.
- docker-container-ls-running.ps1 - List running containers with an explicit status filter.
- docker-container-ls-size.ps1 - List containers with disk usage size columns.
- docker-container-pause.ps1 - Pause one or more containers. Requires at least 1 target value(s).
- docker-container-port.ps1 - List port mappings for a container. Requires at least 1 target value(s).
- docker-container-prune.ps1 - Remove all stopped containers.
- docker-container-rename.ps1 - Rename a container. Provide old name and new name as targets. Requires at least 2 target value(s).
- docker-container-restart.ps1 - Restart one or more containers. Requires at least 1 target value(s).
- docker-container-rm.ps1 - Remove one or more containers. Requires at least 1 target value(s).
- docker-container-rm-force.ps1 - Force remove one or more containers. Requires at least 1 target value(s).
- docker-container-start.ps1 - Start one or more containers. Requires at least 1 target value(s).
- docker-container-stats.ps1 - Stream resource usage statistics for running containers.
- docker-container-stats-no-stream.ps1 - Show one-time resource stats for containers.
- docker-container-stop.ps1 - Stop one or more running containers. Requires at least 1 target value(s).
- docker-container-top.ps1 - Display running processes in a container. Requires at least 1 target value(s).
- docker-container-unpause.ps1 - Unpause one or more containers. Requires at least 1 target value(s).
- docker-container-wait.ps1 - Block until one or more containers stop, then print exit codes. Requires at least 1 target value(s).

## Images

- docker-image-build.ps1 - Build an image from the current folder context.
- docker-image-build-file.ps1 - Build an image using Dockerfile in current folder.
- docker-image-build-no-cache.ps1 - Build an image from current folder without using build cache.
- docker-image-build-pull.ps1 - Build an image while always pulling newer base layers.
- docker-image-digest.ps1 - Print first repository digest for an image. Requires at least 1 target value(s).
- docker-image-history.ps1 - Show image layer history. Requires at least 1 target value(s).
- docker-image-import.ps1 - Import an image from a tarball or URL source. Requires at least 1 target value(s).
- docker-image-inspect.ps1 - Inspect one or more images. Requires at least 1 target value(s).
- docker-image-list-by-created.ps1 - List images with creation age for quick review.
- docker-image-list-by-size.ps1 - List images with size for cleanup analysis.
- docker-image-list-with-id.ps1 - List images with repository, tag, and image ID.
- docker-image-load.ps1 - Load images from a tar archive stream.
- docker-image-ls.ps1 - List local images.
- docker-image-ls-all.ps1 - List all local images, including intermediate layers.
- docker-image-ls-dangling.ps1 - List dangling images.
- docker-image-ls-quiet.ps1 - List image IDs only.
- docker-image-prune.ps1 - Remove dangling images.
- docker-image-prune-all.ps1 - Remove all unused images.
- docker-image-pull.ps1 - Pull one or more images. Requires at least 1 target value(s).
- docker-image-push.ps1 - Push one or more images. Requires at least 1 target value(s).
- docker-image-rm.ps1 - Remove one or more images. Requires at least 1 target value(s).
- docker-image-rm-force.ps1 - Force remove one or more images. Requires at least 1 target value(s).
- docker-image-save.ps1 - Save one or more images to a tar archive stream. Requires at least 1 target value(s).
- docker-image-tag.ps1 - Tag an image. Provide source image and target image as targets. Requires at least 2 target value(s).

## Networks

- docker-network-connect.ps1 - Connect a container to a network. Provide network and container as targets. Requires at least 2 target value(s).
- docker-network-create.ps1 - Create a network with provided name. Requires at least 1 target value(s).
- docker-network-create-bridge.ps1 - Create a bridge network with provided name. Requires at least 1 target value(s).
- docker-network-create-internal.ps1 - Create an internal network with provided name. Requires at least 1 target value(s).
- docker-network-create-overlay.ps1 - Create an overlay network with provided name. Requires at least 1 target value(s).
- docker-network-disconnect.ps1 - Disconnect a container from a network. Provide network and container as targets. Requires at least 2 target value(s).
- docker-network-inspect.ps1 - Inspect one or more networks. Requires at least 1 target value(s).
- docker-network-ls.ps1 - List Docker networks.
- docker-network-ls-bridge.ps1 - List bridge driver networks.
- docker-network-ls-custom.ps1 - List custom Docker networks.
- docker-network-ls-overlay.ps1 - List overlay driver networks.
- docker-network-ls-quiet.ps1 - List network IDs only.
- docker-network-prune.ps1 - Remove unused networks.
- docker-network-rm.ps1 - Remove one or more networks. Requires at least 1 target value(s).

## SystemAndTooling

- docker-builder-prune.ps1 - Remove build cache.
- docker-builder-prune-all.ps1 - Remove all build cache including in-use records where possible.
- docker-buildx-bake.ps1 - Run buildx bake for multi-target build definitions. Prerequisite: buildx.
- docker-buildx-build.ps1 - Run buildx build using current folder context. Prerequisite: buildx.
- docker-buildx-create.ps1 - Create a new buildx builder. Prerequisite: buildx.
- docker-buildx-inspect.ps1 - Inspect current or target buildx builder. Prerequisite: buildx.
- docker-buildx-ls.ps1 - List buildx builders. Prerequisite: buildx.
- docker-buildx-prune.ps1 - Remove buildx cache. Prerequisite: buildx.
- docker-buildx-rm.ps1 - Remove buildx builder. Provide builder name as target. Requires at least 1 target value(s). Prerequisite: buildx.
- docker-buildx-stop.ps1 - Stop one or more buildx builders. Requires at least 1 target value(s). Prerequisite: buildx.
- docker-buildx-use.ps1 - Switch active buildx builder. Provide builder name as target. Requires at least 1 target value(s). Prerequisite: buildx.
- docker-buildx-version.ps1 - Show buildx plugin version. Prerequisite: buildx.
- docker-context-create.ps1 - Create Docker context with provided name. Requires at least 1 target value(s).
- docker-context-inspect.ps1 - Inspect one or more Docker contexts. Requires at least 1 target value(s).
- docker-context-ls.ps1 - List Docker contexts.
- docker-context-rm.ps1 - Remove one or more Docker contexts. Requires at least 1 target value(s).
- docker-context-show.ps1 - Print active Docker context.
- docker-context-update.ps1 - Update a Docker context. Provide context name as target and options via extra args. Requires at least 1 target value(s).
- docker-context-use.ps1 - Switch active Docker context. Requires at least 1 target value(s).
- docker-info.ps1 - Show detailed Docker system information.
- docker-info-format.ps1 - Show detailed Docker system information as JSON.
- docker-inspect.ps1 - Inspect one or more Docker objects. Requires at least 1 target value(s).
- docker-login.ps1 - Authenticate to a Docker registry.
- docker-logout.ps1 - Sign out from a Docker registry.
- docker-manifest-inspect.ps1 - Inspect Docker image manifest from registry. Requires at least 1 target value(s).
- docker-ps.ps1 - List running containers using top-level docker command.
- docker-ps-all.ps1 - List all containers using top-level docker command.
- docker-pull.ps1 - Pull one or more images from registry. Requires at least 1 target value(s).
- docker-push.ps1 - Push one or more images to registry. Requires at least 1 target value(s).
- docker-search.ps1 - Search Docker Hub for images. Provide query as target. Requires at least 1 target value(s).
- docker-stop.ps1 - Stop one or more containers using top-level docker command. Requires at least 1 target value(s).
- docker-system-df.ps1 - Show Docker disk usage summary.
- docker-system-df-verbose.ps1 - Show verbose Docker disk usage details.
- docker-system-events.ps1 - Stream Docker daemon events.
- docker-system-prune.ps1 - Remove unused data from Docker host.
- docker-system-prune-all.ps1 - Remove all unused data including images.
- docker-system-prune-volumes.ps1 - Remove unused data including volumes.
- docker-tag.ps1 - Tag an image. Provide source and target image tags as targets. Requires at least 2 target value(s).
- docker-version.ps1 - Show Docker client and server version information.
- docker-version-format.ps1 - Show Docker version information as JSON.

## Volumes

- docker-volume-create.ps1 - Create a volume. If no name is passed, Docker generates one.
- docker-volume-create-local.ps1 - Create a volume using local driver.
- docker-volume-inspect.ps1 - Inspect one or more volumes. Requires at least 1 target value(s).
- docker-volume-inspect-mountpoint.ps1 - Inspect a volume and print its mount point. Requires at least 1 target value(s).
- docker-volume-ls.ps1 - List Docker volumes.
- docker-volume-ls-dangling.ps1 - List dangling volumes.
- docker-volume-ls-driver.ps1 - List volumes with driver names.
- docker-volume-ls-label.ps1 - List volumes with labels.
- docker-volume-ls-name.ps1 - List volume names in custom format.
- docker-volume-ls-quiet.ps1 - List volume names only.
- docker-volume-prune.ps1 - Remove unused local volumes.
- docker-volume-rm.ps1 - Remove one or more volumes. Requires at least 1 target value(s).

