// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:styled_widget/styled_widget.dart';

// Project imports:
import '../../../../../core/utils/l10n_ext.dart';
import '../../../../../domain/models/model3d/view_side.dart';
import '../../../../../domain/services/projection/camera/camera_angles.dart';
import '../../../bloc/editor_bloc.dart';
import '../overlay_style.dart';
import 'view_cube.dart';

/// The navigation widgets over the live 3D view: the view cube, a button for
/// the isometric view and a button that frames the selection.
class LiveViewOverlay extends StatelessWidget {
  const LiveViewOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EditorBloc, EditorState>(
      buildWhen: (before, after) =>
          before.camera != after.camera || before.liveMode != after.liveMode,
      builder: (context, state) {
        final camera = state.camera;
        if (!state.liveMode || camera == null) return const SizedBox.shrink();
        final bloc = context.read<EditorBloc>();
        final texts = context.l10n;
        final isometric = anglesOfEye(kIsometricEye);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ViewCube(
              camera: camera,
              labels: {
                ViewSide.front: texts.model3dViewFront,
                ViewSide.back: texts.model3dViewBack,
                ViewSide.left: texts.model3dViewLeft,
                ViewSide.right: texts.model3dViewRight,
                ViewSide.top: texts.model3dViewTop,
                ViewSide.bottom: texts.model3dViewBottom,
              },
              onTurn: (yaw, pitch) => bloc.add(LiveCameraTurned(yaw, pitch)),
              onOrbit: (pixels) => bloc.add(LiveCameraOrbited(pixels)),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ViewButton(
                  icon: Icons.home_outlined,
                  tooltip: texts.model3dIsometric,
                  onPressed: () => bloc.add(
                    LiveCameraTurned(isometric.yaw, isometric.pitch),
                  ),
                ),
                _ViewButton(
                  icon: Icons.center_focus_strong_outlined,
                  tooltip: texts.model3dFrame,
                  onPressed: () => bloc.add(const LiveFramed()),
                ),
              ],
            ).padding(top: 4),
          ],
        );
      },
    );
  }
}

class _ViewButton extends StatelessWidget {
  const _ViewButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) =>
      Material(
        type: MaterialType.transparency,
        child: IconButton(
          icon: Icon(icon, size: 18),
          tooltip: tooltip,
          onPressed: onPressed,
          visualDensity: VisualDensity.compact,
          style: IconButton.styleFrom(
            shape: const RoundedRectangleBorder(
              borderRadius: kOverlayBorderRadius,
            ),
            foregroundColor: kOverlayLabelColor,
          ),
        ),
      ).decorated(
        gradient: kOverlayGradient,
        borderRadius: kOverlayBorderRadius,
        boxShadow: kOverlayShadows,
      ).padding(horizontal: 2);
}
