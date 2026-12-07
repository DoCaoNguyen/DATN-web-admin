import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../../../core/cache/admin_read_cache.dart';
import '../../../core/models/admin_change_history_model.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/network/authenticated_http_client.dart';
import '../../../core/utils/date_time_utils.dart';
import '../models/merchant_model.dart';
import '../models/merchant_credentials.dart';

class MerchantApiException implements Exception {
  final String message;
  final int? statusCode;

  const MerchantApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class MerchantProfileUpdateResult {
  final String id;
  final String fullName;
  final String phone;
  final String? email;
  final String? callBackUrl;
  final DateTime? updatedAt;

  const MerchantProfileUpdateResult({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.callBackUrl,
    required this.updatedAt,
  });

  factory MerchantProfileUpdateResult.fromJson(Map<String, dynamic> json) =>
      MerchantProfileUpdateResult(
        id: json['id']?.toString() ?? '',
        fullName: json['full_name']?.toString() ?? '',
        phone: json['phone']?.toString() ?? '',
        email: json['email']?.toString(),
        callBackUrl: json['call_back_url']?.toString(),
        updatedAt: tryParseLocalDateTime(json['updated_at']),
      );
}

class MerchantStatusUpdateResult {
  final String id;
  final String status;
  final DateTime updatedAt;

  const MerchantStatusUpdateResult({
    required this.id,
    required this.status,
    required this.updatedAt,
  });
}

class MerchantCreateResult {
  final String id;
  final String merchantCode;
  final String fullName;
  final String phone;
  final String email;
  final String taxCode;
  final String? address;
  final String? callBackUrl;
  final String status;
  final bool passwordInitialized;
  final bool mustChangePassword;
  final bool emailSent;
  final String? emailError;
  final String apiStatus;
  final String credentialsStatus;
  final bool credentialsRevoked;
  final int credentialsRevision;
  final DateTime? createdAt;

  const MerchantCreateResult({
    required this.id,
    required this.merchantCode,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.taxCode,
    this.address,
    this.callBackUrl,
    required this.status,
    required this.passwordInitialized,
    this.mustChangePassword = true,
    this.emailSent = true,
    this.emailError,
    required this.apiStatus,
    required this.credentialsStatus,
    required this.credentialsRevoked,
    required this.credentialsRevision,
    this.createdAt,
  });

  factory MerchantCreateResult.fromJson(Map<String, dynamic> json) {
    final source = json['merchant'] is Map<String, dynamic>
        ? json['merchant'] as Map<String, dynamic>
        : json;
    return MerchantCreateResult(
      id: source['id']?.toString() ?? '',
      merchantCode: source['merchant_code']?.toString() ?? '',
      fullName:
          source['full_name']?.toString() ??
          source['store_name']?.toString() ??
          '',
      phone: source['phone']?.toString() ?? '',
      email: source['email']?.toString() ?? '',
      taxCode: source['tax_code']?.toString() ?? '',
      address: source['address']?.toString(),
      callBackUrl: source['call_back_url']?.toString(),
      status: source['status']?.toString() ?? 'ACTIVE',
      passwordInitialized: source['password_initialized'] == true,
      mustChangePassword: source['must_change_password'] != false,
      emailSent: (source['email_sent'] ?? json['email_sent']) != false,
      emailError: (source['email_error'] ?? json['email_error'])?.toString(),
      apiStatus: source['api_status']?.toString() ?? 'PENDING_KEY',
      credentialsStatus:
          source['credentials_status']?.toString() ?? 'UNCONFIGURED',
      credentialsRevoked: source['credentials_revoked'] == true,
      credentialsRevision:
          int.tryParse(source['credentials_revision']?.toString() ?? '0') ?? 0,
      createdAt: tryParseLocalDateTime(source['created_at']),
    );
  }
}

class MerchantApiService {
  static String? defaultToken;
  final dynamic _client;
  final String? token;
  final AdminReadCache _cache;

