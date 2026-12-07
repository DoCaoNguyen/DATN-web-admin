import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/features/fees/data/fee_api_service.dart';

void main() {
  group('FeeApiService - Đa đối tượng & Cache', () {
    test('read, preview, update và history truyền role & key đúng và cache tách biệt theo role', () async {
      final cache = AdminReadCache();
      await cache.getOrFetch<String>(
        key: 'merchant:fee-config?id=m1',
        fetcher: () async => 'cached',
      );
      await cache.getOrFetch<String>(
        key: 'report:overview',
        fetcher: () async => 'cached',
      );

      final calls = <Uri>[];
      final methods = <String>[];
      final api = FeeApiService(
        token: 'adm-tok',
        cache: cache,
        client: MockClient((req) async {
          calls.add(req.url);
          methods.add(req.method);
          expect(req.headers['Authorization'], 'Bearer adm-tok');
          if (req.url.path.endsWith('/history')) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'items': [],
                  'pagination': {'total_items': 0, 'limit': 50, 'offset': 0},
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {'config': {}, 'simulation': []},
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      // read tách cache giữa MERCHANT và USER
      await api.read(role: 'MERCHANT');
      await api.read(role: 'MERCHANT'); // cache hit
      await api.read(role: 'USER');
      await api.read(role: 'USER'); // cache hit

      expect(calls.length, 2);
      expect(calls[0].queryParameters['role'], 'MERCHANT');
      expect(calls[1].queryParameters['role'], 'USER');

      await api.preview({'rate_bps': 100}, role: 'USER');
      expect(methods.last, 'POST');
      expect(calls.last.path, endsWith('/fee-config/default/preview'));
      expect(calls.last.queryParameters['role'], 'USER');

      await api.history(0, role: 'USER');
      expect(calls.last.path, endsWith('/fee-config/history'));
      expect(calls.last.queryParameters['key'], 'USER_FEE_CONFIG');

      await api.history(50, role: 'MERCHANT');
      expect(calls.last.queryParameters['key'], 'MERCHANT_FEE_CONFIG');
      expect(calls.last.queryParameters['offset'], '50');

      await api.update({'rate_bps': 120}, 'Điều chỉnh phí user', role: 'USER');
      expect(methods.last, 'PUT');
      expect(calls.last.queryParameters['role'], 'USER');

      // Xóa cả fee:, merchant: và report: cache prefixes
      expect(cache.containsValidKey('merchant:fee-config?id=m1'), isFalse);
      expect(cache.containsValidKey('report:overview'), isFalse);
      await api.read(role: 'USER');
      expect(calls.length, 7);
    });
  });
}
