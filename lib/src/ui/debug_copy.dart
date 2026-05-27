import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Copies debug text and shows a confirmation snackbar.
/// 复制调试文本并显示确认提示。
Future<void> copyDebugText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) {
    return;
  }
  ScaffoldMessenger.maybeOf(
    context,
  )?.showSnackBar(const SnackBar(content: Text('Copied')));
}
