import 'package:flutter/material.dart';

import '../debug_dashboard.dart';
import '../debug_dashboard_controller.dart';
import '../debug_dashboard_floating_overlay.dart';
import '../debug_floating_metric.dart';
import '../models/debug_module.dart';
import 'debug_confirm.dart';
import 'debug_formatters.dart';
import 'debug_module_page.dart';

/// Main dashboard page that lists registered debug modules.
/// 展示已注册调试模块列表的 dashboard 首页。
class DebugDashboardPage extends StatefulWidget {
  /// Creates a dashboard page.
  /// 创建 dashboard 页面。
  DebugDashboardPage({
    super.key,
    DebugDashboardController? controller,
    this.floatingMetrics = const <DebugFloatingMetric>[],
  }) : controller = controller ?? DebugDashboard.instance;

  /// Controller used by this page.
  /// 该页面使用的控制器。
  final DebugDashboardController controller;

  /// Metrics rendered in the floating window.
  /// 悬浮窗展示的实时数据。
  final List<DebugFloatingMetric> floatingMetrics;

  @override
  State<DebugDashboardPage> createState() => _DebugDashboardPageState();
}

/// State for filtering and rendering the module list.
/// 用于过滤和渲染模块列表的状态。
class _DebugDashboardPageState extends State<DebugDashboardPage> {
  String _keyword = '';

  @override
  void didUpdateWidget(covariant DebugDashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.floatingMetrics != widget.floatingMetrics &&
        widget.floatingMetrics.isNotEmpty &&
        DebugDashboardFloatingOverlayController.isShowing) {
      DebugDashboardFloatingOverlayController.updateMetrics(
        widget.floatingMetrics,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final modules = _filteredModules(widget.controller.modules);
          return Scaffold(
            appBar: AppBar(
              title: const Text('Debug Dashboard'),
              actions: <Widget>[
                ValueListenableBuilder<bool>(
                  valueListenable:
                      DebugDashboardFloatingOverlayController.visibility,
                  builder: (context, isVisible, _) {
                    return IconButton(
                      tooltip: isVisible
                          ? 'Hide floating metrics'
                          : 'Show floating metrics',
                      onPressed: () {
                        if (isVisible) {
                          DebugDashboardFloatingOverlayController.hide();
                        } else {
                          DebugDashboardFloatingOverlayController.show(
                            context,
                            metrics: widget.floatingMetrics.isEmpty
                                ? null
                                : widget.floatingMetrics,
                          );
                        }
                      },
                      icon: Icon(
                        isVisible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    );
                  },
                ),
                IconButton(
                  tooltip: 'Clear all',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final confirmed = await confirmDebugDestructiveAction(
                      context,
                      title: 'Clear debug data?',
                      message:
                          'This will delete all debug modules and historical records.',
                      confirmLabel: 'Clear',
                    );
                    if (confirmed) {
                      widget.controller.clear();
                    }
                  },
                ),
              ],
            ),
            body: Column(
              children: <Widget>[
                _Header(controller: widget.controller),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search modules',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (value) => setState(() => _keyword = value),
                  ),
                ),
                Expanded(
                  child: modules.isEmpty
                      ? const Center(child: Text('No debug modules'))
                      : ListView.builder(
                          itemCount: modules.length,
                          itemBuilder: (context, index) {
                            final module = modules[index];
                            return _ModuleTile(
                              module: module,
                              recordCount: widget.controller.recordCountFor(
                                module.id,
                              ),
                              errorCount: widget.controller.errorCountFor(
                                module.id,
                              ),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => DebugModulePage(
                                      controller: widget.controller,
                                      moduleId: module.id,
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
        },
      ),
    );
  }

  List<DebugModule> _filteredModules(List<DebugModule> modules) {
    final keyword = _keyword.trim().toLowerCase();
    if (keyword.isEmpty) {
      return modules;
    }
    return modules.where((module) {
      return module.id.toLowerCase().contains(keyword) ||
          module.title.toLowerCase().contains(keyword) ||
          module.tags.any((tag) => tag.toLowerCase().contains(keyword));
    }).toList();
  }
}

/// Header showing collection state and the collection switch.
/// 显示采集状态和采集开关的头部区域。
class _Header extends StatelessWidget {
  const _Header({required this.controller});

  final DebugDashboardController controller;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Collect ${controller.collectEnabled ? 'on' : 'off'} · '
                'Visible ${controller.visibleEnabled ? 'on' : 'off'}',
              ),
            ),
            Switch(
              value: controller.collectEnabled,
              onChanged: controller.setCollectEnabled,
            ),
          ],
        ),
      ),
    );
  }
}

/// List tile for one debug module.
/// 单个调试模块的列表项。
class _ModuleTile extends StatelessWidget {
  const _ModuleTile({
    required this.module,
    required this.recordCount,
    required this.errorCount,
    required this.onTap,
  });

  final DebugModule module;
  final int recordCount;
  final int errorCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = debugStatusColor(module.status);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(Icons.bug_report, color: color),
      ),
      title: Text(module.title),
      subtitle: Text(
        '${module.id} · $recordCount records · $errorCount errors · '
        '${compactTime(module.updatedAt)}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
