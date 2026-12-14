#!/usr/bin/env bash
set -eo pipefail

source "/opt/ros/${ROS_DISTRO}/setup.bash"
source "/ws/install/setup.bash"

if [[ "${1:-}" == start-lidar ]]; then
    case "${LIDAR_MODEL:-c1}" in
        c1) exec ros2 run sllidar_ros2 sllidar_node --ros-args -r __node:=rplidar_node --params-file /ws/config/c1.yaml ;;
        ld06) exec ros2 run lidar_driver lidar_driver --ros-args --params-file /ws/config/params.yaml ;;
        *) echo "Unknown LIDAR_MODEL: $LIDAR_MODEL" >&2; exit 2 ;;
    esac
fi

exec "$@"
