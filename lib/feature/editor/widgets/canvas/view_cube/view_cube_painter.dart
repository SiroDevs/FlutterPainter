// Dart imports:
import 'dart:ui' hide Gradient, TextStyle;

// Flutter imports:
import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart';

// Project imports:
import '../../../../../core/theme/theme_colors.dart';
import '../../../../../domain/models/model3d/view_angle.dart';
import '../../../../../domain/models/model3d/view_side.dart';
import '../overlay_style.dart';
import '../rounded_polygon.dart';
import '../stroke_paint.dart';
import 'view_cube_geometry.dart';

const double _labelFacing = 0.55;
const double _labelPixels = 10;

/// Draws the view cube: the faces that look at the viewer with a soft shadow
/// under them, a faint grid that shows the edge and corner spots, the spot
/// under the pointer, and labels.
class ViewCubePainter extends CustomPainter {
  ViewCubePainter({required this.camera, required this.labels, this.hover});

  final ViewAngle camera;
  final Map<ViewSide, String> labels;
  final CubeCell? hover;

  @override
  void paint(Canvas canvas, Size size) {
    final geometry = ViewCubeGeometry(camera, size);
    final visible = [
      for (final side in ViewSide.values)
        if (geometry.isVisible(side)) side,
    ];
    final outlines = {
      for (final side in visible) side: _outline(geometry.faceQuad(side)),
    };
    _paintShadow(canvas, outlines.values);
    for (final side in visible) {
      _paintFace(canvas, geometry, side, outlines[side]!);
    }
    final cell = hover;
    if (cell != null && geometry.isVisible(cell.side)) {
      canvas.drawPath(
        _outline(geometry.cellQuad(cell)),
        Paint()..color = ThemeColors.selection.withValues(alpha: 0.6),
      );
    }
    for (final side in visible) {
      if (geometry.facing(side) >= _labelFacing) {
        _paintLabel(canvas, geometry, side);
      }
    }
  }

  Path _outline(List<Offset> corners) =>
      roundedPolygon(corners, kOverlayRadius);

  // One shadow for the whole cube, so faces never shade each other.
  void _paintShadow(Canvas canvas, Iterable<Path> outlines) {
    final silhouette = outlines.reduce(
      (merged, next) => Path.combine(PathOperation.union, merged, next),
    );
    canvas.drawPath(
      silhouette.shift(kOverlayShadowOffset),
      overlayShadowPaint(1),
    );
  }

  void _paintFace(
    Canvas canvas,
    ViewCubeGeometry geometry,
    ViewSide side,
    Path outline,
  ) {
    final corners = geometry.faceQuad(side);
    canvas.drawPath(outline, overlayFacePaint(corners[0], corners[2]));
    final middle = _outline(
      geometry.cellQuad((side: side, across: 0, down: 0)),
    );
    canvas.drawPath(
      middle,
      strokePaint(kOverlayEdgeColor.withValues(alpha: 0.35), 1),
    );
    canvas.drawPath(outline, strokePaint(kOverlayEdgeColor, 1));
  }

  void _paintLabel(Canvas canvas, ViewCubeGeometry geometry, ViewSide side) {
    final text = labels[side];
    if (text == null) return;
    final label = TextPainter(
      text: TextSpan(
        text: text,
        style: overlayTextStyle(
          color: kOverlayLabelColor,
          fontSize: _labelPixels,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final middle = geometry.project(side.eye);
    label.paint(canvas, middle - Offset(label.width / 2, label.height / 2));
  }

  @override
  bool shouldRepaint(ViewCubePainter old) =>
      old.camera != camera || old.hover != hover || old.labels != labels;
}
