import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'debug_dashboard_config.dart';
import 'debug_dashboard_snapshot.dart';
import 'debug_dashboard_storage.dart';
import 'models/debug_action.dart';
import 'models/debug_module.dart';
import 'models/debug_module_detail.dart';
import 'models/debug_record.dart';
import 'models/debug_section.dart';
import 'utils/debug_json.dart';

/// Mutable state holder for modules, records, details, and persistence.
/// 管理模块、记录、详情和持久化的可变状态控制器。
class DebugDashboardController extends ChangeNotifier {
  /// Creates a controller and starts local restoration when enabled.
  /// 创建控制器，并在启用本地存储时开始恢复数据。
  DebugDashboardController({
    DebugDashboardConfig config = const DebugDashboardConfig(),
  }) : _config = config {
    unawaited(restore().catchError((Object _) {}));
  }

  DebugDashboardConfig _config;
  final Map<String, DebugModule> _modules = <String, DebugModule>{};
  final Map<String, List<DebugRecord>> _recordsByModule =
      <String, List<DebugRecord>>{};
  Future<void>? _restoreFuture;

  /// Current controller configuration.
  /// 当前控制器配置。
  DebugDashboardConfig get config => _config;

  /// Whether debug data collection is enabled.
  /// 是否启用调试数据采集。
  bool get collectEnabled => _config.effectiveCollectEnabled;

  /// Whether debug UI visibility is enabled.
  /// 是否启用调试 UI 可见性。
  bool get visibleEnabled => _config.effectiveVisibleEnabled;

  /// Registered modules sorted by title.
  /// 按标题排序后的已注册模块。
  List<DebugModule> get modules {
    final modules = _modules.values.toList()
      ..sort((a, b) => a.title.compareTo(b.title));
    return List<DebugModule>.unmodifiable(modules);
  }

  /// Current serializable dashboard snapshot.
  /// 当前可序列化的 dashboard 快照。
  DebugDashboardSnapshot get snapshot {
    return DebugDashboardSnapshot(
      modules: modules,
      recordsByModule: _copyRecordsByModule(),
      createdAt: DateTime.now(),
    );
  }

  /// Replaces the controller configuration.
  /// 替换控制器配置。
  void configure(DebugDashboardConfig config) {
    final previousConfig = _config;
    final wasCollecting = collectEnabled;
    _config = config;
    if (wasCollecting && !collectEnabled) {
      clear();
    } else {
      if (_storageConfigChanged(previousConfig, config)) {
        _restoreFuture = null;
        unawaited(restore().catchError((Object _) {}));
      }
      notifyListeners();
    }
  }

  /// Enables or disables data collection.
  /// 开启或关闭数据采集。
  void setCollectEnabled(bool enabled) {
    configure(_config.copyWith(collectEnabled: enabled));
  }

  /// Enables or disables debug UI visibility.
  /// 开启或关闭调试 UI 可见性。
  void setVisibleEnabled(bool enabled) {
    configure(_config.copyWith(visibleEnabled: enabled));
  }

  /// Registers a module or merges runtime metadata into an existing module.
  /// 注册模块，或将运行时元数据合并到已有模块。
  void registerModule(DebugModule module) {
    if (!collectEnabled) {
      return;
    }
    final sanitizedModule = module.copyWith(
      summary: _sanitizeMap(module.summary),
      details: _sanitizeDetails(module.details),
    );
    final current = _modules[module.id];
    _modules[module.id] = current == null
        ? sanitizedModule
        : sanitizedModule.copyWith(
            status: current.status,
            updatedAt: current.updatedAt,
            summary: sanitizedModule.summary.isEmpty
                ? current.summary
                : sanitizedModule.summary,
            details: sanitizedModule.details.isEmpty
                ? current.details
                : _sanitizeDetails(sanitizedModule.details),
          );
    _recordsByModule.putIfAbsent(module.id, () => <DebugRecord>[]);
    notifyListeners();
    _persistLocal();
  }

  /// Removes a module and its records.
  /// 移除模块及其记录。
  void unregisterModule(String moduleId) {
    _modules.remove(moduleId);
    _recordsByModule.remove(moduleId);
    notifyListeners();
    _persistLocal();
  }

  /// Updates module metadata, summary, actions, or details.
  /// 更新模块元数据、汇总、操作或详情。
  void updateModule(
    String moduleId, {
    String? title,
    String? description,
    List<String>? tags,
    DebugModuleStatus? status,
    Map<String, Object?>? summary,
    List<DebugAction>? actions,
    List<DebugModuleDetail>? details,
  }) {
    if (!collectEnabled) {
      return;
    }
    final current =
        _modules[moduleId] ??
        DebugModule(id: moduleId, title: title ?? moduleId);
    _modules[moduleId] = current.copyWith(
      title: title,
      description: description,
      tags: tags,
      status: status,
      updatedAt: DateTime.now(),
      summary: summary == null ? null : _sanitizeMap(summary),
      actions: actions,
      details: details == null ? null : _sanitizeDetails(details),
    );
    _recordsByModule.putIfAbsent(moduleId, () => <DebugRecord>[]);
    notifyListeners();
    _persistLocal();
  }

