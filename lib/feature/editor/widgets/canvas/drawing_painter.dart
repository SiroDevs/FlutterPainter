// Dart imports:
import 'dart:ui';

// Flutter imports:
import 'package:flutter/rendering.dart';

// Project imports:
import '../../../../common/constants/palette_constants.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../domain/models/drawing/reference_image.dart';
import '../../../../domain/models/editor/tool.dart';
import '../../../../domain/services/geometry/geometry_utils.dart';
import '../../../../domain/services/geometry/image_geometry.dart';
import '../../bloc/editor_bloc.dart';
import '../../logic/drawing/operations/exports.dart';
import '../../logic/interaction/selection/exports.dart';
import '../../models/gesture_state.dart';
import 'grid_painter.dart';
import 'live_gizmo_painter.dart';
import 'live_scene_painter.dart';
import 'preview_shapes.dart';
import 'shape_painter.dart';

/// Paints the workspace: canvas box, grid, every visible layer (its picture
/// first, then its shapes), the shape being drawn, and the selection handles.
class DrawingPainter extends CustomPainter {
  DrawingPainter(this.state);

  final EditorState state;

  @override
  void paint(Canvas canvas, Size size) {
    final v = state.view;
    canvas.drawRect(Offset.zero & size, Paint()..color = ThemeColors.workspace);
    canvas.save();
    canvas.translate(v.pan.dx, v.pan.dy);
    canvas.scale(v.zoom);

    final d = state.drawing;
    final box = Rect.fromLTWH(0, 0, d.width, d.height);
    final bg = kCanvasBackgrounds[v.background % kCanvasBackgrounds.length];
    final live = state.liveMode;
    canvas.drawRect(
      live ? _visibleArea(size) : box,
      Paint()..color = Color(bg),
    );
    if (live) {
      paintLiveScene(canvas, state);
    } else if (v.grid) {
      paintFlatGrid(canvas, box, v.zoom);
    }

    final paint = Paint()..isAntiAlias = true;
    for (var index = 0; index < d.layers.length; index++) {
      final layer = d.layers[index];
      if (!layer.visible || hiddenByPreview(state, index)) continue;
      _image(canvas, layer.image);
      for (final shape in shapesToPaint(state, index)) {
        if (!shape.visible) continue;
        paintShape(canvas, shape, paint);
      }
    }
    paintWorkLayer(canvas, state, paint);
    paintComparison(canvas, state, paint);
    for (final shape in state.quickCodePreviews) {
      paintShape(canvas, shape, paint);
    }
    _draft(canvas, paint);

    if (!live) {
      canvas.drawRect(
        box,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1 / v.zoom
          ..color = ThemeColors.canvasEdge,
      );
    }
    if (state.previewAngle == null) {
      _selection(canvas);
      _imageSelection(canvas);
      _marquee(canvas);
    } else {
      paintLiveSelection(canvas, state, ThemeColors.selection);
      paintLiveGizmo(canvas, state);
    }
    canvas.restore();
  }

  // In the live 3D view the backdrop fills the window, like a CAD viewport.
  Rect _visibleArea(Size size) => Rect.fromLTWH(
    -state.view.pan.dx / state.view.zoom,
    -state.view.pan.dy / state.view.zoom,
    size.width / state.view.zoom,
    size.height / state.view.zoom,
  );

  /// A layer's picture sits under that layer's shapes. It may extend past the
  /// canvas box, so a large photo can be traced a piece at a time.
  void _image(Canvas canvas, ReferenceImage? r) {
    if (r == null || !r.visible) return;
    final pixels = state.images[r.id];
    if (pixels == null) return;
    canvas.save();
    canvas.translate(r.x, r.y);
    canvas.scale(r.scaleX, r.scaleY);
    canvas.drawImage(
      pixels,
      Offset.zero,
      Paint()
        ..filterQuality = FilterQuality.high
        ..color = Color.fromARGB((r.opacity * 255).round(), 255, 255, 255),
    );
    canvas.restore();
  }

  void _draft(Canvas canvas, Paint paint) {
    final d = state.draft;
    if (d == null) return;
    if (state.tool != Tool.polygon) {
      paintShape(canvas, d, paint);
      return;
    }
    // Polygons are previewed as an open outline until they are closed.
    final hover = state.hover;
    final pts = [...d.points, if (hover != null) hover];
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 / state.view.zoom
      ..color = ThemeColors.selection;
    canvas.drawPoints(PointMode.polygon, pts, line);
    final dot = 3 / state.view.zoom;
    for (var i = 0; i < d.points.length; i++) {
      canvas.drawCircle(d.points[i], i == 0 ? dot * 1.6 : dot, line);
    }
  }

  void _selection(Canvas canvas) {
    final indices = state.validSelectedIndices;
    final bounds = state.selectedBounds;
    if (indices.isEmpty || bounds == null) return;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 / state.view.zoom
      ..color = ThemeColors.selection;
    for (final index in indices) {
      final shape = state.layer.shapes[index];
      if (shape.rotation != 0 && !shape.usesVertices) {
        final corners = handlePoints(shape);
        canvas.drawPoints(PointMode.polygon, [...corners, corners.first], line);
      } else {
        canvas.drawRect(shape.bounds, line);
      }
    }
    if (indices.length > 1) canvas.drawRect(bounds, line);
    final h = 4 / state.view.zoom;
    final fill = Paint()..color = const Color(0xFFFFFFFF);
    final handles = indices.length == 1
        ? handlePoints(state.layer.shapes[indices.single])
        : boundsHandlePoints(bounds);
    for (final point in handles) {
      final r = Rect.fromCenter(center: point, width: 2 * h, height: 2 * h);
      canvas.drawRect(r, fill);
      canvas.drawRect(r, line);
    }

    final rotate = SelectionTransformLogic.rotationHandle(
      bounds,
      state.view.zoom,
    );
    canvas.drawLine(Offset(bounds.center.dx, bounds.top), rotate, line);
    canvas.drawCircle(rotate, 5 / state.view.zoom, fill);
    canvas.drawCircle(rotate, 5 / state.view.zoom, line);
  }

  void _marquee(Canvas canvas) {
    if (state.gesture.mode != GestureMode.marquee) return;
    final area = state.gesture.startBounds;
    canvas.drawRect(
      area,
      Paint()
        ..color = ThemeColors.selection.withOpacity(0.16)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(
      area,
      Paint()
        ..color = ThemeColors.selection
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1 / state.view.zoom,
    );
  }

  /// The outline and eight resize handles of the selected picture (corners
  /// keep proportions, edges stretch one side).
  void _imageSelection(Canvas canvas) {
    final box = state.imageBounds;
    if (box == null || !state.showImageHandles) return;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 / state.view.zoom
      ..color = ThemeColors.selection;
    canvas.drawRect(box, line);
    final h = 4 / state.view.zoom;
    final fill = Paint()..color = const Color(0xFFFFFFFF);
    for (final p in imageHandlePoints(box)) {
      final r = Rect.fromCenter(center: p, width: 2 * h, height: 2 * h);
      canvas.drawRect(r, fill);
      canvas.drawRect(r, line);
    }
  }

  @override
  bool shouldRepaint(DrawingPainter old) => !identical(old.state, state);
}
