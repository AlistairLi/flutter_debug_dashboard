import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A single metric item rendered in the debug floating window.
/// 调试悬浮窗里展示的一项实时数据。
class DebugFloatingMetric {
  /// Creates a floating metric.
  /// 创建悬浮实时数据项。
  const DebugFloatingMetric({
    required this.id,
    required this.title,
    this.valueListenable = const _StaticDebugMetricValue(null),
    this.unit,
    this.icon,
    this.color,
    this.compact = true,
    this.formatter,
  });

  /// Stable metric id.
  /// 稳定的数据 id。
  final String id;

  /// Display title.
  /// 展示标题。
  final String title;

  /// Value source for this metric.
  /// 当前数据项的值来源。
  final ValueListenable<Object?> valueListenable;

  /// Optional unit suffix.
  /// 可选单位后缀。
  final String? unit;

  /// Optional display icon.
  /// 可选展示图标。
  final IconData? icon;

  /// Optional accent color.
  /// 可选强调色。
  final Color? color;

  /// Whether this metric is shown in compact mode.
  /// 是否在紧凑悬浮态展示。
  final bool compact;

  /// Optional formatter for the raw value.
  /// 可选值格式化器。
  final String Function(Object? value)? formatter;

  /// Formats [value] for display.
  /// 格式化展示值。
  String format(Object? value) {
    final formatted = formatter?.call(value) ?? '${value ?? '--'}';
    final suffix = unit;
    if (suffix == null || suffix.isEmpty || formatted == '--') {
      return formatted;
    }
    return '$formatted$suffix';
  }
}

/// Global data source for the debug floating metric window.
/// 调试悬浮窗的全局数据源。
class DebugDashboardFloatingMetrics {
  DebugDashboardFloatingMetrics._();

  static final Map<String, ValueNotifier<Object?>> _values =
      <String, ValueNotifier<Object?>>{};
  static final Map<String, _DebugFloatingMetricConfig> _configs =
      <String, _DebugFloatingMetricConfig>{};

  /// Metrics rendered by the floating window.
  /// 悬浮窗展示的数据项。
  static final ValueNotifier<List<DebugFloatingMetric>> metrics =
      ValueNotifier<List<DebugFloatingMetric>>(const <DebugFloatingMetric>[]);

  /// Adds or updates a floating metric.
  /// 新增或更新一个悬浮窗数据项。
  static void update({
    required String id,
    required String title,
    required Object? value,
    String? unit,
    IconData? icon,
    Color? color,
    bool compact = true,
    String Function(Object? value)? formatter,
  }) {
    final valueListenable = _values.putIfAbsent(
      id,
      () => ValueNotifier<Object?>(value),
    );
    final config = _DebugFloatingMetricConfig(
      id: id,
      title: title,
      unit: unit,
      icon: icon,
      color: color,
      compact: compact,
      formatter: formatter,
    );
    if (_configs[id] != config) {
      _configs[id] = config;
      _publish();
    }
    valueListenable.value = value;
  }

  /// Uses a fixed metric list, kept for callers that already own listenables.
  /// 使用调用方已有的固定数据项列表。
  static void replaceAll(List<DebugFloatingMetric> newMetrics) {
    _configs.clear();
    for (final value in _values.values) {
      value.dispose();
    }
    _values.clear();
    metrics.value = List<DebugFloatingMetric>.unmodifiable(newMetrics);
  }

  /// Removes one metric by id.
  /// 按 id 移除一个数据项。
  static void remove(String id) {
    final value = _values.remove(id);
    value?.dispose();
    if (_configs.remove(id) != null) {
      _publish();
    }
  }

  /// Clears all metrics.
  /// 清空全部数据项。
  static void clear() {
    _configs.clear();
    for (final value in _values.values) {
      value.dispose();
    }
    _values.clear();
    metrics.value = const <DebugFloatingMetric>[];
  }

  static void _publish() {
    metrics.value = List<DebugFloatingMetric>.unmodifiable(
      _configs.values.map((config) {
        return DebugFloatingMetric(
          id: config.id,
          title: config.title,
          valueListenable: _values[config.id]!,
          unit: config.unit,
          icon: config.icon,
          color: config.color,
          compact: config.compact,
          formatter: config.formatter,
        );
      }),
    );
  }
}

class _DebugFloatingMetricConfig {
  const _DebugFloatingMetricConfig({
    required this.id,
    required this.title,
    required this.compact,
    this.unit,
    this.icon,
    this.color,
    this.formatter,
  });

  final String id;
  final String title;
  final String? unit;
  final IconData? icon;
  final Color? color;
  final bool compact;
  final String Function(Object? value)? formatter;

  @override
  bool operator ==(Object other) {
    return other is _DebugFloatingMetricConfig &&
        other.id == id &&
        other.title == title &&
        other.unit == unit &&
        other.icon == icon &&
        other.color == color &&
        other.compact == compact &&
        other.formatter == formatter;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        unit,
        icon,
        color,
        compact,
        formatter,
      );
}

class _StaticDebugMetricValue extends ValueListenable<Object?> {
  const _StaticDebugMetricValue(this.value);

  @override
  final Object? value;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}
