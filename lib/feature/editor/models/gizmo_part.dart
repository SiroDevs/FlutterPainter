// Project imports:
import '../../../domain/models/model3d/world_axis.dart';

/// A piece of the live 3D gizmo that the pointer can grab: an arrow that
/// moves along one axis, a square that moves across a plane, or a ring that
/// turns around one axis.
enum GizmoPart {
  moveX,
  moveY,
  moveZ,
  planeXY,
  planeXZ,
  planeYZ,
  spinX,
  spinY,
  spinZ;

  static GizmoPart moveOf(WorldAxis axis) => switch (axis) {
    WorldAxis.x => moveX,
    WorldAxis.y => moveY,
    WorldAxis.z => moveZ,
  };

  static GizmoPart spinOf(WorldAxis axis) => switch (axis) {
    WorldAxis.x => spinX,
    WorldAxis.y => spinY,
    WorldAxis.z => spinZ,
  };

  static GizmoPart planeOf(WorldPlane plane) => switch (plane) {
    WorldPlane.xy => planeXY,
    WorldPlane.xz => planeXZ,
    WorldPlane.yz => planeYZ,
  };

  /// The axis an arrow or ring works on; null for a plane square.
  WorldAxis? get axis => switch (this) {
    moveX || spinX => WorldAxis.x,
    moveY || spinY => WorldAxis.y,
    moveZ || spinZ => WorldAxis.z,
    _ => null,
  };

  /// The plane a square works on; null for an arrow or ring.
  WorldPlane? get plane => switch (this) {
    planeXY => WorldPlane.xy,
    planeXZ => WorldPlane.xz,
    planeYZ => WorldPlane.yz,
    _ => null,
  };
}
