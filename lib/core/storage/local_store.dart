import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalStore {
  LocalStore._({SharedPreferences? preferences}) : _prefs = preferences;

  static final LocalStore _instance = LocalStore._();

  static LocalStore get instance => _instance;

  SharedPreferences? _prefs;

  static const forumKey = 'forum_posts';
  static const legacyForumKey = '@kawangizi_community_posts';
  static const baseUrlKey = 'api_base_url';

  Future<SharedPreferences> get _preferences async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<String?> getString(String key) async => (await _preferences).getString(key);

  Future<void> setString(String key, String value) async {
    await (await _preferences).setString(key, value);
  }

  Future<void> remove(String key) async {
    await (await _preferences).remove(key);
  }

  Future<List<Map<String, dynamic>>?> getJsonList(String key) async {
    final prefs = await _preferences;
    var raw = prefs.getString(key);
    if (raw == null && key == forumKey) raw = prefs.getString(legacyForumKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> setJsonList(String key, List<Map<String, dynamic>> value) async {
    final prefs = await _preferences;
    final raw = jsonEncode(value);
    await prefs.setString(key, raw);
    if (key == forumKey) await prefs.setString(legacyForumKey, raw);
  }

  // Base URL methods - static for easy access
  static Future<String?> getBaseUrl() async => await instance.getString(baseUrlKey);

  static Future<void> setBaseUrl(String url) async => await instance.setString(baseUrlKey, url);

  static Future<void> clearBaseUrl() async => await instance.remove(baseUrlKey);

  // Synchronous accessor for cached value (call after initialize)
  static String? _cachedBaseUrl;

  static String? getBaseUrlSync() => _cachedBaseUrl;

  static void setCachedBaseUrl(String? url) => _cachedBaseUrl = url;
}
