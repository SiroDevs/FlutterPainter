// Dart imports:
import 'dart:ui';

// Project imports:
import '../../../../domain/models/model3d/world_axis.dart';

const Color kAxisXColor = Color(0xFFE5484D);
const Color kAxisYColor = Color(0xFF30A46C);
const Color kAxisZColor = Color(0xFF3E63DD);

/// The colour of an axis everywhere it is shown: gizmo, ground axes, cube.
Color axisColor(WorldAxis axis) => switch (axis) {
  WorldAxis.x => kAxisXColor,
  WorldAxis.y => kAxisYColor,
  WorldAxis.z => kAxisZColor,
};
