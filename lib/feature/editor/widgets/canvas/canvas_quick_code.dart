// Dart imports:
import 'dart:ui';

// Flutter imports:
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Project imports:
import '../../../../domain/models/editor/tool.dart';
import '../../../../domain/services/geometry/shape_geometry.dart';
import '../../../quick_code/quick_code_request.dart';
import '../../bloc/editor_bloc.dart';
import '../../logic/drawing/operations/exports.dart';

/// Asks for the quick-code editor when the selected shape is double-clicked.
/// Returns true when the click was used up that way.
bool requestQuickCode({
  required EditorState state,
  required Offset point,
  required ValueChanged<QuickCodeRequest> onRequested,
}) {
  final indices = state.validSelectedIndices;
  final now = DateTime.now().millisecondsSinceEpoch;
  final keyboard = HardwareKeyboard.instance;
  final modifiers =
      keyboard.isShiftPressed ||
      keyboard.isAltPressed ||
      keyboard.isControlPressed ||
      keyboard.isMetaPressed;
  if (state.tool != Tool.select ||
      modifiers ||
      indices.length != 1 ||
      state.previewAngle != null) {
    return false;
  }
  if (now - state.gesture.lastClickMs >= 320) return false;
  final shapeIndex = indices.single;
  final shape = state.layer.shapes[shapeIndex];
  if (!state.layer.visible ||
      !shape.visible ||
      !shape.hitTest(point, 5 / state.view.zoom)) {
    return false;
  }
  onRequested(
    QuickCodeRequest.shape(
      layerIndex: state.layerIndex,
      shapeIndex: shapeIndex,
    ),
  );
  return true;
}
