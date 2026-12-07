import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../core/cache/admin_read_cache.dart';
import '../../../core/models/admin_change_history_model.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/network/authenticated_http_client.dart';
import '../../../core/utils/date_time_utils.dart';
import '../models/user_model.dart';
import '../models/user_transaction_model.dart';

class UserApiException implements Exception {
  final String message;
  final int? statusCode;

  const UserApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class UserCreateResult {
  final UserModel user;
  final bool emailSent;
  final String? emailError;

  const UserCreateResult({
    required this.user,
    this.emailSent = true,
    this.emailError,
  });

  String get id => user.id;
  String get fullName => user.name;
  String get phone => user.phone;
  String get email => user.email;

  factory UserCreateResult.fromJson(Map<String, dynamic> json) {
    final source = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : json;
    return UserCreateResult(
      user: UserModel.fromJson(source),
      emailSent: (source['email_sent'] ?? json['email_sent']) != false,
      emailError: (source['email_error'] ?? json['email_error'])?.toString(),
    );
  }
}

class UserPaginatedResult {
  final List<UserModel> items;
  final int totalItems;
  final int totalPages;
  final int currentPage;
  final int limit;

  const UserPaginatedResult({
    required this.items,
    required this.totalItems,
    required this.totalPages,
    required this.currentPage,
    required this.limit,
  });
}

class AdminP2PTransferResult {
  final String transactionId;
  final String status;
  final num amount;
  final num fee;
  final String description;
  final String reason;
  final String authorizationReference;
  final String sourceUserId;
  final String sourceUserName;
  final num sourceBalanceBefore;
  final num sourceBalanceAfter;
  final String destinationUserId;
  final String destinationUserName;
  final String destinationPhoneMasked;
  final bool replayed;
  final String message;
  final DateTime createdAt;

  const AdminP2PTransferResult({
    required this.transactionId,
    required this.status,
    required this.amount,
    required this.fee,
    required this.description,
    required this.reason,
    required this.authorizationReference,
    required this.sourceUserId,
    required this.sourceUserName,
    required this.sourceBalanceBefore,
    required this.sourceBalanceAfter,
    required this.destinationUserId,
    required this.destinationUserName,
    required this.destinationPhoneMasked,
    this.replayed = false,
    this.message = 'Thực hiện chuyển tiền P2P thành công',
    required this.createdAt,
  });

  factory AdminP2PTransferResult.fromJson(
    Map<String, dynamic> data, {
    bool replayed = false,
    String? message,
  }) {
    return AdminP2PTransferResult(
      transactionId: data['transaction_id']?.toString() ?? '',
      status: data['status']?.toString() ?? 'SUCCESS',
      amount: num.tryParse(data['amount']?.toString() ?? '') ?? 0,
      fee: num.tryParse(data['fee']?.toString() ?? '') ?? 0,
      description: data['description']?.toString() ?? '',
      reason: data['reason']?.toString() ?? '',
      authorizationReference: data['authorization_reference']?.toString() ?? '',
      sourceUserId: data['source_user_id']?.toString() ?? '',
      sourceUserName: data['source_user_name']?.toString() ?? '',
      sourceBalanceBefore:
          num.tryParse(data['source_balance_before']?.toString() ?? '') ?? 0,
      sourceBalanceAfter:
          num.tryParse(data['source_balance_after']?.toString() ?? '') ?? 0,
      destinationUserId: data['destination_user_id']?.toString() ?? '',
      destinationUserName: data['destination_user_name']?.toString() ?? '',
      destinationPhoneMasked:
          data['destination_phone_masked']?.toString() ?? '',
      replayed: replayed,
      message: message ?? 'Thực hiện chuyển tiền P2P thành công',
      createdAt: parseLocalDateTimeOrNow(data['created_at']),
    );
  }
}

class AdminBankOpResult {
  final String transactionId;
  final String operationType;
  final String status;
  final num amount;
  final num fee;
  final String description;
  final String reason;
  final String authorizationReference;
  final String userId;
  final String userName;
  final String userPhone;
  final num balanceBefore;
  final num balanceAfter;
  final String linkedBankAccountId;
  final String bankName;
  final String bankAccount;
  final int? auditLogId;
  final bool replayed;
  final String message;
  final DateTime createdAt;

