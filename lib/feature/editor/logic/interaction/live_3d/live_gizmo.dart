// Dart imports:
import 'dart:ui';

// Project imports:
import '../../../../../domain/services/geometry/shape_geometry.dart';
import '../../../bloc/editor_bloc.dart';
import '../../../models/gizmo_part.dart';
import 'gizmo_layout.dart';
import 'live_frame.dart';

/// The gizmo shown on the selection in the live 3D view: arrows that move
/// along an axis, squares that move across a plane and rings that turn.
abstract class LiveGizmo {
  LiveGizmo._();

  static const double lengthPixels = 80;
  static const double reachPixels = 8;

  /// The gizmo of the current selection, or null with nothing selected.
  static GizmoLayout? layout(EditorState state) {
    final camera = state.camera;
    final frame = LiveFrame.of(state);
    if (camera == null || frame == null) return null;
    return GizmoLayout.of(frame, camera, lengthPixels / state.view.zoom);
  }

  /// The piece under [point]. Arrows win over squares, squares over rings.
  static GizmoPart? partAt(EditorState state, Offset point) {
    final gizmo = layout(state);
    if (gizmo == null) return null;
    final reach = reachPixels / state.view.zoom;
    return _arrowAt(gizmo, point, reach) ??
        _planeAt(gizmo, point) ??
        _ringAt(gizmo, point, reach);
  }

  static GizmoPart? _arrowAt(GizmoLayout gizmo, Offset point, double reach) {
    GizmoPart? nearest;
    var closest = reach;
    for (final arrow in gizmo.arrows) {
      if (!arrow.usable) continue;
      final distance = segmentDistance(point, arrow.start, arrow.tip);
      if (distance > closest) continue;
      nearest = GizmoPart.moveOf(arrow.axis);
      closest = distance;
    }
    return nearest;
  }

  static GizmoPart? _planeAt(GizmoLayout gizmo, Offset point) {
    for (final square in gizmo.planes) {
      final outline = Path()..addPolygon(square.corners, true);
      if (square.usable && outline.contains(point)) {
        return GizmoPart.planeOf(square.plane);
      }
    }
    return null;
  }

  // Only the half of a ring facing the viewer can be grabbed.
  static GizmoPart? _ringAt(GizmoLayout gizmo, Offset point, double reach) {
    GizmoPart? nearest;
    var closest = reach;
    for (final ring in gizmo.rings) {
      if (!ring.usable) continue;
      final count = ring.points.length;
      for (var index = 0; index < count; index++) {
        final next = (index + 1) % count;
        if (!ring.facing[index] || !ring.facing[next]) continue;
        final distance = segmentDistance(
          point,
          ring.points[index],
          ring.points[next],
        );
        if (distance > closest) continue;
        nearest = GizmoPart.spinOf(ring.axis);
        closest = distance;
      }
    }
    return nearest;
  }
}
