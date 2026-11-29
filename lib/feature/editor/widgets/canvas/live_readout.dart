// Dart imports:
import 'dart:math' as math;
import 'dart:ui' hide Gradient, TextStyle;

// Flutter imports:
import 'package:flutter/painting.dart';

// Project imports:
import '../../../../domain/models/model3d/world_axis.dart';
import '../../bloc/editor_bloc.dart';
import '../../models/gesture_state.dart';
import 'overlay_style.dart';

const double _fontPixels = 11;
const double _paddingPixels = 4;
const Offset _cornerPixels = Offset(16, -28);

/// The text a live 3D drag shows beside the gizmo: how far it moved or turned.
String? liveReadout(GestureState gesture) {
  final amounts = gesture.amounts;
  if (amounts.isEmpty) return null;
  return switch (gesture.mode) {
    GestureMode.moveX => 'ΔX ${_signed(amounts[0])}',
    GestureMode.moveY => 'ΔY ${_signed(amounts[0])}',
    GestureMode.moveZ => 'ΔZ ${_signed(amounts[0])}',
    GestureMode.plane when gesture.handle >= 0 && amounts.length > 1 =>
      _planeText(WorldPlane.values[gesture.handle], amounts),
    GestureMode.spin => '${_signed(amounts[0] * 180 / math.pi)}°',
    _ => null,
  };
}

/// Paints [liveReadout] next to [origin], at the same size at any zoom.
void paintLiveReadout(Canvas canvas, EditorState state, Offset origin) {
  final text = liveReadout(state.gesture);
  if (text == null) return;
  final zoom = state.view.zoom;
  final label = TextPainter(
    text: TextSpan(
      text: text,
      style: overlayTextStyle(
        color: kOverlayLabelColor,
        fontSize: _fontPixels / zoom,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final corner = origin + _cornerPixels / zoom;
  final padding = _paddingPixels / zoom;
  final plate = RRect.fromRectAndRadius(
    Rect.fromLTWH(
      corner.dx - padding,
      corner.dy - padding,
      label.width + padding * 2,
      label.height + padding * 2,
    ),
    Radius.circular(kOverlayRadius / zoom),
  );
  canvas.drawRRect(
    plate.shift(kOverlayShadowOffset / zoom),
    overlayShadowPaint(zoom),
  );
  canvas.drawRRect(
    plate,
    overlayFacePaint(plate.outerRect.topCenter, plate.outerRect.bottomCenter),
  );
  label.paint(canvas, corner);
}

String _planeText(WorldPlane plane, List<double> amounts) =>
    'Δ${plane.first.name.toUpperCase()} ${_signed(amounts[0])}   '
    'Δ${plane.second.name.toUpperCase()} ${_signed(amounts[1])}';

String _signed(double value) {
  final sign = value < 0 ? '-' : '+';
  return '$sign${value.abs().toStringAsFixed(2)}';
}
