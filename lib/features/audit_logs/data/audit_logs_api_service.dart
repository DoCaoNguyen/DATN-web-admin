import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/cache/admin_read_cache.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/utils/date_time_utils.dart';
import '../models/audit_logs_models.dart';

class AuditLogsApiService {
  static const String cachePrefix = 'audit_logs:';
  static const Duration cacheTtl = Duration(seconds: 30);

  final dynamic _client;
  final String? token;
  final AdminReadCache _cache;

  AuditLogsApiService({
    dynamic client,
    this.token,
    AdminReadCache? cache,
  }) : _client = client ?? http.Client(),
       _cache =
           cache ??
           (client == null ? AdminReadCache.instance : AdminReadCache());

  AdminReadCache get cache => _cache;

  Future<Map<String, dynamic>> _getJson(String url) async {
    final uri = Uri.parse(url);
    final headers = ApiConstants.headersWithAuth(token);
    final http.Response response = await _client.get(uri, headers: headers);
    final raw = utf8.decode(response.bodyBytes);
    final dynamic decoded =
        raw.isEmpty ? const <String, dynamic>{} : jsonDecode(raw);
    final map = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : const <String, dynamic>{};

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuditLogsApiException(
        map['message']?.toString() ?? 'Không thể tải dữ liệu nhật ký quản trị',
        statusCode: response.statusCode,
      );
    }

    final data = map['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const <String, dynamic>{};
  }

  Map<String, String> _buildActionQueryParams({
    DateTime? startDate,
    DateTime? endDate,
    String? adminId,
    String? module,
    String? category,
    String? method,
    String? outcome,
    String? ip,
    String? search,
    bool excludeSelfRead = true,
    int? page,
    int? limit,
  }) {
    final params = <String, String>{
      'exclude_self_read': excludeSelfRead ? 'true' : 'false',
    };
    if (startDate != null) params['start_date'] = formatApiDate(startDate);
    if (endDate != null) params['end_date'] = formatApiDate(endDate);
    if (adminId != null && adminId.trim().isNotEmpty && adminId != 'ALL') {
      params['admin_id'] = adminId.trim();
    }
    if (module != null && module.trim().isNotEmpty && module != 'ALL') {
      params['module'] = module.trim();
    }
    if (category != null && category.trim().isNotEmpty && category != 'ALL') {
      params['category'] = category.trim();
    }
    if (method != null && method.trim().isNotEmpty && method != 'ALL') {
      params['method'] = method.trim();
    }
    if (outcome != null && outcome.trim().isNotEmpty && outcome != 'ALL') {
      params['outcome'] = outcome.trim();
    }
    if (ip != null && ip.trim().isNotEmpty) {
      params['ip'] = ip.trim();
    }
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (page != null) params['page'] = '$page';
    if (limit != null) params['limit'] = '$limit';
    return params;
  }

