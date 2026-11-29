// Flutter imports:
import 'package:flutter/material.dart';

// Project imports:
import '../../../../../domain/models/model3d/view_angle.dart';
import '../../../../../domain/models/model3d/view_side.dart';
import '../../../../../domain/services/projection/camera/camera_angles.dart';
import 'view_cube_geometry.dart';
import 'view_cube_painter.dart';

/// A cube that mirrors the live camera. Click a face, edge or corner to
/// swing the camera to look from there; drag it to orbit.
class ViewCube extends StatefulWidget {
  const ViewCube({
    super.key,
    required this.camera,
    required this.labels,
    required this.onTurn,
    required this.onOrbit,
  });

  static const double size = 88;

  final ViewAngle camera;
  final Map<ViewSide, String> labels;
  final void Function(double yaw, double pitch) onTurn;
  final ValueChanged<Offset> onOrbit;

  @override
  State<ViewCube> createState() => _ViewCubeState();
}

class _ViewCubeState extends State<ViewCube>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turning = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  CubeCell? _hover;
  double _fromYaw = 0;
  double _toYaw = 0;
  double _fromPitch = 0;
  double _toPitch = 0;

  ViewCubeGeometry get _geometry =>
      ViewCubeGeometry(widget.camera, const Size.square(ViewCube.size));

  @override
  void initState() {
    super.initState();
    _turning.addListener(_step);
  }

  @override
  void dispose() {
    _turning.dispose();
    super.dispose();
  }

  void _step() {
    final progress = Curves.easeOutCubic.transform(_turning.value);
    widget.onTurn(
      _fromYaw + (_toYaw - _fromYaw) * progress,
      _fromPitch + (_toPitch - _fromPitch) * progress,
    );
  }

  void _swingTo(CubeCell cell) {
    final target = anglesOfEye(_geometry.lookFrom(cell));
    _fromYaw = widget.camera.yaw;
    _fromPitch = widget.camera.pitch;
    _toYaw = nearestYaw(_fromYaw, target.yaw);
    _toPitch = target.pitch;
    _turning.forward(from: 0);
  }

  void _hoverOver(CubeCell? cell) {
    if (cell != _hover) setState(() => _hover = cell);
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onHover: (event) => _hoverOver(_geometry.cellAt(event.localPosition)),
    onExit: (_) => _hoverOver(null),
    child: GestureDetector(
      onTapUp: (details) {
        final cell = _geometry.cellAt(details.localPosition);
        if (cell != null) _swingTo(cell);
      },
      onPanStart: (_) => _turning.stop(),
      onPanUpdate: (details) => widget.onOrbit(details.delta),
      child: CustomPaint(
        size: const Size.square(ViewCube.size),
        painter: ViewCubePainter(
          camera: widget.camera,
          labels: widget.labels,
          hover: _hover,
        ),
      ),
    ),
  );
}
