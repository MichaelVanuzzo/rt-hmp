#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Verify that Docker and Docker Compose v2 are installed
check_docker_compose() {
    echo "Checking Docker and Docker Compose v2 installation..."

    if ! command -v docker >/dev/null 2>&1; then
        echo "Error: Docker is not installed. Please install Docker first:"
        echo "  curl -fsSL https://get.docker.com | sh"
        return 1
    fi

    if docker compose version >/dev/null 2>&1; then
        echo "Docker Compose v2 is installed:"
        docker compose version
        return 0
    else
        echo "Error: Docker Compose v2 is not installed or not available."
        echo "Please install the Compose plugin:"
        echo "  sudo apt-get update && sudo apt-get install docker-compose-plugin"
        echo "Verify installation with: docker compose version"
        return 1
    fi
}

if ! check_docker_compose; then
    echo "Aborting setup due to missing Docker or Docker Compose v2."
    exit 1
fi

echo ""
echo "Initializing and updating Git submodules..."
git submodule update --init --recursive
echo "Submodules initialized successfully."

LIB_DIR="$SCRIPT_DIR/volume/lib"
K4A_LIB_DIR="$LIB_DIR/k4a"
mkdir -p "$K4A_LIB_DIR"

echo ""
echo "Checking optional Xsens SDK archive in volume/lib..."
shopt -s nullglob
xsens_dirs=("$LIB_DIR"/MT_Software_Suite_linux-x64_*/)
xsens_archives=("$LIB_DIR"/MT_Software_Suite_linux-x64_*.tar.gz)
shopt -u nullglob

if [ ${#xsens_dirs[@]} -gt 0 ]; then
    echo "  MT Software Suite already extracted (${xsens_dirs[0]%/}), skipping."
elif [ ${#xsens_archives[@]} -gt 0 ]; then
    echo "  Extracting ${xsens_archives[0]}..."
    tar -xzf "${xsens_archives[0]}" -C "$LIB_DIR"
    echo "  MT Software Suite extracted successfully."
else
    echo "  Optional MT_Software_Suite_linux-x64_*.tar.gz not present in volume/lib (skipping live Xsens SDK)."
fi

echo ""
echo "Downloading Azure Kinect SDK packages into volume/lib/k4a..."

k4a_urls=(
    "https://snapshot.debian.org/archive/debian/20210101T000000Z/pool/main/libs/libsoundio/libsoundio1_1.1.0-1_amd64.deb"
    "https://packages.microsoft.com/ubuntu/18.04/prod/pool/main/k/k4a-tools/k4a-tools_1.4.1_amd64.deb"
    "https://packages.microsoft.com/ubuntu/18.04/prod/pool/main/libk/libk4a1.4/libk4a1.4_1.4.1_amd64.deb"
    "https://packages.microsoft.com/ubuntu/18.04/prod/pool/main/libk/libk4a1.4-dev/libk4a1.4-dev_1.4.1_amd64.deb"
    "https://packages.microsoft.com/ubuntu/18.04/prod/pool/main/libk/libk4abt1.1/libk4abt1.1_1.1.2_amd64.deb"
    "https://packages.microsoft.com/ubuntu/18.04/prod/pool/main/libk/libk4abt1.1-dev/libk4abt1.1-dev_1.1.2_amd64.deb"
)

for url in "${k4a_urls[@]}"; do
    filename="${url##*/}"
    if [ -f "$K4A_LIB_DIR/$filename" ]; then
        echo "  $filename already exists, skipping."
    else
        wget -q --show-progress "$url" -P "$K4A_LIB_DIR"
    fi
done

echo "Azure Kinect SDK packages ready."
echo ""
echo "Setup completed successfully. Next step: run ./build.sh"