  /// Adds an event/error/metric/state record to a module.
  /// 向模块添加事件、错误、指标或状态记录。
  void addRecord(DebugRecord record) {
    if (!collectEnabled) {
      return;
    }
    final module =
        _modules[record.moduleId] ??
        DebugModule(id: record.moduleId, title: record.moduleId);
    final records = _recordsByModule.putIfAbsent(
      record.moduleId,
      () => <DebugRecord>[],
    );
    records.add(_sanitizeRecord(record));
    while (records.length > _config.maxRecordsPerModule) {
      records.removeAt(0);
    }
    _modules[record.moduleId] = module.copyWith(
      status: record.isError ? DebugModuleStatus.error : module.status,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    _persistLocal();
  }

  /// Updates a named detail list for a module.
  /// 更新模块下指定名称的详情列表。
  void updateModuleDetail(
    String moduleId, {
    required String detailId,
    required String title,
    String? summaryKey,
    String? imageUrlKey,
    List<String> summaryFields = const <String>[],
    required List<Map<String, Object?>> records,
    List<String> fields = const <String>[],
  }) {
    if (!collectEnabled) {
      return;
    }
    final current =
        _modules[moduleId] ?? DebugModule(id: moduleId, title: moduleId);
    final details = current.details.toList();
    final nextDetail = _sanitizeDetail(
      DebugModuleDetail(
        id: detailId,
        title: title,
        summaryKey: summaryKey,
        imageUrlKey: imageUrlKey,
        summaryFields: summaryFields,
        records: records,
        fields: fields,
        updatedAt: DateTime.now(),
      ),
    );
    final index = details.indexWhere((detail) => detail.id == detailId);
    if (index >= 0) {
      details[index] = nextDetail;
    } else {
      details.add(nextDetail);
    }
    _modules[moduleId] = current.copyWith(
      updatedAt: DateTime.now(),
      details: details,
    );
    _recordsByModule.putIfAbsent(moduleId, () => <DebugRecord>[]);
    notifyListeners();
    _persistLocal();
  }

  /// Returns a detail list by module id and detail id.
  /// 根据模块 id 和详情 id 返回详情列表。
  DebugModuleDetail? detailFor(String moduleId, String detailId) {
    final module = _modules[moduleId];
    if (module == null) {
      return null;
    }
    for (final detail in module.details) {
      if (detail.id == detailId) {
        return detail;
      }
    }
    return null;
  }

  /// Returns records for a module.
  /// 返回指定模块的记录。
  List<DebugRecord> recordsFor(String moduleId) {
    return List<DebugRecord>.unmodifiable(
      _recordsByModule[moduleId] ?? const <DebugRecord>[],
    );
  }

  /// Returns the number of records for a module.
  /// 返回指定模块的记录数量。
  int recordCountFor(String moduleId) {
    return _recordsByModule[moduleId]?.length ?? 0;
  }

  /// Returns the number of error records for a module.
  /// 返回指定模块的错误记录数量。
  int errorCountFor(String moduleId) {
    return recordsFor(moduleId).where((record) => record.isError).length;
  }

  /// Clears records for one module and resets its status.
  /// 清空单个模块的记录并重置状态。
  void clearModule(String moduleId) {
    _recordsByModule[moduleId]?.clear();
    final module = _modules[moduleId];
    if (module != null) {
      _modules[moduleId] = module.copyWith(
        status: DebugModuleStatus.normal,
        updatedAt: DateTime.now(),
      );
    }
    notifyListeners();
    _persistLocal();
  }

  /// Clears all modules and records and removes local data.
  /// 清空所有模块和记录，并移除本地数据。
  void clear() {
    _modules.clear();
    _recordsByModule.clear();
    notifyListeners();
    _clearLocal();
  }

  /// Persists the current snapshot and invokes the external persist callback.
  /// 持久化当前快照，并调用外部持久化回调。
  Future<void> persist() async {
    await _writeLocalSnapshot();
    await _config.onPersist?.call(snapshot);
  }

  /// Restores local data into the controller.
  /// 将本地数据恢复到控制器中。
  Future<void> restore() {
    if (_restoreFuture != null) {
      return _restoreFuture!;
    }
    _restoreFuture = _restoreLocalSnapshot();
    return _restoreFuture!;
  }

  /// Invokes the external report callback with the current snapshot.
  /// 使用当前快照调用外部上报回调。
  Future<void> report() async {
    await _config.onReport?.call(snapshot);
  }

  Map<String, List<DebugRecord>> _copyRecordsByModule() {
    return _recordsByModule.map(
      (moduleId, records) =>
          MapEntry(moduleId, List<DebugRecord>.unmodifiable(records)),
    );
  }

  Map<String, Object?> _sanitizeMap(Map<String, Object?> value) {
    return sanitizeDebugValue(
              value,
              maskValue: _config.maskValue,
              maxTextLength: _config.maxTextLength,
            )
            as Map<String, Object?>? ??
        const <String, Object?>{};
  }

  DebugRecord _sanitizeRecord(DebugRecord record) {
    return DebugRecord(
      id: record.id,
      moduleId: record.moduleId,
      type: record.type,
      level: record.level,
      title: record.title,
      message: record.message,
      timestamp: record.timestamp,
      summary: _sanitizeMap(record.summary),
      sections: _sanitizeSections(record.sections),
      rawData: sanitizeDebugValue(
        record.rawData,
        maskValue: _config.maskValue,
        maxTextLength: _config.maxTextLength,
      ),
      copyText: record.copyText,
    );
  }

  List<DebugSection> _sanitizeSections(List<DebugSection> sections) {
    return sections
        .map(
          (section) => DebugSection(
            id: section.id,
            title: section.title,
            type: section.type,
            data: sanitizeDebugValue(
              section.data,
              maskValue: _config.maskValue,
              maxTextLength: _config.maxTextLength,
            ),
            display: section.display,
            previewLimit: section.previewLimit,
            copyable: section.copyable,
            detailEnabled: section.detailEnabled,
          ),
        )
        .toList();
  }

  List<DebugModuleDetail> _sanitizeDetails(List<DebugModuleDetail> details) {
    return details.map(_sanitizeDetail).toList();
  }

  DebugModuleDetail _sanitizeDetail(DebugModuleDetail detail) {
    return DebugModuleDetail(
      id: detail.id,
      title: detail.title,
      summaryKey: detail.summaryKey,
      imageUrlKey: detail.imageUrlKey,
      summaryFields: detail.summaryFields,
      records: detail.records.map(_sanitizeMap).toList(),
      fields: detail.fields,
      updatedAt: detail.updatedAt,
    );
  }

  DebugDashboardStorage get _storage {
    return _config.storage ?? const SharedPreferencesDebugDashboardStorage();
  }

  bool _storageConfigChanged(
    DebugDashboardConfig previous,
    DebugDashboardConfig next,
  ) {
    return previous.localStorageEnabled != next.localStorageEnabled ||
        previous.storageKey != next.storageKey ||
        previous.storage != next.storage;
  }

  void _persistLocal() {
    unawaited(_writeLocalSnapshot().catchError((Object _) {}));
  }

  void _clearLocal() {
    if (!_config.localStorageEnabled) {
      return;
    }
    unawaited(_storage.delete(_config.storageKey).catchError((Object _) {}));
  }

  Future<void> _writeLocalSnapshot() async {
    if (!_config.localStorageEnabled || !collectEnabled) {
      return;
    }
    final encoded = jsonEncode(snapshot.toJson());
    await _storage.write(_config.storageKey, encoded);
  }

  Future<void> _restoreLocalSnapshot() async {
    if (!_config.localStorageEnabled || !collectEnabled) {
      return;
    }
    final encoded = await _storage.read(_config.storageKey);
    if (encoded == null || encoded.isEmpty) {
      return;
    }
    final decoded = jsonDecode(encoded);
    if (decoded is! Map) {
      return;
    }
    final restored = DebugDashboardSnapshot.fromJson(
      decoded.map((key, value) => MapEntry(key.toString(), value)),
    );
    _mergeSnapshot(restored);
    notifyListeners();
  }

  void _mergeSnapshot(DebugDashboardSnapshot restored) {
    for (final module in restored.modules) {
      final current = _modules[module.id];
      _modules[module.id] = current == null
          ? module
          : current.copyWith(
              status: module.status,
              updatedAt: module.updatedAt,
              summary: module.summary,
              details: module.details,
            );
    }
    for (final entry in restored.recordsByModule.entries) {
      final current = _recordsByModule.putIfAbsent(
        entry.key,
        () => <DebugRecord>[],
      );
      final existingIds = current.map((record) => record.id).toSet();
      for (final record in entry.value) {
        if (existingIds.add(record.id)) {
          current.add(_sanitizeRecord(record));
        }
      }
      current.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      while (current.length > _config.maxRecordsPerModule) {
        current.removeAt(0);
      }
    }
  }
}
