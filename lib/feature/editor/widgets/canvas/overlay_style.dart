// Dart imports:
import 'dart:ui' hide Gradient, TextStyle;
import 'dart:ui' as ui show Gradient;

// Flutter imports:
import 'package:flutter/painting.dart';

const String kOverlayFontFamily = 'Trebuchet MS';
const List<String> kOverlayFontFallback = [
  'Trebuchet',
  'Segoe UI',
  'Helvetica Neue',
  'Arial',
  'Liberation Sans',
  'DejaVu Sans',
  'sans-serif',
];

const double kOverlayRadius = 3;
const BorderRadius kOverlayBorderRadius = BorderRadius.all(
  Radius.circular(kOverlayRadius),
);

const Color kOverlayFaceLight = Color(0xF2394049);
const Color kOverlayFaceDark = Color(0xF21E2227);
const Color kOverlayEdgeColor = Color(0xFF6B7280);
const Color kOverlayLabelColor = Color(0xFFE5E7EB);

const double kOverlayShadowBlur = 3;
const double kOverlayShadowAlpha = 0.45;
const Offset kOverlayShadowOffset = Offset(0, 2);

const LinearGradient kOverlayGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [kOverlayFaceLight, kOverlayFaceDark],
);

const List<BoxShadow> kOverlayShadows = [
  BoxShadow(
    color: Color(0x73000000),
    blurRadius: kOverlayShadowBlur * 2,
    offset: kOverlayShadowOffset,
  ),
];

/// Text for everything drawn over the canvas, in the overlay font.
TextStyle overlayTextStyle({
  required Color color,
  required double fontSize,
  FontWeight fontWeight = FontWeight.w600,
}) => TextStyle(
  color: color,
  fontSize: fontSize,
  fontWeight: fontWeight,
  fontFamily: kOverlayFontFamily,
  fontFamilyFallback: kOverlayFontFallback,
);

/// A fill that fades from [start] at [from] to [end] at [to].
Paint gradientPaint(Offset from, Offset to, Color start, Color end) =>
    Paint()..shader = ui.Gradient.linear(from, to, [start, end]);

/// The gradient fill of overlay panels, light at [from] and dark at [to].
Paint overlayFacePaint(Offset from, Offset to) =>
    gradientPaint(from, to, kOverlayFaceLight, kOverlayFaceDark);

/// A soft dark paint for a shadow. Draw the shape shifted by
/// [kOverlayShadowOffset] with it. [scale] is how much the canvas is zoomed,
/// so the blur keeps the same size on screen; [strength] fades it.
Paint overlayShadowPaint(double scale, {double strength = 1}) => Paint()
  ..color = Color.fromRGBO(0, 0, 0, kOverlayShadowAlpha * strength)
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, kOverlayShadowBlur / scale);
