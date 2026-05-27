import 'package:flutter/foundation.dart';

import 'debug_dashboard_snapshot.dart';
import 'debug_dashboard_storage.dart';

/// Callback used to mask or replace sensitive values before storage/display.
/// 在存储或展示前用于脱敏或替换敏感值的回调。
typedef DebugValueMasker = Object? Function(String key, Object? value);

/// Callback that receives a complete dashboard snapshot.
/// 接收完整 dashboard 快照的回调。
typedef DebugSnapshotCallback =
    Future<void> Function(DebugDashboardSnapshot snapshot);

/// Runtime configuration for a debug dashboard controller.
/// debug dashboard 控制器的运行时配置。
class DebugDashboardConfig {
  /// Creates a dashboard configuration.
  /// 创建 dashboard 配置。
  const DebugDashboardConfig({
    this.collectEnabled,
    this.visibleEnabled,
    this.maxRecordsPerModule = 500,
    this.maxTextLength = 20000,
    this.localStorageEnabled = true,
    this.storageKey = 'flutter_debug_dashboard_snapshot',
    this.storage,
    this.maskValue,
    this.onPersist,
    this.onReport,
  }) : assert(maxRecordsPerModule > 0),
       assert(maxTextLength > 0),
       assert(storageKey.length > 0);

  /// Optional override for data collection.
  /// 数据采集开关的可选覆盖值。
  final bool? collectEnabled;

  /// Optional override for debug UI visibility.
  /// 调试 UI 可见性的可选覆盖值。
  final bool? visibleEnabled;

  /// Maximum number of event/error records kept for each module.
  /// 每个模块最多保留的事件/错误记录数量。
  final int maxRecordsPerModule;

  /// Maximum text length kept for any string value.
  /// 任意字符串值保留的最大文本长度。
  final int maxTextLength;

  /// Whether local snapshot storage is enabled.
  /// 是否启用本地快照存储。
  final bool localStorageEnabled;

  /// Key used by the local storage implementation.
  /// 本地存储实现使用的 key。
  final String storageKey;

  /// Optional custom local storage implementation.
  /// 可选的自定义本地存储实现。
  final DebugDashboardStorage? storage;

  /// Optional value masking callback.
  /// 可选的值脱敏回调。
  final DebugValueMasker? maskValue;

  /// Optional callback invoked by [DebugDashboardController.persist].
  /// [DebugDashboardController.persist] 调用时触发的可选回调。
  final DebugSnapshotCallback? onPersist;

  /// Optional callback invoked by [DebugDashboardController.report].
  /// [DebugDashboardController.report] 调用时触发的可选回调。
  final DebugSnapshotCallback? onReport;

  /// Effective collection flag, defaulting to disabled in release builds.
  /// 最终生效的采集开关，release 构建默认关闭。
  bool get effectiveCollectEnabled => collectEnabled ?? !kReleaseMode;

  /// Effective visibility flag, defaulting to disabled in release builds.
  /// 最终生效的可见性开关，release 构建默认关闭。
  bool get effectiveVisibleEnabled => visibleEnabled ?? !kReleaseMode;

  /// Returns a copy with selected fields replaced.
  /// 返回一个替换指定字段后的配置副本。
  DebugDashboardConfig copyWith({
    bool? collectEnabled,
    bool? visibleEnabled,
    int? maxRecordsPerModule,
    int? maxTextLength,
    bool? localStorageEnabled,
    String? storageKey,
    DebugDashboardStorage? storage,
    DebugValueMasker? maskValue,
    DebugSnapshotCallback? onPersist,
    DebugSnapshotCallback? onReport,
  }) {
    return DebugDashboardConfig(
      collectEnabled: collectEnabled ?? this.collectEnabled,
      visibleEnabled: visibleEnabled ?? this.visibleEnabled,
      maxRecordsPerModule: maxRecordsPerModule ?? this.maxRecordsPerModule,
      maxTextLength: maxTextLength ?? this.maxTextLength,
      localStorageEnabled: localStorageEnabled ?? this.localStorageEnabled,
      storageKey: storageKey ?? this.storageKey,
      storage: storage ?? this.storage,
      maskValue: maskValue ?? this.maskValue,
      onPersist: onPersist ?? this.onPersist,
      onReport: onReport ?? this.onReport,
    );
  }
}
