import 'package:shared_preferences/shared_preferences.dart';

/// String key-value storage used for dashboard snapshots.
/// 用于 dashboard 快照的字符串键值存储抽象。
abstract class DebugDashboardStorage {
  /// Creates a storage implementation.
  /// 创建一个存储实现。
  const DebugDashboardStorage();

  /// Reads a value by key.
  /// 根据 key 读取值。
  Future<String?> read(String key);

  /// Writes a value by key.
  /// 根据 key 写入值。
  Future<void> write(String key, String value);

  /// Deletes a value by key.
  /// 根据 key 删除值。
  Future<void> delete(String key);
}

/// [DebugDashboardStorage] backed by `shared_preferences`.
/// 基于 `shared_preferences` 的 [DebugDashboardStorage] 实现。
class SharedPreferencesDebugDashboardStorage extends DebugDashboardStorage {
  /// Creates a shared-preferences storage implementation.
  /// 创建 shared-preferences 存储实现。
  const SharedPreferencesDebugDashboardStorage();

  /// Reads a string value from shared preferences.
  /// 从 shared preferences 中读取字符串值。
  @override
  Future<String?> read(String key) async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(key);
  }

  /// Writes a string value to shared preferences.
  /// 向 shared preferences 写入字符串值。
  @override
  Future<void> write(String key, String value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(key, value);
  }

  /// Removes a string value from shared preferences.
  /// 从 shared preferences 删除字符串值。
  @override
  Future<void> delete(String key) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(key);
  }
}
