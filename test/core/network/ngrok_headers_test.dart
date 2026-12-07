import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/network/api_constants.dart';
import 'package:web_admin/core/network/authenticated_http_client.dart';
import 'package:web_admin/features/auth/data/auth_api_service.dart';
import 'package:web_admin/features/auth/data/auth_storage_service.dart';
import 'package:web_admin/features/auth/models/admin_session_model.dart';
import 'package:web_admin/features/merchant/data/merchant_api_service.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';

class InMemoryAuthStorageService extends AuthStorageService {
  AdminSessionModel? _storedSession;

  InMemoryAuthStorageService([this._storedSession]);

  @override
  Future<AdminSessionModel?> getSession() async => _storedSession;

  @override
  Future<bool> saveSession(AdminSessionModel session, {int? expectedVersion}) async {
    _storedSession = session;
    return true;
  }

  @override
  Future<void> clearSession() async {
    _storedSession = null;
  }
}

void main() {
  group('Kiểm thử tập trung hóa cấu hình Header và Bypass ngrok', () {
    test('ApiConstants.defaultHeaders và headersWithAuth chứa đầy đủ header bắt buộc', () {
      expect(ApiConstants.defaultHeaders['Content-Type'], 'application/json');
      expect(ApiConstants.defaultHeaders['Accept'], 'application/json');
      expect(ApiConstants.defaultHeaders['ngrok-skip-browser-warning'], 'true');

      final headersNoToken = ApiConstants.headersWithAuth();
      expect(headersNoToken['ngrok-skip-browser-warning'], 'true');
      expect(headersNoToken.containsKey('Authorization'), isFalse);

      final headersWithToken = ApiConstants.headersWithAuth('test_access_token');
      expect(headersWithToken['ngrok-skip-browser-warning'], 'true');
      expect(headersWithToken['Authorization'], 'Bearer test_access_token');
    });

    test('AuthenticatedHttpClient gửi kèm ngrok-skip-browser-warning trên tất cả phương thức HTTP', () async {
      final capturedHeaders = <String, Map<String, String>>{};

      final mockClient = MockClient((request) async {
        capturedHeaders[request.method] = Map.from(request.headers);
        return http.Response(jsonEncode({'status': 'success', 'data': {}}), 200);
      });

      final authClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: InMemoryAuthStorageService(
          const AdminSessionModel(
            accessToken: 'session_token_123',
            refreshToken: 'refresh_token_123',
            adminInfo: AdminInfo(
              userId: '1',
              fullName: 'Admin',
              email: 'admin@test.com',
              role: 'ADMIN',
            ),
          ),
        ),
        authApiService: AuthApiService(client: mockClient),
      );

      final testUri = Uri.parse('https://example.com/api/test');
      await authClient.get(testUri);
      await authClient.post(testUri, body: jsonEncode({'key': 'val'}));
      await authClient.put(testUri, body: jsonEncode({'key': 'val'}));
      await authClient.patch(testUri, body: jsonEncode({'key': 'val'}));
      await authClient.delete(testUri);

      for (final method in ['GET', 'POST', 'PUT', 'PATCH', 'DELETE']) {
        final headers = capturedHeaders[method];
        expect(headers, isNotNull, reason: 'Method $method phải được gọi');
        expect(
          headers!['ngrok-skip-browser-warning'],
          'true',
          reason: 'Method $method phải mang header ngrok-skip-browser-warning',
        );
        expect(
          headers['Authorization'],
          'Bearer session_token_123',
          reason: 'Method $method phải mang Authorization header',
        );
      }
    });

    test('AuthApiService gửi kèm ngrok-skip-browser-warning trên tất cả các request', () async {
      http.Request? lastRequest;

      final mockClient = MockClient((request) async {
        lastRequest = request;
        if (request.url.path.contains('/login')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'access_token': 'new_access',
                'refresh_token': 'new_refresh',
                'admin_info': {
                  'id': '1',
                  'full_name': 'Admin',
                  'email': 'a@a.com',
                  'role': 'ADMIN',
                },
              },
            }),
            200,
          );
        }
        if (request.url.path.contains('/me')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'admin_info': {
                  'id': '1',
                  'full_name': 'Admin',
                  'email': 'a@a.com',
                  'role': 'ADMIN',
                },
              },
            }),
            200,
          );
        }
        if (request.url.path.contains('/refresh-token')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'token': {
                  'access_token': 'renewed_access',
                  'refresh_token': 'renewed_refresh',
                },
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'status': 'success'}), 200);
      });

      final authService = AuthApiService(client: mockClient);

      // 1. Login
      await authService.login(email: 'a@a.com', password: 'password');
      expect(lastRequest!.headers['ngrok-skip-browser-warning'], 'true');

      // 2. GetMe
      await authService.getMe(accessToken: 'token_abc');
      expect(lastRequest!.headers['ngrok-skip-browser-warning'], 'true');
      expect(lastRequest!.headers['Authorization'], 'Bearer token_abc');

      // 3. RefreshToken
      await authService.refreshToken(refreshToken: 'refresh_abc');
      expect(lastRequest!.headers['ngrok-skip-browser-warning'], 'true');

      // 4. Logout
      await authService.logout(refreshToken: 'refresh_abc');
      expect(lastRequest!.headers['ngrok-skip-browser-warning'], 'true');
      expect(jsonDecode(lastRequest!.body)['refresh_token'], 'refresh_abc');
    });

    test('UserApiService, TransactionApiService, MerchantApiService gửi kèm ngrok-skip-browser-warning', () async {
      final capturedCalls = <String, Map<String, String>>{};

      final mockClient = MockClient((request) async {
        final path = request.url.path;
        capturedCalls[path] = Map.from(request.headers);

        if (path.contains('/admin/user/stats')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {'total_users': 1, 'active_users': 1, 'suspended_users': 0},
            }),
            200,
          );
        }
        if (path.contains('/admin/user')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {'items': [], 'pagination': {}},
            }),
            200,
          );
        }
        if (path.contains('/admin/transactions')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {'items': [], 'pagination': {}},
            }),
            200,
          );
        }
        if (path.contains('/admin/merchants')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {'items': [], 'pagination': {}, 'stats': {}},
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'status': 'success'}), 200);
      });

      const testToken = 'bearer_token_xyz';

      final userSvc = UserApiService(client: mockClient, token: testToken);
      await userSvc.getStats();
      await userSvc.getUsers(page: 1, limit: 10);

      final txSvc = TransactionApiService(client: mockClient, token: testToken);
      await txSvc.getTransactions(page: 1, limit: 10);

      final merchantSvc = MerchantApiService(client: mockClient, token: testToken);
      await merchantSvc.getMerchants(page: 1, limit: 10);

      for (final entry in capturedCalls.entries) {
        expect(
          entry.value['ngrok-skip-browser-warning'],
          'true',
          reason: 'Endpoint ${entry.key} phải có header ngrok-skip-browser-warning',
        );
        expect(
          entry.value['Authorization'],
          'Bearer $testToken',
          reason: 'Endpoint ${entry.key} phải có header Authorization',
        );
      }
    });

    test('ApiConstants mặc định localhost, đầy đủ hằng số endpoint mới và suy luận nhãn môi trường', () {
      expect(ApiConstants.baseUrl, 'http://localhost:5000/api/v2');
      expect(ApiConstants.adminUserHistory('u-1'), 'http://localhost:5000/api/v2/admin/user/u-1/history');
      expect(ApiConstants.adminUserKycImage('u-1', 'front'), 'http://localhost:5000/api/v2/admin/user/u-1/kyc/front');
      expect(ApiConstants.adminMerchantKycImage('m-1', 'face'), 'http://localhost:5000/api/v2/admin/merchants/m-1/kyc/face');
      expect(ApiConstants.adminMerchantFeeConfig('m-1'), 'http://localhost:5000/api/v2/admin/merchants/m-1/fee-config');
      expect(ApiConstants.adminMerchantsExport, 'http://localhost:5000/api/v2/admin/merchants/export');
      expect(ApiConstants.adminTransactionReverse('tx-1'), 'http://localhost:5000/api/v2/admin/transactions/tx-1/reverse');
      expect(ApiConstants.adminTransactionReceiptPdf('tx-1'), 'http://localhost:5000/api/v2/admin/transactions/tx-1/receipt.pdf');
      expect(ApiConstants.adminFeeConfigDefault('USER'), 'http://localhost:5000/api/v2/admin/merchants/fee-config/default?role=USER');
      expect(ApiConstants.adminFeeConfigPreview('USER'), 'http://localhost:5000/api/v2/admin/merchants/fee-config/default/preview?role=USER');
      expect(ApiConstants.adminFeeConfigHistory, 'http://localhost:5000/api/v2/admin/merchants/fee-config/history');

      expect(ApiConstants.resolveEnvironmentLabel('http://localhost:5000/api/v2'), 'Phát triển cục bộ');
      expect(ApiConstants.resolveEnvironmentLabel('http://127.0.0.1:5000/api/v2'), 'Phát triển cục bộ');
      expect(ApiConstants.resolveEnvironmentLabel('https://demo.ngrok-free.dev/sb/api/v2'), 'Thử nghiệm');
      expect(ApiConstants.resolveEnvironmentLabel('https://api.mio.vn/api/v2'), 'Sản xuất');
      expect(ApiConstants.resolveEnvironmentLabel('http://localhost:5000/api/v2', 'UAT Nội bộ'), 'UAT Nội bộ');
    });
  });
}
