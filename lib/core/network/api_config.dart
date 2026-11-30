import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

import '../../core/storage/local_store.dart';

abstract final class ApiConfig {
  static const _override = String.fromEnvironment('API_BASE_URL');
  static const _defaultAndroidUrl = 'https://api.kawangizi.my.id';
  static const _defaultUrl = 'https://api.kawangizi.my.id';

  static Future<void> initialize() async {
    final stored = await LocalStore.getBaseUrl();
    LocalStore.setCachedBaseUrl(stored);
  }

  static String get baseUrl {
    final stored = LocalStore.getBaseUrlSync();
    if (stored != null && stored.isNotEmpty) {
      return stored.replaceAll(RegExp(r'/+$'), '');
    }
    if (_override.trim().isNotEmpty) {
      return _override.trim().replaceAll(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return _defaultAndroidUrl;
    }
    return _defaultUrl;
  }

  static Future<void> setBaseUrl(String url) async {
    final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
    await LocalStore.setBaseUrl(trimmed);
    LocalStore.setCachedBaseUrl(trimmed);
  }

  static Future<void> clearBaseUrl() async {
    await LocalStore.clearBaseUrl();
    LocalStore.setCachedBaseUrl(null);
  }
}
