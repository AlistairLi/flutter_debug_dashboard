import 'package:flutter/material.dart';

import '../debug_dashboard_controller.dart';
import '../models/debug_record.dart';
import 'debug_formatters.dart';
import 'debug_record_detail_page.dart';

/// Standalone or embedded list of debug records for a module.
/// 独立或嵌入展示的模块调试记录列表。
class DebugRecordListPage extends StatefulWidget {
  /// Creates a debug record list page.
  /// 创建调试记录列表页面。
  const DebugRecordListPage({
    super.key,
    required this.controller,
    required this.moduleId,
    this.embedded = false,
  });

  /// Controller that owns records.
  /// 持有记录数据的控制器。
  final DebugDashboardController controller;

  /// Module whose records should be listed.
  /// 需要展示记录的模块 id。
  final String moduleId;

  /// Whether this page is embedded inside another scaffold.
  /// 该页面是否嵌入到其他 Scaffold 中。
  final bool embedded;

  @override
  State<DebugRecordListPage> createState() => _DebugRecordListPageState();
}

/// State for filtering a module record list.
/// 用于过滤模块记录列表的状态。
class _DebugRecordListPageState extends State<DebugRecordListPage> {
  String _keyword = '';
  DebugRecordLevel? _level;
  DebugRecordType? _type;

  @override
  Widget build(BuildContext context) {
    final body = AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final records = _filter(widget.controller.recordsFor(widget.moduleId));
        return Column(
          children: <Widget>[
            _Filters(
              onKeywordChanged: (value) => setState(() => _keyword = value),
              level: _level,
              type: _type,
              onLevelChanged: (value) => setState(() => _level = value),
              onTypeChanged: (value) => setState(() => _type = value),
            ),
            Expanded(
              child: records.isEmpty
                  ? const Center(child: Text('No records'))
                  : ListView.builder(
                      itemCount: records.length,
                      itemBuilder: (context, index) {
                        final record = records[records.length - 1 - index];
                        return _RecordTile(record: record);
                      },
                    ),
            ),
          ],
        );
      },
    );
    if (widget.embedded) {
      return body;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Debug Records')),
      body: body,
    );
  }

  List<DebugRecord> _filter(List<DebugRecord> records) {
    final keyword = _keyword.trim().toLowerCase();
    return records.where((record) {
      if (_level != null && record.level != _level) {
        return false;
      }
      if (_type != null && record.type != _type) {
        return false;
      }
      if (keyword.isEmpty) {
        return true;
      }
      return record.title.toLowerCase().contains(keyword) ||
          (record.message ?? '').toLowerCase().contains(keyword) ||
          record.summary.values.any(
            (value) => value.toString().toLowerCase().contains(keyword),
          );
    }).toList();
  }
}

/// Search and type/level filters for records.
/// 记录的搜索、类型和级别过滤器。
class _Filters extends StatelessWidget {
  const _Filters({
    required this.onKeywordChanged,
    required this.level,
    required this.type,
    required this.onLevelChanged,
    required this.onTypeChanged,
  });

  final ValueChanged<String> onKeywordChanged;
  final DebugRecordLevel? level;
  final DebugRecordType? type;
  final ValueChanged<DebugRecordLevel?> onLevelChanged;
  final ValueChanged<DebugRecordType?> onTypeChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: <Widget>[
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search records',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: onKeywordChanged,
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: DropdownButtonFormField<DebugRecordLevel?>(
                  value: level,
                  decoration: const InputDecoration(
                    labelText: 'Level',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: <DropdownMenuItem<DebugRecordLevel?>>[
                    const DropdownMenuItem<DebugRecordLevel?>(
                      value: null,
                      child: Text('All'),
                    ),
                    ...DebugRecordLevel.values.map(
                      (level) => DropdownMenuItem<DebugRecordLevel?>(
                        value: level,
                        child: Text(level.name),
                      ),
                    ),
                  ],
                  onChanged: onLevelChanged,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<DebugRecordType?>(
                  value: type,
                  decoration: const InputDecoration(
                    labelText: 'Type',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: <DropdownMenuItem<DebugRecordType?>>[
                    const DropdownMenuItem<DebugRecordType?>(
                      value: null,
                      child: Text('All'),
                    ),
                    ...DebugRecordType.values.map(
                      (type) => DropdownMenuItem<DebugRecordType?>(
                        value: type,
                        child: Text(type.name),
                      ),
                    ),
                  ],
                  onChanged: onTypeChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// List tile for one debug record.
/// 单条调试记录的列表项。
class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record});

  final DebugRecord record;

  @override
  Widget build(BuildContext context) {
    final color = debugLevelColor(record.level);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Text(
          record.level.name.substring(0, 1).toUpperCase(),
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ),
      title: Text(record.title),
      subtitle: Text(
        '${record.type.name} · ${compactTime(record.timestamp)}'
        '${record.message == null ? '' : ' · ${record.message}'}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DebugRecordDetailPage(record: record),
          ),
        );
      },
    );
  }
}
