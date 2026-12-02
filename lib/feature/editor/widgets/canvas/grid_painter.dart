// Dart imports:
import 'dart:ui';

const Color kGridMajorColor = Color(0x44808080);
const Color kGridMinorColor = Color(0x1A808080);

/// Paints the flat drawing grid: a line every 10 units, and every unit once
/// the view is zoomed in far enough.
void paintFlatGrid(Canvas canvas, Rect box, double zoom) {
  final fine = zoom >= 10;
  final line = Paint()..strokeWidth = 1 / zoom;
  for (var column = 0; column <= box.width; column++) {
    final major = column % 10 == 0;
    if (!major && !fine) continue;
    line.color = major ? kGridMajorColor : kGridMinorColor;
    canvas.drawLine(
      Offset(column.toDouble(), 0),
      Offset(column.toDouble(), box.height),
      line,
    );
  }
  for (var row = 0; row <= box.height; row++) {
    final major = row % 10 == 0;
    if (!major && !fine) continue;
    line.color = major ? kGridMajorColor : kGridMinorColor;
    canvas.drawLine(
      Offset(0, row.toDouble()),
      Offset(box.width, row.toDouble()),
      line,
    );
  }
}
