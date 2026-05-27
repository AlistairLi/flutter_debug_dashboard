/// A named list of structured records attached to a debug module.
/// 挂在调试模块下的具名结构化记录列表。
class DebugModuleDetail {
  /// Creates a module detail list.
  /// 创建模块详情列表。
  const DebugModuleDetail({
    required this.id,
    required this.title,
    required this.records,
    this.summaryKey,
    this.imageUrlKey,
    this.summaryFields = const <String>[],
    this.fields = const <String>[],
    this.updatedAt,
  });

  /// Stable detail identifier within a module.
  /// 模块内稳定的详情标识。
  final String id;

  /// User-facing detail title.
  /// 面向用户展示的详情标题。
  final String title;

  /// Optional summary key that links an Overview summary group to this detail.
  /// 可选的 summary key，用于把 Overview 汇总分组关联到该详情。
  final String? summaryKey;

  /// Optional record field whose value is used as a thumbnail image URL.
  /// 可选的记录字段名，其值会作为缩略图 URL。
  final String? imageUrlKey;

  /// Record fields shown in the list-card summary.
  /// 列表卡片摘要中展示的记录字段。
  final List<String> summaryFields;

  /// Complete detail records.
  /// 完整的详情记录列表。
  final List<Map<String, Object?>> records;

  /// Record fields shown on the full record detail page.
  /// 完整记录详情页中展示的字段。
  final List<String> fields;

  /// Last update time for this detail list.
  /// 该详情列表的最近更新时间。
  final DateTime? updatedAt;

  /// Returns a copy with selected fields replaced.
  /// 返回一个替换指定字段后的副本。
  DebugModuleDetail copyWith({
    String? title,
    String? summaryKey,
    String? imageUrlKey,
    List<String>? summaryFields,
    List<Map<String, Object?>>? records,
    List<String>? fields,
    DateTime? updatedAt,
  }) {
    return DebugModuleDetail(
      id: id,
      title: title ?? this.title,
      summaryKey: summaryKey ?? this.summaryKey,
      imageUrlKey: imageUrlKey ?? this.imageUrlKey,
      summaryFields: summaryFields ?? this.summaryFields,
      records: records ?? this.records,
      fields: fields ?? this.fields,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Converts this detail to JSON-compatible data.
  /// 将详情转换为 JSON 兼容数据。
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'summaryKey': summaryKey,
      'imageUrlKey': imageUrlKey,
      'summaryFields': summaryFields,
      'records': records,
      'fields': fields,
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  /// Creates a detail from JSON-compatible data.
  /// 从 JSON 兼容数据创建详情。
  factory DebugModuleDetail.fromJson(Map<String, Object?> json) {
    return DebugModuleDetail(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      summaryKey: json['summaryKey']?.toString(),
      imageUrlKey: json['imageUrlKey']?.toString(),
      summaryFields: _asStringList(json['summaryFields']),
      records: _asRecords(json['records']),
      fields: _asStringList(json['fields']),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }

  static List<String> _asStringList(Object? value) {
    if (value is! List) {
      return const <String>[];
    }
    return value.map((item) => item.toString()).toList();
  }

  static List<Map<String, Object?>> _asRecords(Object? value) {
    if (value is! List) {
      return const <Map<String, Object?>>[];
    }
    return value
        .whereType<Map>()
        .map(
          (item) => item.map((key, value) => MapEntry(key.toString(), value)),
        )
        .toList();
  }
}
