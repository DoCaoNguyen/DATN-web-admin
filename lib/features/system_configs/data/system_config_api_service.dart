import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/cache/admin_read_cache.dart';
import '../../../core/network/api_constants.dart';
import '../models/system_config_models.dart';

/// API client for `/api/v2/admin/system-configs/*` with 30s read caching.
class SystemConfigApiService {
  static const String cachePrefix = 'system-config:';
  static const Duration cacheTtl = Duration(seconds: 30);

  final dynamic _client;
  final String? token;
  final AdminReadCache _cache;

  SystemConfigApiService({dynamic client, this.token, AdminReadCache? cache})
      : _client = client ?? http.Client(),
        _cache =
            cache ??
            (client == null ? AdminReadCache.instance : AdminReadCache());

  AdminReadCache get cache => _cache;

  Future<Map<String, dynamic>> _request(
    String method,
    String url, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse(url);
    final headers = ApiConstants.headersWithAuth(token);
    late final http.Response response;

    if (method == 'GET') {
      response = await _client.get(uri, headers: headers);
    } else if (method == 'POST') {
      response = await _client.post(
        uri,
        headers: headers,
        body: jsonEncode(body ?? const <String, dynamic>{}),
      );
    } else {
      response = await _client.put(
        uri,
        headers: headers,
        body: jsonEncode(body ?? const <String, dynamic>{}),
      );
    }

    final rawText = utf8.decode(response.bodyBytes);
    final dynamic decoded = rawText.isEmpty ? const <String, dynamic>{} : jsonDecode(rawText);
    final map = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : const <String, dynamic>{};

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        map['message']?.toString() ?? 'Không thể xử lý yêu cầu cấu hình hệ thống',
      );
    }

    final data = map['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const <String, dynamic>{};
  }

  Future<List<SystemConfigItem>> listConfigs({bool forceRefresh = false}) async {
    final key = '${cachePrefix}list';
    return _cache.getOrFetch<List<SystemConfigItem>>(
      key: key,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _request('GET', ApiConstants.adminSystemConfigs);
        final rawItems = data['items'] is List ? data['items'] as List : const [];
        return rawItems
            .whereType<Map>()
            .map((e) => SystemConfigItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      },
    );
  }

  Future<SystemConfigItem> getConfig(
    String key, {
    bool forceRefresh = false,
  }) async {
    final cacheKey = AdminReadCache.buildKey('${cachePrefix}item', {'key': key});
    return _cache.getOrFetch<SystemConfigItem>(
      key: cacheKey,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _request('GET', ApiConstants.adminSystemConfigItem(key));
        return SystemConfigItem.fromJson(data);
      },
    );
  }

  Future<SystemConfigPreviewResult> previewConfig(
    String key,
    Map<String, dynamic> config,
  ) async {
    final data = await _request(
      'POST',
      ApiConstants.adminSystemConfigPreview(key),
      body: {'config': config},
    );
    return SystemConfigPreviewResult.fromJson(data);
  }

  Future<Map<String, dynamic>> updateConfig(
    String key,
    Map<String, dynamic> config, {
    required String reason,
  }) async {
    final data = await _request(
      'PUT',
      ApiConstants.adminSystemConfigItem(key),
      body: {
        'config': config,
        'reason': reason,
      },
    );
    _cache.invalidatePrefix(cachePrefix);
    return data;
  }

  Future<SystemConfigHistoryPage> getHistory({
    String? key,
    int limit = 20,
    int offset = 0,
    bool forceRefresh = false,
  }) async {
    final cleanKey = (key ?? '').trim();
    final cacheKey = AdminReadCache.buildKey('${cachePrefix}history', {
      'key': cleanKey,
      'limit': '$limit',
      'offset': '$offset',
    });

    return _cache.getOrFetch<SystemConfigHistoryPage>(
      key: cacheKey,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final queryParams = <String, String>{
          'limit': '$limit',
          'offset': '$offset',
          if (cleanKey.isNotEmpty) 'key': cleanKey,
        };
        final uri = Uri.parse(ApiConstants.adminSystemConfigHistory)
            .replace(queryParameters: queryParams);
        final data = await _request('GET', uri.toString());
        return SystemConfigHistoryPage.fromJson(data);
      },
    );
  }
}
