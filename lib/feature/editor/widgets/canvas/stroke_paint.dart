// Dart imports:
import 'dart:ui';

/// A paint that outlines shapes with a line of [width] in [color].
Paint strokePaint(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..color = color;
