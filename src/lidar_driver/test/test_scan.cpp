#include "lipkg.h"
#include "tofbf.h"
#include <cassert>
#include <cmath>

uint8_t CalCRC8(const uint8_t *, uint16_t);

static void feed(LiPkg & parser, uint16_t speed, uint16_t start, uint16_t end)
{
  LiDARFrameTypeDef packet{};
  packet.header = PKG_HEADER;
  packet.ver_len = PKG_VER_LEN;
  packet.speed = speed;
  packet.start_angle = start;
  packet.end_angle = end;
  for (auto & point : packet.point) {
    point.distance = 1000;
    point.confidence = 255;
  }
  auto bytes = reinterpret_cast<const uint8_t *>(&packet);
  packet.crc8 = CalCRC8(bytes, sizeof(packet) - 1);
  parser.Parse(bytes, sizeof(packet));
  parser.AssemblePacket();
}

int main()
{
  LiPkg parser("laser_link");
  feed(parser, 0, 0, 0);
  feed(parser, 3600, 65535, 0);
  assert(parser.GetErrorTimes() == 2);
  assert(!parser.IsFrameReady());
  for (int revolution = 0; revolution < 3; ++revolution) {
    for (int start = 0; start < 36000; start += 10) {
      feed(parser, 1, start, start + 1);
    }
  }
  assert(!parser.IsFrameReady());
  for (int revolution = 0; revolution < 3; ++revolution) {
    for (int start = 0; start < 36000; start += 900) {
      feed(parser, 3600, start, (start + 880) % 36000);
    }
  }
  assert(parser.IsFrameReady());
  const auto scan = parser.GetLaserScan();
  assert(!scan.ranges.empty() && scan.ranges.size() <= 36000);
  assert(std::isfinite(scan.angle_increment) && scan.angle_increment > 0);
  assert(std::lround((scan.angle_max - scan.angle_min) / scan.angle_increment) + 1 ==
    static_cast<long>(scan.ranges.size()));
  Points2D circle;
  for (int angle = 0; angle < 360; ++angle) {
    circle.emplace_back(angle, 1000, 255);
  }
  assert(Tofbf(3600).NearFilter(circle).size() == circle.size());
}
