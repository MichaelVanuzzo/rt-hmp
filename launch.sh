#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

CONTAINER_NAME="rt-hmp"

if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
    echo "Starting RT-HMP container using Docker Compose..."
    xhost +local:docker >/dev/null 2>&1 || true
    docker compose up -d
    sleep 2
else
    echo "RT-HMP container is already running. Opening new terminal..."
fi

docker compose exec "$CONTAINER_NAME" /bin/bash -c "source /opt/ros/humble/setup.bash && [ -f install/setup.bash ] && source install/setup.bash; exec bash"
