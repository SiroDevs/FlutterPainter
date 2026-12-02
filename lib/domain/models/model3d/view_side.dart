// Project imports:
import 'points.dart';
import 'world_axis.dart';

/// The corner the isometric view looks at: front, right and top.
const Point3 kIsometricEye = Point3(1, -1, -1);

/// The six sides of the scene a camera can look straight at.
enum ViewSide {
  front(Point3(0, 0, -1), WorldAxis.z),
  back(Point3(0, 0, 1), WorldAxis.z),
  left(Point3(-1, 0, 0), WorldAxis.x),
  right(Point3(1, 0, 0), WorldAxis.x),
  top(Point3(0, -1, 0), WorldAxis.y),
  bottom(Point3(0, 1, 0), WorldAxis.y);

  const ViewSide(this.eye, this.axis);

  final Point3 eye;
  final WorldAxis axis;

  ViewSide get opposite => switch (this) {
    ViewSide.front => ViewSide.back,
    ViewSide.back => ViewSide.front,
    ViewSide.left => ViewSide.right,
    ViewSide.right => ViewSide.left,
    ViewSide.top => ViewSide.bottom,
    ViewSide.bottom => ViewSide.top,
  };
}
