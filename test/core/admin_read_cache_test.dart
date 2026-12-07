import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';

void main() {
  group('AdminReadCache', () {
    test('buildKey sắp xếp tham số nhất quán và bỏ qua giá trị null', () {
      final k1 = AdminReadCache.buildKey('user:list', {
        'status': 'ALL',
        'page': 1,
        'search': null,
      });
      final k2 = AdminReadCache.buildKey('user:list', {
        'page': 1,
        'status': 'ALL',
      });
      expect(k1, equals(k2));
      expect(k1, equals('user:list?page=1&status=ALL'));
    });

    test('cache hit khi còn trong TTL 30s và miss sau khi hết hạn', () async {
      var now = DateTime(2026, 11, 14, 10, 0, 0);
      final cache = AdminReadCache(
        defaultTtl: const Duration(seconds: 30),
        now: () => now,
      );

      var fetchCount = 0;
      Future<int> fetch() async {
        fetchCount++;
        return fetchCount * 100;
      }

      final v1 = await cache.getOrFetch<int>(key: 'dashboard:overview', fetcher: fetch);
      expect(v1, 100);
      expect(fetchCount, 1);

      // Sau 29 giây vẫn HIT
      now = now.add(const Duration(seconds: 29));
      final v2 = await cache.getOrFetch<int>(key: 'dashboard:overview', fetcher: fetch);
      expect(v2, 100);
      expect(fetchCount, 1);

      // Tại giây thứ 30 (hết TTL) -> MISS và fetch lại
      now = now.add(const Duration(seconds: 1));
      final v3 = await cache.getOrFetch<int>(key: 'dashboard:overview', fetcher: fetch);
      expect(v3, 200);
      expect(fetchCount, 2);
    });

    test('gộp nhiều yêu cầu đồng thời (in-flight coalescing) thành 1 lần gọi fetcher', () async {
      final cache = AdminReadCache();
      final completer = Completer<String>();
      var fetchCount = 0;

      Future<String> fetcher() {
        fetchCount++;
        return completer.future;
      }

      final f1 = cache.getOrFetch<String>(key: 'user:stats', fetcher: fetcher);
      final f2 = cache.getOrFetch<String>(key: 'user:stats', fetcher: fetcher);
      final f3 = cache.getOrFetch<String>(key: 'user:stats', fetcher: fetcher);

      expect(fetchCount, 1);
      expect(cache.debugInFlightCount, 1);

      completer.complete('ok-stats');
      final results = await Future.wait([f1, f2, f3]);
      expect(results, equals(['ok-stats', 'ok-stats', 'ok-stats']));
      expect(cache.debugInFlightCount, 0);
      expect(cache.containsValidKey('user:stats'), isTrue);
    });

    test('không lưu cache khi fetcher ném lỗi và cho phép gọi lại ở lần sau', () async {
      final cache = AdminReadCache();
      var attempt = 0;

      await expectLater(
        cache.getOrFetch<int>(
          key: 'tx:list',
          fetcher: () async {
            attempt++;
            throw StateError('network down');
          },
        ),
        throwsStateError,
      );

      expect(cache.debugEntryCount, 0);
      expect(cache.debugInFlightCount, 0);

      final recovered = await cache.getOrFetch<int>(
        key: 'tx:list',
        fetcher: () async {
          attempt++;
          return 42;
        },
      );
      expect(recovered, 42);
      expect(attempt, 2);
    });

    test('forceRefresh bỏ qua dữ liệu đang cache và yêu cầu in-flight cũ', () async {
      final cache = AdminReadCache();
      var seq = 0;

      final first = await cache.getOrFetch<int>(
        key: 'dashboard:cashflow',
        fetcher: () async => ++seq,
      );
      expect(first, 1);

      final refreshed = await cache.getOrFetch<int>(
        key: 'dashboard:cashflow',
        forceRefresh: true,
        fetcher: () async => ++seq,
      );
      expect(refreshed, 2);

      // Lần đọc thường ngay sau forceRefresh nhận giá trị mới nhất
      final cachedAfterRefresh = await cache.getOrFetch<int>(
        key: 'dashboard:cashflow',
        fetcher: () async => ++seq,
      );
      expect(cachedAfterRefresh, 2);
      expect(seq, 2);
    });

    test('invalidatePrefix xóa đúng nhóm prefix và chặn request in-flight cũ ghi đè cache', () async {
      final cache = AdminReadCache();
      await cache.getOrFetch<String>(key: 'merchant:list?page=1', fetcher: () async => 'm1');
      await cache.getOrFetch<String>(key: 'dashboard:overview', fetcher: () async => 'd1');

      final staleCompleter = Completer<String>();
      final inFlightOld = cache.getOrFetch<String>(
        key: 'user:list?page=1',
        fetcher: () => staleCompleter.future,
      );

      // Mutation xảy ra trước khi in-flight cũ kết thúc
      cache.invalidatePrefix('user:');

      expect(cache.containsValidKey('merchant:list?page=1'), isTrue);
      expect(cache.containsValidKey('dashboard:overview'), isTrue);

      staleCompleter.complete('stale-user-list');
      expect(await inFlightOld, 'stale-user-list');
      // Kết quả stale không được phép ghi vào cache sau invalidation
      expect(cache.containsValidKey('user:list?page=1'), isFalse);

      var reloaded = false;
      final fresh = await cache.getOrFetch<String>(
        key: 'user:list?page=1',
        fetcher: () async {
          reloaded = true;
          return 'fresh-user-list';
        },
      );
      expect(reloaded, isTrue);
      expect(fresh, 'fresh-user-list');
    });

    test('clearAll xóa sạch toàn bộ cache và đánh dấu hủy in-flight hiện tại', () async {
      final cache = AdminReadCache();
      await cache.getOrFetch<String>(key: 'dashboard:overview', fetcher: () async => 'd');
      await cache.getOrFetch<String>(key: 'merchant:list', fetcher: () async => 'm');

      final inflight = Completer<String>();
      final pending = cache.getOrFetch<String>(
        key: 'tx:list',
        fetcher: () => inflight.future,
      );

      cache.clearAll();
      expect(cache.debugEntryCount, 0);

      inflight.complete('old-tx');
      await pending;
      expect(cache.containsValidKey('tx:list'), isFalse);
    });
  });
}
