// Dart imports:
import 'dart:ui';

// Project imports:
import '../../../../../domain/models/model3d/points.dart';
import '../../../../../domain/models/model3d/view_angle.dart';
import '../../../../../domain/models/model3d/world_axis.dart';
import '../../../../../domain/models/shapes/shape.dart';
import '../../../../../domain/services/projection/model/exports.dart';
import '../../../../../domain/services/projection/parts/exports.dart';
import '../../../../../domain/services/projection/transforms/exports.dart';
import '../../../bloc/editor_bloc.dart';
import '../../drawing/operations/exports.dart';

/// The middle of the selection as a point in 3D space, and how each axis of
/// it points through a camera. The gizmo and the orbit hang on this point,
/// so they stay on the object instead of following its flat outline.
class LiveFrame {
  const LiveFrame._(this._pivot, this._part, this.centre, this.placed);

  static const ViewAngle _rest = ViewAngle(name: '');

  final Point3 _pivot;
  final PartTransform _part;
  final Point3 centre;
  final Point3 placed;

  /// The frame of the selection, or of every visible shape with [wholeLayer].
  static LiveFrame? of(EditorState state, {bool wholeLayer = false}) {
    final model = state.layer.model;
    final shapes = state.layer.shapes;
    if (model == null) return null;
    final indices = wholeLayer
        ? [
            for (var index = 0; index < shapes.length; index++)
              if (shapes[index].visible) index,
          ]
        : state.validSelectedIndices;
    if (indices.isEmpty) return null;
    final chosen = [for (final index in indices) shapes[index]];
    final primary = wholeLayer ? chosen.first : state.selectedShape;
    final part = _partOf(state, primary ?? chosen.first);
    final centre = averageCentre(chosen);
    return LiveFrame._(model.pivot, part, centre, part.apply(centre));
  }

  /// The middle of [shapes] in object space.
  static Point3 averageCentre(List<Shape> shapes) {
    var across = 0.0;
    var down = 0.0;
    var depth = 0.0;
    for (final shape in shapes) {
      final middle = shape.bounds.center;
      across += middle.dx;
      down += middle.dy;
      depth += shape.z;
    }
    return Point3(
      across / shapes.length,
      down / shapes.length,
      depth / shapes.length,
    );
  }

  static PartTransform _partOf(EditorState state, Shape shape) {
    final model = state.layer.model;
    final id = shape.groupId;
    if (model == null || id == null) return PartTransform.none;
    final members = [
      for (final other in state.layer.shapes)
        if (other.visible && other.groupId == id) other,
    ];
    return PartTransform.forPart(
      id,
      model,
      _rest,
      bounds: members.isEmpty ? null : boundsOfShapes(members),
    );
  }

  /// The camera seeing the selection's own part.
  ViewTransform viewFor(ViewAngle camera) =>
      ViewTransform(camera, _pivot, part: _part);

  /// Where the middle of the selection is on the drawing.
  Offset anchorOn(ViewAngle camera) =>
      ViewTransform(camera, _pivot).flat(placed);

  /// Where an object axis points in camera space; depth is negative when it
  /// points at the viewer.
  Point3 direction(ViewAngle camera, WorldAxis axis) =>
      viewFor(camera).turn(axis.unit);

  /// How far the drawing moves for one unit along [axis].
  Offset perUnit(ViewAngle camera, WorldAxis axis) {
    final turned = direction(camera, axis);
    return Offset(turned.dx, turned.dy) * camera.scale;
  }
}
