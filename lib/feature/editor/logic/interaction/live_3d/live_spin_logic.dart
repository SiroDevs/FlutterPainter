// Dart imports:
import 'dart:math' as math;
import 'dart:ui';

// Project imports:
import '../../../../../domain/models/model3d/points.dart';
import '../../../../../domain/models/model3d/space_range.dart';
import '../../../../../domain/models/model3d/view_angle.dart';
import '../../../../../domain/models/model3d/world_axis.dart';
import '../../../../../domain/models/shapes/shape.dart';
import '../../../../../domain/services/projection/camera/camera_angles.dart';
import '../../../../../domain/services/projection/transforms/exports.dart';
import '../../../bloc/editor_bloc.dart';
import 'live_frame.dart';
import 'live_gesture.dart';

/// Turning the selection in the live 3D view: around one axis by a ring, or
/// freely by dragging a shape with Alt held.
abstract class LiveSpinLogic {
  LiveSpinLogic._();

  static const double _snapStep = math.pi / 12;
  static const double _radiansPerPixel = 0.007;
  static const double _minFacing = 0.15;

  /// Turns around [axis] by the angle the pointer has circled the ring.
  static EditorState around(EditorState state, Offset point, WorldAxis axis) {
    final camera = state.camera;
    final frame = LiveFrame.of(state);
    if (camera == null || frame == null) return state;
    final started = _angleOf(frame, camera, axis, state.gesture.origin);
    final current = _angleOf(frame, camera, axis, point);
    if (started == null || current == null) return state;
    var turn = wrapAngle(current - started);
    if (state.view.snap) turn = (turn / _snapStep).round() * _snapStep;
    return _spun(state, Matrix3.aroundAxis(axis.unit, turn), [turn]);
  }

  /// Turns freely, like grabbing the object and rolling it under the pointer.
  static EditorState free(EditorState state, Offset drag) {
    final camera = state.camera;
    if (camera == null) return state;
    final pixels = drag * state.view.zoom;
    final view =
        Matrix3.aroundAxis(WorldAxis.x.unit, camera.pitch) *
        Matrix3.aroundAxis(WorldAxis.y.unit, camera.yaw);
    final screenTurn =
        Matrix3.aroundAxis(WorldAxis.x.unit, pixels.dy * _radiansPerPixel) *
        Matrix3.aroundAxis(WorldAxis.y.unit, -pixels.dx * _radiansPerPixel);
    return _spun(state, view.transposed * screenTurn * view, const []);
  }

  // The angle of [point] around the ring plane of [axis], found by where the
  // view ray through the point meets that plane.
  static double? _angleOf(
    LiveFrame frame,
    ViewAngle camera,
    WorldAxis axis,
    Offset point,
  ) {
    final normal = frame.direction(camera, axis);
    if (normal.dz.abs() < _minFacing) return null;
    final offset = (point - frame.anchorOn(camera)) / camera.scale;
    final depth = -(normal.dx * offset.dx + normal.dy * offset.dy) / normal.dz;
    final local = Point3(offset.dx, offset.dy, depth);
    return math.atan2(
      local.dot(frame.direction(camera, axis.preceding)),
      local.dot(frame.direction(camera, axis.following)),
    );
  }

  static EditorState _spun(
    EditorState state,
    Matrix3 rotation,
    List<double> amounts,
  ) {
    if (state.gesture.startShapes.isEmpty) return state;
    final pivot = LiveFrame.averageCentre(state.gesture.startShapes);
    return rebuildFromStart(
      state,
      (start) => _turned(start, rotation, pivot),
      amounts: amounts,
    );
  }

  // Turns a shape around [pivot]: it swings round and turns on its own centre.
  static Shape _turned(Shape start, Matrix3 rotation, Point3 pivot) {
    final middle = start.bounds.center;
    final centre = Point3(middle.dx, middle.dy, start.z);
    final moved = pivot + rotation.apply(centre - pivot);
    final shift = Offset(moved.dx - centre.dx, moved.dy - centre.dy);
    final orientation =
        rotation *
        Matrix3.pose(
          yaw: start.tilt.yaw,
          pitch: start.tilt.pitch,
          roll: start.tilt.roll,
        );
    return start.copyWith(
      points: shift == Offset.zero
          ? null
          : [for (final vertex in start.points) vertex + shift],
      z: moved.dz.clamp(-kZRange, kZRange).toDouble(),
      tilt: orientation.toPose(),
    );
  }
}
