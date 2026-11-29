// Flutter imports:
import 'package:flutter/services.dart';

// Project imports:
import '../../domain/models/model3d/points.dart';
import '../../domain/models/model3d/view_side.dart';
import '../../domain/services/projection/camera/camera_angles.dart';
import '../editor/bloc/editor_bloc.dart';

/// Keys that move the live 3D camera: the numpad picks a standard view (1
/// front, 3 right, 7 top), Home the isometric view, and F frames the
/// selection.
abstract class LiveViewKeys {
  LiveViewKeys._();

  /// Moves the camera of [editor] for [key]. With [opposite] (Ctrl) the
  /// numpad looks from the far side. Returns true when the key was used.
  static bool handle(
    EditorBloc editor,
    LogicalKeyboardKey key, {
    required bool opposite,
  }) {
    if (key == LogicalKeyboardKey.keyF && !opposite) {
      editor.add(const LiveFramed());
      return true;
    }
    final eye = _eyeOf(key, opposite);
    if (eye == null) return false;
    final angles = anglesOfEye(eye);
    editor.add(LiveCameraTurned(angles.yaw, angles.pitch));
    return true;
  }

  static Point3? _eyeOf(LogicalKeyboardKey key, bool opposite) {
    final side = switch (key) {
      LogicalKeyboardKey.numpad1 => ViewSide.front,
      LogicalKeyboardKey.numpad3 => ViewSide.right,
      LogicalKeyboardKey.numpad7 => ViewSide.top,
      _ => null,
    };
    if (side != null) return (opposite ? side.opposite : side).eye;
    return key == LogicalKeyboardKey.home ? kIsometricEye : null;
  }
}
