import 'models/debug_module.dart';
import 'models/debug_record.dart';

/// Serializable snapshot of the full dashboard state.
/// 完整 dashboard 状态的可序列化快照。
class DebugDashboardSnapshot {
  /// Creates a dashboard snapshot.
  /// 创建 dashboard 快照。
  const DebugDashboardSnapshot({
    required this.modules,
    required this.recordsByModule,
    required this.createdAt,
  });

  /// Modules present in the snapshot.
  /// 快照中包含的模块列表。
  final List<DebugModule> modules;

  /// Event/error records grouped by module id.
  /// 按模块 id 分组的事件/错误记录。
  final Map<String, List<DebugRecord>> recordsByModule;

  /// Time when the snapshot was created.
  /// 快照创建时间。
  final DateTime createdAt;

  /// Converts this snapshot to JSON-compatible data.
  /// 将快照转换为 JSON 兼容数据。
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'createdAt': createdAt.toIso8601String(),
      'modules': modules.map((module) => module.toJson()).toList(),
      'recordsByModule': recordsByModule.map(
        (moduleId, records) => MapEntry(
          moduleId,
          records.map((record) => record.toJson()).toList(),
        ),
      ),
    };
  }

  /// Creates a snapshot from JSON-compatible data.
  /// 从 JSON 兼容数据创建快照。
  factory DebugDashboardSnapshot.fromJson(Map<String, Object?> json) {
    return DebugDashboardSnapshot(
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      modules: _asModules(json['modules']),
      recordsByModule: _asRecordsByModule(json['recordsByModule']),
    );
  }

  static List<DebugModule> _asModules(Object? value) {
    if (value is! List) {
      return const <DebugModule>[];
    }
    return value
        .whereType<Map>()
        .map(
          (item) => DebugModule.fromJson(
            item.map((key, value) => MapEntry(key.toString(), value)),
          ),
        )
        .where((module) => module.id.isNotEmpty)
        .toList();
  }

  static Map<String, List<DebugRecord>> _asRecordsByModule(Object? value) {
    if (value is! Map) {
      return const <String, List<DebugRecord>>{};
    }
    return value.map((key, records) {
      return MapEntry(key.toString(), _asRecords(records));
    });
  }

  static List<DebugRecord> _asRecords(Object? value) {
    if (value is! List) {
      return const <DebugRecord>[];
    }
    return value
        .whereType<Map>()
        .map(
          (item) => DebugRecord.fromJson(
            item.map((key, value) => MapEntry(key.toString(), value)),
          ),
        )
        .where((record) => record.moduleId.isNotEmpty)
        .toList();
  }
}
