import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api_constants.dart';
import '../../features/auth/data/auth_api_service.dart';
import '../../features/auth/data/auth_storage_service.dart';
import '../../features/auth/data/admin_session_coordinator.dart';
import '../../features/auth/data/jwt_token_utils.dart';
import '../../features/auth/models/admin_session_model.dart';

/// Client HTTP có xác thực phiên dành riêng cho các API nghiệp vụ của Web Admin.
/// Quản lý tự động gắn Access Token, bắt lỗi 401, Single-flight Silent Refresh,
/// xử lý 401 đến muộn, và retry an toàn với Idempotency-Key.
class AuthenticatedHttpClient {
  static const String invalidAdminPasswordErrorCode = 'INVALID_ADMIN_PASSWORD';
  static const Set<String> _nonRetryable401ErrorCodes = <String>{
    invalidAdminPasswordErrorCode,
  };

  final http.Client _innerClient;
  final AuthStorageService storageService;
  final AuthApiService authApiService;
  final VoidCallback? onSessionExpired;
  final ValueChanged<AdminSessionModel>? onSessionUpdated;
  final AdminSessionCoordinator refreshCoordinator;

  AuthenticatedHttpClient({
    http.Client? innerClient,
    required this.storageService,
    required this.authApiService,
    this.onSessionExpired,
    this.onSessionUpdated,
    AdminSessionCoordinator? refreshCoordinator,
  }) : _innerClient = innerClient ?? http.Client(),
       refreshCoordinator = refreshCoordinator ??
           AdminSessionCoordinator(
             storage: storageService,
             authApi: authApiService,
             onSessionUpdated: onSessionUpdated,
           );

  /// Lấy Access Token hiện tại trong phiên lưu trữ
  Future<String?> getCurrentAccessToken() async {
    final session = await storageService.getSession();
    return session?.accessToken;
  }

  /// Gửi GET request có xác thực và tự động retry nếu token hết hạn
  Future<http.Response> get(Uri url, {Map<String, String>? headers}) {
    return _sendWithAuth(method: 'GET', url: url, headers: headers);
  }

  /// Tải tài nguyên nhị phân (ảnh KYC, file PDF/XLSX) có xác thực và tự động retry nếu 401
  Future<http.Response> getBinary(
    Uri url, {
    Map<String, String>? headers,
    String accept = '*/*',
  }) {
    return _sendWithAuth(
      method: 'GET',
      url: url,
      headers: headers,
      baseHeaders: <String, String>{
        'Accept': accept,
        'ngrok-skip-browser-warning': 'true',
      },
    );
  }

