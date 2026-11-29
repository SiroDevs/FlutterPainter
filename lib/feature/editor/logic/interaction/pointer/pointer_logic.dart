// Dart imports:
import 'dart:ui';

// Project imports:
import '../../../../../domain/models/editor/tool.dart';
import '../../../bloc/editor_bloc.dart';
import '../../../models/gesture_state.dart';
import '../../canvas/image_logic.dart';
import '../../drawing/operations/exports.dart';

import '../live_3d/exports.dart';
import '../exports.dart';
import '../selection/exports.dart';

/// Routes raw pointer events to the active tool, or to the gesture in progress.
abstract class PointerLogic {
  PointerLogic._();

  static EditorState pressed(EditorState s, PointerPressed e) {
    final next = s.copyWith(cursor: e.point);
    if (s.liveMode) {
      return Live3dLogic.pressed(next, e.point, alt: e.alt, shift: e.shift);
    }
    // Editing is paused while a saved view is previewed.
    if (s.previewAngle != null) return next;
    switch (s.tool) {
      case Tool.select:
        return SelectLogic.pressed(
          next,
          e.point,
          alt: e.alt,
          shift: e.shift,
          control: e.control,
          timeMs: e.timeMs,
        );
      case Tool.reference:
        return ImageLogic.pressed(next, e.point);
      case Tool.paint:
        return PaintBucketLogic.pressed(next, e.point);
      case Tool.rect:
      case Tool.ellipse:
      case Tool.line:
      case Tool.polygon:
      case Tool.freehand:
        return DrawLogic.pressed(next, e.point, e.timeMs);
    }
  }

  static EditorState moved(EditorState s, PointerMoved e) {
    final next = s.copyWith(cursor: e.point);
    switch (s.gesture.mode) {
      case GestureMode.draw:
        return DrawLogic.moved(next, e.point, e.shift);
      case GestureMode.move:
      case GestureMode.scale:
      case GestureMode.rotate:
      case GestureMode.vertex:
      case GestureMode.marquee:
        return SelectLogic.moved(next, e.point, shift: e.shift);
      case GestureMode.imageMove:
      case GestureMode.imageScale:
        return ImageLogic.dragged(next, e.point, e.shift);
      case GestureMode.orbit:
      case GestureMode.plane:
      case GestureMode.tilt:
      case GestureMode.moveX:
      case GestureMode.moveY:
      case GestureMode.moveZ:
      case GestureMode.spin:
        return Live3dLogic.moved(next, e.point, e.pixels);
      case GestureMode.none:
        return next;
    }
  }

  static EditorState released(EditorState s) {
    switch (s.gesture.mode) {
      case GestureMode.draw:
        return DrawLogic.released(s);
      case GestureMode.move:
      case GestureMode.scale:
      case GestureMode.rotate:
      case GestureMode.vertex:
      case GestureMode.marquee:
        return SelectLogic.released(s);
      case GestureMode.imageMove:
      case GestureMode.imageScale:
        return ImageLogic.released(s);
      case GestureMode.orbit:
      case GestureMode.plane:
      case GestureMode.tilt:
      case GestureMode.moveX:
      case GestureMode.moveY:
      case GestureMode.moveZ:
      case GestureMode.spin:
        return Live3dLogic.released(s);
      case GestureMode.none:
        return s;
    }
  }

  static EditorState hovered(EditorState s, Offset p) {
    final next = s.copyWith(cursor: p);
    if (s.liveMode) return Live3dLogic.hovered(next, p);
    return DrawLogic.hovered(next, p);
  }
}
