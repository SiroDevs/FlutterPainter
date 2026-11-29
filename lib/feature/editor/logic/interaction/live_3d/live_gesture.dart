// Dart imports:
import 'dart:ui';

// Project imports:
import '../../../../../domain/models/shapes/shape.dart';
import '../../../bloc/editor_bloc.dart';
import '../../../models/gesture_state.dart';
import '../../drawing/operations/exports.dart';

/// Begins a live 3D gesture on the shapes at [indices].
GestureState startLiveGesture(
  EditorState state,
  GestureMode mode,
  Offset point,
  List<int> indices, {
  int handle = -1,
}) => state.gesture.copyWith(
  mode: mode,
  origin: point,
  last: point,
  handle: handle,
  startIndices: indices,
  startShapes: [for (final index in indices) state.layer.shapes[index]],
  amounts: const <double>[],
);

/// Rebuilds each gesture shape from how it was when the drag began, and
/// records [amounts] for the readout beside the gizmo.
EditorState rebuildFromStart(
  EditorState state,
  Shape Function(Shape start) change, {
  List<double> amounts = const <double>[],
}) {
  final gesture = state.gesture;
  final rebuilt = state.withShapeChanges({
    for (var item = 0; item < gesture.startIndices.length; item++)
      gesture.startIndices[item]: change(gesture.startShapes[item]),
  });
  return rebuilt.copyWith(gesture: gesture.copyWith(amounts: amounts));
}