  MerchantApiService({dynamic client, this.token, AdminReadCache? cache})
    : _client = client ?? http.Client(),
      _cache =
          cache ??
          (client == null ? AdminReadCache.instance : AdminReadCache());

  AdminReadCache get cache => _cache;

  String? get _effectiveToken => token ?? defaultToken;

  Map<String, String> get _headers =>
      ApiConstants.headersWithAuth(_effectiveToken);

  void _invalidateMerchantScope({bool includeLedgerAndDashboard = false}) {
    _cache.invalidatePrefix('merchant:');
    _cache.invalidatePrefix('user:');
    _cache.invalidatePrefix('report:');
    if (includeLedgerAndDashboard) {
      _cache.invalidatePrefix('transaction:');
      _cache.invalidatePrefix('dashboard:');
    }
  }

  void invalidateListCache() {
    _invalidateMerchantScope();
  }

  /// Tạo mới tài khoản đối tác Merchant với trạng thái khóa UNCONFIGURED
  Future<MerchantCreateResult> createMerchant({
    required String fullName,
    required String taxCode,
    required String phone,
    required String email,
    String? callBackUrl,
    String? address,
    required String reason,
  }) async {
    final uri = Uri.parse(ApiConstants.adminMerchants);
    final payload = <String, dynamic>{
      'full_name': fullName.trim(),
      'tax_code': taxCode.trim(),
      'phone': phone.trim(),
      'email': email.trim(),
      'call_back_url': callBackUrl == null || callBackUrl.trim().isEmpty
          ? null
          : callBackUrl.trim(),
      'address': address == null || address.trim().isEmpty
          ? null
          : address.trim(),
      'reason': reason.trim(),
    };

    final http.Response response;
    try {
      response = await _client.post(
        uri,
        headers: _headers,
        body: jsonEncode(payload),
      );
    } catch (_) {
      throw const MerchantApiException(
        'Không thể kết nối đến máy chủ quản trị.',
        statusCode: 0,
      );
    }

    final dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw MerchantApiException(
        'Phản hồi không hợp lệ (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 201 ||
        (response.statusCode >= 200 && response.statusCode < 300)) {
      final data = body is Map<String, dynamic> ? body['data'] : null;
      if (data is Map<String, dynamic>) {
        final result = MerchantCreateResult.fromJson(data);
        if (result.id.isNotEmpty) {
          invalidateListCache();
          return result;
        }
      }
      throw const MerchantApiException(
        'Dữ liệu tạo đối tác Merchant trả về không hợp lệ',
      );
    }

    final message = body is Map<String, dynamic>
        ? body['message']?.toString()
        : null;
    throw MerchantApiException(
      message ?? 'Tạo mới đối tác Merchant thất bại (${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  Future<Map<String, dynamic>> _credentialRequest(
    String id,
    String suffix, {
    Map<String, dynamic>? payload,
  }) async {
    final uri = Uri.parse('${ApiConstants.adminMerchantDetail(id)}/$suffix');
    final http.Response response;
    try {
      response = payload == null
          ? await _client.get(uri, headers: _headers)
          : await _client.post(
              uri,
              headers: _headers,
              body: jsonEncode(payload),
            );
    } catch (_) {
      throw const MerchantApiException(
        'Mất kết nối. Hãy tải lại trạng thái khóa trước khi thử lại.',
        statusCode: 0,
      );
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw MerchantApiException(
        'Phản hồi không hợp lệ. Hãy tải lại trạng thái khóa.',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw MerchantApiException(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Không thể xử lý credentials'
            : 'Không thể xử lý credentials',
        statusCode: response.statusCode,
      );
    }
    if (decoded is! Map || decoded['data'] is! Map<String, dynamic>) {
      throw const MerchantApiException('Dữ liệu credentials không hợp lệ');
    }
    return decoded['data'] as Map<String, dynamic>;
  }

  Future<MerchantCredentials> getCredentials(
    String id, {
    bool forceRefresh = false,
  }) {
    final key = AdminReadCache.buildKey('merchant:credentials', {'id': id});
    return _cache.getOrFetch<MerchantCredentials>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        try {
          return MerchantCredentials.fromJson(
            await _credentialRequest(id, 'credentials'),
          );
        } on FormatException {
          throw const MerchantApiException('Dữ liệu credentials không hợp lệ');
        }
      },
    );
  }

