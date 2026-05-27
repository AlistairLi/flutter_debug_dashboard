import 'debug_section.dart';

/// Type of diagnostic record.
/// 诊断记录的类型。
enum DebugRecordType { state, event, error, metric, snapshot }

/// Severity level of a diagnostic record.
/// 诊断记录的严重级别。
enum DebugRecordLevel { trace, info, warning, error }

/// A single diagnostic event, error, metric, state, or snapshot.
/// 单条诊断事件、错误、指标、状态或快照记录。
class DebugRecord {
  /// Creates a debug record.
  /// 创建调试记录。
  DebugRecord({
    String? id,
    required this.moduleId,
    required this.type,
    this.level = DebugRecordLevel.info,
    required this.title,
    this.message,
    DateTime? timestamp,
    this.summary = const <String, Object?>{},
    this.sections = const <DebugSection>[],
    this.rawData,
    this.copyText,
  }) : id = id ?? _newId(),
       timestamp = timestamp ?? DateTime.now();

  /// Stable record identifier.
  /// 稳定的记录标识。
  final String id;

  /// Module that owns this record.
  /// 拥有该记录的模块。
  final String moduleId;

  /// Record type.
  /// 记录类型。
  final DebugRecordType type;

  /// Record severity.
  /// 记录严重级别。
  final DebugRecordLevel level;

  /// User-facing record title.
  /// 面向用户展示的记录标题。
  final String title;

  /// Optional record message.
  /// 可选的记录消息。
  final String? message;

  /// Time when this record was created.
  /// 记录创建时间。
  final DateTime timestamp;

  /// Compact key-value summary.
  /// 简要的键值汇总。
  final Map<String, Object?> summary;

  /// Structured detail sections.
  /// 结构化详情区块。
  final List<DebugSection> sections;

  /// Optional raw payload kept for copying or external handling.
  /// 可选的原始数据，用于复制或外部处理。
  final Object? rawData;

  /// Optional text used when the record is copied.
  /// 复制记录时优先使用的可选文本。
  final String? copyText;

  /// Whether this record should be treated as an error.
  /// 该记录是否应被视为错误。
  bool get isError =>
      type == DebugRecordType.error || level == DebugRecordLevel.error;

  /// Converts this record to JSON-compatible data.
  /// 将记录转换为 JSON 兼容数据。
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'moduleId': moduleId,
      'type': type.name,
      'level': level.name,
      'title': title,
      'message': message,
      'timestamp': timestamp.toIso8601String(),
      'summary': summary,
      'sections': sections.map((section) => section.toJson()).toList(),
      'rawData': rawData,
      'copyText': copyText,
    };
  }

  /// Creates a record from JSON-compatible data.
  /// 从 JSON 兼容数据创建记录。
  factory DebugRecord.fromJson(Map<String, Object?> json) {
    return DebugRecord(
      id: json['id']?.toString(),
      moduleId: json['moduleId']?.toString() ?? '',
      type: DebugRecordType.values.firstWhere(
        (value) => value.name == json['type'],
        orElse: () => DebugRecordType.event,
      ),
      level: DebugRecordLevel.values.firstWhere(
        (value) => value.name == json['level'],
        orElse: () => DebugRecordLevel.info,
      ),
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString(),
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? ''),
      summary: _asStringObjectMap(json['summary']),
      sections: _asSections(json['sections']),
      rawData: json['rawData'],
      copyText: json['copyText']?.toString(),
    );
  }

  static String _newId() {
    return DateTime.now().microsecondsSinceEpoch.toString();
  }

  static Map<String, Object?> _asStringObjectMap(Object? value) {
    if (value is Map) {
      return value.map((key, value) => MapEntry(key.toString(), value));
    }
    return const <String, Object?>{};
  }

  static List<DebugSection> _asSections(Object? value) {
    if (value is! List) {
      return const <DebugSection>[];
    }
    return value
        .whereType<Map>()
        .map(
          (item) => DebugSection.fromJson(
            item.map((key, value) => MapEntry(key.toString(), value)),
          ),
        )
        .toList();
  }
}
