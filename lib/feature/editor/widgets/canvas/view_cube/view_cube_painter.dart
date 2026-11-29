// Dart imports:
import 'dart:ui';

// Flutter imports:
import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart';

// Project imports:
import '../../../../../core/theme/theme_colors.dart';
import '../../../../../domain/models/model3d/view_angle.dart';
import '../../../../../domain/models/model3d/view_side.dart';
import '../stroke_paint.dart';
import 'view_cube_geometry.dart';
import 'view_cube_style.dart';

const double _labelFacing = 0.55;
const double _labelPixels = 10;

/// Draws the view cube: the faces that look at the viewer, a faint grid that
/// shows the edge and corner spots, the spot under the pointer, and labels.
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
    for (final side in visible) {
      _paintFace(canvas, geometry, side);
    }
    final cell = hover;
    if (cell != null && geometry.isVisible(cell.side)) {
      canvas.drawPath(
        Path()..addPolygon(geometry.cellQuad(cell), true),
        Paint()..color = ThemeColors.selection.withValues(alpha: 0.6),
      );
    }
    for (final side in visible) {
      if (geometry.facing(side) >= _labelFacing) {
        _paintLabel(canvas, geometry, side);
      }
    }
  }

  void _paintFace(Canvas canvas, ViewCubeGeometry geometry, ViewSide side) {
    final outline = Path()..addPolygon(geometry.faceQuad(side), true);
    canvas.drawPath(outline, Paint()..color = kCubeFaceColor);
    final middle = Path()
      ..addPolygon(geometry.cellQuad((side: side, across: 0, down: 0)), true);
    canvas.drawPath(
      middle,
      strokePaint(kCubeEdgeColor.withValues(alpha: 0.35), 1),
    );
    canvas.drawPath(outline, strokePaint(kCubeEdgeColor, 1));
  }

  void _paintLabel(Canvas canvas, ViewCubeGeometry geometry, ViewSide side) {
    final text = labels[side];
    if (text == null) return;
    final label = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: kCubeLabelColor,
          fontSize: _labelPixels,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final middle = geometry.project(side.eye);
    label.paint(
      canvas,
      middle - Offset(label.width / 2, label.height / 2),
    );
  }

  @override
  bool shouldRepaint(ViewCubePainter old) =>
      old.camera != camera || old.hover != hover || old.labels != labels;
}
