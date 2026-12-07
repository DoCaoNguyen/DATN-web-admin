import 'dart:async';

class _CacheEntry {
  final Object? value;
  final DateTime expiresAt;

  const _CacheEntry({
    required this.value,
    required this.expiresAt,
  });
}

class _InFlightEntry<T> {
  final Future<T> future;
  bool invalidated = false;

  _InFlightEntry(this.future);
}

/// Bộ nhớ đệm phía client (in-memory) cho các yêu cầu đọc Admin API.
///
/// Hỗ trợ:
/// - TTL mặc định 30 giây.
/// - Gộp yêu cầu đang chạy (in-flight coalescing) theo khóa.
/// - Cờ `forceRefresh` để bỏ qua cache hiện có.
/// - Xóa theo prefix (`invalidatePrefix`) và xóa toàn bộ (`clearAll`) an toàn cả khi có request đang in-flight.
class AdminReadCache {
  static final AdminReadCache instance = AdminReadCache();

  final Duration defaultTtl;
  final DateTime Function() _now;
  final Map<String, _CacheEntry> _entries = <String, _CacheEntry>{};
  final Map<String, _InFlightEntry<dynamic>> _inFlight =
      <String, _InFlightEntry<dynamic>>{};

  AdminReadCache({
    this.defaultTtl = const Duration(seconds: 30),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Tạo khóa cache ổn định từ prefix và tập tham số (sắp xếp khóa theo alphabet).
  static String buildKey(String prefix, [Map<String, Object?> params = const {}]) {
    if (params.isEmpty) {
      return prefix;
    }
    final keys = params.keys.toList()..sort();
    final parts = <String>[];
    for (final k in keys) {
      final v = params[k];
      if (v == null) continue;
      parts.add('${Uri.encodeQueryComponent(k)}=${Uri.encodeQueryComponent(v.toString())}');
    }
    if (parts.isEmpty) {
      return prefix;
    }
    return '$prefix?${parts.join('&')}';
  }

  /// Trả về dữ liệu từ cache nếu còn hạn; nếu đang có yêu cầu cùng khóa thì gộp future;
  /// ngược lại thực thi [fetcher] và lưu kết quả khi thành công.
  Future<T> getOrFetch<T>({
    required String key,
    required Future<T> Function() fetcher,
    Duration? ttl,
    bool forceRefresh = false,
  }) {
    final effectiveTtl = ttl ?? defaultTtl;

    if (!forceRefresh) {
      final existing = _entries[key];
      if (existing != null) {
        if (_now().isBefore(existing.expiresAt)) {
          return Future<T>.value(existing.value as T);
        }
        _entries.remove(key);
      }

      final active = _inFlight[key];
      if (active != null && !active.invalidated) {
        return (active.future as Future<T>);
      }
    } else {
      _entries.remove(key);
      final staleInFlight = _inFlight.remove(key);
      if (staleInFlight != null) {
        staleInFlight.invalidated = true;
      }
    }

    late final _InFlightEntry<T> entry;
    final future = () async {
      try {
        final result = await fetcher();
        if (!entry.invalidated && effectiveTtl > Duration.zero) {
          _entries[key] = _CacheEntry(
            value: result,
            expiresAt: _now().add(effectiveTtl),
          );
        }
        return result;
      } finally {
        if (identical(_inFlight[key], entry)) {
          _inFlight.remove(key);
        }
      }
    }();

    entry = _InFlightEntry<T>(future);
    _inFlight[key] = entry;
    return future;
  }

  /// Xóa toàn bộ cache và đánh dấu hủy ghi các yêu cầu in-flight có khóa bắt đầu bằng [prefix].
  void invalidatePrefix(String prefix) {
    final entryKeys = _entries.keys.where((k) => k.startsWith(prefix)).toList();
    for (final k in entryKeys) {
      _entries.remove(k);
    }

    final activeKeys = _inFlight.keys.where((k) => k.startsWith(prefix)).toList();
    for (final k in activeKeys) {
      final entry = _inFlight.remove(k);
      if (entry != null) {
        entry.invalidated = true;
      }
    }
  }

  /// Xóa một khóa cache cụ thể.
  void invalidateKey(String key) {
    _entries.remove(key);
    final entry = _inFlight.remove(key);
    if (entry != null) {
      entry.invalidated = true;
    }
  }

  /// Xóa sạch toàn bộ cache (dùng khi đăng xuất hoặc hết phiên).
  void clearAll() {
    _entries.clear();
    for (final entry in _inFlight.values) {
      entry.invalidated = true;
    }
    _inFlight.clear();
  }

  /// Kiểm tra khóa có còn trong cache và chưa hết hạn hay không.
  bool containsValidKey(String key) {
    final entry = _entries[key];
    if (entry == null) return false;
    if (_now().isBefore(entry.expiresAt)) return true;
    _entries.remove(key);
    return false;
  }

  int get debugEntryCount => _entries.length;
  int get debugInFlightCount => _inFlight.length;
}
