# Docker Workflow Index

Total workflow scripts: 25

- docker-workflow-bootstrap-dotnet.ps1 - Scaffold a .NET Docker-ready starter project.
  Usage: Target[0]=project-directory. ExtraArgs optional: --force
- docker-workflow-bootstrap-node.ps1 - Scaffold a Node.js Docker-ready starter project.
  Usage: Target[0]=project-directory. ExtraArgs optional: --force
- docker-workflow-bootstrap-python.ps1 - Scaffold a Python Docker-ready starter project.
  Usage: Target[0]=project-directory. ExtraArgs optional: --force
- docker-workflow-build-and-test-container.ps1 - Build an image and run an explicit test command inside it.
  Usage: Target[0]=image, Target[1]=context(optional). ExtraArgs required: test command tokens
- docker-workflow-cleanup-local.ps1 - Clean local Docker artifacts with optional volume and cache cleanup.
  Usage: No Target required. ExtraArgs optional: --all-images --include-volumes --include-build-cache
- docker-workflow-compose-health-wait.ps1 - Wait until compose service containers are healthy or running.
  Usage: Target[0]=compose-file(optional), Target[1]=timeout-seconds(optional). ExtraArgs optional: service names
- docker-workflow-compose-reset.ps1 - Reset compose stack by stopping, optionally pulling, and bringing it up again.
  Usage: Target[0]=compose-file(optional). ExtraArgs optional: --volumes --skip-pull --no-build
- docker-workflow-context-safe-switch.ps1 - Safely switch Docker context with production guardrails.
  Usage: Target[0]=context-name. ExtraArgs optional: --force-risky
- docker-workflow-ensure-login.ps1 - Verify that registry login credentials exist in local Docker config.
  Usage: Target[0]=registry(optional). Defaults to Docker Hub.
- docker-workflow-env-doctor.ps1 - Run a full Docker workstation health diagnostic.
  Usage: No Target required. Optional ExtraArgs are ignored.
- docker-workflow-hub-delete-tags.ps1 - Delete one or more Docker Hub tags via API.
  Usage: Target[0]=namespace, Target[1]=repository, Target[2..]=tag names. Requires DOCKER_HUB_TOKEN
- docker-workflow-hub-list-tags.ps1 - List Docker Hub repository tags via API.
  Usage: Target[0]=namespace, Target[1]=repository. ExtraArgs optional: --page-size <int>
- docker-workflow-load-image-backup.ps1 - Load a Docker image from a backup archive.
  Usage: Target[0]=input-file
- docker-workflow-local-ci-parity.ps1 - Run local compose build plus test command to mimic CI behavior.
  Usage: Target[0]=service, Target[1]=compose-file(optional). ExtraArgs optional: test command tokens
- docker-workflow-log-bundle.ps1 - Collect Docker diagnostics and compose logs into a zip bundle.
  Usage: Target[0]=output-directory(optional), Target[1]=compose-file(optional)
- docker-workflow-port-conflicts.ps1 - Detect host port conflicts referenced by compose port mappings.
  Usage: Target[0]=compose-file(optional)
- docker-workflow-rebuild-restart-service.ps1 - Rebuild and restart one compose service without restarting dependencies.
  Usage: Target[0]=service, Target[1]=compose-file(optional)
- docker-workflow-recreate-network.ps1 - Recreate a Docker network with optional create flags.
  Usage: Target[0]=network-name. ExtraArgs optional: --force plus docker network create options
- docker-workflow-release-build-push.ps1 - Build an image and push release tags to registry.
  Usage: Target[0]=image, Target[1]=version, Target[2]=context(optional). ExtraArgs optional: --latest
- docker-workflow-release-multiarch-push.ps1 - Build and push multi-architecture images with buildx.
  Usage: Target[0]=image, Target[1]=version, Target[2]=context(optional). ExtraArgs optional: --latest --platforms value --builder value
- docker-workflow-save-image-backup.ps1 - Save a Docker image into a backup archive.
  Usage: Target[0]=image, Target[1]=output-file(optional)
- docker-workflow-stack-up-with-checks.ps1 - Validate environment, verify compose config, bring stack up, and wait for health.
  Usage: Target[0]=compose-file(optional), Target[1..]=required env vars(optional). ExtraArgs optional: --timeout <seconds> --env-file <path> and service filters
- docker-workflow-validate-env.ps1 - Validate required environment variables before running containers.
  Usage: Target=<required env var names>. ExtraArgs optional: --env-file <path>
- docker-workflow-volume-backup.ps1 - Backup a named volume to compressed archive.
  Usage: Target[0]=volume-name, Target[1]=output-file(optional)
- docker-workflow-volume-restore.ps1 - Restore a volume from compressed archive.
  Usage: Target[0]=volume-name, Target[1]=backup-file
