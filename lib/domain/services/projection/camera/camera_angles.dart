// Dart imports:
import 'dart:math' as math;

// Project imports:
import '../../../models/model3d/points.dart';

const double kPitchLimit = math.pi / 2;

/// An angle turned into the range from -pi (excluded) to pi.
double wrapAngle(double radians) =>
    math.atan2(math.sin(radians), math.cos(radians));

/// A pitch kept between looking straight down and straight up.
double limitedPitch(double radians) =>
    radians.clamp(-kPitchLimit, kPitchLimit).toDouble();

/// Where the viewer stands, as a direction from the object, for a camera.
Point3 eyeOf(double yaw, double pitch) => Point3(
  math.sin(yaw) * math.cos(pitch),
  -math.sin(pitch),
  -math.cos(yaw) * math.cos(pitch),
);

/// The camera angles that put the viewer in the direction [eye]. Looking
/// straight up or down leaves the yaw at [yawWhenVertical].
({double yaw, double pitch}) anglesOfEye(
  Point3 eye, {
  double yawWhenVertical = 0,
}) {
  final level = math.sqrt(eye.dx * eye.dx + eye.dz * eye.dz);
  return (
    yaw: level < 1e-9 ? yawWhenVertical : math.atan2(eye.dx, -eye.dz),
    pitch: math.atan2(-eye.dy, level),
  );
}

/// The yaw that reaches [target] from [from] by the shorter way round.
double nearestYaw(double from, double target) =>
    from + wrapAngle(target - from);