  const AdminBankOpResult({
    required this.transactionId,
    required this.operationType,
    required this.status,
    required this.amount,
    required this.fee,
    required this.description,
    required this.reason,
    required this.authorizationReference,
    required this.userId,
    required this.userName,
    required this.userPhone,
    required this.balanceBefore,
    required this.balanceAfter,
    required this.linkedBankAccountId,
    required this.bankName,
    required this.bankAccount,
    this.auditLogId,
    this.replayed = false,
    this.message = 'Thực hiện giao dịch thành công',
    required this.createdAt,
  });

  bool get isTopup => operationType.toUpperCase() == 'TOPUP';

  factory AdminBankOpResult.fromJson(
    Map<String, dynamic> data, {
    bool replayed = false,
    String? message,
  }) {
    return AdminBankOpResult(
      transactionId: data['transaction_id']?.toString() ?? '',
      operationType:
          data['operation_type']?.toString().toUpperCase() ?? 'TOPUP',
      status: data['status']?.toString() ?? 'SUCCESS',
      amount: num.tryParse(data['amount']?.toString() ?? '') ?? 0,
      fee: num.tryParse(data['fee']?.toString() ?? '') ?? 0,
      description: data['description']?.toString() ?? '',
      reason: data['reason']?.toString() ?? '',
      authorizationReference: data['authorization_reference']?.toString() ?? '',
      userId: data['user_id']?.toString() ?? '',
      userName: data['user_name']?.toString() ?? '',
      userPhone: data['user_phone']?.toString() ?? '',
      balanceBefore:
          num.tryParse(data['balance_before']?.toString() ?? '') ?? 0,
      balanceAfter: num.tryParse(data['balance_after']?.toString() ?? '') ?? 0,
      linkedBankAccountId: data['linked_bank_account_id']?.toString() ?? '',
      bankName: data['bank_name']?.toString() ?? '',
      bankAccount: data['bank_account']?.toString() ?? '',
      auditLogId: int.tryParse(data['audit_log_id']?.toString() ?? ''),
      replayed: replayed,
      message:
          message ??
          (data['operation_type']?.toString().toUpperCase() == 'WITHDRAW'
              ? 'Rút tiền giả lập thành công'
              : 'Nạp tiền giả lập thành công'),
      createdAt: parseLocalDateTimeOrNow(data['created_at']),
    );
  }
}

class UserApiService {
  static String? defaultToken;
  final dynamic _client;
  final String? token;
  final AdminReadCache _cache;

  UserApiService({dynamic client, this.token, AdminReadCache? cache})
      : _client = client ?? http.Client(),
        _cache =
            cache ?? (client == null ? AdminReadCache.instance : AdminReadCache());

  AdminReadCache get cache => _cache;

  String? get _effectiveToken => token ?? defaultToken;

  Map<String, String> get _headers =>
      ApiConstants.headersWithAuth(_effectiveToken);

  void _invalidateUserScope({bool includeLedgerAndDashboard = false}) {
    _cache.invalidatePrefix('user:');
    _cache.invalidatePrefix('merchant:');
    _cache.invalidatePrefix('report:');
    if (includeLedgerAndDashboard) {
      _cache.invalidatePrefix('transaction:');
      _cache.invalidatePrefix('dashboard:');
    }
  }

