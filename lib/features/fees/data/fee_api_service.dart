import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/cache/admin_read_cache.dart';
import '../../../core/network/api_constants.dart';

class FeeApiService {
  final dynamic client;
  final String? token;
  final AdminReadCache _cache;

  FeeApiService({dynamic client, this.token, AdminReadCache? cache})
    : client = client ?? http.Client(),
      _cache =
          cache ?? (client == null ? AdminReadCache.instance : AdminReadCache());

  AdminReadCache get cache => _cache;
  static const samples = [
    100000,
    200000,
    200001,
    250000,
    500000,
    1000000,
    1000001,
    1200000,
    1500000,
  ];
  Future<Map<String, dynamic>> call(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('${ApiConstants.adminMerchants}/fee-config/$path');
    final headers = ApiConstants.headersWithAuth(token);
    final http.Response response = method == 'GET'
        ? await client.get(uri, headers: headers)
        : method == 'PUT'
        ? await client.put(uri, headers: headers, body: jsonEncode(body))
        : await client.post(uri, headers: headers, body: jsonEncode(body));
    final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode != 200) {
      throw Exception(decoded['message'] ?? 'Không thể tải cấu hình phí');
    }
    return Map<String, dynamic>.from(decoded['data'] as Map);
  }

  String _normalizeRole(String role) =>
      role.trim().toUpperCase() == 'USER' ? 'USER' : 'MERCHANT';

  String _historyKeyForRole(String role) =>
      _normalizeRole(role) == 'USER'
          ? 'USER_FEE_CONFIG'
          : 'MERCHANT_FEE_CONFIG';

  Future<Map<String, dynamic>> read({
    String role = 'MERCHANT',
    bool forceRefresh = false,
  }) {
    final normalizedRole = _normalizeRole(role);
    final key = AdminReadCache.buildKey('fee:default', {'role': normalizedRole});
    return _cache.getOrFetch<Map<String, dynamic>>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () =>
          call('default?role=${Uri.encodeQueryComponent(normalizedRole)}'),
    );
  }

  Future<Map<String, dynamic>> preview(
    Map<String, dynamic> config, {
    String role = 'MERCHANT',
  }) {
    final normalizedRole = _normalizeRole(role);
    return call(
      'default/preview?role=${Uri.encodeQueryComponent(normalizedRole)}',
      method: 'POST',
      body: {'config': config, 'sample_amounts': samples},
    );
  }

  Future<Map<String, dynamic>> update(
    Map<String, dynamic> config,
    String reason, {
    String role = 'MERCHANT',
  }) async {
    final normalizedRole = _normalizeRole(role);
    final result = await call(
      'default?role=${Uri.encodeQueryComponent(normalizedRole)}',
      method: 'PUT',
      body: {'config': config, 'reason': reason, 'sample_amounts': samples},
    );
    _cache.invalidatePrefix('fee:');
    _cache.invalidatePrefix('merchant:');
    _cache.invalidatePrefix('report:');
    _cache.invalidatePrefix('reports:');
    return result;
  }

  Future<Map<String, dynamic>> history(
    int offset, {
    String role = 'MERCHANT',
    String? key,
    bool forceRefresh = false,
  }) {
    final configKey =
        (key != null && key.trim().isNotEmpty)
            ? key.trim()
            : _historyKeyForRole(role);
    final cacheKey = AdminReadCache.buildKey('fee:history', {
      'offset': offset,
      'key': configKey,
    });
    return _cache.getOrFetch<Map<String, dynamic>>(
      key: cacheKey,
      forceRefresh: forceRefresh,
      fetcher: () => call(
        'history?action=SYSTEM_FEE_CONFIG_UPDATED&key=${Uri.encodeQueryComponent(configKey)}&limit=50&offset=$offset',
      ),
    );
  }
}
