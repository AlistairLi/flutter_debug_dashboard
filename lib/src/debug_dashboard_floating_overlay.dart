import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'debug_floating_metric.dart';

/// Floating metric window display mode.
/// 悬浮数据窗展示模式。
enum DebugDashboardFloatingMode {
  /// Small floating summary.
  /// 小型悬浮摘要。
  compact,

  /// Expanded metric panel.
  /// 展开数据面板。
  expanded,
}

/// Controls the debug floating metric window.
/// 控制调试实时数据悬浮窗。
class DebugDashboardFloatingOverlayController {
  DebugDashboardFloatingOverlayController._();

  static OverlayEntry? _entry;

  static ValueListenable<List<DebugFloatingMetric>> get _metrics =>
      DebugDashboardFloatingMetrics.metrics;

  /// Whether the floating window is visible.
  /// 悬浮窗是否可见。
  static final ValueNotifier<bool> visibility = ValueNotifier<bool>(false);

  /// Current floating window mode.
  /// 当前悬浮窗展示模式。
  static final ValueNotifier<DebugDashboardFloatingMode> mode =
      ValueNotifier<DebugDashboardFloatingMode>(
        DebugDashboardFloatingMode.compact,
      );

  /// Whether an overlay entry exists.
  /// 是否已存在悬浮窗入口。
  static bool get isShowing => _entry != null;

  /// Shows the floating window in compact mode.
  /// 以紧凑态显示悬浮窗。
  static void show(BuildContext context, {List<DebugFloatingMetric>? metrics}) {
    showCompact(context, metrics: metrics);
  }

  /// Shows the compact floating window.
  /// 显示紧凑悬浮窗。
  static void showCompact(
    BuildContext? context, {
    List<DebugFloatingMetric>? metrics,
  }) {
    _ensureEntry(context, metrics: metrics);
    if (_entry == null) {
      return;
    }
    mode.value = DebugDashboardFloatingMode.compact;
    visibility.value = true;
  }

  /// Shows the expanded floating window.
  /// 显示展开悬浮窗。
  static void showExpanded(
    BuildContext context, {
    List<DebugFloatingMetric>? metrics,
  }) {
    _ensureEntry(context, metrics: metrics);
    if (_entry == null) {
      return;
    }
    mode.value = DebugDashboardFloatingMode.expanded;
    visibility.value = true;
  }

  /// Updates metrics used by the current floating window.
  /// 更新当前悬浮窗使用的数据项。
  static void updateMetrics(List<DebugFloatingMetric> metrics) {
    DebugDashboardFloatingMetrics.replaceAll(metrics);
  }

  static void _ensureEntry(
    BuildContext? context, {
    List<DebugFloatingMetric>? metrics,
  }) {
    if (metrics != null) {
      updateMetrics(metrics);
    }
    if (_entry != null || context == null) {
      return;
    }
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return;
    }

    _entry = OverlayEntry(
      builder: (_) {
        return Positioned.fill(
          child: ValueListenableBuilder<DebugDashboardFloatingMode>(
            valueListenable: mode,
            builder: (context, currentMode, _) {
              if (currentMode == DebugDashboardFloatingMode.compact) {
                return Material(
                  type: MaterialType.transparency,
                  child: _CompactDebugMetricsOverlay(
                    metricsListenable: _metrics,
                    onTap: () => showExpanded(context),
                  ),
                );
              }

              return Material(
                color: Colors.black.withValues(alpha: 0.35),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => showCompact(context),
                  child: SafeArea(
                    child: Center(
                      child: GestureDetector(
                        onTap: () {},
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: _ExpandedDebugMetricsOverlay(
                            metricsListenable: _metrics,
                            onBackToFloating: () => showCompact(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
    overlay.insert(_entry!);
    visibility.value = true;
  }

  /// Hides the floating window.
  /// 隐藏悬浮窗。
  static void hide() {
    _entry?.remove();
    _entry = null;
    mode.value = DebugDashboardFloatingMode.compact;
    visibility.value = false;
  }
}

class _CompactDebugMetricsOverlay extends StatelessWidget {
  const _CompactDebugMetricsOverlay({
    required this.metricsListenable,
    required this.onTap,
  });

  final ValueListenable<List<DebugFloatingMetric>> metricsListenable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(top: 46),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            constraints: const BoxConstraints(maxWidth: 420),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: DefaultTextStyle(
              style: const TextStyle(
                fontSize: 11,
                height: 1.1,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
              child: ValueListenableBuilder<List<DebugFloatingMetric>>(
                valueListenable: metricsListenable,
                builder: (context, metrics, _) {
                  final compactMetrics = metrics
                      .where((metric) => metric.compact)
                      .toList();
                  if (compactMetrics.isEmpty) {
                    return const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.monitor_heart, size: 16),
                        SizedBox(width: 8),
                        Text('No metrics'),
                        SizedBox(width: 8),
                        Icon(Icons.open_in_full, size: 16, color: Colors.white),
                      ],
                    );
                  }
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (
                        var index = 0;
                        index < compactMetrics.length;
                        index++
                      ) ...<Widget>[
                        if (index > 0) const SizedBox(width: 10),
                        _CompactMetricText(metric: compactMetrics[index]),
                      ],
                      const SizedBox(width: 10),
                      const Icon(
                        Icons.open_in_full,
                        size: 16,
                        color: Colors.white,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactMetricText extends StatelessWidget {
  const _CompactMetricText({required this.metric});

  final DebugFloatingMetric metric;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Object?>(
      valueListenable: metric.valueListenable,
      builder: (context, value, _) {
        return Text('${metric.title}:${metric.format(value)}');
      },
    );
  }
}

class _ExpandedDebugMetricsOverlay extends StatelessWidget {
  const _ExpandedDebugMetricsOverlay({
    required this.metricsListenable,
    required this.onBackToFloating,
  });

  final ValueListenable<List<DebugFloatingMetric>> metricsListenable;
  final VoidCallback onBackToFloating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.monitor_heart_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Floating Metrics',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Back to floating',
                  onPressed: onBackToFloating,
                  icon: const Icon(Icons.close_fullscreen),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<List<DebugFloatingMetric>>(
              valueListenable: metricsListenable,
              builder: (context, metrics, _) {
                if (metrics.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('No metrics'),
                  );
                }
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 420),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: metrics.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      return _ExpandedMetricTile(metric: metrics[index]);
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandedMetricTile extends StatelessWidget {
  const _ExpandedMetricTile({required this.metric});

  final DebugFloatingMetric metric;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = metric.color ?? theme.colorScheme.primary;
    return ValueListenableBuilder<Object?>(
      valueListenable: metric.valueListenable,
      builder: (context, value, _) {
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            metric.icon ?? Icons.monitor_heart_outlined,
            color: color,
          ),
          title: Text(metric.title),
          trailing: Text(
            metric.format(value),
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      },
    );
  }
}
