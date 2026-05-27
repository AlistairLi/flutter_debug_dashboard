import 'package:flutter/material.dart';

import '../debug_dashboard_controller.dart';
import '../models/debug_module_detail.dart';
import 'debug_display_text.dart';
import 'debug_formatters.dart';
import 'debug_value_view.dart';

/// Page that shows records for a module detail list.
/// 展示模块详情记录列表的页面。
class DebugModuleDetailPage extends StatelessWidget {
  /// Creates a module detail page.
  /// 创建模块详情页面。
  const DebugModuleDetailPage({
    super.key,
    required this.controller,
    required this.moduleId,
    required this.detailId,
  });

  /// Controller used to read live detail data.
  /// 用于读取实时详情数据的控制器。
  final DebugDashboardController controller;

  /// Module id that owns the detail.
  /// 拥有该详情的模块 id。
  final String moduleId;

  /// Detail id to display.
  /// 需要展示的详情 id。
  final String detailId;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final detail = controller.detailFor(moduleId, detailId);
          if (detail == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Detail')),
              body: const Center(child: Text('Detail not found')),
            );
          }
          return _DetailScaffold(detail: detail);
        },
      ),
    );
  }
}

/// Scaffold body for a resolved module detail.
/// 已解析模块详情的 Scaffold 内容。
class _DetailScaffold extends StatelessWidget {
  const _DetailScaffold({required this.detail});

  final DebugModuleDetail detail;

  @override
  Widget build(BuildContext context) {
    final records = detail.records;
    return Scaffold(
      appBar: AppBar(title: Text(detail.title)),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            alignment: Alignment.centerLeft,
            child: Text(
              '${records.length} records'
              '${detail.updatedAt == null ? '' : ' · ${compactTime(detail.updatedAt!)}'}',
            ),
          ),
          Expanded(
            child: records.isEmpty
                ? const Center(child: Text('No records'))
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: records.length,
                    itemBuilder: (context, index) {
                      final record = records[index];
                      return _DetailSummaryCard(
                        detail: detail,
                        record: record,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => _DetailRecordPage(
                                detail: detail,
                                record: record,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Compact list card that shows image plus configured summary fields.
/// 展示图片和配置摘要字段的紧凑列表卡片。
class _DetailSummaryCard extends StatelessWidget {
  const _DetailSummaryCard({
    required this.detail,
    required this.record,
    required this.onTap,
  });

  final DebugModuleDetail detail;
  final Map<String, Object?> record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imageUri = _imageUri();
    final summaryFields = _summaryFields();
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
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
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.broken_image, size: 20),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
              for (final field in summaryFields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        field,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      DebugDisplayText(value: record[field], valueKey: field),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<String> _summaryFields() {
    if (detail.summaryFields.isNotEmpty) {
      return detail.summaryFields;
    }
    if (detail.fields.isNotEmpty) {
      return detail.fields.take(2).toList();
    }
    return record.keys.take(2).toList();
  }

  Uri? _imageUri() {
    final key = detail.imageUrlKey;
    if (key == null || key.isEmpty) {
      return null;
    }
    final value = record[key];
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
}

/// Full record page opened from a summary card.
/// 从摘要卡片打开的完整记录页面。
class _DetailRecordPage extends StatelessWidget {
  const _DetailRecordPage({required this.detail, required this.record});

  final DebugModuleDetail detail;
  final Map<String, Object?> record;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: AppBar(title: Text(detail.title)),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: <Widget>[
            DebugMapRecordCard(
              record: record,
              fields: detail.fields,
              imageUrlKey: detail.imageUrlKey,
            ),
          ],
        ),
      ),
    );
  }
}
