# Laser scans with the RPLIDAR C1 or LD06

A wall should stay in the same place on the map when you change scanners.
This driver gives two different serial devices the same ROS 2 Jazzy interface.
The robot description supplies the mounting transform for the selected sensor.

| Scanner | Manager flag | Serial link | Settings |
| --- | --- | --- | --- |
| RPLIDAR C1 (default) | `--rplidarc1` | 460800 baud | [C1](config/c1.yaml) |
| LD06 | `--ld06` | 230400 baud | [LD06](config/params.yaml) |

## Get one scan

Connect the scanner at `/dev/ttyUSB0`. From the Open-PiRobot root, select the
driver and robot description together. Substitute `--ld06` for an LD06.

```bash
./Open-PiRobot.sh create lidar robot --rplidarc1
docker exec open-pi-lidar-driver bash -lc 'source /opt/ros/jazzy/setup.bash && ros2 topic echo /scan --once --field header --qos-reliability best_effort'
./Open-PiRobot.sh stop lidar robot
```

Look for `laser_link` in the header. Check the scan against a known wall
before mapping. A rotated wall suggests a mount selection problem. A missing
scan suggests checking the port, driver logs and selected model first.

## What differs between scanners

The C1 runs Slamtec's node directly. Normal container shutdown delivers
SIGINT to the node. Look for `Stop motor` and an exit code of zero.

The LD06 parser rejects invalid packets and places each revolution on a
fixed grid of 450 bins by default. This keeps scan dimensions stable for
SLAM Toolbox. `scan_beams` accepts 2 through 36000. Review the chassis mask
when changing resolution because its limits are bin indices.

[Technical reference](docs/reference.md) · [Open-PiRobot](https://github.com/EmDonato/Open-PiRobot) · [System architecture](https://github.com/EmDonato/Open-PiRobot/blob/main/docs/architecture.md)
