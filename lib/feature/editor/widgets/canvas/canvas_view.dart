// Flutter imports:
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:flutter_bloc/flutter_bloc.dart';

// Project imports:
import '../../../../core/utils/color_preview.dart';
import '../../../../domain/models/editor/app_settings.dart';
import '../../../../domain/models/editor/tool.dart';
import '../../../quick_code/quick_code_request.dart';
import '../../../settings/cubit/settings_cubit.dart';
import '../../bloc/editor_bloc.dart';
import 'canvas_context_menu.dart';
import 'canvas_quick_code.dart';
import 'drawing_painter.dart';
import 'view_cube/live_view_overlay.dart';

class CanvasView extends StatefulWidget {
  const CanvasView({
    super.key,
    required this.focus,
    required this.onQuickCodeRequested,
  });

  final FocusNode focus;
  final ValueChanged<QuickCodeRequest> onQuickCodeRequested;

  @override
  State<CanvasView> createState() => _CanvasViewState();
}

class _CanvasViewState extends State<CanvasView> {
  bool _panning = false;
  bool _orbiting = false;
  bool _ignoreRelease = false;
  Size? _reportedSize;
  double _lastScale = 1;

  EditorBloc get _bloc => context.read<EditorBloc>();

  /// Pointer position in screen space -> design units.
  Offset _design(Offset local) {
    final v = _bloc.state.view;
    return (local - v.pan) / v.zoom;
  }

  MouseCursor _cursor(EditorState state) {
    if (state.liveMode) {
      return state.gizmoHover == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.grab;
    }
    return switch (state.tool) {
      Tool.select => SystemMouseCursors.basic,
      Tool.reference => SystemMouseCursors.grab,
      _ => SystemMouseCursors.precise,
    };
  }

  /// Tells the bloc how big the canvas area is (it fits the drawing to it).
  void _reportSize(Size size) {
    if (size == _reportedSize) return;
    _reportedSize = size;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bloc.add(ViewportChanged(size));
    });
  }

  @override
  Widget build(BuildContext context) {
    // The colour-vision preview only changes how the canvas is shown.
    final filter = colorFilterFor(
      context.select<SettingsCubit, ColorPreview>((c) => c.state.colorPreview),
    );
    return LayoutBuilder(
      builder: (context, box) {
        _reportSize(box.biggest);
        return BlocBuilder<EditorBloc, EditorState>(
          builder: (context, state) => Stack(
            children: [
              Positioned.fill(child: _surface(state, filter)),
              const Positioned(top: 12, right: 12, child: LiveViewOverlay()),
            ],
          ),
        );
      },
    );
  }

  Widget _surface(EditorState state, ColorFilter? filter) => MouseRegion(
    cursor: _cursor(state),
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: (_) {
        _panning = false;
        _orbiting = false;
        _ignoreRelease = false;
      },
      onPointerHover: (e) =>
          _bloc.add(PointerHovered(_design(e.localPosition))),
      onPointerSignal: _signal,
      onPointerPanZoomStart: (_) => _lastScale = 1,
      onPointerPanZoomUpdate: _panZoom,
      child: ClipRect(
        child: _filtered(
          filter,
          CustomPaint(painter: DrawingPainter(state), size: Size.infinite),
        ),
      ),
    ),
  );

  Widget _filtered(ColorFilter? filter, Widget child) =>
      filter == null ? child : ColorFiltered(colorFilter: filter, child: child);

  void _down(PointerDownEvent e) {
    widget.focus.requestFocus();
    if ((e.buttons & (kSecondaryButton | kMiddleMouseButton)) != 0) {
      if ((e.buttons & kSecondaryButton) != 0 &&
          CanvasContextMenu.showVertexMenu(
            context,
            _bloc,
            _design(e.localPosition),
            e.position,
          )) {
        _ignoreRelease = true;
        return;
      }
      _orbiting =
          (e.buttons & kMiddleMouseButton) != 0 &&
          _bloc.state.liveMode &&
          HardwareKeyboard.instance.isShiftPressed;
      _panning = !_orbiting;
      return;
    }
    if ((e.buttons & kPrimaryButton) == 0) return;
    if (requestQuickCode(
      state: _bloc.state,
      point: _design(e.localPosition),
      onRequested: widget.onQuickCodeRequested,
    )) {
      _ignoreRelease = true;
      return;
    }
    _bloc.add(
      PointerPressed(
        _design(e.localPosition),
        shift: HardwareKeyboard.instance.isShiftPressed,
        alt: HardwareKeyboard.instance.isAltPressed,
        control:
            HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed,
        timeMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  void _move(PointerMoveEvent e) {
    if (_orbiting) {
      _bloc.add(LiveCameraOrbited(e.delta));
      return;
    }
    if (_panning) {
      _bloc.add(ViewPanned(e.delta));
      return;
    }
    _bloc.add(
      PointerMoved(
        _design(e.localPosition),
        shift: HardwareKeyboard.instance.isShiftPressed,
        pixels: e.delta,
      ),
    );
  }

  void _up(PointerUpEvent e) {
    if (_ignoreRelease) {
      _ignoreRelease = false;
      return;
    }
    if (!_panning && !_orbiting) _bloc.add(const PointerReleased());
    _panning = false;
    _orbiting = false;
  }

  void _panZoom(PointerPanZoomUpdateEvent e) {
    if (e.panDelta != Offset.zero) _bloc.add(ViewPanned(e.panDelta));
    final factor = e.scale / _lastScale;
    _lastScale = e.scale;
    if (factor != 1) _bloc.add(ViewZoomed(factor, e.localPosition));
  }

  void _signal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    final kb = HardwareKeyboard.instance;
    final liveZoom = _bloc.state.liveMode && !kb.isShiftPressed;
    if (kb.isControlPressed || kb.isMetaPressed || liveZoom) {
      _bloc.add(
        ViewZoomed(e.scrollDelta.dy < 0 ? 1.12 : 1 / 1.12, e.localPosition),
      );
    } else {
      // Shift + wheel scrolls sideways.
      final d = kb.isShiftPressed
          ? Offset(-e.scrollDelta.dy, 0)
          : -e.scrollDelta;
      _bloc.add(ViewPanned(d));
    }
  }
}
