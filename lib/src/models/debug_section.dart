/// Visual renderer type for a record section.
/// 记录区块的可视化渲染类型。
enum DebugSectionType { keyValue, metrics, table, list, json, text, timeline }

/// Display policy for a record section.
/// 记录区块的展示策略。
enum DebugSectionDisplay {
  inline,
  previewList,
  detailPage,
  collapsed,
  hiddenUnlessError,
}

/// Structured data section shown inside a debug record detail page.
/// 调试记录详情页中展示的结构化数据区块。
class DebugSection {
  /// Creates a record section.
  /// 创建记录区块。
  const DebugSection({
    required this.id,
    required this.title,
    required this.type,
    this.data,
    this.display = DebugSectionDisplay.inline,
    this.previewLimit,
    this.copyable = true,
    this.detailEnabled = false,
  });

  /// Stable section identifier within a record.
  /// 记录内稳定的区块标识。
  final String id;

  /// User-facing section title.
  /// 面向用户展示的区块标题。
  final String title;

  /// Section renderer type.
  /// 区块渲染类型。
  final DebugSectionType type;

  /// Section payload.
  /// 区块数据载荷。
  final Object? data;

  /// Preferred display behavior.
  /// 推荐的展示行为。
  final DebugSectionDisplay display;

  /// Optional preview item limit.
  /// 可选的预览条数限制。
  final int? previewLimit;

  /// Whether this section can be copied.
  /// 该区块是否允许复制。
  final bool copyable;

  /// Whether this section can open a detail page.
  /// 该区块是否允许打开详情页。
  final bool detailEnabled;

  /// Converts this section to JSON-compatible data.
  /// 将区块转换为 JSON 兼容数据。
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'type': type.name,
      'data': data,
      'display': display.name,
      'previewLimit': previewLimit,
      'copyable': copyable,
      'detailEnabled': detailEnabled,
    };
  }

  /// Creates a section from JSON-compatible data.
  /// 从 JSON 兼容数据创建区块。
  factory DebugSection.fromJson(Map<String, Object?> json) {
    return DebugSection(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      type: DebugSectionType.values.firstWhere(
        (value) => value.name == json['type'],
        orElse: () => DebugSectionType.json,
      ),
      data: json['data'],
      display: DebugSectionDisplay.values.firstWhere(
        (value) => value.name == json['display'],
        orElse: () => DebugSectionDisplay.inline,
      ),
      previewLimit: json['previewLimit'] is int
          ? json['previewLimit']! as int
          : int.tryParse(json['previewLimit']?.toString() ?? ''),
      copyable: json['copyable'] is bool ? json['copyable']! as bool : true,
      detailEnabled: json['detailEnabled'] is bool
          ? json['detailEnabled']! as bool
          : false,
    );
  }
}
