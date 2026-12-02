// Dart imports:
import 'dart:ui';

// Project imports:
import '../../../../../domain/services/projection/camera/camera_angles.dart';
import '../../../../../domain/services/projection/model/exports.dart';
import '../../../bloc/editor_bloc.dart';
import '../../canvas/view_logic.dart';
import '../../drawing/operations/exports.dart';
import 'live_frame.dart';

/// Orbiting, turning and framing the live 3D camera.
abstract class LiveCameraLogic {
  LiveCameraLogic._();

  static const double _radiansPerPixel = 0.007;
  static const double _framePadding = 2;

  /// Orbits by a pointer movement of [pixels] around the selection.
  static EditorState orbit(EditorState state, Offset pixels) {
    final camera = state.camera;
    if (camera == null) return state;
    return turnTo(
      state,
      yaw: camera.yaw - pixels.dx * _radiansPerPixel,
      pitch: camera.pitch + pixels.dy * _radiansPerPixel,
    );
  }

  /// Sets the camera angles. The selection (or the whole layer when nothing
  /// is selected) stays where it is on screen, so the view turns around it.
  static EditorState turnTo(
    EditorState state, {
    required double yaw,
    required double pitch,
  }) {
    final camera = state.camera;
    if (camera == null) return state;
    final turned = camera.copyWith(
      yaw: wrapAngle(yaw),
      pitch: limitedPitch(pitch),
    );
    final moved = state.copyWith(camera: turned);
    final target = LiveFrame.of(state) ?? LiveFrame.of(state, wholeLayer: true);
    if (target == null) return moved;
    final shift = target.anchorOn(camera) - target.anchorOn(turned);
    return moved.copyWith(
      view: state.view.copyWith(pan: state.view.pan + shift * state.view.zoom),
    );
  }

  /// Zooms and pans so the selection, or everything, fills the view.
  static EditorState frame(EditorState state) {
    final camera = state.camera;
    if (camera == null) return state;
    final chosen = state.validSelectedIndices.toSet();
    Rect? covered;
    for (final item in projectLayerSourced(state.layer, camera)) {
      if (chosen.isNotEmpty && !chosen.contains(item.source)) continue;
      if (item.shape.points.isEmpty) continue;
      final box = item.shape.bounds;
      covered = covered == null ? box : covered.expandToInclude(box);
    }
    if (covered == null) {
      return state.copyWith(
        view: ViewLogic.fitted(state.view, state.drawing, force: true),
      );
    }
    return state.copyWith(
      view: ViewLogic.fitRect(state.view, covered.inflate(_framePadding)),
    );
  }
}
