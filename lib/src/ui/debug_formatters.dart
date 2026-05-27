import 'package:flutter/material.dart';

import '../models/debug_module.dart';
import '../models/debug_record.dart';

/// Returns the display color for a record level.
/// 返回记录级别对应的展示颜色。
Color debugLevelColor(DebugRecordLevel level) {
  return switch (level) {
    DebugRecordLevel.trace => Colors.blueGrey,
    DebugRecordLevel.info => Colors.blue,
    DebugRecordLevel.warning => Colors.orange,
    DebugRecordLevel.error => Colors.red,
  };
}

/// Returns the display color for a module status.
/// 返回模块状态对应的展示颜色。
Color debugStatusColor(DebugModuleStatus status) {
  return switch (status) {
    DebugModuleStatus.normal => Colors.green,
    DebugModuleStatus.warning => Colors.orange,
    DebugModuleStatus.error => Colors.red,
    DebugModuleStatus.disabled => Colors.grey,
  };
}

/// Formats a time as HH:mm:ss.
/// 将时间格式化为 HH:mm:ss。
String compactTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
}

/// Formats a debug value for display using its optional field key.
/// 根据可选字段名格式化调试值用于展示。
String formatDebugDisplayValue(Object? value, {String? key}) {
  if (_isByteKey(key) && value is num) {
    return formatBytes(value);
  }
  return value?.toString() ?? '';
}

/// Formats a byte count with human-readable units.
/// 将字节数格式化为可读单位。
String formatBytes(num bytes) {
  final value = bytes.toDouble();
  final absoluteValue = value.abs();
  if (absoluteValue < 1024) {
    return '${_formatNumber(value)} B';
  }

  const units = <String>['KB', 'MB', 'GB', 'TB'];
  var scaled = value;
  var unitIndex = -1;
  do {
    scaled /= 1024;
    unitIndex++;
  } while (scaled.abs() >= 1024 && unitIndex < units.length - 1);

  return '${_formatNumber(scaled)} ${units[unitIndex]}';
}

bool _isByteKey(String? key) {
  return key != null && key.toLowerCase().endsWith('bytes');
}

String _formatNumber(num value) {
  final fixed = value.toStringAsFixed(value.abs() >= 10 ? 1 : 2);
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}
