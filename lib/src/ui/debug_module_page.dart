import 'package:flutter/material.dart';

import '../debug_dashboard_controller.dart';
import '../models/debug_action.dart';
import '../models/debug_module.dart';
import '../models/debug_module_detail.dart';
import '../models/debug_record.dart';
import 'debug_confirm.dart';
import 'debug_copy.dart';
import 'debug_display_text.dart';
import 'debug_module_detail_page.dart';
import 'debug_record_detail_page.dart';

/// Page that displays one debug module.
/// 展示单个调试模块的页面。
class DebugModulePage extends StatelessWidget {
  /// Creates a module page.
  /// 创建模块页面。
  const DebugModulePage({
    super.key,
    required this.controller,
    required this.moduleId,
  });

  /// Controller that owns module data.
  /// 持有模块数据的控制器。
  final DebugDashboardController controller;

  /// Module id to display.
  /// 需要展示的模块 id。
  final String moduleId;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final matches = controller.modules.where(
            (module) => module.id == moduleId,
          );
          final module = matches.isEmpty ? null : matches.first;
          if (module == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Debug Module')),
              body: const Center(child: Text('Module not found')),
            );
          }
          final records = controller.recordsFor(moduleId);
          final errors = records.where((record) => record.isError).toList();
          return DefaultTabController(
            length: 2,
            child: Scaffold(
              appBar: AppBar(
                title: Text(module.title),
                actions: <Widget>[
                  IconButton(
                    tooltip: 'Copy module JSON',
                    icon: const Icon(Icons.copy),
                    onPressed: () =>
                        copyDebugText(context, module.toJson().toString()),
                  ),
                  IconButton(
                    tooltip: 'Clear module',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final confirmed = await confirmDebugDestructiveAction(
                        context,
                        title: 'Clear module data?',
                        message:
                            'This will delete historical records for ${module.title}.',
                        confirmLabel: 'Clear',
                      );
                      if (confirmed) {
                        controller.clearModule(moduleId);
                      }
                    },
                  ),
                ],
                bottom: const TabBar(
                  tabs: <Widget>[
                    Tab(text: 'Overview'),
                    Tab(text: 'Errors'),
                  ],
                ),
              ),
              body: TabBarView(
                children: <Widget>[
                  _OverviewTab(controller: controller, module: module),
                  _RecordList(records: errors, controller: controller),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Overview tab showing description, actions, and summary.
/// 展示说明、操作和汇总数据的 Overview 标签页。
class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.controller, required this.module});

  final DebugDashboardController controller;
  final DebugModule module;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        if (module.description != null && module.description!.isNotEmpty) ...[
          Text(module.description!),
          const SizedBox(height: 16),
        ],
        if (module.actions.isNotEmpty) ...[
          _ActionsSection(actions: module.actions),
          const SizedBox(height: 16),
        ],
        _SummarySection(controller: controller, module: module),
      ],
    );
  }
}

/// Card that renders the module summary.
/// 渲染模块汇总数据的卡片。
class _SummarySection extends StatelessWidget {
  const _SummarySection({required this.controller, required this.module});

  final DebugDashboardController controller;
  final DebugModule module;

  @override
  Widget build(BuildContext context) {
    final updatedAt = module.summary['updatedAt'];
    final summaryEntries = module.summary.entries
        .where((entry) => entry.key != 'updatedAt')
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Summary', style: Theme.of(context).textTheme.titleMedium),
        if (updatedAt != null) ...[
          const SizedBox(height: 6),
          _UpdatedAtText(value: updatedAt),
        ],
        const SizedBox(height: 8),
        if (summaryEntries.isEmpty)
          const Text('No summary data')
        else
          for (final entry in summaryEntries)
            _SummaryEntry(
              controller: controller,
              module: module,
              title: entry.key,
              value: entry.value,
            ),
      ],
    );
  }
}

/// Summary timestamp text shown below the Summary title.
/// 显示在 Summary 标题下方的更新时间文本。
class _UpdatedAtText extends StatelessWidget {
  const _UpdatedAtText({required this.value});

  final Object? value;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return DefaultTextStyle.merge(
      style: textStyle,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('updatedAt: '),
          Expanded(
            child: DebugDisplayText(value: value, valueKey: 'updatedAt'),
          ),
        ],
      ),
    );
  }
}

