#!/usr/bin/env bash
set -eo pipefail

source "/opt/ros/${ROS_DISTRO}/setup.bash"
source "/ws/install/setup.bash"

if [[ "${1:-}" == start-lidar ]]; then
    case "${LIDAR_MODEL:-c1}" in
        c1) exec /ws/install/lib/sllidar_ros2/sllidar_node --ros-args -r __node:=rplidar_node --params-file /ws/config/c1.yaml ;;
        ld06) exec /ws/install/lib/lidar_driver/lidar_driver --ros-args --params-file /ws/config/params.yaml ;;
        *) echo "Unknown LIDAR_MODEL: $LIDAR_MODEL" >&2; exit 2 ;;
    esac
fi

exec "$@"
