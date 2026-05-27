import 'package:flutter/widgets.dart';

/// A user-triggered operation shown inside a debug module.
/// 显示在调试模块中的用户触发操作。
class DebugAction {
  /// Creates a module action.
  /// 创建模块操作。
  const DebugAction({
    required this.id,
    required this.title,
    required this.onInvoke,
    this.description,
    this.destructive = false,
  });

  /// Stable action identifier within a module.
  /// 模块内稳定的操作标识。
  final String id;

  /// User-facing action title.
  /// 面向用户展示的操作标题。
  final String title;

  /// Optional helper text explaining what the action does.
  /// 可选的操作说明文本。
  final String? description;

  /// Whether this action performs a destructive operation.
  /// 该操作是否属于破坏性操作。
  final bool destructive;

  /// Callback invoked when the user taps the action button.
  /// 用户点击操作按钮时调用的回调。
  final Future<void> Function(BuildContext context) onInvoke;
}
