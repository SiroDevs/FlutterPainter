// Dart imports:
import 'dart:math' as math;
import 'dart:ui';

/// A closed outline through [corners] with each corner rounded by [radius].
/// A corner on a short edge is rounded less so neighbours never overlap.
Path roundedPolygon(List<Offset> corners, double radius) {
  final path = Path();
  final count = corners.length;
  if (count < 3) return path;
  for (var index = 0; index < count; index++) {
    final corner = corners[index];
    final before = corners[(index + count - 1) % count];
    final after = corners[(index + 1) % count];
    final enter = _towards(corner, before, radius);
    final leave = _towards(corner, after, radius);
    if (index == 0) {
      path.moveTo(enter.dx, enter.dy);
    } else {
      path.lineTo(enter.dx, enter.dy);
    }
    path.quadraticBezierTo(corner.dx, corner.dy, leave.dx, leave.dy);
  }
  return path..close();
}

Offset _towards(Offset from, Offset to, double distance) {
  final gap = to - from;
  final length = gap.distance;
  if (length < 1e-9) return from;
  return from + gap * (math.min(distance, length / 2) / length);
}
