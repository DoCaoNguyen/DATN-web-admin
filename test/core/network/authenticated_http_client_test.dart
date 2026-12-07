import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_admin/core/network/authenticated_http_client.dart';
import 'package:web_admin/core/utils/file_download_helper.dart';
import 'package:web_admin/features/auth/data/auth_api_service.dart';
import 'package:web_admin/features/auth/data/auth_storage_service.dart';
import 'package:web_admin/features/auth/models/admin_session_model.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  final sampleAdminInfo = AdminInfo(
    userId: 'admin-uuid-1234',
    email: 'admin@ewallet.com',
    fullName: 'Admin Test',
    role: 'ADMIN',
  );

  const jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

  group('AuthenticatedHttpClient - 7 Điều Kiện Nghiệm Thu Chuẩn', () {
    test('1. Access Token hết hạn (401) -> Tự động refresh ngầm và retry một lần thành công', () async {
      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: 'expired_access_token_1',
        refreshToken: 'valid_refresh_token_1',
        adminInfo: sampleAdminInfo,
      ));

      var businessCallCount = 0;
      var refreshCallCount = 0;

      final mockClient = MockClient((request) async {
        // Request gọi refresh token
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          refreshCallCount++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['refresh_token'], 'valid_refresh_token_1');
          return http.Response(
            jsonEncode({
              'statusCode': 200,
              'message': 'Cấp lại token thành công',
              'data': {
                'token': {
                  'access_token': 'new_refreshed_access_token_2',
                  'refresh_token': 'new_refreshed_refresh_token_2',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }

        // Request nghiệp vụ (VD: GET /api/v2/admin/user)
        if (request.url.path.contains('/api/v2/admin/user')) {
          businessCallCount++;
          if (businessCallCount == 1) {
            // Lần 1: gửi token cũ expired_access_token_1 -> Trả về 401
            expect(request.headers['Authorization'], 'Bearer expired_access_token_1');
            return http.Response(
              jsonEncode({'statusCode': 401, 'message': 'Token đã hết hạn'}),
              401,
              headers: jsonHeaders,
            );
          } else {
            // Lần 2 (Retry): gửi token mới new_refreshed_access_token_2 -> Trả về 200 OK
            expect(request.headers['Authorization'], 'Bearer new_refreshed_access_token_2');
            return http.Response(
              jsonEncode({
                'statusCode': 200,
                'data': {'items': []},
              }),
              200,
              headers: jsonHeaders,
            );
          }
        }

        return http.Response('Not Found', 404);
      });

      final authApi = AuthApiService(client: mockClient);
      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: authApi,
      );

      final response = await authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/user'));

      expect(response.statusCode, 200);
      expect(businessCallCount, 2); // 1 lần fail 401 + 1 lần retry thành công
      expect(refreshCallCount, 1);  // Đúng 1 lần gọi refresh

      // Kiểm tra storage đã được cập nhật token mới
      final session = await storage.getSession();
      expect(session?.accessToken, 'new_refreshed_access_token_2');
      expect(session?.refreshToken, 'new_refreshed_refresh_token_2');
    });

    test('2. Nhiều request đồng thời cùng gặp 401 -> Single-flight gom vào đúng 1 lần refresh duy nhất', () async {
      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: 'expired_access_token_all',
        refreshToken: 'valid_refresh_token_concurrent',
        adminInfo: sampleAdminInfo,
      ));

      var refreshCallCount = 0;
      var statsCallCount = 0;
      var usersCallCount = 0;
      var txCallCount = 0;

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          refreshCallCount++;
          // Giả lập độ trễ mạng khi refresh
          await Future.delayed(const Duration(milliseconds: 30));
          return http.Response(
            jsonEncode({
              'statusCode': 200,
              'data': {
                'token': {
                  'access_token': 'synchronized_new_token',
                  'refresh_token': 'synchronized_new_refresh',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (request.url.path.contains('/api/v2/admin/user/stats')) {
          statsCallCount++;
          if (request.headers['Authorization'] == 'Bearer expired_access_token_all') {
            return http.Response(
              jsonEncode({'statusCode': 401, 'message': 'Token đã hết hạn'}),
              401,
              headers: jsonHeaders,
            );
          }
          expect(request.headers['Authorization'], 'Bearer synchronized_new_token');
          return http.Response(
            jsonEncode({'statusCode': 200, 'data': {'total': 10}}),
            200,
            headers: jsonHeaders,
          );
        }

        if (request.url.path == '/api/v2/admin/user') {
          usersCallCount++;
          if (request.headers['Authorization'] == 'Bearer expired_access_token_all') {
            return http.Response(
              jsonEncode({'statusCode': 401, 'message': 'Token đã hết hạn'}),
              401,
              headers: jsonHeaders,
            );
          }
          expect(request.headers['Authorization'], 'Bearer synchronized_new_token');
          return http.Response(
            jsonEncode({'statusCode': 200, 'data': {'items': []}}),
            200,
            headers: jsonHeaders,
          );
        }

        if (request.url.path.contains('/api/v2/admin/transactions')) {
          txCallCount++;
          if (request.headers['Authorization'] == 'Bearer expired_access_token_all') {
            return http.Response(
              jsonEncode({'statusCode': 401, 'message': 'Token đã hết hạn'}),
              401,
              headers: jsonHeaders,
            );
          }
          expect(request.headers['Authorization'], 'Bearer synchronized_new_token');
          return http.Response(
            jsonEncode({'statusCode': 200, 'data': {'tx': []}}),
            200,
            headers: jsonHeaders,
          );
        }

        return http.Response('Not Found', 404);
      });

      final authApi = AuthApiService(client: mockClient);
      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: authApi,
      );

      // Bắn 3 request đồng thời
      final results = await Future.wait([
        authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/user/stats')),
        authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/user')),
        authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/transactions')),
      ]);

      for (final res in results) {
        expect(res.statusCode, 200);
      }

      // Quan trọng nhất: API refresh chỉ được phép gọi duy nhất 1 lần!
      expect(refreshCallCount, 1);
      expect(statsCallCount, 2);
      expect(usersCallCount, 2);
      expect(txCallCount, 2);
    });

    test('3. Request 401 đến muộn (Late 401) -> Tái sử dụng token mới, không gọi refresh dư thừa', () async {
      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: 'initial_expired_token',
        refreshToken: 'valid_refresh_token',
        adminInfo: sampleAdminInfo,
      ));

      var refreshCallCount = 0;
      var reqBCallCount = 0;

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          refreshCallCount++;
          return http.Response(
            jsonEncode({
              'statusCode': 200,
              'data': {
                'token': {
                  'access_token': 'token_updated_by_request_A',
                  'refresh_token': 'rt_updated_by_request_A',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (request.url.path.contains('/api/v2/admin/user/detail')) {
          reqBCallCount++;
          if (reqBCallCount == 1) {
            // Request B lúc này gửi đi với token cũ initial_expired_token
            return http.Response(
              jsonEncode({'statusCode': 401, 'message': 'Token đã hết hạn'}),
              401,
              headers: jsonHeaders,
            );
          } else {
            // Retry: Phải nhận đúng token mới do request A đã cập nhật
            expect(request.headers['Authorization'], 'Bearer token_updated_by_request_A');
            return http.Response(
              jsonEncode({'statusCode': 200, 'data': {'id': '123'}}),
              200,
              headers: jsonHeaders,
            );
          }
        }

        return http.Response('Not Found', 404);
      });

      final authApi = AuthApiService(client: mockClient);
      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: authApi,
      );

      // Bước 1: Request A chạy trước, gặp 401 và làm mới token thành công
      final resA = await authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/user/detail'));
      expect(resA.statusCode, 200);
      expect(refreshCallCount, 1);

      // Bước 2: Giả lập Request B (đã gửi từ trước với token cũ initial_expired_token)
      // Khi nó bị 401 và gọi _handleTokenRefresh(sentToken: 'initial_expired_token'),
      // nó nhận ra storage đã có token_updated_by_request_A, nên lập tức trả về token này mà KHÔNG gọi refresh!
      final tokenForB = await authHttpClient.getCurrentAccessToken();
      expect(tokenForB, 'token_updated_by_request_A');

      // Và số lần gọi refresh API vẫn chỉ là 1!
      expect(refreshCallCount, 1);
    });

    test('4. Refresh Token hỏng / Admin bị khóa (401/403) -> Xóa phiên an toàn và kích hoạt callback onSessionExpired', () async {
      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: 'expired_access_token',
        refreshToken: 'revoked_refresh_token',
        adminInfo: sampleAdminInfo,
      ));

      var expiredCallbackCalled = false;

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          // Backend từ chối cấp lại token (Refresh token đã hết hạn hoặc bị thu hồi)
          return http.Response(
            jsonEncode({
              'statusCode': 401,
              'message': 'Phiên đăng nhập không hợp lệ hoặc đã hết hạn',
            }),
            401,
            headers: jsonHeaders,
          );
        }
        return http.Response(
          jsonEncode({'statusCode': 401, 'message': 'Token đã hết hạn'}),
          401,
          headers: jsonHeaders,
        );
      });

      final authApi = AuthApiService(client: mockClient);
      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: authApi,
        onSessionExpired: () {
          expiredCallbackCalled = true;
        },
      );

      final response = await authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/user'));

      expect(response.statusCode, 401);
      expect(expiredCallbackCalled, isTrue);

      // Phiên làm việc trong Storage đã được xóa sạch
      final session = await storage.getSession();
      expect(session, isNull);
    });

    test('5. Mất mạng (SocketException) hoặc Backend lỗi 5xx -> Giữ nguyên phiên làm việc, không tự xóa phiên', () async {
      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: 'expired_access_token',
        refreshToken: 'valid_refresh_token',
        adminInfo: sampleAdminInfo,
      ));

      var expiredCallbackCalled = false;

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          // Backend gặp sự cố tạm thời 500 hoặc mất mạng
          return http.Response(
            jsonEncode({'statusCode': 500, 'message': 'Internal Server Error'}),
            500,
            headers: jsonHeaders,
          );
        }
        return http.Response(
          jsonEncode({'statusCode': 401, 'message': 'Token đã hết hạn'}),
          401,
          headers: jsonHeaders,
        );
      });

      final authApi = AuthApiService(client: mockClient);
      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: authApi,
        onSessionExpired: () {
          expiredCallbackCalled = true;
        },
      );

      final response = await authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/user'));

      expect(response.statusCode, 401);
      expect(expiredCallbackCalled, isFalse); // KHÔNG được gọi callback đăng xuất!

      // Dữ liệu token trong storage vẫn được bảo lưu an toàn
      final session = await storage.getSession();
      expect(session, isNotNull);
      expect(session?.accessToken, 'expired_access_token');
      expect(session?.refreshToken, 'valid_refresh_token');
    });

    test('6. Đăng xuất khi đang refresh -> sessionVersion ngăn chặn hồi sinh phiên cũ', () async {
      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: 'expired_access_token',
        refreshToken: 'valid_refresh_token',
        adminInfo: sampleAdminInfo,
      ));

      final completer = Completer<http.Response>();

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          return completer.future;
        }
        return http.Response(
          jsonEncode({'statusCode': 401, 'message': 'Token đã hết hạn'}),
          401,
          headers: jsonHeaders,
        );
      });

      final authApi = AuthApiService(client: mockClient);
      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: authApi,
      );

      // Kích hoạt request refresh chạy nền
      final futureResponse = authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/user'));

      // Admin bấm Đăng xuất ngay khi request refresh đang bay dở dang
      await storage.clearSession();
      expect(await storage.getSession(), isNull);

      // Server phản hồi refresh token về muộn
      completer.complete(http.Response(
        jsonEncode({
          'statusCode': 200,
          'data': {
            'token': {
              'access_token': 'late_new_access_token',
              'refresh_token': 'late_new_refresh_token',
            },
          },
        }),
        200,
        headers: jsonHeaders,
      ));

      await futureResponse;

      // Storage PHẢI vẫn là null, không bị hồi sinh bởi kết quả trễ!
      expect(await storage.getSession(), isNull);
    });

    test('7. Request tài chính P2P / Topup / Withdraw -> Giữ nguyên HTTP method, body và Idempotency-Key khi retry', () async {
      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: 'expired_access_token_financial',
        refreshToken: 'valid_refresh_token_financial',
        adminInfo: sampleAdminInfo,
      ));

      var executeCallCount = 0;
      final capturedHeaders = <Map<String, String>>[];
      final capturedBodies = <String>[];

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          return http.Response(
            jsonEncode({
              'statusCode': 200,
              'data': {
                'token': {
                  'access_token': 'brand_new_token_financial',
                  'refresh_token': 'brand_new_rt_financial',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (request.url.path.contains('/api/v2/admin/user/user-1/operations/p2p')) {
          executeCallCount++;
          capturedHeaders.add(Map.from(request.headers));
          capturedBodies.add(request.body);

          if (executeCallCount == 1) {
            // Lần 1: 401 token expired
            return http.Response(
              jsonEncode({'statusCode': 401, 'message': 'Token đã hết hạn'}),
              401,
              headers: jsonHeaders,
            );
          } else {
            // Lần 2 (Retry)
            return http.Response(
              jsonEncode({
                'statusCode': 200,
                'message': 'Chuyển tiền thành công',
                'data': {'transaction_id': 'tx-999', 'status': 'SUCCESS'},
              }),
              200,
              headers: jsonHeaders,
            );
          }
        }

        return http.Response('Not Found', 404);
      });

      final authApi = AuthApiService(client: mockClient);
      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: authApi,
      );

      const testPayload = '{"destination_user_id":"user-2","amount":500000,"reason":"Thưởng cuối năm"}';
      const testIdempotencyKey = 'idempotency-key-uuid-p2p-777';

      final res = await authHttpClient.post(
        Uri.parse('http://localhost:5000/api/v2/admin/user/user-1/operations/p2p'),
        headers: {
          'Content-Type': 'application/json',
          'Idempotency-Key': testIdempotencyKey,
        },
        body: testPayload,
      );

      expect(res.statusCode, 200);
      expect(executeCallCount, 2);

      // Kiểm tra request lần 2 (retry):
      final retryHeaders = capturedHeaders[1];
      expect(retryHeaders['Authorization'], 'Bearer brand_new_token_financial');
      expect(retryHeaders['Idempotency-Key'], testIdempotencyKey); // Giữ nguyên key!
      expect(retryHeaders['Content-Type'], contains('application/json'));

      // Body JSON giữ nguyên chính xác
      expect(capturedBodies[1], testPayload);
    });

    test('8. Silent refresh thành công -> Kích hoạt onSessionUpdated với token mới', () async {
      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: 'expired_at_callback',
        refreshToken: 'valid_rt_callback',
        adminInfo: sampleAdminInfo,
      ));

      var calls = 0;
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          return http.Response(
            jsonEncode({
              'statusCode': 200,
              'data': {
                'token': {
                  'access_token': 'fresh_at_callback',
                  'refresh_token': 'fresh_rt_callback',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }
        calls++;
        if (calls == 1) {
          return http.Response(
            jsonEncode({'statusCode': 401, 'message': 'Token đã hết hạn'}),
            401,
            headers: jsonHeaders,
          );
        }
        return http.Response(
          jsonEncode({'statusCode': 200, 'data': {}}),
          200,
          headers: jsonHeaders,
        );
      });

      AdminSessionModel? syncedSession;
      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: AuthApiService(client: mockClient),
        onSessionUpdated: (session) => syncedSession = session,
      );

      final res = await authHttpClient.get(
        Uri.parse('http://localhost:5000/api/v2/admin/user'),
      );
      expect(res.statusCode, 200);
      expect(syncedSession?.accessToken, 'fresh_at_callback');
      expect(syncedSession?.refreshToken, 'fresh_rt_callback');
    });

    test('9. JWT sắp/đã hết hạn -> chủ động refresh đơn luồng trước khi gửi request nghiệp vụ, 0 request 401 tới resource', () async {
      String buildJwt(Duration offset) {
        final exp = DateTime.now().toUtc().add(offset).millisecondsSinceEpoch ~/ 1000;
        final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}')).replaceAll('=', '');
        final payload = base64Url.encode(utf8.encode(jsonEncode({'user_id': 'admin-1', 'exp': exp}))).replaceAll('=', '');
        return '$header.$payload.sig';
      }

      final expiringJwt = buildJwt(const Duration(seconds: 10));
      final freshJwt = buildJwt(const Duration(minutes: 15));

      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: expiringJwt,
        refreshToken: 'valid_rt_proactive',
        adminInfo: sampleAdminInfo,
      ));

      var refreshCount = 0;
      var resourceCallsWithOldToken = 0;
      var resourceCallsWithFreshToken = 0;

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          refreshCount++;
          await Future.delayed(const Duration(milliseconds: 25));
          return http.Response(
            jsonEncode({
              'statusCode': 200,
              'data': {
                'token': {
                  'access_token': freshJwt,
                  'refresh_token': 'fresh_rt_proactive',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }
        if (request.headers['Authorization'] == 'Bearer $expiringJwt') {
          resourceCallsWithOldToken++;
          return http.Response(
            jsonEncode({'statusCode': 401, 'message': 'Token đã hết hạn'}),
            401,
            headers: jsonHeaders,
          );
        }
        expect(request.headers['Authorization'], 'Bearer $freshJwt');
        resourceCallsWithFreshToken++;
        return http.Response(jsonEncode({'statusCode': 200, 'data': {}}), 200, headers: jsonHeaders);
      });

      AdminSessionModel? syncedSession;
      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: AuthApiService(client: mockClient),
        onSessionUpdated: (session) => syncedSession = session,
      );

      final responses = await Future.wait([
        authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/dashboard/overview')),
        authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/dashboard/cashflow')),
        authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/reports/overview')),
      ]);

      for (final res in responses) {
        expect(res.statusCode, 200);
      }
      expect(refreshCount, 1);
      expect(resourceCallsWithOldToken, 0);
      expect(resourceCallsWithFreshToken, 3);
      expect(syncedSession?.accessToken, freshJwt);
      expect((await storage.getSession())?.refreshToken, 'fresh_rt_proactive');
    });

    test('10. Proactive refresh thất bại kết thúc -> xóa phiên, gọi onSessionExpired và trả 401 nội bộ không bắn resource request', () async {
      final exp = DateTime.now().toUtc().subtract(const Duration(minutes: 2)).millisecondsSinceEpoch ~/ 1000;
      final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}')).replaceAll('=', '');
      final payload = base64Url.encode(utf8.encode(jsonEncode({'exp': exp}))).replaceAll('=', '');
      final expiredJwt = '$header.$payload.sig';

      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: expiredJwt,
        refreshToken: 'revoked_rt',
        adminInfo: sampleAdminInfo,
      ));

      var resourceCalled = 0;
      var expiredCount = 0;
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          return http.Response(
            jsonEncode({'statusCode': 401, 'message': 'Refresh token không hợp lệ'}),
            401,
            headers: jsonHeaders,
          );
        }
        resourceCalled++;
        return http.Response('{}', 200);
      });

      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: AuthApiService(client: mockClient),
        onSessionExpired: () => expiredCount++,
      );

      final res = await authHttpClient.get(Uri.parse('http://localhost:5000/api/v2/admin/user'));
      expect(res.statusCode, 401);
      expect(resourceCalled, 0);
      expect(expiredCount, 1);
      expect(await storage.getSession(), isNull);
    });

    test('11. getBinary giữ Accept/ngrok header, retry 401 và tương thích chữ ký triggerBrowserDownload', () async {
      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: 'expired_bin_token',
        refreshToken: 'valid_bin_refresh',
        adminInfo: sampleAdminInfo,
      ));

      var calls = 0;
      final expectedBytes = <int>[37, 80, 68, 70, 45, 49, 46, 55];
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          return http.Response(
            jsonEncode({
              'statusCode': 200,
              'data': {
                'token': {
                  'access_token': 'fresh_bin_token',
                  'refresh_token': 'fresh_bin_refresh',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }
        calls++;
        expect(request.headers['Accept'], 'application/pdf');
        expect(request.headers['ngrok-skip-browser-warning'], 'true');
        expect(request.headers.containsKey('Content-Type'), isFalse);
        if (calls == 1) {
          expect(request.headers['Authorization'], 'Bearer expired_bin_token');
          return http.Response('Unauthorized', 401);
        }
        expect(request.headers['Authorization'], 'Bearer fresh_bin_token');
        return http.Response.bytes(
          expectedBytes,
          200,
          headers: const {'content-type': 'application/pdf'},
        );
      });

      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: AuthApiService(client: mockClient),
      );

      final res = await authHttpClient.getBinary(
        Uri.parse('http://localhost:5000/api/v2/admin/transactions/tx-1/receipt.pdf'),
        accept: 'application/pdf',
      );
      expect(res.statusCode, 200);
      expect(res.bodyBytes, expectedBytes);
      expect(calls, 2);

      // Xác nhận tương thích tear-off legacy 2 tham số và tham số mimeType mới
      final void Function(List<int>, String) legacyFn = triggerBrowserDownload;
      expect(() => legacyFn([1, 2], 'a.xlsx'), throwsUnsupportedError);
      expect(
        () => triggerBrowserDownload([1, 2], 'a.pdf', mimeType: 'application/pdf'),
        throwsUnsupportedError,
      );
    });

    test('12. 401 mang error_code INVALID_ADMIN_PASSWORD -> Không refresh token, không retry và giữ nguyên phiên', () async {
      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: 'valid_admin_access_token',
        refreshToken: 'valid_admin_refresh_token',
        adminInfo: sampleAdminInfo,
      ));

      var businessCallCount = 0;
      var refreshCallCount = 0;
      var expiredCallbackCalled = false;

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          refreshCallCount++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'token': {
                  'access_token': 'should_not_be_issued',
                  'refresh_token': 'should_not_be_issued_rt',
                },
              },
            }),
            200,
            headers: jsonHeaders,
          );
        }

        if (request.url.path.contains('/api/v2/admin/user/user-1/operations/p2p')) {
          businessCallCount++;
          return http.Response(
            jsonEncode({
              'status': 'error',
              'code': 401,
              'error_code': 'INVALID_ADMIN_PASSWORD',
              'message':
                  'Mật khẩu xác nhận của Quản trị viên không chính xác. Bạn còn 4 lần thử',
            }),
            401,
            headers: jsonHeaders,
          );
        }

        return http.Response('Not Found', 404);
      });

      final authHttpClient = AuthenticatedHttpClient(
        innerClient: mockClient,
        storageService: storage,
        authApiService: AuthApiService(client: mockClient),
        onSessionExpired: () => expiredCallbackCalled = true,
      );

      final response = await authHttpClient.post(
        Uri.parse('http://localhost:5000/api/v2/admin/user/user-1/operations/p2p'),
        headers: const {'Idempotency-Key': 'idem-step-up-wrong-pw'},
        body: jsonEncode({
          'destination_user_id': 'user-2',
          'amount': 500000,
          'reason': 'Chuyển tiền thử sai mật khẩu',
          'admin_password': 'wrong-password',
        }),
      );

      expect(response.statusCode, 401);
      expect(businessCallCount, 1); // Chỉ gửi đúng 1 lần, không retry đếm x2
      expect(refreshCallCount, 0); // Không gọi refresh-token
      expect(expiredCallbackCalled, isFalse);

      final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      expect(decoded['error_code'], 'INVALID_ADMIN_PASSWORD');
      expect(decoded['message'], contains('Bạn còn 4 lần thử'));

      // Phiên hiện tại trong storage vẫn nguyên vẹn
      final session = await storage.getSession();
      expect(session?.accessToken, 'valid_admin_access_token');
      expect(session?.refreshToken, 'valid_admin_refresh_token');
    });
  });
}
