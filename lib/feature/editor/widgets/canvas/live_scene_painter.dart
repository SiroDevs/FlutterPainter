// Dart imports:
import 'dart:math' as math;
import 'dart:ui';

// Project imports:
import '../../../../core/theme/theme_colors.dart';
import '../../../../domain/models/model3d/points.dart';
import '../../../../domain/models/model3d/world_axis.dart';
import '../../../../domain/services/projection/transforms/exports.dart';
import '../../bloc/editor_bloc.dart';
import '../../logic/drawing/operations/exports.dart';
import 'gizmo_colors.dart';
import 'grid_painter.dart';
import 'stroke_paint.dart';

const double _cell = 10;
const int _majorEvery = 5;
const double _axisAlpha = 0.75;

/// Paints the 3D reference of the live view: a ground grid, the three world
/// axes through the turning point, and the drawing sheet, all seen through
/// the live camera.
void paintLiveScene(Canvas canvas, EditorState state) {
  final camera = state.camera;
  final model = state.layer.model;
  if (camera == null || model == null) return;
  final view = ViewTransform(camera, model.pivot);
  final zoom = state.view.zoom;
  final drawing = state.drawing;
  final extent =
      (math.max(drawing.width, drawing.height) / 2 / _cell).ceil() * _cell;
  if (state.view.grid) _paintGround(canvas, view, model.pivot, extent, zoom);
  _paintAxes(canvas, view, model.pivot, extent, drawing.height, zoom);
  _paintSheet(canvas, view, drawing.width, drawing.height, zoom);
}

void _paintGround(
  Canvas canvas,
  ViewTransform view,
  Point3 pivot,
  double extent,
  double zoom,
) {
  final minor = Path();
  final major = Path();
  final steps = (extent / _cell).round();
  for (var step = -steps; step <= steps; step++) {
    if (step == 0) continue;
    final target = step % _majorEvery == 0 ? major : minor;
    final offset = step * _cell;
    _line(
      target,
      view,
      Point3(pivot.dx + offset, pivot.dy, -extent),
      Point3(pivot.dx + offset, pivot.dy, extent),
    );
    _line(
      target,
      view,
      Point3(pivot.dx - extent, pivot.dy, offset),
      Point3(pivot.dx + extent, pivot.dy, offset),
    );
  }
  canvas.drawPath(minor, strokePaint(kGridMinorColor, 1 / zoom));
  canvas.drawPath(major, strokePaint(kGridMajorColor, 1 / zoom));
}

void _paintAxes(
  Canvas canvas,
  ViewTransform view,
  Point3 pivot,
  double extent,
  double height,
  double zoom,
) {
  final ends = {
    WorldAxis.x: [
      Point3(pivot.dx - extent, pivot.dy, 0),
      Point3(pivot.dx + extent, pivot.dy, 0),
    ],
    WorldAxis.y: [
      Point3(pivot.dx, pivot.dy, 0),
      Point3(pivot.dx, pivot.dy - height, 0),
    ],
    WorldAxis.z: [
      Point3(pivot.dx, pivot.dy, -extent),
      Point3(pivot.dx, pivot.dy, extent),
    ],
  };
  for (final entry in ends.entries) {
    final path = Path();
    _line(path, view, entry.value.first, entry.value.last);
    final color = axisColor(entry.key).withValues(alpha: _axisAlpha);
    canvas.drawPath(path, strokePaint(color, 1.5 / zoom));
  }
}

void _paintSheet(
  Canvas canvas,
  ViewTransform view,
  double width,
  double height,
  double zoom,
) {
  final corners = [
    for (final (across, down) in [
      (0.0, 0.0),
      (width, 0.0),
      (width, height),
      (0.0, height),
    ])
      view.flat(Point3(across, down, 0)),
  ];
  canvas.drawPath(
    Path()..addPolygon(corners, true),
    strokePaint(ThemeColors.canvasEdge, 1 / zoom),
  );
}

void _line(Path path, ViewTransform view, Point3 from, Point3 to) {
  final start = view.flat(from);
  final end = view.flat(to);
  path
    ..moveTo(start.dx, start.dy)
    ..lineTo(end.dx, end.dy);
}
