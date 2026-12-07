import 'package:web/web.dart' as web;

import 'session_storage_backend.dart';

class _BrowserSessionStorageBackend implements SessionStorageBackend {
  const _BrowserSessionStorageBackend();

  @override
  String? read(String key) {
    try {
      return web.window.sessionStorage.getItem(key);
    } catch (_) {
      return null;
    }
  }

  @override
  void write(String key, String value) {
    web.window.sessionStorage.setItem(key, value);
  }

  @override
  void remove(String key) {
    try {
      web.window.sessionStorage.removeItem(key);
    } catch (_) {}
  }

  @override
  void clearLegacyLocalKeys(Iterable<String> keys) {
    try {
      final local = web.window.localStorage;
      for (final key in keys) {
        local.removeItem(key);
      }
    } catch (_) {}
  }
}

SessionStorageBackend? createPlatformSessionStorageBackend() =>
    const _BrowserSessionStorageBackend();
