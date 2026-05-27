import 'debug_dashboard_config.dart';
import 'debug_dashboard_controller.dart';
import 'models/debug_action.dart';
import 'models/debug_module.dart';
import 'models/debug_module_detail.dart';
import 'models/debug_record.dart';

/// Static convenience facade backed by [instance].
/// 基于 [instance] 的全局静态便捷入口。
class DebugDashboard {
  DebugDashboard._();

  /// Global default dashboard controller.
  /// 全局默认的 dashboard 控制器。
  static final DebugDashboardController instance = DebugDashboardController();

  /// Whether debug data collection is currently enabled.
  /// 当前是否允许采集调试数据。
  static bool get collectEnabled => instance.collectEnabled;

  /// Whether debug UI visibility is currently enabled.
  /// 当前是否允许显示调试界面。
  static bool get visibleEnabled => instance.visibleEnabled;

  /// Applies configuration to the global controller.
  /// 将配置应用到全局控制器。
  static void configure(DebugDashboardConfig config) {
    instance.configure(config);
  }

  /// Registers or updates a debug module on the global controller.
  /// 在全局控制器上注册或更新调试模块。
  static void registerModule(DebugModule module) {
    instance.registerModule(module);
  }

  /// Updates fields of a registered module.
  /// 更新已注册模块的字段。
  static void updateModule(
    String moduleId, {
    String? title,
    String? description,
    List<String>? tags,
    DebugModuleStatus? status,
    Map<String, Object?>? summary,
    List<DebugAction>? actions,
    List<DebugModuleDetail>? details,
  }) {
    instance.updateModule(
      moduleId,
      title: title,
      description: description,
      tags: tags,
      status: status,
      summary: summary,
      actions: actions,
      details: details,
    );
  }

  /// Updates a named detail list attached to a module.
  /// 更新模块下指定名称的详情列表。
  static void updateModuleDetail(
    String moduleId, {
    required String detailId,
    required String title,
    String? summaryKey,
    String? imageUrlKey,
    List<String> summaryFields = const <String>[],
    required List<Map<String, Object?>> records,
    List<String> fields = const <String>[],
  }) {
    instance.updateModuleDetail(
      moduleId,
      detailId: detailId,
      title: title,
      summaryKey: summaryKey,
      imageUrlKey: imageUrlKey,
      summaryFields: summaryFields,
      records: records,
      fields: fields,
    );
  }

  /// Adds a record to the global controller.
  /// 向全局控制器添加一条记录。
  static void addRecord(DebugRecord record) {
    instance.addRecord(record);
  }

  /// Clears records and status for one module.
  /// 清空单个模块的记录并重置状态。
  static void clearModule(String moduleId) {
    instance.clearModule(moduleId);
  }

  /// Clears all modules, records, details, and persisted local data.
  /// 清空所有模块、记录、详情以及本地持久化数据。
  static void clear() {
    instance.clear();
  }
}
