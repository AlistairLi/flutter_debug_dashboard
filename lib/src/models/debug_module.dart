import 'debug_action.dart';
import 'debug_module_detail.dart';

/// High-level state for a debug module.
/// 调试模块的高层状态。
enum DebugModuleStatus { normal, warning, error, disabled }

/// A debug feature area registered by the host app.
/// 由宿主 App 注册的一个调试功能区域。
class DebugModule {
  /// Creates a debug module definition.
  /// 创建调试模块定义。
  DebugModule({
    required this.id,
    required this.title,
    this.description,
    this.tags = const <String>[],
    this.status = DebugModuleStatus.normal,
    DateTime? updatedAt,
    this.summary = const <String, Object?>{},
    this.actions = const <DebugAction>[],
    this.details = const <DebugModuleDetail>[],
  }) : updatedAt = updatedAt ?? DateTime.now();

  /// Stable module identifier.
  /// 稳定的模块标识。
  final String id;

  /// User-facing module title.
  /// 面向用户展示的模块标题。
  final String title;

  /// Optional module description shown in Overview.
  /// Overview 中展示的可选模块说明。
  final String? description;

  /// Searchable module tags.
  /// 可搜索的模块标签。
  final List<String> tags;

  /// Current module status.
  /// 当前模块状态。
  final DebugModuleStatus status;

  /// Last module update time.
  /// 模块最近更新时间。
  final DateTime updatedAt;

  /// Summary data shown on the module Overview tab.
  /// 模块 Overview 页展示的汇总数据。
  final Map<String, Object?> summary;

  /// User-triggered actions shown on the module Overview tab.
  /// 模块 Overview 页展示的用户触发操作。
  final List<DebugAction> actions;

  /// Detail lists reachable from Overview summary groups.
  /// 可从 Overview 汇总分组进入的详情列表。
  final List<DebugModuleDetail> details;

  /// Returns a copy with selected fields replaced.
  /// 返回一个替换指定字段后的副本。
  DebugModule copyWith({
    String? title,
    String? description,
    List<String>? tags,
    DebugModuleStatus? status,
    DateTime? updatedAt,
    Map<String, Object?>? summary,
    List<DebugAction>? actions,
    List<DebugModuleDetail>? details,
  }) {
    return DebugModule(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      tags: tags ?? this.tags,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
      summary: summary ?? this.summary,
      actions: actions ?? this.actions,
      details: details ?? this.details,
    );
  }

  /// Converts this module to JSON-compatible data.
  /// 将模块转换为 JSON 兼容数据。
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'description': description,
      'tags': tags,
      'status': status.name,
      'updatedAt': updatedAt.toIso8601String(),
      'summary': summary,
      'details': details.map((detail) => detail.toJson()).toList(),
    };
  }

  /// Creates a module from JSON-compatible data.
  /// 从 JSON 兼容数据创建模块。
  factory DebugModule.fromJson(Map<String, Object?> json) {
    return DebugModule(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      tags: json['tags'] is List
          ? (json['tags']! as List).map((value) => value.toString()).toList()
          : const <String>[],
      status: DebugModuleStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => DebugModuleStatus.normal,
      ),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      summary: json['summary'] is Map
          ? (json['summary']! as Map).map(
              (key, value) => MapEntry(key.toString(), value),
            )
          : const <String, Object?>{},
      details: json['details'] is List
          ? (json['details']! as List)
                .whereType<Map>()
                .map(
                  (item) => DebugModuleDetail.fromJson(
                    item.map((key, value) => MapEntry(key.toString(), value)),
                  ),
                )
                .where((detail) => detail.id.isNotEmpty)
                .toList()
          : const <DebugModuleDetail>[],
    );
  }
}
