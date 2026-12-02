// Project imports:
import 'points.dart';

/// A direction in the 3D scene: X runs right, Y runs down, Z runs away from
/// the viewer.
enum WorldAxis { x, y, z }

/// A flat slice of the 3D scene, spanned by two axes and facing the third.
enum WorldPlane {
  xy(WorldAxis.x, WorldAxis.y, WorldAxis.z),
  xz(WorldAxis.x, WorldAxis.z, WorldAxis.y),
  yz(WorldAxis.y, WorldAxis.z, WorldAxis.x);

  const WorldPlane(this.first, this.second, this.normal);

  final WorldAxis first;
  final WorldAxis second;
  final WorldAxis normal;
}

extension WorldAxisGeometry on WorldAxis {
  /// The axis as a direction of length one.
  Point3 get unit => switch (this) {
    WorldAxis.x => const Point3(1, 0, 0),
    WorldAxis.y => const Point3(0, 1, 0),
    WorldAxis.z => const Point3(0, 0, 1),
  };

  /// The next axis in the order X, Y, Z. With [preceding] it forms a
  /// right-handed pair around this axis.
  WorldAxis get following => WorldAxis.values[(index + 1) % 3];

  WorldAxis get preceding => WorldAxis.values[(index + 2) % 3];
}
