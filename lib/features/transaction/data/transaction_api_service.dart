import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/cache/admin_read_cache.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/network/authenticated_http_client.dart';
import '../models/transaction_model.dart';

class TransactionApiException implements Exception {
  final String message;
  final int? statusCode;

  const TransactionApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class TransactionPaginatedResult {
  final List<TransactionModel> items;
  final PaginationModel pagination;

  const TransactionPaginatedResult({
    required this.items,
    required this.pagination,
  });
}

class AdminReversalResult {
  final String transactionId;
  final String? excessTransactionId;
  final String originalTransactionId;
  final String? originalFundingSource;
  final String status;
  final num amount;
  final num fee;
  final String reason;
  final String debitedUserId;
  final String debitedUserName;
  final num debitedBalanceBefore;
  final num debitedBalanceAfter;
  final String refundedUserId;
  final String refundedUserName;
  final num creditedToPostpaid;
  final num creditedToMainWallet;
  final String? postpaidStatus;
  final String? disputeId;
  final String? auditLogId;
  final DateTime? createdAt;

  const AdminReversalResult({
    required this.transactionId,
    this.excessTransactionId,
    required this.originalTransactionId,
    this.originalFundingSource,
    required this.status,
    required this.amount,
    this.fee = 0,
    required this.reason,
    required this.debitedUserId,
    required this.debitedUserName,
    required this.debitedBalanceBefore,
    required this.debitedBalanceAfter,
    required this.refundedUserId,
    required this.refundedUserName,
    this.creditedToPostpaid = 0,
    this.creditedToMainWallet = 0,
    this.postpaidStatus,
    this.disputeId,
    this.auditLogId,
    this.createdAt,
  });

  factory AdminReversalResult.fromJson(Map<String, dynamic> json) {
    return AdminReversalResult(
      transactionId: json['transaction_id']?.toString() ?? '',
      excessTransactionId: json['excess_transaction_id']?.toString(),
      originalTransactionId: json['original_transaction_id']?.toString() ?? '',
      originalFundingSource: json['original_funding_source']?.toString(),
      status: json['status'] as String? ?? 'SUCCESS',
      amount: json['amount'] as num? ?? 0,
      fee: json['fee'] as num? ?? 0,
      reason: json['reason'] as String? ?? '',
      debitedUserId: json['debited_user_id']?.toString() ?? '',
      debitedUserName: json['debited_user_name'] as String? ?? '',
      debitedBalanceBefore: json['debited_balance_before'] as num? ?? 0,
      debitedBalanceAfter: json['debited_balance_after'] as num? ?? 0,
      refundedUserId: json['refunded_user_id']?.toString() ?? '',
      refundedUserName: json['refunded_user_name'] as String? ?? '',
      creditedToPostpaid: json['credited_to_postpaid'] as num? ?? 0,
      creditedToMainWallet: json['credited_to_main_wallet'] as num? ?? 0,
      postpaidStatus: json['postpaid_status']?.toString(),
      disputeId: json['dispute_id']?.toString(),
      auditLogId: json['audit_log_id']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '')?.toLocal(),
    );
  }
}

class TransactionApiService {
  static String? defaultToken;
  final dynamic _client;
  final String? token;
  final AdminReadCache _cache;

  TransactionApiService({dynamic client, this.token, AdminReadCache? cache})
      : _client = client ?? http.Client(),
        _cache =
            cache ?? (client == null ? AdminReadCache.instance : AdminReadCache());

  dynamic get httpClient => _client;
  AdminReadCache get cache => _cache;

  String? get _effectiveToken => token ?? defaultToken;

  Map<String, String> get _headers =>
      ApiConstants.headersWithAuth(_effectiveToken);

  /// Lấy danh sách giao dịch phân trang kèm bộ lọc
  Future<TransactionPaginatedResult> getTransactions({
    int page = 1,
    int limit = 20,
    String? type,
    String? status,
    String? initiatedBy,
    String? anomaly,
    String? keyword,
    String? period,
    String? startDate,
    String? endDate,
    String? sortBy,
    String? sortDir,
    bool forceRefresh = false,
  }) {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };

