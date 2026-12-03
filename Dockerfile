# syntax=docker/dockerfile:1
FROM ros:humble-ros-base-jammy

ENV DEBIAN_FRONTEND=noninteractive
ENV ACCEPT_EULA=Y
SHELL ["/bin/bash", "-c"]

# Install RViz2, RQt, X11 libraries, and build/runtime utilities
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    python3-pip \
    python3-venv \
    ros-humble-image-proc \
    ros-humble-rqt \
    ros-humble-rqt-common-plugins \
    ros-humble-rqt-graph \
    ros-humble-rqt-image-view \
    ros-humble-rqt-plot \
    ros-humble-rqt-reconfigure \
    ros-humble-rviz2 \
    sharutils \
    udev \
    wget \
    libxcb-cursor0 \
    libxcb-icccm4 \
    libxcb-keysyms1 \
    libxcb-shape0 \
    libxkbcommon-x11-0 \
    && rm -rf /var/lib/apt/lists/*

# Install HMP Python packages without baking source directories into image layers
RUN --mount=type=bind,source=volume/src,target=/tmp/src \
    pip install --no-cache-dir --default-timeout=999999 /tmp/src/hmp_utils/ && \
    pip install --no-cache-dir --default-timeout=999999 /tmp/src/rt_hmp_utils/ && \
    pip install --no-cache-dir "numpy>=1.17.3,<1.25.0"

# Optionally install Xsens MT Software Suite if extracted in volume/lib/
RUN --mount=type=bind,source=volume/lib,target=/tmp/lib \
    shopt -s nullglob && \
    mfm_scripts=(/tmp/lib/MT_Software_Suite_linux-x64_*/mfmsdk_linux-x64_*.sh) && \
    mt_scripts=(/tmp/lib/MT_Software_Suite_linux-x64_*/mtsdk_linux-x64_*.sh) && \
    if [ ${#mfm_scripts[@]} -gt 0 ] && [ ${#mt_scripts[@]} -gt 0 ]; then \
        echo "Installing Xsens MT Software Suite..." && \
        printf "\n" | bash "${mfm_scripts[0]}" && \
        printf "\n" | bash "${mt_scripts[0]}" && \
        ldconfig /usr/local/xsens; \
    else \
        echo "Xsens MT Software Suite not present in volume/lib; skipping optional Xsens SDK install."; \
    fi

# Install ROS 2 workspace dependencies via rosdep
RUN --mount=type=bind,source=volume/ros-ws/src,target=/tmp/ros_src \
    (rosdep init || true) && \
    rosdep update && \
    apt-get update && \
    source /opt/ros/humble/setup.bash && \
    rosdep install --from-paths /tmp/ros_src --ignore-src -r -y && \
    rm -rf /var/lib/apt/lists/*

# Accept EULA and install Azure Kinect SDK packages
RUN --mount=type=bind,source=volume/lib/k4a,target=/tmp/k4a \
    echo 'libk4a1.4 libk4a1.4/accepted-eula-hash string 0f5d5c5de396e4fee4c0753a21fee0c1ed726cf0316204edda484f08cb266d76' | debconf-set-selections && \
    echo 'libk4abt1.1 libk4abt1.1/accepted-eula-hash string 03a13b63730639eeb6626d24fd45cf25131ee8e8e0df3f1b63f552269b176e38' | debconf-set-selections && \
    apt-get update && \
    apt-get install -y /tmp/k4a/*.deb && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

WORKDIR /volume/ros-ws
