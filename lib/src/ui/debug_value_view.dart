import 'package:flutter/material.dart';

import '../models/debug_section.dart';
import '../utils/debug_json.dart';
import 'debug_copy.dart';
import 'debug_display_text.dart';

/// Generic renderer for structured debug values.
/// 用于结构化调试值的通用渲染组件。
class DebugValueView extends StatelessWidget {
  /// Creates a value view.
  /// 创建值展示组件。
  const DebugValueView({
    super.key,
    required this.value,
    this.type = DebugSectionType.json,
    this.title,
    this.copyable = true,
    this.maxPreviewItems,
    this.onOpenDetail,
  });

  /// Value to render.
  /// 需要渲染的值。
  final Object? value;

  /// Renderer type.
  /// 渲染类型。
  final DebugSectionType type;

  /// Optional card title.
  /// 可选的卡片标题。
  final String? title;

  /// Whether this value can be copied.
  /// 该值是否允许复制。
  final bool copyable;

  /// Optional item limit for preview renderers.
  /// 预览渲染器的可选条数限制。
  final int? maxPreviewItems;

  /// Optional callback used to open a deeper detail page.
  /// 用于打开更深层详情页的可选回调。
  final VoidCallback? onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final child = switch (type) {
      DebugSectionType.keyValue || DebugSectionType.metrics => _KeyValueView(
        value: value,
        maxPreviewItems: maxPreviewItems,
      ),
      DebugSectionType.table => _TableView(value: value),
      DebugSectionType.list || DebugSectionType.timeline => _ListValueView(
        value: value,
        maxPreviewItems: maxPreviewItems,
      ),
      DebugSectionType.text => DebugDisplayText(value: value),
      DebugSectionType.json => SelectableText(prettyDebugJson(value)),
    };

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (title != null)
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title!,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  if (onOpenDetail != null)
                    IconButton(
                      tooltip: 'Open detail',
                      icon: const Icon(Icons.open_in_new, size: 18),
                      onPressed: onOpenDetail,
                    ),
                  if (copyable)
                    IconButton(
                      tooltip: 'Copy',
                      icon: const Icon(Icons.copy, size: 18),
                      onPressed: () => copyDebugText(
                        context,
                        type == DebugSectionType.text
                            ? value?.toString() ?? ''
                            : prettyDebugJson(value),
                      ),
                    ),
                ],
              ),
            child,
          ],
        ),
      ),
    );
  }
}

/// Renders map data as key-value rows.
/// 将 Map 数据渲染为键值行。
class _KeyValueView extends StatelessWidget {
  const _KeyValueView({required this.value, this.maxPreviewItems});

  final Object? value;
  final int? maxPreviewItems;

  @override
  Widget build(BuildContext context) {
    if (value is! Map) {
      return DebugDisplayText(value: value);
    }
    final entries = (value! as Map).entries.take(maxPreviewItems ?? 100);
    return Column(
      children: entries.map((entry) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 120,
                child: SelectableText(
                  entry.key.toString(),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DebugDisplayText(
                  value: entry.value,
                  valueKey: entry.key.toString(),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Renders iterable data as a vertical list.
/// 将可迭代数据渲染为垂直列表。
class _ListValueView extends StatelessWidget {
  const _ListValueView({required this.value, this.maxPreviewItems});

  final Object? value;
  final int? maxPreviewItems;

  @override
  Widget build(BuildContext context) {
    if (value is! Iterable) {
      return DebugDisplayText(value: value);
    }
    final items = (value! as Iterable).take(maxPreviewItems ?? 50).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (var index = 0; index < items.length; index++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(width: 32, child: SelectableText('$index')),
                Expanded(child: DebugDisplayText(value: items[index])),
              ],
            ),
          ),
      ],
    );
  }
}

/// Renders list-of-map data as stacked cards.
/// 将 Map 列表数据渲染为堆叠卡片。
class _TableView extends StatelessWidget {
  const _TableView({required this.value});

  final Object? value;

  @override
  Widget build(BuildContext context) {
    if (value is! List || (value! as List).isEmpty) {
      return DebugDisplayText(value: value);
    }
    final rows = (value! as List).whereType<Map>().toList();
    if (rows.isEmpty) {
      return SelectableText(value.toString());
    }
    final columns = _columnsFor(rows);
    return Column(
      children: rows.map((row) {
        return _MapRecordCard(row: row, fields: columns);
      }).toList(),
    );
  }

  List<String> _columnsFor(List<Map<dynamic, dynamic>> rows) {
    final columns = <String>[];
    for (final row in rows) {
      for (final key in row.keys) {
        final column = key.toString();
        if (!columns.contains(column)) {
          columns.add(column);
        }
      }
    }
    return columns;
  }
}

/// Displays a complete map record as a card of labeled fields.
/// 将完整 Map 记录展示为带字段标签的卡片。
class DebugMapRecordCard extends StatelessWidget {
  /// Creates a map record card.
  /// 创建 Map 记录卡片。
  const DebugMapRecordCard({
    super.key,
    required this.record,
    this.fields = const <String>[],
    this.imageUrlKey,
  });

  /// Record values to display.
  /// 需要展示的记录值。
  final Map<String, Object?> record;

  /// Ordered field names to display.
  /// 需要按顺序展示的字段名。
  final List<String> fields;

  /// Optional field name whose value is used as a thumbnail URL.
  /// 可选字段名，其值会作为缩略图 URL。
  final String? imageUrlKey;

  @override
  Widget build(BuildContext context) {
    final displayFields = fields.isEmpty ? record.keys.toList() : fields;
    return _MapRecordCard(
      row: record,
      fields: displayFields,
      imageUrlKey: imageUrlKey,
    );
  }
}

/// Internal implementation of a map record card.
/// Map 记录卡片的内部实现。
class _MapRecordCard extends StatelessWidget {
  const _MapRecordCard({
    required this.row,
    required this.fields,
    this.imageUrlKey,
  });

  final Map<dynamic, dynamic> row;
  final List<String> fields;
  final String? imageUrlKey;

  @override
  Widget build(BuildContext context) {
    final imageUri = _imageUri();
    final children = <Widget>[
      if (imageUri != null) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Image.network(
            imageUri.toString(),
            width: 50,
            height: 50,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: 50,
                height: 50,
                alignment: Alignment.center,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Icon(Icons.broken_image, size: 20),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
      ],
      for (final field in fields)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 110,
                child: SelectableText(
                  field,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DebugDisplayText(
                  value: _valueForColumn(row, field),
                  valueKey: field,
                ),
              ),
            ],
          ),
        ),
    ];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  Uri? _imageUri() {
    final key = imageUrlKey;
    if (key == null || key.isEmpty) {
      return null;
    }
    final value = _valueForColumn(row, key);
    if (value is! String) {
      return null;
    }
    final uri = Uri.tryParse(value.trim());
    if (uri == null || !uri.hasAuthority) {
      return null;
    }
    return switch (uri.scheme.toLowerCase()) {
      'http' || 'https' => uri,
      _ => null,
    };
  }

  Object? _valueForColumn(Map<dynamic, dynamic> row, String column) {
    for (final entry in row.entries) {
      if (entry.key.toString() == column) {
        return entry.value;
      }
    }
    return null;
  }
}
