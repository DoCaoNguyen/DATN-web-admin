import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../../../core/cache/admin_read_cache.dart';
import '../../../core/network/api_constants.dart';
import '../models/postpaid_admin_models.dart';

class PostpaidAdminApiService {
  static const String cachePrefix = 'postpaid:';
  static const Duration cacheTtl = Duration(seconds: 30);

  final dynamic _client;
  final String? token;
  final AdminReadCache _cache;

  PostpaidAdminApiService({
    dynamic client,
    this.token,
    AdminReadCache? cache,
  }) : _client = client ?? http.Client(),
       _cache =
           cache ??
           (client == null ? AdminReadCache.instance : AdminReadCache());

  AdminReadCache get cache => _cache;

  Future<Map<String, dynamic>> _requestJson(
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

    final raw = utf8.decode(response.bodyBytes);
    final dynamic decoded = raw.isEmpty ? const <String, dynamic>{} : jsonDecode(raw);
    final map = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : const <String, dynamic>{};

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        map['message']?.toString() ?? 'Không thể xử lý yêu cầu quản lý Ví trả sau',
      );
    }

    final data = map['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const <String, dynamic>{};
  }

  Future<PostpaidOverviewModel> getOverview({bool forceRefresh = false}) {
    const cacheKey = '${cachePrefix}overview';
    return _cache.getOrFetch(
      key: cacheKey,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _requestJson('GET', ApiConstants.adminPostpaidOverview);
        return PostpaidOverviewModel.fromJson(data);
      },
    );
  }

  Future<PostpaidPaginatedList<PostpaidWalletItem>> listWallets({
    String? status,
    String? lockReason,
    String? search,
    String sortBy = 'updated_at',
    String sortDir = 'desc',
    int limit = 20,
    int offset = 0,
    bool forceRefresh = false,
  }) {
    final query = <String, String>{
      'limit': '$limit',
      'offset': '$offset',
      'sort_by': sortBy,
      'sort_dir': sortDir,
      if (status != null && status.isNotEmpty && status != 'ALL') 'status': status,
      if (lockReason != null && lockReason.isNotEmpty && lockReason != 'ALL')
        'lock_reason': lockReason,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final uri = Uri.parse(ApiConstants.adminPostpaidWallets).replace(
      queryParameters: query,
    );
    final cacheKey = '${cachePrefix}wallets:${uri.query}';

    return _cache.getOrFetch(
      key: cacheKey,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _requestJson('GET', uri.toString());
        final rawItems = data['items'] is List ? data['items'] as List : const [];
        final pagination = data['pagination'] is Map
            ? Map<String, dynamic>.from(data['pagination'] as Map)
            : const <String, dynamic>{};
        return PostpaidPaginatedList(
          items: rawItems
              .whereType<Map>()
              .map((e) => PostpaidWalletItem.fromJson(Map<String, dynamic>.from(e)))
              .toList(),
          limit: (pagination['limit'] as num?)?.toInt() ?? limit,
          offset: (pagination['offset'] as num?)?.toInt() ?? offset,
          totalItems: (pagination['total_items'] as num?)?.toInt() ?? rawItems.length,
          hasMore: pagination['has_more'] == true,
        );
      },
    );
  }

  Future<PostpaidWalletDetailModel> getWalletDetail(
    String userId, {
    bool forceRefresh = false,
  }) {
    final cacheKey = '${cachePrefix}wallet:$userId';
    return _cache.getOrFetch(
      key: cacheKey,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _requestJson(
          'GET',
          ApiConstants.adminPostpaidWalletDetail(userId),
        );
        return PostpaidWalletDetailModel.fromJson(data);
      },
    );
  }

  Future<PostpaidPaginatedList<PostpaidEntryItem>> listEntries({
    String? action,
    String? userId,
    String? cycleMonth,
    String? startDate,
    String? endDate,
    String? search,
    int limit = 25,
    int offset = 0,
    bool forceRefresh = false,
  }) {
    final query = <String, String>{
      'limit': '$limit',
      'offset': '$offset',
      if (action != null && action.isNotEmpty && action != 'ALL') 'action': action,
      if (userId != null && userId.isNotEmpty) 'user_id': userId,
      if (cycleMonth != null && cycleMonth.isNotEmpty) 'cycle_month': cycleMonth,
      if (startDate != null && startDate.isNotEmpty) 'start_date': startDate,
      if (endDate != null && endDate.isNotEmpty) 'end_date': endDate,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final uri = Uri.parse(ApiConstants.adminPostpaidEntries).replace(
      queryParameters: query,
    );
    final cacheKey = '${cachePrefix}entries:${uri.query}';

    return _cache.getOrFetch(
      key: cacheKey,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _requestJson('GET', uri.toString());
        final rawItems = data['items'] is List ? data['items'] as List : const [];
        final pagination = data['pagination'] is Map
            ? Map<String, dynamic>.from(data['pagination'] as Map)
            : const <String, dynamic>{};
        final summary = data['summary'] is Map
            ? Map<String, dynamic>.from(data['summary'] as Map)
            : const <String, dynamic>{};
        return PostpaidPaginatedList(
          items: rawItems
              .whereType<Map>()
              .map((e) => PostpaidEntryItem.fromJson(Map<String, dynamic>.from(e)))
              .toList(),
          limit: (pagination['limit'] as num?)?.toInt() ?? limit,
          offset: (pagination['offset'] as num?)?.toInt() ?? offset,
          totalItems: (pagination['total_items'] as num?)?.toInt() ?? rawItems.length,
          hasMore: pagination['has_more'] == true,
          usageCount: (summary['usage_count'] as num?)?.toInt() ?? 0,
        );
      },
    );
  }

  Future<PostpaidPaginatedList<PostpaidUnlockRequestItem>> listUnlockRequests({
    String status = 'PENDING',
    String? search,
    int limit = 20,
    int offset = 0,
    bool forceRefresh = false,
  }) {
    final query = <String, String>{
      'limit': '$limit',
      'offset': '$offset',
      'status': status,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final uri = Uri.parse(ApiConstants.adminPostpaidUnlockRequests).replace(
      queryParameters: query,
    );
    final cacheKey = '${cachePrefix}unlocks:${uri.query}';

    return _cache.getOrFetch(
      key: cacheKey,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _requestJson('GET', uri.toString());
        final rawItems = data['items'] is List ? data['items'] as List : const [];
        final pagination = data['pagination'] is Map
            ? Map<String, dynamic>.from(data['pagination'] as Map)
            : const <String, dynamic>{};
        return PostpaidPaginatedList(
          items: rawItems
              .whereType<Map>()
              .map(
                (e) => PostpaidUnlockRequestItem.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList(),
          limit: (pagination['limit'] as num?)?.toInt() ?? limit,
          offset: (pagination['offset'] as num?)?.toInt() ?? offset,
          totalItems: (pagination['total_items'] as num?)?.toInt() ?? rawItems.length,
          hasMore: pagination['has_more'] == true,
        );
      },
    );
  }

  Future<Uint8List?> fetchProofImageBytes(String requestId, int index) async {
    final uri = Uri.parse(ApiConstants.adminPostpaidUnlockProof(requestId, index));
    final headers = <String, String>{
      'Accept': 'image/*',
      'ngrok-skip-browser-warning': 'true',
      if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    final response = await _client.get(uri, headers: headers);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    }
    throw Exception('Không thể tải ảnh chứng minh thu nhập (HTTP ${response.statusCode})');
  }

  Future<Map<String, dynamic>> freezeWallet(
    String userId, {
    required String reason,
  }) async {
    final data = await _requestJson(
      'POST',
      ApiConstants.adminPostpaidWalletFreeze(userId),
      body: {'reason': reason.trim()},
    );
    _cache.invalidatePrefix(cachePrefix);
    return data;
  }

  Future<Map<String, dynamic>> unfreezeWallet(
    String userId, {
    required String reason,
  }) async {
    final data = await _requestJson(
      'POST',
      ApiConstants.adminPostpaidWalletUnfreeze(userId),
      body: {'reason': reason.trim()},
    );
    _cache.invalidatePrefix(cachePrefix);
    return data;
  }

  Future<Map<String, dynamic>> adjustCreditLimit(
    String userId, {
    required int creditLimit,
    required String reason,
  }) async {
    final data = await _requestJson(
      'POST',
      ApiConstants.adminPostpaidWalletLimitAdjust(userId),
      body: {'credit_limit': creditLimit, 'reason': reason.trim()},
    );
    _cache.invalidatePrefix(cachePrefix);
    return data;
  }

  Future<Map<String, dynamic>> approveUnlockRequest(
    String requestId, {
    required String reason,
  }) async {
    final data = await _requestJson(
      'POST',
      ApiConstants.adminPostpaidUnlockApprove(requestId),
      body: {'reason': reason.trim()},
    );
    _cache.invalidatePrefix(cachePrefix);
    return data;
  }

  Future<Map<String, dynamic>> rejectUnlockRequest(
    String requestId, {
    required String reason,
  }) async {
    final data = await _requestJson(
      'POST',
      ApiConstants.adminPostpaidUnlockReject(requestId),
      body: {'reason': reason.trim()},
    );
    _cache.invalidatePrefix(cachePrefix);
    return data;
  }
}
