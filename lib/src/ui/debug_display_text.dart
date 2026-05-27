import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'debug_formatters.dart';

/// Displays a formatted value and opens http/https strings as links.
/// 显示格式化后的值，并将 http/https 字符串作为链接打开。
class DebugDisplayText extends StatelessWidget {
  /// Creates a display text widget.
  /// 创建展示文本组件。
  const DebugDisplayText({
    super.key,
    required this.value,
    this.valueKey,
    this.maxLines,
  });

  /// Raw value to display.
  /// 需要展示的原始值。
  final Object? value;

  /// Optional value key used for key-aware formatting.
  /// 可选的字段名，用于按字段格式化。
  final String? valueKey;

  /// Optional maximum number of text lines.
  /// 可选的最大文本行数。
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final text = formatDebugDisplayValue(value, key: valueKey);
    final uri = _httpUri(value);
    if (uri == null) {
      return SelectableText(text, maxLines: maxLines);
    }
    final color = Theme.of(context).colorScheme.primary;
    return SelectableText(
      text,
      style: TextStyle(
        color: color,
        decoration: TextDecoration.underline,
        decorationColor: color,
      ),
      maxLines: maxLines,
      onTap: () {
        launchUrl(uri, mode: LaunchMode.externalApplication);
      },
    );
  }

  Uri? _httpUri(Object? value) {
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