  Future<List<AuditActorItem>> listActors({bool forceRefresh = false}) {
    const key = '${cachePrefix}actors';
    return _cache.getOrFetch(
      key: key,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _getJson(ApiConstants.adminAuditLogActors);
        final rawItems = data['items'] is List ? data['items'] as List : const [];
        return rawItems
            .whereType<Map>()
            .map((m) => AuditActorItem.fromJson(Map<String, dynamic>.from(m)))
            .toList(growable: false);
      },
    );
  }

  Future<AuditActionSummary> getActionsSummary({
    DateTime? startDate,
    DateTime? endDate,
    String? adminId,
    String? module,
    String? category,
    String? method,
    String? outcome,
    String? ip,
    String? search,
    bool excludeSelfRead = true,
    bool forceRefresh = false,
  }) {
    final query = _buildActionQueryParams(
      startDate: startDate,
      endDate: endDate,
      adminId: adminId,
      module: module,
      category: category,
      method: method,
      outcome: outcome,
      ip: ip,
      search: search,
      excludeSelfRead: excludeSelfRead,
    );
    final uri = Uri.parse(ApiConstants.adminAuditLogActionsSummary)
        .replace(queryParameters: query);
    final key = AdminReadCache.buildKey('${cachePrefix}summary', query);

    return _cache.getOrFetch(
      key: key,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _getJson(uri.toString());
        return AuditActionSummary.fromJson(data);
      },
    );
  }

  Future<AuditPaginatedResult<AuditActionLogItem>> listActions({
    DateTime? startDate,
    DateTime? endDate,
    String? adminId,
    String? module,
    String? category,
    String? method,
    String? outcome,
    String? ip,
    String? search,
    bool excludeSelfRead = true,
    int page = 1,
    int limit = 20,
    bool forceRefresh = false,
    bool isBackgroundPoll = false,
  }) {
    final query = _buildActionQueryParams(
      startDate: startDate,
      endDate: endDate,
      adminId: adminId,
      module: module,
      category: category,
      method: method,
      outcome: outcome,
      ip: ip,
      search: search,
      excludeSelfRead: excludeSelfRead,
      page: page,
      limit: limit,
    );
    final key = AdminReadCache.buildKey('${cachePrefix}actions', query);
    final requestQuery = isBackgroundPoll
        ? <String, String>{...query, 'poll': '1'}
        : query;
    final uri = Uri.parse(ApiConstants.adminAuditLogActions)
        .replace(queryParameters: requestQuery);

    return _cache.getOrFetch(
      key: key,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _getJson(uri.toString());
        final rawItems = data['items'] is List ? data['items'] as List : const [];
        final items = rawItems
            .whereType<Map>()
            .map(
              (m) => AuditActionLogItem.fromJson(Map<String, dynamic>.from(m)),
            )
            .toList(growable: false);
        return _parsePaginated(data, items, page, limit);
      },
    );
  }

  Future<AuditActionLogItem> getActionDetail(
    String id, {
    bool forceRefresh = false,
  }) {
    final key = '${cachePrefix}detail:$id';
    return _cache.getOrFetch(
      key: key,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _getJson(ApiConstants.adminAuditLogActionDetail(id));
        return AuditActionLogItem.fromJson(data);
      },
    );
  }

  Future<AuditPaginatedResult<AuditChangeLogItem>> listChanges({
    DateTime? startDate,
    DateTime? endDate,
    String? adminId,
    String? actionGroup,
    String? action,
    String? search,
    int page = 1,
    int limit = 20,
    bool forceRefresh = false,
    bool isBackgroundPoll = false,
  }) {
    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (startDate != null) 'start_date': formatApiDate(startDate),
      if (endDate != null) 'end_date': formatApiDate(endDate),
      if (adminId != null && adminId.trim().isNotEmpty && adminId != 'ALL')
        'admin_id': adminId.trim(),
      if (actionGroup != null &&
          actionGroup.trim().isNotEmpty &&
          actionGroup != 'ALL')
        'action_group': actionGroup.trim(),
      if (action != null && action.trim().isNotEmpty && action != 'ALL')
        'action': action.trim(),
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final key = AdminReadCache.buildKey('${cachePrefix}changes', query);
    final requestQuery = isBackgroundPoll
        ? <String, String>{...query, 'poll': '1'}
        : query;
    final uri = Uri.parse(ApiConstants.adminAuditLogChanges)
        .replace(queryParameters: requestQuery);

    return _cache.getOrFetch(
      key: key,
      ttl: cacheTtl,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _getJson(uri.toString());
        final rawItems = data['items'] is List ? data['items'] as List : const [];
        final items = rawItems
            .whereType<Map>()
            .map(
              (m) => AuditChangeLogItem.fromJson(Map<String, dynamic>.from(m)),
            )
            .toList(growable: false);
        return _parsePaginated(data, items, page, limit);
      },
    );
  }

  AuditPaginatedResult<T> _parsePaginated<T>(
    Map<String, dynamic> data,
    List<T> items,
    int fallbackPage,
    int fallbackLimit,
  ) {
    final pag = data['pagination'] is Map
        ? Map<String, dynamic>.from(data['pagination'] as Map)
        : const <String, dynamic>{};
    final totalItems =
        int.tryParse(pag['total_items']?.toString() ?? '') ?? items.length;
    final parsedLimit =
        int.tryParse(pag['limit']?.toString() ?? '') ?? fallbackLimit;
    final safeLimit = parsedLimit < 1 ? fallbackLimit : parsedLimit;
    final totalPages =
        int.tryParse(pag['total_pages']?.toString() ?? '') ??
        (totalItems == 0 ? 1 : ((totalItems + safeLimit - 1) ~/ safeLimit));
    final currentPage =
        int.tryParse(pag['current_page']?.toString() ?? '') ?? fallbackPage;
    return AuditPaginatedResult<T>(
      items: items,
      totalItems: totalItems,
      totalPages: totalPages < 1 ? 1 : totalPages,
      currentPage: currentPage < 1 ? 1 : currentPage,
      limit: safeLimit,
    );
  }
}
