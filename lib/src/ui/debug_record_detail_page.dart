import 'package:flutter/material.dart';

import '../models/debug_record.dart';
import '../models/debug_section.dart';
import '../utils/debug_json.dart';
import 'debug_copy.dart';
import 'debug_value_view.dart';

/// Page that displays one [DebugRecord] and its sections.
/// 展示单条 [DebugRecord] 及其区块的页面。
class DebugRecordDetailPage extends StatelessWidget {
  /// Creates a record detail page.
  /// 创建记录详情页面。
  const DebugRecordDetailPage({super.key, required this.record});

  /// Record to display.
  /// 需要展示的记录。
  final DebugRecord record;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Record Detail'),
          actions: <Widget>[
            IconButton(
              tooltip: 'Copy JSON',
              icon: const Icon(Icons.copy),
              onPressed: () => copyDebugText(
                context,
                record.copyText ?? prettyDebugJson(record.toJson()),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            SelectableText(
              record.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (record.message != null) SelectableText(record.message!),
            const SizedBox(height: 12),
            DebugValueView(
              title: 'Summary',
              value: <String, Object?>{
                'id': record.id,
                'moduleId': record.moduleId,
                'type': record.type.name,
                'level': record.level.name,
                'timestamp': record.timestamp.toIso8601String(),
                ...record.summary,
              },
              type: DebugSectionType.keyValue,
            ),
            for (final section in record.sections)
              DebugValueView(
                title: section.title,
                value: section.data,
                type: section.type,
                copyable: section.copyable,
                maxPreviewItems: section.previewLimit,
                onOpenDetail: section.detailEnabled
                    ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                _SectionDetailPage(section: section),
                          ),
                        );
                      }
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}

/// Page that displays one record section in isolation.
/// 单独展示一个记录区块的页面。
class _SectionDetailPage extends StatelessWidget {
  const _SectionDetailPage({required this.section});

  final DebugSection section;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(section.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          DebugValueView(
            title: section.title,
            value: section.data,
            type: section.type,
            copyable: section.copyable,
          ),
        ],
      ),
    );
  }
}