  /// Lấy thống kê số lượng người dùng
  Future<UserStats> getStats({bool forceRefresh = false}) {
    final key = AdminReadCache.buildKey('user:stats');
    return _cache.getOrFetch<UserStats>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final uri = Uri.parse(ApiConstants.adminUserStats);
        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } catch (e) {
          throw const UserApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        final dynamic body;
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {
          throw UserApiException(
            'Phản hồi không hợp lệ (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (body is Map<String, dynamic> &&
              body['data'] is Map<String, dynamic>) {
            return UserStats.fromJson(body['data'] as Map<String, dynamic>);
          }
          throw const UserApiException('Dữ liệu thống kê không hợp lệ');
        }

        final msg = body is Map<String, dynamic>
            ? body['message']?.toString()
            : null;
        throw UserApiException(
          msg ?? 'Lỗi tải thống kê (${response.statusCode})',
          statusCode: response.statusCode,
        );
      },
    );
  }

  /// Lấy thống kê đăng nhập Mobile App theo khoảng thời gian (Asia/Ho_Chi_Minh)
  Future<UserLoginStatsModel> getUserLoginStats({
    String? startDate,
    String? endDate,
    bool forceRefresh = false,
  }) {
    final queryParams = <String, String>{};
    if (startDate != null && startDate.trim().isNotEmpty) {
      queryParams['start_date'] = startDate.trim();
    }
    if (endDate != null && endDate.trim().isNotEmpty) {
      queryParams['end_date'] = endDate.trim();
    }

    final key = AdminReadCache.buildKey('user:login-stats', queryParams);
    return _cache.getOrFetch<UserLoginStatsModel>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final uri = Uri.parse(ApiConstants.userLoginStats).replace(
          queryParameters: queryParams.isEmpty ? null : queryParams,
        );
        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } catch (_) {
          throw const UserApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        final dynamic body;
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {
          throw UserApiException(
            'Phản hồi không hợp lệ (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (body is Map<String, dynamic> &&
              body['data'] is Map<String, dynamic>) {
            return UserLoginStatsModel.fromJson(
              body['data'] as Map<String, dynamic>,
              fallbackStartDate: startDate,
              fallbackEndDate: endDate,
            );
          }
          throw const UserApiException('Dữ liệu thống kê đăng nhập không hợp lệ');
        }

        final msg = body is Map<String, dynamic>
            ? body['message']?.toString()
            : null;
        throw UserApiException(
          msg ?? 'Lỗi tải thống kê đăng nhập (${response.statusCode})',
          statusCode: response.statusCode,
        );
      },
    );
  }

  /// Lấy danh sách người dùng phân trang và tìm kiếm
  Future<UserPaginatedResult> getUsers({
    int page = 1,
    int limit = 10,
    String? search,
    String? status,
    String? sortBy,
    String? sortDir,
    bool forceRefresh = false,
  }) {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (status != null && status != 'ALL') {
      queryParams['status'] = status;
    }
    if (sortBy != null && sortBy.trim().isNotEmpty) {
      queryParams['sort_by'] = sortBy.trim();
    }
    if (sortDir != null && sortDir.trim().isNotEmpty) {
      queryParams['sort_dir'] = sortDir.trim();
    }

    final key = AdminReadCache.buildKey('user:list', queryParams);
    return _cache.getOrFetch<UserPaginatedResult>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final uri = Uri.parse(
          ApiConstants.adminUsers,
        ).replace(queryParameters: queryParams);
        debugPrint('Uri: $uri');
        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } catch (e) {
          throw const UserApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        final dynamic body;
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {
          throw UserApiException(
            'Phản hồi không hợp lệ (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (body is Map<String, dynamic> &&
              body['data'] is Map<String, dynamic>) {
            final data = body['data'] as Map<String, dynamic>;
            final itemsRaw = data['items'] as List<dynamic>? ?? [];
            final pagination = data['pagination'] as Map<String, dynamic>? ?? {};

            final items = itemsRaw
                .whereType<Map<String, dynamic>>()
                .map((item) => UserModel.fromJson(item))
                .toList();

            return UserPaginatedResult(
              items: items,
              totalItems:
                  int.tryParse(pagination['total_items']?.toString() ?? '') ??
                  items.length,
              totalPages:
                  int.tryParse(pagination['total_pages']?.toString() ?? '') ?? 1,
              currentPage:
                  int.tryParse(pagination['current_page']?.toString() ?? '') ??
                  page,
              limit: int.tryParse(pagination['limit']?.toString() ?? '') ?? limit,
            );
          }
          throw const UserApiException('Dữ liệu danh sách người dùng không hợp lệ');
        }

        final msg = body is Map<String, dynamic>
            ? body['message']?.toString()
            : null;
        throw UserApiException(
          msg ?? 'Lỗi tải danh sách người dùng (${response.statusCode})',
          statusCode: response.statusCode,
        );
      },
    );
  }

  /// Lấy chi tiết toàn diện 1 người dùng
  Future<UserModel> getUserDetail(
    String id, {
    bool forceRefresh = false,
  }) {
    final key = AdminReadCache.buildKey('user:detail', {'id': id});
    return _cache.getOrFetch<UserModel>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final uri = Uri.parse(ApiConstants.adminUserDetail(id));
        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } catch (e) {
          throw const UserApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        final dynamic body;
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {
          throw UserApiException(
            'Phản hồi không hợp lệ (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (body is Map<String, dynamic> &&
              body['data'] is Map<String, dynamic>) {
            return UserModel.fromJson(body['data'] as Map<String, dynamic>);
          }
          throw const UserApiException('Dữ liệu chi tiết người dùng không hợp lệ');
        }

        final msg = body is Map<String, dynamic>
            ? body['message']?.toString()
            : null;
        throw UserApiException(
          msg ?? 'Lỗi tải chi tiết người dùng (${response.statusCode})',
          statusCode: response.statusCode,
        );
      },
    );
  }

  /// Cập nhật trạng thái người dùng (ACTIVE / BLOCKED)
  Future<void> updateUserStatus({
    required String id,
    required String status,
    String? reason,
  }) async {
    final uri = Uri.parse(ApiConstants.adminUserStatus(id));
    final http.Response response;
    try {
      response = await _client.patch(
        uri,
        headers: _headers,
        body: jsonEncode({
          'status': status,
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        }),
      );
    } catch (e) {
      throw const UserApiException(
        'Không thể kết nối đến máy chủ quản trị.',
        statusCode: 0,
      );
    }

    final dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw UserApiException(
        'Phản hồi không hợp lệ (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      _invalidateUserScope();
      return;
    }

    final msg = body is Map<String, dynamic>
        ? body['message']?.toString()
        : null;
    throw UserApiException(
      msg ?? 'Cập nhật trạng thái thất bại (${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  /// Cập nhật thông tin định danh người dùng (họ tên, SĐT, email, bắt buộc có lý do)
  Future<UserModel> updateUserProfile({
    required String id,
    String? fullName,
    String? phone,
    String? email,
    required String reason,
  }) async {
    final uri = Uri.parse(ApiConstants.adminUserProfile(id));
    final bodyPayload = <String, dynamic>{'reason': reason.trim()};
    if (fullName != null && fullName.trim().isNotEmpty) {
      bodyPayload['full_name'] = fullName.trim();
    }
    if (phone != null && phone.trim().isNotEmpty) {
      bodyPayload['phone'] = phone.trim();
    }
    if (email != null && email.trim().isNotEmpty) {
      bodyPayload['email'] = email.trim();
    }

    final http.Response response;
    try {
      response = await _client.patch(
        uri,
        headers: _headers,
        body: jsonEncode(bodyPayload),
      );
    } catch (e) {
      throw const UserApiException(
        'Không thể kết nối đến máy chủ quản trị.',
        statusCode: 0,
      );
    }

    final dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw UserApiException(
        'Phản hồi không hợp lệ (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body is Map<String, dynamic> &&
          body['data'] is Map<String, dynamic>) {
        _invalidateUserScope();
        return UserModel.fromJson(body['data'] as Map<String, dynamic>);
      }
      throw const UserApiException('Dữ liệu người dùng trả về không hợp lệ');
    }

    final msg = body is Map<String, dynamic>
        ? body['message']?.toString()
        : null;
    throw UserApiException(
      msg ?? 'Cập nhật thông tin người dùng thất bại (${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  /// Lấy danh sách lịch sử giao dịch của người dùng
  Future<UserTransactionPaginatedResult> getUserTransactions({
    required String userId,
    int page = 1,
    int limit = 10,
    String? period,
    String? startDate,
    String? endDate,
    String? keyword,
    bool forceRefresh = false,
  }) {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (period != null && period.trim().isNotEmpty) {
      queryParams['period'] = period.trim();
    }
    if (startDate != null && startDate.trim().isNotEmpty) {
      queryParams['start_date'] = startDate.trim();
    }
    if (endDate != null && endDate.trim().isNotEmpty) {
      queryParams['end_date'] = endDate.trim();
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      queryParams['keyword'] = keyword.trim();
    }

    final key = AdminReadCache.buildKey('user:transactions', {
      'user_id': userId,
      ...queryParams,
    });
    return _cache.getOrFetch<UserTransactionPaginatedResult>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final uri = Uri.parse(
          ApiConstants.adminUserTransactions(userId),
        ).replace(queryParameters: queryParams);
        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } catch (e) {
          throw const UserApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        final dynamic body;
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {
          throw UserApiException(
            'Phản hồi không hợp lệ (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (body is Map<String, dynamic> &&
              body['data'] is Map<String, dynamic>) {
            final data = body['data'] as Map<String, dynamic>;
            final itemsRaw = data['items'] as List<dynamic>? ?? [];
            final pagination = data['pagination'] as Map<String, dynamic>? ?? {};

            final items = itemsRaw
                .whereType<Map<String, dynamic>>()
                .map((item) => UserTransactionModel.fromJson(item))
                .toList();

            return UserTransactionPaginatedResult(
              items: items,
              totalItems:
                  int.tryParse(pagination['total_items']?.toString() ?? '') ??
                  items.length,
              totalPages:
                  int.tryParse(pagination['total_pages']?.toString() ?? '') ?? 1,
              currentPage:
                  int.tryParse(pagination['current_page']?.toString() ?? '') ??
                  page,
              limit: int.tryParse(pagination['limit']?.toString() ?? '') ?? limit,
            );
          }
          return UserTransactionPaginatedResult.empty();
        }

        final msg = body is Map<String, dynamic>
            ? body['message']?.toString()
            : null;
        throw UserApiException(
          msg ?? 'Lỗi tải lịch sử giao dịch (${response.statusCode})',
          statusCode: response.statusCode,
        );
      },
    );
  }

  /// Lấy lịch sử thay đổi & tác động quản trị lên tài khoản người dùng
  Future<AdminChangeHistoryPage> getUserHistory({
    required String userId,
    int page = 1,
    int limit = 10,
    bool forceRefresh = false,
  }) {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    final key = AdminReadCache.buildKey('user:history', {
      'user_id': userId,
      ...queryParams,
    });
    return _cache.getOrFetch<AdminChangeHistoryPage>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final uri = Uri.parse(
          ApiConstants.adminUserHistory(userId),
        ).replace(queryParameters: queryParams);
        final http.Response response;
        try {
          response = await _client.get(uri, headers: _headers);
        } catch (_) {
          throw const UserApiException(
            'Không thể kết nối đến máy chủ quản trị.',
            statusCode: 0,
          );
        }

        final dynamic body;
        try {
          body = jsonDecode(utf8.decode(response.bodyBytes));
        } catch (_) {
          throw UserApiException(
            'Phản hồi không hợp lệ (${response.statusCode})',
            statusCode: response.statusCode,
          );
        }

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (body is Map<String, dynamic> &&
              body['data'] is Map<String, dynamic>) {
            final data = body['data'] as Map<String, dynamic>;
            final itemsRaw = data['items'] as List<dynamic>? ?? [];
            final pagination = data['pagination'] as Map<String, dynamic>? ?? {};
            final items = itemsRaw
                .whereType<Map<String, dynamic>>()
                .where(
                  (m) => (m['action']?.toString().trim().isNotEmpty ?? false),
                )
                .map(AdminChangeHistoryItem.fromJson)
                .toList();
            return AdminChangeHistoryPage(
              items: items,
              totalItems:
                  int.tryParse(pagination['total_items']?.toString() ?? '') ??
                  items.length,
              totalPages:
                  int.tryParse(pagination['total_pages']?.toString() ?? '') ?? 1,
              currentPage:
                  int.tryParse(pagination['current_page']?.toString() ?? '') ??
                  page,
              limit: int.tryParse(pagination['limit']?.toString() ?? '') ?? limit,
            );
          }
          return AdminChangeHistoryPage.empty();
        }

        final msg = body is Map<String, dynamic>
            ? body['message']?.toString()
            : null;
        throw UserApiException(
          msg ?? 'Lỗi tải lịch sử quản trị (${response.statusCode})',
          statusCode: response.statusCode,
        );
      },
    );
  }

  /// Tải byte ảnh KYC của người dùng thông qua Bearer Token (trả null nếu 404)
  Future<Uint8List?> fetchUserKycImage({
    required String userId,
    required String side,
    String? rawUrl,
  }) async {
    final trimmedRaw = rawUrl?.trim() ?? '';
    final Uri uri =
        trimmedRaw.startsWith('http') && !trimmedRaw.contains('/admin/user/')
            ? Uri.parse(trimmedRaw)
            : Uri.parse(ApiConstants.adminUserKycImage(userId, side));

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
    } catch (_) {
      throw const UserApiException(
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
    throw UserApiException(
      'Lỗi tải ảnh KYC (${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  /// Thực hiện chuyển tiền P2P thay mặt người dùng bởi Quản trị viên
  Future<AdminP2PTransferResult> executeAdminP2P({
    required String sourceUserId,
    required String destinationUserId,
    required int amount,
    required String reason,
    String? authorizationReference,
    String? description,
    required String adminPassword,
    required String idempotencyKey,
  }) async {
    final uri = Uri.parse(ApiConstants.adminUserP2PTransfer(sourceUserId));
    final requestHeaders = <String, String>{
      ..._headers,
      'Idempotency-Key': idempotencyKey.trim(),
    };
    final bodyPayload = <String, dynamic>{
      'destination_user_id': destinationUserId.trim(),
      'amount': amount,
      'reason': reason.trim(),
      if (authorizationReference != null && authorizationReference.trim().isNotEmpty)
        'authorization_reference': authorizationReference.trim(),
      'admin_password': adminPassword,
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
    };

    final http.Response response;
    try {
      response = await _client.post(
        uri,
        headers: requestHeaders,
        body: jsonEncode(bodyPayload),
      );
    } catch (e) {
      throw const UserApiException(
        'Không thể kết nối đến máy chủ quản trị.',
        statusCode: 0,
      );
    }

    final dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw UserApiException(
        'Phản hồi không hợp lệ (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body is Map<String, dynamic> &&
          body['data'] is Map<String, dynamic>) {
        final replayed = body['replayed'] == true;
        final msg = body['message']?.toString();
        _invalidateUserScope(includeLedgerAndDashboard: true);
        return AdminP2PTransferResult.fromJson(
          body['data'] as Map<String, dynamic>,
          replayed: replayed,
          message: msg,
        );
      }
      throw UserApiException(
        'Dữ liệu kết quả chuyển tiền không hợp lệ',
        statusCode: response.statusCode,
      );
    }

    final msg = body is Map<String, dynamic>
        ? body['message']?.toString()
        : null;
    throw UserApiException(
      msg ?? 'Thực hiện chuyển tiền P2P thất bại (${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  /// Thực hiện nạp tiền giả lập vào ví người dùng bởi Quản trị viên
  Future<AdminBankOpResult> executeAdminTopup({
    required String userId,
    required String linkedBankAccountId,
    required int amount,
    required String reason,
    String? authorizationReference,
    String? description,
    required String adminPassword,
    required String idempotencyKey,
  }) {
    return _executeAdminBankOperation(
      endpointUri: Uri.parse(ApiConstants.adminUserTopup(userId)),
      operationName: 'nạp tiền',
      linkedBankAccountId: linkedBankAccountId,
      amount: amount,
      reason: reason,
      authorizationReference: authorizationReference,
      description: description,
      adminPassword: adminPassword,
      idempotencyKey: idempotencyKey,
    );
  }

  /// Thực hiện rút tiền giả lập từ ví người dùng bởi Quản trị viên
  Future<AdminBankOpResult> executeAdminWithdraw({
    required String userId,
    required String linkedBankAccountId,
    required int amount,
    required String reason,
    String? authorizationReference,
    String? description,
    required String adminPassword,
    required String idempotencyKey,
  }) {
    return _executeAdminBankOperation(
      endpointUri: Uri.parse(ApiConstants.adminUserWithdraw(userId)),
      operationName: 'rút tiền',
      linkedBankAccountId: linkedBankAccountId,
      amount: amount,
      reason: reason,
      authorizationReference: authorizationReference,
      description: description,
      adminPassword: adminPassword,
      idempotencyKey: idempotencyKey,
    );
  }

  Future<AdminBankOpResult> _executeAdminBankOperation({
    required Uri endpointUri,
    required String operationName,
    required String linkedBankAccountId,
    required int amount,
    required String reason,
    String? authorizationReference,
    String? description,
    required String adminPassword,
    required String idempotencyKey,
  }) async {
    final requestHeaders = <String, String>{
      ..._headers,
      'Idempotency-Key': idempotencyKey.trim(),
    };
    final bodyPayload = <String, dynamic>{
      'linked_bank_account_id': linkedBankAccountId.trim(),
      'amount': amount,
      'reason': reason.trim(),
      if (authorizationReference != null && authorizationReference.trim().isNotEmpty)
        'authorization_reference': authorizationReference.trim(),
      'admin_password': adminPassword,
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
    };

    final http.Response response;
    try {
      response = await _client.post(
        endpointUri,
        headers: requestHeaders,
        body: jsonEncode(bodyPayload),
      );
    } catch (e) {
      throw const UserApiException(
        'Không thể kết nối đến máy chủ quản trị. Kết quả giao dịch chưa được xác định.',
        statusCode: 0,
      );
    }

    final dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw UserApiException(
        'Phản hồi không hợp lệ (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body is Map<String, dynamic> &&
          body['data'] is Map<String, dynamic>) {
        final replayed = body['replayed'] == true;
        final msg = body['message']?.toString();
        _invalidateUserScope(includeLedgerAndDashboard: true);
        return AdminBankOpResult.fromJson(
          body['data'] as Map<String, dynamic>,
          replayed: replayed,
          message: msg,
        );
      }
      throw UserApiException(
        'Dữ liệu kết quả $operationName không hợp lệ',
        statusCode: response.statusCode,
      );
    }

    final msg = body is Map<String, dynamic>
        ? body['message']?.toString()
        : null;
    throw UserApiException(
      msg ?? 'Thực hiện $operationName thất bại (${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  /// Tạo mới tài khoản người dùng bởi Quản trị viên (mật khẩu tạm gửi qua email)
  Future<UserCreateResult> createUser({
    required String fullName,
    required String phone,
    required String email,
    required String reason,
  }) async {
    final uri = Uri.parse(ApiConstants.adminUsers);
    final payload = <String, dynamic>{
      'full_name': fullName.trim(),
      'phone': phone.trim(),
      'email': email.trim(),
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
      throw const UserApiException(
        'Không thể kết nối đến máy chủ quản trị.',
        statusCode: 0,
      );
    }

    final dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw UserApiException(
        'Phản hồi không hợp lệ (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 201 ||
        (response.statusCode >= 200 && response.statusCode < 300)) {
      final data = body is Map<String, dynamic> ? body['data'] : null;
      if (data is Map<String, dynamic>) {
        final result = UserCreateResult.fromJson(data);
        if (result.id.isNotEmpty) {
          _invalidateUserScope();
          return result;
        }
      }
      throw const UserApiException('Dữ liệu tạo người dùng trả về không hợp lệ');
    }

    final message = body is Map<String, dynamic>
        ? body['message']?.toString()
        : null;
    throw UserApiException(
      message ?? 'Tạo mới người dùng thất bại (${response.statusCode})',
      statusCode: response.statusCode,
    );
  }
}