  Future<MerchantCredentialResult> mutateCredentials(
    String id,
    String operation, {
    required String revision,
    required String reason,
  }) async {
    final data = await _credentialRequest(
      id,
      'credentials/$operation',
      payload: {'expected_revision': revision, 'reason': reason.trim()},
    );
    try {
      final result = MerchantCredentialResult(
        data.remove('secret_key') as String?,
        credentials: MerchantCredentials.fromJson(data),
        cancelledPayments: (data['cancelled_payments'] as num?)?.toInt() ?? 0,
      );
      _invalidateMerchantScope(includeLedgerAndDashboard: true);
      return result;
    } on FormatException {
      throw const MerchantApiException('Dữ liệu credentials không hợp lệ');
    }
  }

  Future<Map<String, dynamic>> getCredentialHistory(
    String id, {
    int page = 1,
    String? action,
    bool forceRefresh = false,
  }) {
    final key = AdminReadCache.buildKey('merchant:credential-history', {
      'id': id,
      'page': page,
      'action': action,
    });
    return _cache.getOrFetch<Map<String, dynamic>>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () => _credentialRequest(
        id,
        'audit-logs?page=$page&limit=10${action == null ? '' : '&action=${Uri.encodeQueryComponent(action)}'}',
      ),
    );
  }

  Future<MerchantStatusUpdateResult> updateMerchantStatus({
    required String id,
    required String status,
    required String expectedStatus,
    required String reason,
  }) async {
    final http.Response response;
    try {
      response = await _client.patch(
        Uri.parse(ApiConstants.adminMerchantStatus(id)),
        headers: _headers,
        body: jsonEncode({
          'status': status,
          'expected_status': expectedStatus,
          'reason': reason.trim(),
        }),
      );
    } catch (_) {
      throw const MerchantApiException(
        'Mất kết nối. Hãy tải lại trạng thái trước khi thử lại.',
        statusCode: 0,
      );
    }

    final dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw MerchantApiException(
        'Phản hồi không hợp lệ. Hãy tải lại trạng thái để kiểm tra kết quả.',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = body is Map<String, dynamic> ? body['data'] : null;
      final merchant = data is Map<String, dynamic> ? data['merchant'] : null;
      if (merchant is Map<String, dynamic>) {
        final updatedAt = tryParseLocalDateTime(merchant['updated_at']);
        if (merchant['id'] == id &&
            merchant['status'] == status &&
            (status == 'ACTIVE' || status == 'BLOCKED') &&
            updatedAt != null) {
          _invalidateMerchantScope();
          return MerchantStatusUpdateResult(
            id: id,
            status: status,
            updatedAt: updatedAt,
          );
        }
      }
      throw MerchantApiException(
        'Kết quả cập nhật không hợp lệ. Hãy tải lại trạng thái để kiểm tra.',
        statusCode: response.statusCode,
      );
    }
    throw MerchantApiException(
      body is Map<String, dynamic> && body['message'] != null
          ? body['message'].toString()
          : 'Không thể cập nhật trạng thái (${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }

  /// Lấy danh sách đối tác Merchant kèm thống kê KPI, tìm kiếm, lọc và phân trang
  Future<MerchantPaginatedResult> getMerchants({
    int page = 1,
    int limit = 10,
    String? search,
    String? tab,
    String? approvalStatus,
    String? status,
    String? apiStatus,
    String? period,
    String? startDate,
    String? endDate,
    String? sortBy,
    String? sortDir,
    bool forceRefresh = false,
  }) {
    final queryParams = _buildMerchantListQueryParams(
      page: page,
      limit: limit,
      search: search,
      tab: tab,
      approvalStatus: approvalStatus,
      status: status,
      apiStatus: apiStatus,
      period: period,
      startDate: startDate,
      endDate: endDate,
      sortBy: sortBy,
      sortDir: sortDir,
    );

    final key = AdminReadCache.buildKey('merchant:list', queryParams);
    return _cache.getOrFetch<MerchantPaginatedResult>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final uri = Uri.parse(
          ApiConstants.adminMerchants,
        ).replace(queryParameters: queryParams);
        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } catch (_) {
          throw const MerchantApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        final dynamic body;
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {
          throw MerchantApiException(
            'Phản hồi không hợp lệ (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (body is Map<String, dynamic> &&
              body['data'] is Map<String, dynamic>) {
            final data = body['data'] as Map<String, dynamic>;
            final statsRaw = data['stats'] as Map<String, dynamic>? ?? {};
            final itemsRaw = data['items'] as List<dynamic>? ?? [];
            final pagination =
                data['pagination'] as Map<String, dynamic>? ?? {};

            final stats = MerchantStats.fromJson(statsRaw);
            final items = itemsRaw
                .whereType<Map<String, dynamic>>()
                .map(MerchantListItem.fromJson)
                .toList();

            return MerchantPaginatedResult(
              stats: stats,
              items: items,
              totalItems:
                  int.tryParse(pagination['total_items']?.toString() ?? '') ??
                  items.length,
              totalPages:
                  int.tryParse(pagination['total_pages']?.toString() ?? '') ??
                  1,
              currentPage:
                  int.tryParse(pagination['current_page']?.toString() ?? '') ??
                  page,
              limit:
                  int.tryParse(pagination['limit']?.toString() ?? '') ?? limit,
            );
          }
          throw const MerchantApiException(
            'Dữ liệu danh sách đối tác merchant không hợp lệ',
          );
        }

        final msg = body is Map<String, dynamic>
            ? body['message']?.toString()
            : null;
        throw MerchantApiException(
          msg ?? 'Lỗi tải danh sách merchant (${response.statusCode})',
          statusCode: response.statusCode,
        );
      },
    );
  }