/// One summary entry that may navigate to a detail list.
/// 单个汇总条目，可跳转到详情列表。
class _SummaryEntry extends StatelessWidget {
  const _SummaryEntry({
    required this.controller,
    required this.module,
    required this.title,
    required this.value,
  });

  final DebugDashboardController controller;
  final DebugModule module;
  final String title;
  final Object? value;

  @override
  Widget build(BuildContext context) {
    final detail = _detailForSummaryKey();
    final child = value is Map
        ? _SummaryGroup(
            title: title,
            value: value! as Map,
            showChevron: detail != null,
          )
        : _SummaryValue(title: title, value: value);
    if (detail == null) {
      return _SummaryCard(child: child);
    }
    return _SummaryCard(
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DebugModuleDetailPage(
                controller: controller,
                moduleId: module.id,
                detailId: detail.id,
              ),
            ),
          );
        },
        child: child,
      ),
    );
  }

  DebugModuleDetail? _detailForSummaryKey() {
    for (final detail in module.details) {
      if (detail.summaryKey == title) {
        return detail;
      }
    }
    return null;
  }
}

/// Card wrapper for one summary item.
/// 单个 Summary 条目的卡片外层。
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    );
  }
}

/// Simple non-map summary value row.
/// 简单的非 Map 汇总值行。
class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.title, required this.value});

  final String title;
  final Object? value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 130,
          child: SelectableText(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: DebugDisplayText(value: value, valueKey: title),
        ),
      ],
    );
  }
}

/// Nested map summary group.
/// 嵌套 Map 汇总分组。
class _SummaryGroup extends StatelessWidget {
  const _SummaryGroup({
    required this.title,
    required this.value,
    required this.showChevron,
  });

  final String title;
  final Map<dynamic, dynamic> value;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
            if (showChevron) const Icon(Icons.chevron_right, size: 18),
          ],
        ),
        const SizedBox(height: 6),
        for (final entry in value.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 130,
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
          ),
      ],
    );
  }
}

/// List of module actions.
/// 模块操作列表。
class _ActionsSection extends StatefulWidget {
  const _ActionsSection({required this.actions});

  final List<DebugAction> actions;

  @override
  State<_ActionsSection> createState() => _ActionsSectionState();
}

/// State that tracks currently running actions.
/// 跟踪当前正在执行操作的状态。
class _ActionsSectionState extends State<_ActionsSection> {
  final Set<String> _runningActionIds = <String>{};

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Actions', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final action in widget.actions)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ActionTile(
              action: action,
              running: _runningActionIds.contains(action.id),
              onInvoke: () => _invokeAction(action),
            ),
          ),
      ],
    );
  }

  Future<void> _invokeAction(DebugAction action) async {
    if (_runningActionIds.contains(action.id)) {
      return;
    }
    setState(() => _runningActionIds.add(action.id));
    try {
      await action.onInvoke(context);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${action.title} completed')));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${action.title} failed: $error')));
    } finally {
      if (mounted) {
        setState(() => _runningActionIds.remove(action.id));
      }
    }
  }
}

/// Card for one module action.
/// 单个模块操作的卡片。
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.action,
    required this.running,
    required this.onInvoke,
  });

  final DebugAction action;
  final bool running;
  final VoidCallback onInvoke;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final foregroundColor = action.destructive ? colorScheme.error : null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    action.title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (action.description != null &&
                      action.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(action.description!),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              style: foregroundColor == null
                  ? null
                  : OutlinedButton.styleFrom(foregroundColor: foregroundColor),
              onPressed: running ? null : onInvoke,
              icon: running
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.play_arrow),
              label: Text(running ? 'Running' : 'Run'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Error record list retained for the Errors tab.
/// Errors 标签页保留的错误记录列表。
class _RecordList extends StatelessWidget {
  const _RecordList({required this.records, required this.controller});

  final List<DebugRecord> records;
  final DebugDashboardController controller;

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return const Center(child: Text('No records'));
    }
    return ListView.builder(
      itemCount: records.length,
      itemBuilder: (context, index) {
        final record = records[records.length - 1 - index];
        return ListTile(
          title: Text(record.title),
          subtitle: Text(record.message ?? record.type.name),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => DebugRecordDetailPage(record: record),
              ),
            );
          },
        );
      },
    );
  }
}
