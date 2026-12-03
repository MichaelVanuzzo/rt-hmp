#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "Building RT-HMP Docker image using Docker Compose..."
DOCKER_BUILDKIT=1 docker compose build
echo "Build completed successfully."
