import 'session_storage_backend_stub.dart'
    if (dart.library.js_interop) 'session_storage_backend_web.dart' as platform;

/// Lớp trừu tượng lưu trữ phiên theo vòng đời phiên duyệt web (sessionStorage).
abstract interface class SessionStorageBackend {
  String? read(String key);
  void write(String key, String value);
  void remove(String key);
  void clearLegacyLocalKeys(Iterable<String> keys);
}

SessionStorageBackend? createPlatformSessionStorageBackend() =>
    platform.createPlatformSessionStorageBackend();
