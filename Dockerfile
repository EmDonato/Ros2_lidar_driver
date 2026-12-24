ARG ROS_DISTRO=jazzy
FROM ros:${ROS_DISTRO}-ros-base-noble

SHELL ["/bin/bash", "-c"]

ARG ROS_DISTRO=jazzy
ARG USERNAME=lidar
ARG UID=1000
ARG GID=1000

# Noble reserves UID/GID 1000 for its default ubuntu account.
RUN if id ubuntu >/dev/null 2>&1; then userdel -r ubuntu; fi && \
    groupadd --gid ${GID} ${USERNAME} && \
    useradd --create-home --uid ${UID} --gid ${GID} --shell /bin/bash ${USERNAME} && \
    usermod --append --groups dialout,video,plugdev ${USERNAME}

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    cmake \
    python3-colcon-common-extensions \
    ros-${ROS_DISTRO}-rmw-cyclonedds-cpp \
    ros-${ROS_DISTRO}-ros2-pulse \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /ws

# Build the C1 driver from a pinned Slamtec revision.
ADD https://codeload.github.com/Slamtec/sllidar_ros2/tar.gz/34300099fadfc772965962dec837bf436706188f /tmp/sllidar_ros2.tar.gz
RUN echo "6a57c289a235a37dce0b07ef6fdc3ee003e646140d3fdc982988e7bf652367a7  /tmp/sllidar_ros2.tar.gz" | sha256sum -c - && \
    mkdir -p src/sllidar_ros2 && \
    tar -xzf /tmp/sllidar_ros2.tar.gz -C src/sllidar_ros2 --strip-components=1 && \
    rm /tmp/sllidar_ros2.tar.gz

COPY src/ src/
COPY config/ config/

RUN source /opt/ros/${ROS_DISTRO}/setup.bash && \
    colcon build --merge-install \
        --cmake-args -DCMAKE_BUILD_TYPE=Release

COPY docker-entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh && \
    chown -R ${USERNAME}:${USERNAME} /ws

ENV RMW_IMPLEMENTATION=rmw_cyclonedds_cpp

USER ${USERNAME}

# Let the C1 node run its motor shutdown handler before Docker exits.
STOPSIGNAL SIGINT
ENTRYPOINT ["/entrypoint.sh"]
CMD ["start-lidar"]
