#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

CONTAINER_NAME="rt-hmp"

if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
    echo "RT-HMP container is not running."
else
    echo "Stopping RT-HMP container..."
    docker compose down
    echo "RT-HMP container stopped successfully."
fi