  /// Gửi POST request có xác thực và tự động retry nếu token hết hạn
  Future<http.Response> post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) {
    return _sendWithAuth(
      method: 'POST',
      url: url,
      headers: headers,
      body: body,
      encoding: encoding,
    );
  }

  Future<http.Response> put(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) => _sendWithAuth(method: 'PUT', url: url, headers: headers, body: body, encoding: encoding);

  /// Gửi PATCH request có xác thực và tự động retry nếu token hết hạn
  Future<http.Response> patch(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) {
    return _sendWithAuth(
      method: 'PATCH',
      url: url,
      headers: headers,
      body: body,
      encoding: encoding,
    );
  }

  /// Gửi DELETE request có xác thực và tự động retry nếu token hết hạn
  Future<http.Response> delete(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) {
    return _sendWithAuth(
      method: 'DELETE',
      url: url,
      headers: headers,
      body: body,
      encoding: encoding,
    );
  }

  /// Thực hiện gửi request, bắt lỗi 401 và retry tối đa 1 lần
  Future<http.Response> _sendWithAuth({
    required String method,
    required Uri url,
    Map<String, String>? headers,
    Map<String, String>? baseHeaders,
    Object? body,
    Encoding? encoding,
    bool retried = false,
  }) async {
    final session = await storageService.getSession();
    var token = session?.accessToken;

    if (!retried &&
        token != null &&
        token.isNotEmpty &&
        isJwtExpiredOrExpiring(token)) {
      final refreshedToken = await _handleTokenRefresh(sentToken: token);
      if (refreshedToken != null && refreshedToken.isNotEmpty) {
        token = refreshedToken;
      } else {
        final remainingSession = await storageService.getSession();
        if (remainingSession == null) {
          return http.Response(
            jsonEncode({
              'statusCode': 401,
              'message': 'Phiên đăng nhập đã hết hạn',
            }),
            401,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        token = remainingSession.accessToken;
      }
    }

    final resolvedBaseHeaders = baseHeaders ?? ApiConstants.defaultHeaders;
    final requestHeaders = <String, String>{
      ...resolvedBaseHeaders,
      ...?headers,
    };
    if (token != null && token.isNotEmpty) {
      requestHeaders['Authorization'] = 'Bearer $token';
    }

    final http.Response response;
    try {
      response = await _executeRequest(
        method: method,
        url: url,
        headers: requestHeaders,
        body: body,
        encoding: encoding,
      );
    } catch (e) {
      // Lỗi kết nối mạng cấp thấp (SocketException, ClientException) -> không xóa phiên, ném thẳng ra ngoài
      rethrow;
    }

    // Nếu không phải lỗi 401, đã retry rồi, hoặc là 401 sai mật khẩu Step-Up thì trả thẳng về caller
    if (response.statusCode != 401 ||
        retried ||
        _isNonRetryableAuthError(response)) {
      return response;
    }

    // Kiểm tra và thực hiện làm mới token
    final newAccessToken = await _handleTokenRefresh(sentToken: token);

    // Nếu refresh thất bại và không có token mới hợp lệ
    if (newAccessToken == null || newAccessToken.isEmpty) {
      return response;
    }

    // Tái tạo request với Access Token mới, giữ nguyên headers, body, Idempotency-Key
    final retryHeaders = <String, String>{
      ...requestHeaders,
      'Authorization': 'Bearer $newAccessToken',
    };

    return _sendWithAuth(
      method: method,
      url: url,
      headers: retryHeaders,
      baseHeaders: resolvedBaseHeaders,
      body: body,
      encoding: encoding,
      retried: true, // Chặn retry lần 2 để chống vòng lặp vô hạn
    );
  }

  /// Kiểm tra phản hồi 401 có phải lỗi xác thực bước phụ không cần làm mới token hay thử lại không.
  bool _isNonRetryableAuthError(http.Response response) {
    if (response.bodyBytes.isEmpty) return false;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final code = decoded['error_code']?.toString();
        return code != null && _nonRetryable401ErrorCodes.contains(code);
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  /// Điều phối làm mới token: Xử lý đồng thời (Single-flight) và xử lý 401 đến muộn
  Future<String?> _handleTokenRefresh({required String? sentToken}) async {
    try {
      return await refreshCoordinator.refreshAccessToken(
        sentAccessToken: sentToken,
        onSessionExpired: onSessionExpired,
        onSessionUpdated: onSessionUpdated,
      );
    } on AuthApiException {
      return null;
    }
  }

  Future<http.Response> _executeRequest({
    required String method,
    required Uri url,
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) {
    switch (method.toUpperCase()) {
      case 'GET':
        return _innerClient.get(url, headers: headers);
      case 'POST':
        return _innerClient.post(
          url,
          headers: headers,
          body: body,
          encoding: encoding,
        );
      case 'PATCH':
        return _innerClient.patch(
          url,
          headers: headers,
          body: body,
          encoding: encoding,
        );
      case 'PUT':
        return _innerClient.put(url, headers: headers, body: body, encoding: encoding);
      case 'DELETE':
        return _innerClient.delete(
          url,
          headers: headers,
          body: body,
          encoding: encoding,
        );
      default:
        throw UnsupportedError('Phương thức HTTP $method chưa được hỗ trợ');
    }
  }
}
