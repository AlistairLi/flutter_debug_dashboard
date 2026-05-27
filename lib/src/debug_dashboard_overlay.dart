import 'package:flutter/material.dart';

import 'debug_dashboard.dart';
import 'debug_dashboard_controller.dart';
import 'ui/debug_dashboard_page.dart';

/// Controls the floating dashboard entry button.
/// 控制 dashboard 悬浮入口按钮。
class DebugDashboardOverlay {
  DebugDashboardOverlay._();

  static OverlayEntry? _entry;
  static DebugDashboardController? _controller;

  /// Whether the floating dashboard entry is currently visible.
  /// 悬浮 dashboard 入口当前是否可见。
  static bool get isShowing => _entry != null;

  /// Shows the floating dashboard entry in the nearest overlay.
  /// 在最近的 Overlay 中显示 dashboard 悬浮入口。
  static void show(
    BuildContext context, {
    DebugDashboardController? controller,
  }) {
    final effectiveController = controller ?? DebugDashboard.instance;
    if (!effectiveController.visibleEnabled || _entry != null) {
      return;
    }
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return;
    }
    _entry = OverlayEntry(
      builder: (context) =>
          _DebugOverlayButton(controller: effectiveController),
    );
    _controller = effectiveController;
    _controller?.addListener(_handleControllerChanged);
    overlay.insert(_entry!);
  }

  /// Hides the floating dashboard entry if it is visible.
  /// 如果悬浮入口可见，则隐藏它。
  static void hide() {
    _controller?.removeListener(_handleControllerChanged);
    _controller = null;
    _entry?.remove();
    _entry = null;
  }

  static void _handleControllerChanged() {
    if (_controller?.visibleEnabled == false) {
      hide();
    }
  }
}

/// Floating button that opens [DebugDashboardPage].
/// 用于打开 [DebugDashboardPage] 的悬浮按钮。
class _DebugOverlayButton extends StatefulWidget {
  const _DebugOverlayButton({required this.controller});

  final DebugDashboardController controller;

  @override
  State<_DebugOverlayButton> createState() => _DebugOverlayButtonState();
}

/// State for the floating dashboard button.
/// 悬浮 dashboard 按钮的状态。
class _DebugOverlayButtonState extends State<_DebugOverlayButton> {
  Offset _offset = const Offset(16, 120);

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: _offset.dx,
      top: _offset.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() => _offset += details.delta);
        },
        child: FloatingActionButton.small(
          heroTag: 'flutter_debug_dashboard_overlay',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    DebugDashboardPage(controller: widget.controller),
              ),
            );
          },
          child: const Icon(Icons.bug_report),
        ),
      ),
    );
  }
}
