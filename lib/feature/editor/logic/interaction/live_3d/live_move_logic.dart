// Dart imports:
import 'dart:ui';

// Project imports:
import '../../../../../domain/models/model3d/points.dart';
import '../../../../../domain/models/model3d/space_range.dart';
import '../../../../../domain/models/model3d/world_axis.dart';
import '../../../bloc/editor_bloc.dart';
import '../../drawing/operations/exports.dart';
import 'live_frame.dart';
import 'live_gesture.dart';

/// Moving the selection along an axis or across a plane of the live 3D view.
abstract class LiveMoveLogic {
  LiveMoveLogic._();

  static const double _moveStep = 0.5;
  static const double _minReach = 0.02;
  static const double _minArea = 0.15;

  /// Moves along [axis] as far as the pointer follows it on screen.
  static EditorState along(EditorState state, Offset drag, WorldAxis axis) {
    final camera = state.camera;
    final frame = LiveFrame.of(state);
    if (camera == null || frame == null) return state;
    final onScreen = frame.perUnit(camera, axis);
    final reach = onScreen.distanceSquared;
    if (reach < _minReach) return state;
    var change = (drag.dx * onScreen.dx + drag.dy * onScreen.dy) / reach;
    if (state.view.snap) change = (change / _moveStep).round() * _moveStep;
    return _translated(state, axis.unit * change, [change]);
  }

  /// Moves across [plane] so the selection follows the pointer.
  static EditorState across(EditorState state, Offset drag, WorldPlane plane) {
    final camera = state.camera;
    final frame = LiveFrame.of(state);
    if (camera == null || frame == null) return state;
    final first = frame.perUnit(camera, plane.first);
    final second = frame.perUnit(camera, plane.second);
    final area = first.dx * second.dy - first.dy * second.dx;
    if (area.abs() < _minArea) return state;
    var along = (drag.dx * second.dy - drag.dy * second.dx) / area;
    var over = (first.dx * drag.dy - first.dy * drag.dx) / area;
    if (state.view.snap) {
      final snapped = state.snapped(Offset(along, over));
      along = snapped.dx;
      over = snapped.dy;
    }
    return _translated(
      state,
      plane.first.unit * along + plane.second.unit * over,
      [along, over],
    );
  }

  /// The plane that faces the camera most, which a shape dragged by its body
  /// slides across.
  static WorldPlane facingPlane(EditorState state) {
    final camera = state.camera;
    final frame = LiveFrame.of(state);
    if (camera == null || frame == null) return WorldPlane.xy;
    var facing = WorldPlane.xy;
    var strongest = -1.0;
    for (final plane in WorldPlane.values) {
      final share = frame.direction(camera, plane.normal).dz.abs();
      if (share <= strongest) continue;
      facing = plane;
      strongest = share;
    }
    return facing;
  }

  static EditorState _translated(
    EditorState state,
    Point3 offset,
    List<double> amounts,
  ) => rebuildFromStart(
    state,
    (start) => start.copyWith(
      points: [
        for (final vertex in start.points)
          vertex + Offset(offset.dx, offset.dy),
      ],
      z: (start.z + offset.dz).clamp(-kZRange, kZRange).toDouble(),
    ),
    amounts: amounts,
  );
}