  /// Lấy thông tin chi tiết của 1 đối tác Merchant theo UUID
  Future<MerchantDetailModel> getMerchantDetail(
    String id, {
    bool forceRefresh = false,
  }) {
    final key = AdminReadCache.buildKey('merchant:detail', {'id': id});
    return _cache.getOrFetch<MerchantDetailModel>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final uri = Uri.parse(ApiConstants.adminMerchantDetail(id));
        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } catch (_) {
          throw const MerchantApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        final dynamic body;
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {
          throw MerchantApiException(
            'Phản hồi không hợp lệ (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (body is Map<String, dynamic> &&
              body['data'] is Map<String, dynamic>) {
            return MerchantDetailModel.fromJson(
              body['data'] as Map<String, dynamic>,
            );
          }
          throw const MerchantApiException(
            'Dữ liệu chi tiết đối tác merchant không hợp lệ',
          );
        }

        final msg = body is Map<String, dynamic>
            ? body['message']?.toString()
            : null;
        throw MerchantApiException(
          msg ?? 'Lỗi tải chi tiết merchant (${response.statusCode})',
          statusCode: response.statusCode,
        );
      },
    );
  }

  /// Cập nhật các trường hồ sơ Merchant đã thay đổi kèm lý do kiểm toán.
  Future<MerchantProfileUpdateResult> updateMerchantProfile({
    required String id,
    required Map<String, dynamic> profile,
    required String reason,
  }) async {
    final uri = Uri.parse(ApiConstants.adminMerchantProfile(id));
    final payload = <String, dynamic>{...profile, 'reason': reason.trim()};
    final http.Response response;
    try {
      response = await _client.patch(
        uri,
        headers: _headers,
        body: jsonEncode(payload),
      );
    } catch (_) {
      throw const MerchantApiException(
        'Không thể kết nối đến máy chủ quản trị.',
        statusCode: 0,
      );
    }

    final dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw MerchantApiException(
        'Phản hồi không hợp lệ (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = body is Map<String, dynamic> ? body['data'] : null;
      final merchant = data is Map<String, dynamic> ? data['merchant'] : null;
      if (merchant is Map<String, dynamic>) {
        _invalidateMerchantScope();
        return MerchantProfileUpdateResult.fromJson(merchant);
      }
      throw const MerchantApiException(
        'Dữ liệu hồ sơ Merchant trả về không hợp lệ',
      );
    }

    final message = body is Map<String, dynamic>
        ? body['message']?.toString()
        : null;
    throw MerchantApiException(
      message ?? 'Cập nhật hồ sơ Merchant thất bại (${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  Map<String, String> _buildMerchantListQueryParams({
    int? page,
    int? limit,
    String? search,
    String? tab,
    String? approvalStatus,
    String? status,
    String? apiStatus,
    String? period,
    String? startDate,
    String? endDate,
    String? sortBy,
    String? sortDir,
  }) {
    final queryParams = <String, String>{
      if (page != null) 'page': page.toString(),
      if (limit != null) 'limit': limit.toString(),
    };
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (tab != null && tab.isNotEmpty && tab != 'ALL') {
      queryParams['tab'] = tab;
    }
    if (approvalStatus != null &&
        approvalStatus.isNotEmpty &&
        approvalStatus != 'ALL') {
      queryParams['approval_status'] = approvalStatus;
    }
    if (status != null && status.isNotEmpty && status != 'ALL') {
      queryParams['status'] = status;
    }
    if (apiStatus != null && apiStatus.isNotEmpty && apiStatus != 'ALL') {
      queryParams['api_status'] = apiStatus;
    }
    if (period != null && period.isNotEmpty && period != 'ALL') {
      queryParams['period'] = period;
    }
    if (startDate != null && startDate.trim().isNotEmpty) {
      queryParams['start_date'] = startDate.trim();
    }
    if (endDate != null && endDate.trim().isNotEmpty) {
      queryParams['end_date'] = endDate.trim();
    }
    if (sortBy != null && sortBy.trim().isNotEmpty) {
      queryParams['sort_by'] = sortBy.trim();
    }
    if (sortDir != null && sortDir.trim().isNotEmpty) {
      queryParams['sort_dir'] = sortDir.trim();
    }
    return queryParams;
  }

  /// Xuất file Excel danh sách đối tác Merchant theo bộ lọc hiện hành (`GET /admin/merchants/export`).
  Future<({List<int> bytes, String fileName})> exportMerchants({
    String? search,
    String? tab,
    String? approvalStatus,
    String? status,
    String? apiStatus,
    String? period,
    String? startDate,
    String? endDate,
    String? sortBy,
    String? sortDir,
  }) async {
    final queryParams = _buildMerchantListQueryParams(
      search: search,
      tab: tab,
      approvalStatus: approvalStatus,
      status: status,
      apiStatus: apiStatus,
      period: period,
      startDate: startDate,
      endDate: endDate,
      sortBy: sortBy,
      sortDir: sortDir,
    );
    final baseUri = Uri.parse(ApiConstants.adminMerchantsExport);
    final uri = baseUri.replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );

    final http.Response response;
    try {
      if (_client is AuthenticatedHttpClient) {
        response = await _client.getBinary(
          uri,
          accept:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet, */*',
        );
      } else {
        response = await _client.get(uri, headers: _headers);
      }
    } on Exception {
      throw const MerchantApiException(
        'Không thể kết nối đến máy chủ quản trị để xuất dữ liệu.',
        statusCode: 0,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      String fileName = 'danh-sach-merchant.xlsx';
      final disposition = response.headers['content-disposition'];
      if (disposition != null) {
        final match = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);
        if (match != null && match.group(1) != null) {
          fileName = match.group(1)!;
        }
      }
      return (bytes: response.bodyBytes, fileName: fileName);
    }

    String message = 'Không thể xuất file Excel danh sách Merchant.';
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map && decoded['message'] != null) {
        message = decoded['message'].toString();
      }
    } catch (_) {}
    throw MerchantApiException(message, statusCode: response.statusCode);
  }

  /// Lấy cấu hình phí hiệu lực và hạn mức rút miễn phí hàng tháng của Merchant.
  Future<MerchantFeeConfigSummary?> getMerchantFeeConfig(
    String id, {
    bool forceRefresh = false,
  }) {
    final key = AdminReadCache.buildKey('merchant:fee-config', {'id': id});
    return _cache.getOrFetch<MerchantFeeConfigSummary?>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final uri = Uri.parse(ApiConstants.adminMerchantFeeConfig(id));
        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } on Exception {
          throw const MerchantApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        if (response.statusCode == 404) {
          return null;
        }

        final dynamic body;
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {
          throw MerchantApiException(
            'Phản hồi cấu hình phí không hợp lệ (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final data = body is Map<String, dynamic>
              ? (body['data'] as Map<String, dynamic>? ?? body)
              : null;
          if (data == null) return null;
          return MerchantFeeConfigSummary.tryFromJson(data);
        }

        final msg = body is Map<String, dynamic>
            ? body['message']?.toString()
            : null;
        throw MerchantApiException(
          msg ?? 'Lỗi tải biểu phí Merchant (${response.statusCode})',
          statusCode: response.statusCode,
        );
      },
    );
  }

  /// Tải byte ảnh KYC của đối tác Merchant thông qua Bearer Token (trả `null` nếu 404).
  Future<Uint8List?> fetchMerchantKycImage({
    required String merchantId,
    required String side,
    String? rawUrl,
  }) async {
    final trimmedRaw = rawUrl?.trim() ?? '';
    final Uri uri =
        trimmedRaw.startsWith('http') && !trimmedRaw.contains('/admin/merchants/')
            ? Uri.parse(trimmedRaw)
            : Uri.parse(ApiConstants.adminMerchantKycImage(merchantId, side));

    final http.Response response;
    try {
      if (_client is AuthenticatedHttpClient) {
        response = await _client.getBinary(uri, accept: 'image/*, */*');
      } else {
        response = await _client.get(
          uri,
          headers: <String, String>{..._headers, 'Accept': 'image/*, */*'},
        );
      }
    } on Exception {
      throw const MerchantApiException(
        'Không thể tải ảnh KYC từ máy chủ.',
        statusCode: 0,
      );
    }

    if (response.statusCode == 404) {
      return null;
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    }

    throw MerchantApiException(
      'Không thể tải ảnh KYC (${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  /// Lấy lịch sử tác động hồ sơ/trạng thái của đối tác Merchant (`GET /admin/user/:id/history`).
  Future<AdminChangeHistoryPage> getMerchantHistory({
    required String merchantId,
    int page = 1,
    int limit = 10,
    bool forceRefresh = false,
  }) {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    final key = AdminReadCache.buildKey('merchant:history', {
      'id': merchantId,
      ...queryParams,
    });
    return _cache.getOrFetch<AdminChangeHistoryPage>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final uri = Uri.parse(
          ApiConstants.adminUserHistory(merchantId),
        ).replace(queryParameters: queryParams);
        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } on Exception {
          throw const MerchantApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        final dynamic body;
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {
          throw MerchantApiException(
            'Phản hồi lịch sử quản trị không hợp lệ (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          return AdminChangeHistoryPage.parsePageFromJson(
            body,
            fallbackPage: page,
            fallbackLimit: limit,
          );
        }

        final msg = body is Map<String, dynamic>
            ? body['message']?.toString()
            : null;
        throw MerchantApiException(
          msg ?? 'Lỗi tải lịch sử quản trị (${response.statusCode})',
          statusCode: response.statusCode,
        );
      },
    );
  }
}