    if (type != null && type.isNotEmpty && type != 'ALL') {
      queryParams['type'] = type;
    }
    if (status != null && status.isNotEmpty && status != 'ALL') {
      queryParams['status'] = status;
    }
    if (initiatedBy != null && initiatedBy.isNotEmpty && initiatedBy != 'ALL') {
      queryParams['initiated_by'] = initiatedBy;
    }
    if (anomaly != null && anomaly.isNotEmpty && anomaly != 'ALL') {
      queryParams['anomaly'] = anomaly;
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      queryParams['keyword'] = keyword.trim();
    }
    if (period != null && period.isNotEmpty && period != 'all') {
      queryParams['period'] = period;
    }
    if (startDate != null && startDate.isNotEmpty) {
      queryParams['start_date'] = startDate;
    }
    if (endDate != null && endDate.isNotEmpty) {
      queryParams['end_date'] = endDate;
    }
    if (sortBy != null && sortBy.isNotEmpty) {
      queryParams['sort_by'] = sortBy;
    }
    if (sortDir != null && sortDir.isNotEmpty) {
      queryParams['sort_dir'] = sortDir;
    }

    final key = AdminReadCache.buildKey('transaction:list', queryParams);
    return _cache.getOrFetch<TransactionPaginatedResult>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final baseUri = Uri.parse(ApiConstants.adminTransactions);
        final uri = baseUri.replace(
          queryParameters: queryParams.isEmpty ? null : queryParams,
        );

        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } catch (e) {
          throw const TransactionApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        final Map<String, dynamic> body;
        try {
          body =
              jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        } catch (_) {
          throw TransactionApiException(
            'Phản hồi từ máy chủ không hợp lệ.',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final data = body['data'] as Map<String, dynamic>? ?? {};
          final rawItems = data['items'] as List<dynamic>? ?? [];
          final paginationJson = data['pagination'] as Map<String, dynamic>?;

          final items = rawItems
              .whereType<Map<String, dynamic>>()
              .map((item) => TransactionModel.fromJson(item))
              .toList();

          final pagination = PaginationModel.fromJson(paginationJson);

          return TransactionPaginatedResult(
            items: items,
            pagination: pagination,
          );
        }

        final message =
            body['message'] as String? ?? 'Lỗi khi tải danh sách giao dịch.';
        throw TransactionApiException(message, statusCode: response.statusCode);
      },
    );
  }

  /// Lấy chi tiết một giao dịch theo id
  Future<TransactionModel> getTransactionDetail(
    String id, {
    bool forceRefresh = false,
  }) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) {
      throw const TransactionApiException(
        'Thiếu định danh giao dịch.',
        statusCode: 400,
      );
    }

    final key = AdminReadCache.buildKey('transaction:detail', {'id': cleanId});
    return _cache.getOrFetch<TransactionModel>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final uri = Uri.parse(ApiConstants.adminTransactionDetail(cleanId));

        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } catch (e) {
          throw const TransactionApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        final Map<String, dynamic> body;
        try {
          body =
              jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        } catch (_) {
          throw TransactionApiException(
            'Phản hồi từ máy chủ không hợp lệ.',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final data = body['data'] as Map<String, dynamic>? ?? {};
          return TransactionModel.fromJson(data);
        }

        final message =
            body['message'] as String? ?? 'Không tìm thấy thông tin giao dịch.';
        throw TransactionApiException(message, statusCode: response.statusCode);
      },
    );
  }

  /// Xuất báo cáo Excel theo bộ lọc hiện hành
  Future<({List<int> bytes, String fileName})> exportTransactions({
    String? type,
    String? status,
    String? initiatedBy,
    String? anomaly,
    String? keyword,
    String? period,
    String? startDate,
    String? endDate,
    String? sortBy,
    String? sortDir,
  }) async {
    final queryParams = <String, String>{};

    if (type != null && type.isNotEmpty && type != 'ALL') {
      queryParams['type'] = type;
    }
    if (status != null && status.isNotEmpty && status != 'ALL') {
      queryParams['status'] = status;
    }
    if (initiatedBy != null && initiatedBy.isNotEmpty && initiatedBy != 'ALL') {
      queryParams['initiated_by'] = initiatedBy;
    }
    if (anomaly != null && anomaly.isNotEmpty && anomaly != 'ALL') {
      queryParams['anomaly'] = anomaly;
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      queryParams['keyword'] = keyword.trim();
    }
    if (period != null && period.isNotEmpty && period != 'all') {
      queryParams['period'] = period;
    }
    if (startDate != null && startDate.isNotEmpty) {
      queryParams['start_date'] = startDate;
    }
    if (endDate != null && endDate.isNotEmpty) {
      queryParams['end_date'] = endDate;
    }
    if (sortBy != null && sortBy.isNotEmpty) {
      queryParams['sort_by'] = sortBy;
    }
    if (sortDir != null && sortDir.isNotEmpty) {
      queryParams['sort_dir'] = sortDir;
    }

    final baseUri = Uri.parse(ApiConstants.adminTransactionsExport);
    final uri = baseUri.replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );

    final http.Response response;
    try {
      response = await _client.get(uri, headers: _headers);
    } catch (e) {
      throw const TransactionApiException(
        'Không thể kết nối đến máy chủ quản trị.',
        statusCode: 0,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      String fileName = 'bao-cao-giao-dich.xlsx';
      final disposition = response.headers['content-disposition'];
      if (disposition != null) {
        final match = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);
        if (match != null && match.group(1) != null) {
          fileName = match.group(1)!;
        }
      }

      return (bytes: response.bodyBytes, fileName: fileName);
    }

    String message = 'Lỗi khi xuất file báo cáo giao dịch.';
    try {
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (body['message'] is String && (body['message'] as String).isNotEmpty) {
        message = body['message'] as String;
      }
    } catch (_) {}

    throw TransactionApiException(message, statusCode: response.statusCode);
  }

  /// Mở hồ sơ tra soát mới cho giao dịch
  Future<Map<String, dynamic>> openDispute({
    required String transactionId,
    required String disputeType,
    required String reason,
    String? authorizationReference,
    String? note,
  }) async {
    final uri = Uri.parse(ApiConstants.adminTransactionDisputes(transactionId));
    final body = jsonEncode({
      'dispute_type': disputeType,
      'reason': reason,
      if (authorizationReference != null && authorizationReference.isNotEmpty)
        'authorization_reference': authorizationReference,
      if (note != null && note.isNotEmpty) 'note': note,
    });

    final http.Response response;
    try {
      response = await _client.post(uri, headers: _headers, body: body);
    } catch (e) {
      throw const TransactionApiException(
        'Không thể kết nối đến máy chủ quản trị.',
        statusCode: 0,
      );
    }

    final Map<String, dynamic> resBody;
    try {
      resBody =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw TransactionApiException(
        'Phản hồi từ máy chủ không hợp lệ.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      _cache.invalidatePrefix('transaction:');
      return resBody['data'] as Map<String, dynamic>? ?? {};
    }

    final message =
        resBody['message'] as String? ?? 'Không thể mở hồ sơ tra soát.';
    throw TransactionApiException(message, statusCode: response.statusCode);
  }

  /// Cập nhật tiến độ hoặc kết luận hồ sơ tra soát
  Future<Map<String, dynamic>> appendDisputeEvent({
    required String transactionId,
    required String disputeId,
    required String action,
    String? disputeStatus,
    String? resolutionResult,
    required String reason,
    String? note,
  }) async {
    final uri = Uri.parse(
      ApiConstants.adminTransactionDisputeEvents(transactionId, disputeId),
    );
    final body = jsonEncode({
      'action': action,
      if (disputeStatus != null && disputeStatus.isNotEmpty)
        'dispute_status': disputeStatus,
      if (resolutionResult != null && resolutionResult.isNotEmpty)
        'resolution_result': resolutionResult,
      'reason': reason,
      if (note != null && note.isNotEmpty) 'note': note,
    });

    final http.Response response;
    try {
      response = await _client.post(uri, headers: _headers, body: body);
    } catch (e) {
      throw const TransactionApiException(
        'Không thể kết nối đến máy chủ quản trị.',
        statusCode: 0,
      );
    }

    final Map<String, dynamic> resBody;
    try {
      resBody =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw TransactionApiException(
        'Phản hồi từ máy chủ không hợp lệ.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      _cache.invalidatePrefix('transaction:');
      return resBody['data'] as Map<String, dynamic>? ?? {};
    }

    final message =
        resBody['message'] as String? ?? 'Không thể cập nhật hồ sơ tra soát.';
    throw TransactionApiException(message, statusCode: response.statusCode);
  }

  void _invalidateReversalScope() {
    _cache.invalidatePrefix('transaction:');
    _cache.invalidatePrefix('user:');
    _cache.invalidatePrefix('merchant:');
    _cache.invalidatePrefix('dashboard:');
    _cache.invalidatePrefix('report:');
    _cache.invalidatePrefix('reports:');
  }

  /// Hoàn tiền 100% giao dịch thanh toán Merchant (`PAYMENT`) cho cả 3 nguồn tiền (`ADMIN_OP_REVERSAL`).
  Future<AdminReversalResult> reverseTransaction({
    required String transactionId,
    required String reason,
    required String adminPassword,
    required String idempotencyKey,
  }) async {
    final cleanId = transactionId.trim();
    if (cleanId.isEmpty) {
      throw const TransactionApiException(
        'Thiếu định danh giao dịch cần hoàn tiền.',
        statusCode: 400,
      );
    }

    final uri = Uri.parse(ApiConstants.adminTransactionReverse(cleanId));
    final requestHeaders = <String, String>{
      ..._headers,
      'Idempotency-Key': idempotencyKey.trim(),
    };
    final body = jsonEncode({
      'reason': reason.trim(),
      'admin_password': adminPassword,
    });

    final http.Response response;
    try {
      response = await _client.post(uri, headers: requestHeaders, body: body);
    } catch (_) {
      throw const TransactionApiException(
        'Không thể kết nối đến máy chủ quản trị.',
        statusCode: 0,
      );
    }

    final Map<String, dynamic> resBody;
    try {
      resBody =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw TransactionApiException(
        'Phản hồi từ máy chủ không hợp lệ.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      _invalidateReversalScope();
      return AdminReversalResult.fromJson(
        resBody['data'] as Map<String, dynamic>? ?? {},
      );
    }

    final message =
        resBody['message'] as String? ?? 'Không thể thực hiện hoàn tiền giao dịch.';
    throw TransactionApiException(message, statusCode: response.statusCode);
  }

  /// Tải file PDF biên nhận giao dịch do Backend sinh (`GET /admin/transactions/:id/receipt.pdf`).
  Future<({List<int> bytes, String fileName})> downloadReceiptPdf(
    String transactionId,
  ) async {
    final cleanId = transactionId.trim();
    if (cleanId.isEmpty) {
      throw const TransactionApiException(
        'Thiếu định danh giao dịch để xuất biên nhận PDF.',
        statusCode: 400,
      );
    }

    final uri = Uri.parse(ApiConstants.adminTransactionReceiptPdf(cleanId));
    final http.Response response;
    try {
      if (_client is AuthenticatedHttpClient) {
        response = await _client.getBinary(uri, accept: 'application/pdf');
      } else {
        response = await _client.get(
          uri,
          headers: <String, String>{
            ..._headers,
            'Accept': 'application/pdf',
          },
        );
      }
    } on Exception {
      throw const TransactionApiException(
        'Không thể kết nối đến máy chủ để tải biên nhận PDF.',
        statusCode: 0,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      String fileName = 'bien-nhan-$cleanId.pdf';
      final disposition = response.headers['content-disposition'];
      if (disposition != null) {
        final match = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);
        if (match != null && match.group(1) != null) {
          fileName = match.group(1)!;
        }
      }
      return (bytes: response.bodyBytes, fileName: fileName);
    }

    String message = 'Không thể tải file biên nhận PDF.';
    try {
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (body['message'] is String && (body['message'] as String).isNotEmpty) {
        message = body['message'] as String;
      }
    } catch (_) {}

    throw TransactionApiException(message, statusCode: response.statusCode);
  }
}

