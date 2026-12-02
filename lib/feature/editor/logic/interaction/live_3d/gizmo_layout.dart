// Dart imports:
import 'dart:math' as math;
import 'dart:ui';

// Project imports:
import '../../../../../domain/models/model3d/points.dart';
import '../../../../../domain/models/model3d/view_angle.dart';
import '../../../../../domain/models/model3d/world_axis.dart';
import 'live_frame.dart';

typedef GizmoArrow = ({
  WorldAxis axis,
  Offset start,
  Offset tip,
  double depth,
  bool usable,
});

typedef GizmoPlane = ({WorldPlane plane, List<Offset> corners, bool usable});

typedef GizmoRing = ({
  WorldAxis axis,
  List<Offset> points,
  List<bool> facing,
  bool usable,
});

const double _usableShare = 0.15;
const double _arrowStart = 0.2;
const double _planeNear = 0.3;
const double _planeFar = 0.55;
const double _ringShare = 0.85;
const int _ringSteps = 48;

/// Where every piece of the gizmo is on the drawing for one camera. The
/// painter and the hit test both read it, so what you see is what you grab.
class GizmoLayout {
  const GizmoLayout._({
    required this.origin,
    required this.arrows,
    required this.planes,
    required this.rings,
  });

  /// Lays the gizmo out around the selection with arrows [length] long.
  factory GizmoLayout.of(LiveFrame frame, ViewAngle camera, double length) {
    final origin = frame.anchorOn(camera);
    final turned = {
      for (final axis in WorldAxis.values) axis: frame.direction(camera, axis),
    };
    Offset onScreen(WorldAxis axis) =>
        Offset(turned[axis]!.dx, turned[axis]!.dy);
    return GizmoLayout._(
      origin: origin,
      arrows: [
        for (final axis in WorldAxis.values)
          _arrow(axis, origin, onScreen(axis), turned[axis]!.dz, length),
      ],
      planes: [
        for (final plane in WorldPlane.values)
          _plane(
            plane,
            origin,
            onScreen(plane.first),
            onScreen(plane.second),
            length,
          ),
      ],
      rings: [
        for (final axis in WorldAxis.values)
          _ring(axis, origin, turned, length),
      ],
    );
  }

  final Offset origin;
  final List<GizmoArrow> arrows;
  final List<GizmoPlane> planes;
  final List<GizmoRing> rings;
}

GizmoArrow _arrow(
  WorldAxis axis,
  Offset origin,
  Offset onScreen,
  double depth,
  double length,
) => (
  axis: axis,
  start: origin + onScreen * (length * _arrowStart),
  tip: origin + onScreen * length,
  depth: depth,
  usable: onScreen.distance >= _usableShare,
);

GizmoPlane _plane(
  WorldPlane plane,
  Offset origin,
  Offset first,
  Offset second,
  double length,
) {
  Offset at(double along, double across) =>
      origin + first * (length * along) + second * (length * across);
  return (
    plane: plane,
    corners: [
      at(_planeNear, _planeNear),
      at(_planeFar, _planeNear),
      at(_planeFar, _planeFar),
      at(_planeNear, _planeFar),
    ],
    usable: (first.dx * second.dy - first.dy * second.dx).abs() >= _usableShare,
  );
}

GizmoRing _ring(
  WorldAxis axis,
  Offset origin,
  Map<WorldAxis, Point3> turned,
  double length,
) {
  final first = turned[axis.following]!;
  final second = turned[axis.preceding]!;
  final radius = length * _ringShare;
  final points = <Offset>[];
  final facing = <bool>[];
  for (var step = 0; step < _ringSteps; step++) {
    final angle = 2 * math.pi * step / _ringSteps;
    final cosine = math.cos(angle);
    final sine = math.sin(angle);
    points.add(
      origin +
          Offset(
            first.dx * cosine + second.dx * sine,
            first.dy * cosine + second.dy * sine,
          ) *
              radius,
    );
    facing.add(first.dz * cosine + second.dz * sine < 0);
  }
  return (
    axis: axis,
    points: points,
    facing: facing,
    usable: turned[axis]!.dz.abs() >= _usableShare,
  );
}
