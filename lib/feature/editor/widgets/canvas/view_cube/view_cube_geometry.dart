// Dart imports:
import 'dart:ui';

// Project imports:
import '../../../../../domain/models/model3d/points.dart';
import '../../../../../domain/models/model3d/view_angle.dart';
import '../../../../../domain/models/model3d/view_side.dart';
import '../../../../../domain/models/model3d/world_axis.dart';
import '../../../../../domain/services/projection/transforms/exports.dart';

/// One of the 26 spots of the cube: the middle of a face looks straight at
/// it, an edge spot looks between two faces, a corner spot between three.
typedef CubeCell = ({ViewSide side, int across, int down});

const double _cellEdge = 1 / 3;
const double _visibleFacing = 0.01;

/// Where the cube's faces fall on screen for a camera, and which spot of the
/// cube lies under a point. The cube is drawn with the same rotation as the
/// scene, so it always shows how the scene is turned.
class ViewCubeGeometry {
  ViewCubeGeometry(ViewAngle camera, Size size)
    : _view = ViewTransform(camera.copyWith(scale: 1), Point3.zero),
      _centre = Offset(size.width / 2, size.height / 2),
      _half = size.shortestSide * 0.3;

  final ViewTransform _view;
  final Offset _centre;
  final double _half;

  /// How squarely [side] faces the viewer: one head on, zero edge on.
  double facing(ViewSide side) => -_view.turn(side.eye).dz;

  bool isVisible(ViewSide side) => facing(side) > _visibleFacing;

  Offset project(Point3 corner) => _centre + _vector(corner);

  List<Offset> faceQuad(ViewSide side) => _patch(side, -1, 1, -1, 1);

  List<Offset> cellQuad(CubeCell cell) {
    final (fromAcross, toAcross) = _range(cell.across);
    final (fromDown, toDown) = _range(cell.down);
    return _patch(cell.side, fromAcross, toAcross, fromDown, toDown);
  }

  /// The direction the viewer should stand in to look at [cell].
  Point3 lookFrom(CubeCell cell) {
    final (across, down) = _tangents(cell.side);
    return cell.side.eye +
        across * cell.across.toDouble() +
        down * cell.down.toDouble();
  }

  /// The spot of the cube under [point], or null when it misses the cube.
  CubeCell? cellAt(Offset point) {
    for (final side in ViewSide.values) {
      if (!isVisible(side)) continue;
      final (acrossAxis, downAxis) = _tangents(side);
      final first = _vector(acrossAxis);
      final second = _vector(downAxis);
      final area = first.dx * second.dy - first.dy * second.dx;
      if (area.abs() < 1e-6) continue;
      final offset = point - project(side.eye);
      final across = (offset.dx * second.dy - offset.dy * second.dx) / area;
      final down = (first.dx * offset.dy - first.dy * offset.dx) / area;
      if (across.abs() > 1 || down.abs() > 1) continue;
      return (side: side, across: _band(across), down: _band(down));
    }
    return null;
  }

  Offset _vector(Point3 direction) {
    final turned = _view.turn(direction);
    return Offset(turned.dx, turned.dy) * _half;
  }

  (Point3, Point3) _tangents(ViewSide side) =>
      (side.axis.following.unit, side.axis.preceding.unit);

  List<Offset> _patch(
    ViewSide side,
    double fromAcross,
    double toAcross,
    double fromDown,
    double toDown,
  ) {
    final (across, down) = _tangents(side);
    Offset at(double along, double over) =>
        project(side.eye + across * along + down * over);
    return [
      at(fromAcross, fromDown),
      at(toAcross, fromDown),
      at(toAcross, toDown),
      at(fromAcross, toDown),
    ];
  }

  static (double, double) _range(int band) => switch (band) {
    -1 => (-1.0, -_cellEdge),
    1 => (_cellEdge, 1.0),
    _ => (-_cellEdge, _cellEdge),
  };

  static int _band(double value) {
    if (value.abs() <= _cellEdge) return 0;
    return value < 0 ? -1 : 1;
  }
}
