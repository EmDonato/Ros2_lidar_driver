[Back to Laser scans with the RPLIDAR C1 or LD06](../README.md) · Run standalone commands from the module root.

# RPLIDAR C1 and LD06 ROS 2 drivers

The Jazzy image builds the C1 driver from a pinned revision of Slamtec's
`sllidar_ros2` package. By default it starts `sllidar_node` as
`/rplidar_node` using
`config/c1.yaml`. Set `LIDAR_MODEL=ld06` for direct Compose use. The
LD06 node uses `config/params.yaml`. Both publish `/scan` in `laser_link`.
Use the central manager to select the matching robot mount transform.

## Repository layout

- `src/lidar_driver`: ROS 2 package and executable.
- `config/params.yaml`: default runtime parameters.
- `Dockerfile`: single-stage source build.
- `compose.yaml`: Raspberry Pi 5 runtime example.

## Dependencies and device

The ROS package depends on `rclcpp` and `sensor_msgs`; serial communication
uses the Linux termios API and POSIX threads already provided by the base
system. It does not require RealSense, libcamera, or custom interface packages.

Runtime requires the selected serial device, `/dev/ttyUSB0` by default.

## Build and run

Run from this repository:

```bash
docker compose build
docker compose up
```

The entrypoint runs the selected node directly as PID 1. On a normal
`docker stop` or `docker compose stop`, Docker sends SIGINT so the C1 driver
can stop the motor before exiting. After rebuilding, recreate the container
with `docker compose up -d --force-recreate` to apply the new entrypoint
and stop signal. Check for `Stop motor` in the latest C1 logs and exit code
0 after stopping. A forced kill skips this cleanup.

The default platform is `linux/arm64`. Build natively on an x86-64 development
machine with:

```bash
ROBOT_PLATFORM=linux/amd64 docker compose build
```

Set a different ROS domain when required:

```bash
ROS_DOMAIN_ID=7 docker compose up
```

The container runs as a non-root user and Compose exposes the host device
tree in privileged mode. The default serial device is `/dev/ttyUSB0`.

## LD06 parameters

Defaults are stored in `config/params.yaml` and mounted read-only at runtime.

| Parameter | Default | Description |
| --- | --- | --- |
| `port` | `/dev/ttyUSB0` | LD06 serial device. |
| `frame_id` | `laser_link` | Frame assigned to published scans. |
| `publish_period_ms` | `100` | Scan publication period in milliseconds. |
| `scan_beams` | `450` | Fixed number of angular bins per scan for SLAM Toolbox compatibility. |
| `masked_index_start` | `114` | First scan index hidden by the robot body. |
| `masked_index_end` | `122` | Last scan index hidden by the robot body. |

The mask represents the area where parts of the robot obstruct the LiDAR. Both
mask parameters can be set to `-1` to disable it. Values beyond the available
scan length are safely clamped or ignored.

Every published scan contains exactly `scan_beams` ranges. The driver maps the
filtered measurements onto a fixed 360-degree grid instead of deriving the
array length from the motor speed, which naturally varies between revolutions.
This also keeps `angle_min`, `angle_max`, and `angle_increment` consistent with
the array length expected by SLAM Toolbox.

## ROS interfaces

The node is named `/lidar_driver` and publishes:

- `scan` (`sensor_msgs/msg/LaserScan`) with Sensor Data QoS.

Ranges inside the configured mask are published as `NaN`. The default frame is
`laser_link`. The driver does not create ROS services.

The scan header estimates the first ray's acquisition time by subtracting
`(ranges.size() - 1) * time_increment` from the ROS time at receipt of the
completed frame. The publication timer does not advance this timestamp.
This avoids placing the last ray in the future; serial transport and packet
assembly still introduce timing uncertainty because the device clock is not
synchronized to ROS time.

## Troubleshooting

Packets with zero motor speed or invalid angles are rejected. Scan allocations
are bounded to 36000 samples so unusable startup geometry cannot crash the
serial reader. The near-range filter preserves a single connected group
without inserting it into itself.

- Confirm that the sensor exists with `ls -l /dev/ttyUSB0`.
- Update `port` in `config/params.yaml` if the kernel assigns another path.
- Verify that the container user can access the device group when the driver
  reports that the serial port cannot be opened.
- The LD06 serial implementation uses its required 230400 baud configuration.
