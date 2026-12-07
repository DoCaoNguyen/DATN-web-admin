// report_api_service.dart: Dịch vụ gọi 5 endpoint đọc báo cáo chuẩn hóa, danh mục Merchant và xuất Excel 6 sheet quản trị.
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/cache/admin_read_cache.dart';
import '../../../core/network/api_constants.dart';
import '../models/report_models.dart';

class ReportApiService {
  final dynamic client;
  final String? token;
  final AdminReadCache _cache;

  ReportApiService({dynamic client, this.token, AdminReadCache? cache})
      : client = client ?? http.Client(),
        _cache = cache ??
            (client == null ? AdminReadCache.instance : AdminReadCache());

  dynamic get httpClient => client;
  AdminReadCache get cache => _cache;

  Future<http.Response> _get(
    String endpoint,
    Map<String, String> filters,
  ) async {
    final cleaned = <String, String>{};
    filters.forEach((k, v) {
      if (v.trim().isNotEmpty) {
        cleaned[k] = v.trim();
      }
    });

    final response = await client.get(
      Uri.parse(
        '${ApiConstants.baseUrl}/admin/reports/$endpoint',
      ).replace(queryParameters: cleaned),
      headers: ApiConstants.headersWithAuth(token),
    ) as http.Response;

    if (response.statusCode != 200) {
      String message = 'Không thể tải báo cáo';
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map && decoded['message'] != null) {
          message = decoded['message'].toString();
        }
      } catch (_) {}
      throw Exception(message);
    }
    return response;
  }

  Future<Map<String, dynamic>> _readCached(
    String endpoint,
    Map<String, String> filters, {
    bool forceRefresh = false,
  }) {
    final key = AdminReadCache.buildKey('report:$endpoint', filters);
    return _cache.getOrFetch<Map<String, dynamic>>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final res = await _get(endpoint, filters);
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is Map && decoded['data'] is Map) {
          return Map<String, dynamic>.from(decoded['data'] as Map);
        }
        throw Exception('Phản hồi báo cáo không hợp lệ');
      },
    );
  }

  /// Tab 1: Báo cáo Doanh thu phí theo 7 nguồn thực thu.
  Future<FeeRevenueReportData> getFeeRevenue({
    required String startDate,
    required String endDate,
    String groupBy = 'day',
    String feeGroup = 'ALL',
    bool forceRefresh = false,
  }) async {
    final data = await _readCached(
      'fee-revenue',
      {
        'start_date': startDate,
        'end_date': endDate,
        'group_by': groupBy,
        'fee_group': feeGroup,
      },
      forceRefresh: forceRefresh,
    );
    return FeeRevenueReportData.fromJson(data);
  }

  /// Tab 2: Báo cáo Dòng tiền & Giao dịch theo thời gian.
  Future<CashflowReportData> getCashflow({
    required String startDate,
    required String endDate,
    String groupBy = 'day',
    String transactionType = 'ALL',
    bool forceRefresh = false,
  }) async {
    final data = await _readCached(
      'cashflow',
      {
        'start_date': startDate,
        'end_date': endDate,
        'group_by': groupBy,
        'transaction_type': transactionType,
      },
      forceRefresh: forceRefresh,
    );
    return CashflowReportData.fromJson(data);
  }

  /// Tab 3: Báo cáo Đối tác Merchant (Top 10 biểu đồ + bảng phân trang + tổng toàn tập).
  Future<MerchantReportData> getMerchants({
    required String startDate,
    required String endDate,
    String transactionType = 'ALL',
    String? merchantId,
    String? search,
    String sortBy = 'revenue',
    int page = 1,
    int limit = 20,
    bool forceRefresh = false,
  }) async {
    final filters = <String, String>{
      'start_date': startDate,
      'end_date': endDate,
      'transaction_type': transactionType,
      'sort_by': sortBy,
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (merchantId != null && merchantId.trim().isNotEmpty) {
      filters['merchant_id'] = merchantId.trim();
    }
    if (search != null && search.trim().isNotEmpty) {
      filters['search'] = search.trim();
    }
    final data = await _readCached(
      'merchants',
      filters,
      forceRefresh: forceRefresh,
    );
    return MerchantReportData.fromJson(data);
  }

  /// Tab 4: Báo cáo Cổng thanh toán theo chuỗi thời gian (không lọc transaction_type).
  Future<GatewayReportData> getGateway({
    required String startDate,
    required String endDate,
    String groupBy = 'day',
    String? merchantId,
    bool forceRefresh = false,
  }) async {
    final filters = <String, String>{
      'start_date': startDate,
      'end_date': endDate,
      'group_by': groupBy,
    };
    if (merchantId != null && merchantId.trim().isNotEmpty) {
      filters['merchant_id'] = merchantId.trim();
    }
    final data = await _readCached(
      'gateway',
      filters,
      forceRefresh: forceRefresh,
    );
    return GatewayReportData.fromJson(data);
  }

  /// Tab 5: Báo cáo Tăng trưởng & Hoạt động kèm đăng nhập Mobile App.
  Future<GrowthActivityReportData> getGrowthActivity({
    required String startDate,
    required String endDate,
    String groupBy = 'day',
    String role = 'ALL',
    bool forceRefresh = false,
  }) async {
    final data = await _readCached(
      'growth-activity',
      {
        'start_date': startDate,
        'end_date': endDate,
        'group_by': groupBy,
        'role': role,
      },
      forceRefresh: forceRefresh,
    );
    return GrowthActivityReportData.fromJson(data);
  }

  /// Tìm danh sách đối tác Merchant theo tên hoặc mã cho ReportMerchantPicker.
  /// Gọi thẳng danh mục chuẩn hóa `GET /api/v2/admin/merchants` (có cache 30s) thay vì quét bảng báo cáo giao dịch.
  Future<List<MerchantOption>> searchMerchantOptions({
    String startDate = '',
    String endDate = '',
    String? search,
    int limit = 20,
    bool forceRefresh = false,
  }) async {
    final params = <String, String>{
      'page': '1',
      'limit': limit.toString(),
    };
    final trimmed = search?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      params['search'] = trimmed;
    }

    final key = AdminReadCache.buildKey('report:merchant-options', params);
    return _cache.getOrFetch<List<MerchantOption>>(
      key: key,
      ttl: const Duration(seconds: 30),
      forceRefresh: forceRefresh,
      fetcher: () async {
        final response = await client.get(
          Uri.parse('${ApiConstants.baseUrl}/admin/merchants')
              .replace(queryParameters: params),
          headers: ApiConstants.headersWithAuth(token),
        ) as http.Response;

        if (response.statusCode != 200) {
          String message = 'Không thể tải danh sách đối tác Merchant';
          try {
            final decoded = jsonDecode(utf8.decode(response.bodyBytes));
            if (decoded is Map && decoded['message'] != null) {
              message = decoded['message'].toString();
            }
          } catch (_) {}
          throw Exception(message);
        }

        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final data = decoded is Map ? decoded['data'] : null;
        final rawItems = data is Map ? data['items'] : null;
        if (rawItems is! List) {
          throw Exception('Phản hồi danh sách đối tác Merchant không hợp lệ');
        }

        return rawItems
            .whereType<Map>()
            .map((raw) {
              final item = Map<String, dynamic>.from(raw);
              final id = item['id']?.toString() ?? '';
              final code = item['merchant_code']?.toString() ?? '';
              final name = item['store_name']?.toString() ??
                  item['merchant_name']?.toString() ??
                  '';
              final phone = item['phone']?.toString() ?? '';
              return MerchantOption(
                id: id,
                code: code,
                name: name,
                phone: phone,
              );
            })
            .where((opt) => opt.id.isNotEmpty)
            .toList(growable: false);
      },
    );
  }

  /// Xuất Workbook Excel 6 sheet quản trị (Bao_cao_quan_tri_vi_dien_tu_YYYYMMDD_YYYYMMDD.xlsx).
  Future<ReportExportFile> exportExecutiveReport({
    required String startDate,
    required String endDate,
  }) async {
    final res = await _get('export', {
      'start_date': startDate,
      'end_date': endDate,
    });

    final fallbackName =
        'Bao_cao_quan_tri_vi_dien_tu_${startDate.replaceAll('-', '')}_${endDate.replaceAll('-', '')}.xlsx';
    final disposition = res.headers['content-disposition'] ?? '';
    final match = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);
    final fileName =
        (match != null && match.group(1) != null && match.group(1)!.isNotEmpty)
            ? match.group(1)!
            : fallbackName;

    return ReportExportFile(
      bytes: res.bodyBytes,
      fileName: fileName,
    );
  }
}
