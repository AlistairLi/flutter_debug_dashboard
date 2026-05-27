import 'dart:convert';

/// Sanitizes arbitrary debug data into JSON-friendly values.
/// 将任意调试数据清洗为 JSON 友好的值。
Object? sanitizeDebugValue(
  Object? value, {
  Object? Function(String key, Object? value)? maskValue,
  int maxTextLength = 20000,
  String? key,
}) {
  final masked = key == null ? value : maskValue?.call(key, value) ?? value;
  if (masked == null || masked is num || masked is bool) {
    return masked;
  }
  if (masked is String) {
    if (masked.length <= maxTextLength) {
      return masked;
    }
    return '${masked.substring(0, maxTextLength)}...<truncated>';
  }
  if (masked is DateTime) {
    return masked.toIso8601String();
  }
  if (masked is Uri) {
    return masked.toString();
  }
  if (masked is Iterable) {
    return masked
        .map(
          (item) => sanitizeDebugValue(
            item,
            maskValue: maskValue,
            maxTextLength: maxTextLength,
          ),
        )
        .toList();
  }
  if (masked is Map) {
    final result = <String, Object?>{};
    for (final entry in masked.entries) {
      final stringKey = entry.key.toString();
      result[stringKey] = sanitizeDebugValue(
        entry.value,
        maskValue: maskValue,
        maxTextLength: maxTextLength,
        key: stringKey,
      );
    }
    return result;
  }
  return masked.toString();
}

/// Pretty-prints arbitrary debug data as JSON.
/// 将任意调试数据格式化为易读 JSON。
String prettyDebugJson(
  Object? value, {
  Object? Function(String key, Object? value)? maskValue,
  int maxTextLength = 20000,
}) {
  final sanitized = sanitizeDebugValue(
    value,
    maskValue: maskValue,
    maxTextLength: maxTextLength,
  );
  try {
    return const JsonEncoder.withIndent('  ').convert(sanitized);
  } catch (_) {
    return sanitized.toString();
  }
}
