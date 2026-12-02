// Dart imports:
import 'dart:ui' hide Gradient, TextStyle;

// Flutter imports:
import 'package:flutter/painting.dart';

// Project imports:
import '../../../../domain/models/model3d/world_axis.dart';
import '../../bloc/editor_bloc.dart';
import '../../logic/interaction/live_3d/exports.dart';
import '../../models/gesture_state.dart';
import '../../models/gizmo_part.dart';
import 'gizmo_colors.dart';
import 'live_readout.dart';
import 'overlay_style.dart';
import 'rounded_polygon.dart';
import 'stroke_paint.dart';

const double _arrowHeadPixels = 11;
const double _guidePixels = 4000;
const double _unusableAlpha = 0.3;
const double _otherAlpha = 0.35;
const double _backAlpha = 0.25;

/// Draws the gizmo of the selection in the live 3D view: ring, square and
/// arrow pieces, far to near, with the piece under the pointer lit up.
void paintLiveGizmo(Canvas canvas, EditorState state) {
  final layout = LiveGizmo.layout(state);
  if (layout == null) return;
  final zoom = state.view.zoom;
  final grabbed = _grabbed(state.gesture);
  final lit = grabbed ?? state.gizmoHover;
  double alphaOf(GizmoPart part, bool usable) {
    if (!usable) return _unusableAlpha;
    return grabbed == null || grabbed == part ? 1 : _otherAlpha;
  }

  _paintGuide(canvas, layout, grabbed, zoom);
  for (final ring in layout.rings) {
    final part = GizmoPart.spinOf(ring.axis);
    _paintRing(canvas, ring, alphaOf(part, ring.usable), lit == part, zoom);
  }
  for (final square in layout.planes) {
    final part = GizmoPart.planeOf(square.plane);
    final alpha = alphaOf(part, square.usable);
    _paintSquare(canvas, square, alpha, lit == part, zoom);
  }
  final arrows = [...layout.arrows]
    ..sort((first, second) => second.depth.compareTo(first.depth));
  for (final arrow in arrows) {
    final part = GizmoPart.moveOf(arrow.axis);
    final alpha = alphaOf(part, arrow.usable);
    _paintArrow(canvas, layout.origin, arrow, alpha, lit == part, zoom);
  }
  paintLiveReadout(canvas, state, layout.origin);
}

GizmoPart? _grabbed(GestureState gesture) {
  final handle = gesture.handle;
  return switch (gesture.mode) {
    GestureMode.moveX => GizmoPart.moveX,
    GestureMode.moveY => GizmoPart.moveY,
    GestureMode.moveZ => GizmoPart.moveZ,
    GestureMode.plane when handle >= 0 => GizmoPart.planeOf(
      WorldPlane.values[handle],
    ),
    GestureMode.spin when handle >= 0 => GizmoPart.spinOf(
      WorldAxis.values[handle],
    ),
    _ => null,
  };
}

// A long thin line along the axis being dragged, as CAD tools show.
void _paintGuide(
  Canvas canvas,
  GizmoLayout layout,
  GizmoPart? grabbed,
  double zoom,
) {
  final isMove =
      grabbed == GizmoPart.moveX ||
      grabbed == GizmoPart.moveY ||
      grabbed == GizmoPart.moveZ;
  final axis = grabbed?.axis;
  if (!isMove || axis == null) return;
  final arrow = layout.arrows.firstWhere((item) => item.axis == axis);
  final direction = arrow.tip - layout.origin;
  if (direction.distance < 1e-6) return;
  final reach = direction / direction.distance * (_guidePixels / zoom);
  canvas.drawLine(
    layout.origin - reach,
    layout.origin + reach,
    strokePaint(axisColor(axis).withValues(alpha: 0.5), 1 / zoom),
  );
}

void _paintRing(
  Canvas canvas,
  GizmoRing ring,
  double alpha,
  bool lit,
  double zoom,
) {
  final color = axisColor(ring.axis);
  final front = Path();
  final back = Path();
  final count = ring.points.length;
  for (var index = 0; index < count; index++) {
    final next = (index + 1) % count;
    final target = ring.facing[index] && ring.facing[next] ? front : back;
    target
      ..moveTo(ring.points[index].dx, ring.points[index].dy)
      ..lineTo(ring.points[next].dx, ring.points[next].dy);
  }
  final width = (lit ? 3 : 1.5) / zoom;
  final dim = color.withValues(alpha: alpha * _backAlpha);
  canvas.drawPath(back, strokePaint(dim, width));
  canvas.drawPath(front, strokePaint(color.withValues(alpha: alpha), width));
}

void _paintSquare(
  Canvas canvas,
  GizmoPlane square,
  double alpha,
  bool lit,
  double zoom,
) {
  final color = axisColor(square.plane.normal);
  final outline = roundedPolygon(square.corners, kOverlayRadius / zoom);
  final strength = lit ? 0.75 : 0.4;
  canvas.drawPath(
    outline.shift(kOverlayShadowOffset / zoom),
    overlayShadowPaint(zoom, strength: alpha * 0.6),
  );
  canvas.drawPath(
    outline,
    gradientPaint(
      square.corners[0],
      square.corners[2],
      color.withValues(alpha: alpha * strength),
      color.withValues(alpha: alpha * strength * 0.35),
    ),
  );
  final edge = color.withValues(alpha: alpha);
  canvas.drawPath(outline, strokePaint(edge, 1 / zoom));
}

void _paintArrow(
  Canvas canvas,
  Offset origin,
  GizmoArrow arrow,
  double alpha,
  bool lit,
  double zoom,
) {
  final direction = arrow.tip - origin;
  if (direction.distance < 1e-6) return;
  final color = axisColor(arrow.axis).withValues(alpha: alpha);
  final unit = direction / direction.distance;
  final side = Offset(-unit.dy, unit.dx);
  final head = _arrowHeadPixels / zoom;
  final base = arrow.tip - unit * head;
  final width = (lit ? 3.5 : 2) / zoom;
  final tip = Path()
    ..moveTo(arrow.tip.dx, arrow.tip.dy)
    ..lineTo(base.dx + side.dx * head * 0.4, base.dy + side.dy * head * 0.4)
    ..lineTo(base.dx - side.dx * head * 0.4, base.dy - side.dy * head * 0.4)
    ..close();
  final shift = kOverlayShadowOffset / zoom;
  final shadow = overlayShadowPaint(zoom, strength: alpha * 0.6);
  canvas.drawLine(
    origin + shift,
    base + shift,
    overlayShadowPaint(zoom, strength: alpha * 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width,
  );
  canvas.drawPath(tip.shift(shift), shadow);
  canvas.drawLine(
    origin,
    base,
    gradientPaint(origin, base, color.withValues(alpha: alpha * 0.4), color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width,
  );
  canvas.drawPath(
    tip,
    gradientPaint(arrow.tip, base, color, color.withValues(alpha: alpha * 0.6)),
  );
  _paintLetter(canvas, arrow, unit, color, zoom);
}

void _paintLetter(
  Canvas canvas,
  GizmoArrow arrow,
  Offset unit,
  Color color,
  double zoom,
) {
  final letter = TextPainter(
    text: TextSpan(
      text: arrow.axis.name.toUpperCase(),
      style: overlayTextStyle(
        color: color,
        fontSize: 11 / zoom,
        fontWeight: FontWeight.w700,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final spot = arrow.tip + unit * (9 / zoom);
  letter.paint(canvas, spot - Offset(letter.width / 2, letter.height / 2));
}
