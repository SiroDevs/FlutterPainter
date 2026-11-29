// Dart imports:
import 'dart:ui';

// Project imports:
import '../../../../../domain/models/model3d/world_axis.dart';
import '../../../../../domain/services/geometry/shape_geometry.dart';
import '../../../../../domain/services/projection/model/exports.dart';
import '../../../bloc/editor_bloc.dart';
import '../../../models/gesture_state.dart';
import '../../../models/gizmo_part.dart';
import '../../drawing/operations/exports.dart';
import 'live_camera_logic.dart';
import 'live_gesture.dart';
import 'live_gizmo.dart';
import 'live_move_logic.dart';
import 'live_spin_logic.dart';

/// Pointer gestures of the live 3D view. Dragging empty space orbits around
/// the selection. The gizmo moves along axes, across planes and turns around
/// rings. Dragging a shape slides it across the plane facing the camera, or
/// turns it freely with Alt. Shift-click adds to the selection.
abstract class Live3dLogic {
  Live3dLogic._();

  static const double _hitReach = 4;
  static const double _clickPixels = 4;

  static EditorState pressed(
    EditorState state,
    Offset point, {
    required bool alt,
    required bool shift,
  }) {
    final part = LiveGizmo.partAt(state, point);
    if (part != null) {
      return state.copyWith(
        gesture: startLiveGesture(
          state,
          _modeOf(part),
          point,
          state.validSelectedIndices,
          handle: part.plane?.index ?? part.axis?.index ?? -1,
        ),
      );
    }
    final hit = _sourceAt(state, point);
    if (hit == null) {
      return state.copyWith(
        gesture: startLiveGesture(state, GestureMode.orbit, point, const []),
      );
    }
    final selected = _select(state, hit, shift: shift);
    if (shift) return selected;
    return selected.copyWith(
      gesture: startLiveGesture(
        selected,
        alt ? GestureMode.tilt : GestureMode.plane,
        point,
        selected.validSelectedIndices,
        handle: LiveMoveLogic.facingPlane(selected).index,
      ),
    );
  }

  static EditorState moved(EditorState state, Offset point, Offset pixels) {
    final gesture = state.gesture;
    final drag = point - gesture.origin;
    final next = switch (gesture.mode) {
      GestureMode.orbit => _orbited(state, pixels),
      GestureMode.plane => LiveMoveLogic.across(
        state,
        drag,
        WorldPlane.values[gesture.handle],
      ),
      GestureMode.tilt => LiveSpinLogic.free(state, drag),
      GestureMode.spin => LiveSpinLogic.around(
        state,
        point,
        WorldAxis.values[gesture.handle],
      ),
      GestureMode.moveX => LiveMoveLogic.along(state, drag, WorldAxis.x),
      GestureMode.moveY => LiveMoveLogic.along(state, drag, WorldAxis.y),
      GestureMode.moveZ => LiveMoveLogic.along(state, drag, WorldAxis.z),
      _ => state,
    };
    return next.copyWith(gesture: next.gesture.copyWith(last: point));
  }

  static EditorState released(EditorState state) {
    final gesture = state.gesture;
    if (gesture.mode != GestureMode.orbit) return state.endGesture().commit();
    final travelled = gesture.amounts.isEmpty ? 0.0 : gesture.amounts.first;
    final ended = state.endGesture();
    return travelled < _clickPixels ? ended.selectIndices(const []) : ended;
  }

  static EditorState hovered(EditorState state, Offset point) {
    final part = LiveGizmo.partAt(state, point);
    return part == state.gizmoHover ? state : state.copyWith(gizmoHover: part);
  }

  // Orbiting keeps how far the pointer travelled, so a click can be told apart
  // from a drag when the button is released.
  static EditorState _orbited(EditorState state, Offset pixels) {
    final travelled = state.gesture.amounts.isEmpty
        ? 0.0
        : state.gesture.amounts.first;
    final turned = LiveCameraLogic.orbit(state, pixels);
    return turned.copyWith(
      gesture: turned.gesture.copyWith(amounts: [travelled + pixels.distance]),
    );
  }

  static GestureMode _modeOf(GizmoPart part) => switch (part) {
    GizmoPart.moveX => GestureMode.moveX,
    GizmoPart.moveY => GestureMode.moveY,
    GizmoPart.moveZ => GestureMode.moveZ,
    GizmoPart.planeXY ||
    GizmoPart.planeXZ ||
    GizmoPart.planeYZ => GestureMode.plane,
    GizmoPart.spinX || GizmoPart.spinY || GizmoPart.spinZ => GestureMode.spin,
  };

  // Shift toggles the shape's whole group; otherwise a shape outside the
  // selection replaces it.
  static EditorState _select(
    EditorState state,
    int hit, {
    required bool shift,
  }) {
    final shapes = state.layer.shapes;
    final group = [
      for (final index in groupedShapeIndices(shapes, hit))
        if (shapes[index].visible) index,
    ];
    final current = state.validSelectedIndices;
    if (!shift) {
      return current.contains(hit)
          ? state
          : state.selectIndices(group, primary: hit);
    }
    final included = group.every(current.contains);
    return included
        ? state.selectIndices([
            for (final index in current)
              if (!group.contains(index)) index,
          ])
        : state.selectIndices([...current, ...group], primary: hit);
  }

  static int? _sourceAt(EditorState state, Offset point) {
    final camera = state.camera;
    if (camera == null) return null;
    final flat = projectLayerSourced(state.layer, camera);
    final reach = _hitReach / state.view.zoom;
    for (var index = flat.length - 1; index >= 0; index--) {
      if (flat[index].shape.hitTest(point, reach)) return flat[index].source;
    }
    return null;
  }
}
