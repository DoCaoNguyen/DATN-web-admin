import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_admin/app.dart';
import 'package:web_admin/features/auth/data/admin_session_events.dart';
import 'package:web_admin/features/auth/data/auth_api_service.dart';
import 'package:web_admin/features/auth/data/auth_storage_service.dart';
import 'package:web_admin/features/auth/data/session_storage_backend.dart';
import 'package:web_admin/features/auth/models/admin_session_model.dart';
import 'package:web_admin/features/dashboard/data/dashboard_api_service.dart';
import 'package:web_admin/features/merchant/data/merchant_api_service.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';

class _FakeSessionStorageBackend implements SessionStorageBackend {
  final Map<String, String> sessionStore = <String, String>{};
  final Map<String, String> legacyLocalStore = <String, String>{};

  @override
  String? read(String key) => sessionStore[key];

  @override
  void write(String key, String value) {
    sessionStore[key] = value;
  }

  @override
  void remove(String key) {
    sessionStore.remove(key);
  }

  @override
  void clearLegacyLocalKeys(Iterable<String> keys) {
    for (final key in keys) {
      legacyLocalStore.remove(key);
    }
  }
}

String _buildTestJwt(Duration offset) {
  final expSeconds =
      DateTime.now().toUtc().add(offset).millisecondsSinceEpoch ~/ 1000;
  final header = base64Url
      .encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'))
      .replaceAll('=', '');
  final payload = base64Url
      .encode(utf8.encode(jsonEncode({'user_id': 'admin-1', 'exp': expSeconds})))
      .replaceAll('=', '');
  return '$header.$payload.sig';
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthStorageService Unit Tests', () {
    final sampleSession = AdminSessionModel(
      accessToken: 'sample_access_jwt',
      refreshToken: 'sample_refresh_jwt',
      adminInfo: AdminInfo(
        userId: 'admin-uuid-1234',
        email: 'admin@ewallet.com',
        fullName: 'Admin Tổng',
        role: 'ADMIN',
      ),
    );

    test('Lưu phiên (saveSession) và đọc lại phiên (getSession) thành công', () async {
      final storage = AuthStorageService();

      // Ban đầu chưa có dữ liệu
      final initialSession = await storage.getSession();
      expect(initialSession, isNull);

      // Lưu phiên
      await storage.saveSession(sampleSession);

      // Đọc lại phiên
      final loadedSession = await storage.getSession();
      expect(loadedSession, isNotNull);
      expect(loadedSession!.accessToken, 'sample_access_jwt');
      expect(loadedSession.refreshToken, 'sample_refresh_jwt');
      expect(loadedSession.adminInfo.userId, 'admin-uuid-1234');
      expect(loadedSession.adminInfo.email, 'admin@ewallet.com');
      expect(loadedSession.adminInfo.fullName, 'Admin Tổng');
      expect(loadedSession.adminInfo.role, 'ADMIN');
    });

    test('Xóa phiên (clearSession) làm sạch dữ liệu trong LocalStorage', () async {
      final storage = AuthStorageService();

      await storage.saveSession(sampleSession);
      var session = await storage.getSession();
      expect(session, isNotNull);

      await storage.clearSession();
      session = await storage.getSession();
      expect(session, isNull);
    });

    test('Xử lý an toàn khi JSON trong storage bị hỏng hoặc thiếu trường', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('admin_session_data', '{corrupted_json_string}');

      final storage = AuthStorageService(prefs: prefs);
      final session = await storage.getSession();

      expect(session, isNull);
      // Đảm bảo dữ liệu hỏng đã được dọn sạch
      expect(prefs.containsKey('admin_session_data'), isFalse);
    });

    test('updateTokens: Cập nhật token mới vào session thành công', () async {
      final storage = AuthStorageService();
      await storage.saveSession(sampleSession);

      final success = await storage.updateTokens(
        accessToken: 'brand_new_access_token',
        refreshToken: 'brand_new_refresh_token',
      );

      expect(success, isTrue);
      final updated = await storage.getSession();
      expect(updated?.accessToken, 'brand_new_access_token');
      expect(updated?.refreshToken, 'brand_new_refresh_token');
      expect(updated?.adminInfo.email, 'admin@ewallet.com');
    });

    test('sessionVersion: Ngăn cập nhật token nếu expectedVersion không khớp (chống hồi sinh sau Logout)', () async {
      final storage = AuthStorageService();
      await storage.saveSession(sampleSession);

      final v1 = storage.sessionVersion;

      // Giả lập Đăng xuất làm tăng version
      await storage.clearSession();
      final v2 = storage.sessionVersion;
      expect(v2, isNot(v1));

      // Request refresh trả về muộn mang version cũ v1
      final success = await storage.updateTokens(
        accessToken: 'late_access_token',
        refreshToken: 'late_refresh_token',
        expectedVersion: v1,
      );

      expect(success, isFalse);
      final currentSession = await storage.getSession();
      expect(currentSession, isNull); // Vẫn ở trạng thái đã đăng xuất!
    });

    test('sessionBackend (Web sessionStorage): lưu, đọc, updateTokens, clearSession và dọn legacy localStorage', () async {
      final backend = _FakeSessionStorageBackend();
      backend.legacyLocalStore['flutter.admin_session_data'] = '{"access_token":"stale"}';
      backend.legacyLocalStore['admin_session_data'] = '{"access_token":"stale"}';

      final storage = AuthStorageService(sessionBackend: backend);

      // Khi đọc lúc khởi động đã dọn key legacy localStorage và không khôi phục từ localStorage
      expect(await storage.getSession(), isNull);
      expect(backend.legacyLocalStore, isEmpty);

      expect(await storage.saveSession(sampleSession), isTrue);
      expect(backend.sessionStore['admin_session_data'], isNotEmpty);

      final loaded = await storage.getSession();
      expect(loaded?.accessToken, 'sample_access_jwt');
      expect(loaded?.refreshToken, 'sample_refresh_jwt');

      final rotated = await storage.updateTokens(
        accessToken: 'rotated_access',
        refreshToken: 'rotated_refresh',
        expectedRefreshToken: 'sample_refresh_jwt',
      );
      expect(rotated, isTrue);
      expect((await storage.getSession())?.refreshToken, 'rotated_refresh');

      backend.legacyLocalStore['flutter.admin_session_data'] = '{"access_token":"stale"}';
      await storage.clearSession();
      expect(await storage.getSession(), isNull);
      expect(backend.sessionStore, isEmpty);
      expect(backend.legacyLocalStore, isEmpty);
    });

    test('sessionBackend: JSON hỏng trong sessionStorage tự xóa an toàn', () async {
      final backend = _FakeSessionStorageBackend();
      backend.sessionStore['admin_session_data'] = '{corrupted';
      final storage = AuthStorageService(sessionBackend: backend);

      expect(await storage.getSession(), isNull);
      expect(backend.sessionStore, isEmpty);
    });
  });

  group('AuthApiService - getMe, refreshToken, logout Unit Tests', () {
    test('getMe: Trả về AdminInfo khi token hợp lệ (200 OK)', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v2/admin/auth/me');
        expect(request.headers['Authorization'], 'Bearer valid_admin_token');

        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'admin_info': {
                'user_id': 'admin-uuid-1234',
                'email': 'admin@ewallet.com',
                'full_name': 'Admin Quản Trị Viên',
                'role': 'ADMIN',
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AuthApiService(client: mockClient);
      final admin = await service.getMe(accessToken: 'valid_admin_token');

      expect(admin.userId, 'admin-uuid-1234');
      expect(admin.email, 'admin@ewallet.com');
      expect(admin.fullName, 'Admin Quản Trị Viên');
      expect(admin.role, 'ADMIN');
    });

    test('getMe: Quăng AuthApiException khi token không hợp lệ hoặc hết hạn (401 Unauthorized)', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'code': 401,
            'message': 'Token không hợp lệ hoặc đã hết hạn',
          }),
          401,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AuthApiService(client: mockClient);

      expect(
        () => service.getMe(accessToken: 'expired_token'),
        throwsA(isA<AuthApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
    });

    test('refreshToken: Trả về cặp token mới khi refresh_token hợp lệ (200 OK)', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v2/admin/auth/refresh-token');

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['refresh_token'], 'valid_refresh_token');

        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'token': {
                'access_token': 'new_access_token',
                'refresh_token': 'new_refresh_token',
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AuthApiService(client: mockClient);
      final tokens = await service.refreshToken(refreshToken: 'valid_refresh_token');

      expect(tokens['access_token'], 'new_access_token');
      expect(tokens['refresh_token'], 'new_refresh_token');
    });

    test('refreshToken: Quăng AuthApiException khi refresh_token hết hạn (401 Unauthorized)', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'code': 401,
            'message': 'Refresh token không hợp lệ hoặc đã hết hạn',
          }),
          401,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AuthApiService(client: mockClient);

      expect(
        () => service.refreshToken(refreshToken: 'expired_refresh_token'),
        throwsA(isA<AuthApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
    });

    test('logout: gửi refresh token để thu hồi phiên trên máy chủ', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v2/admin/auth/logout');
        expect(jsonDecode(request.body)['refresh_token'], 'any_refresh_token');
        return http.Response('{"status":"success"}', 200);
      });

      final service = AuthApiService(client: mockClient);
      await service.logout(refreshToken: 'any_refresh_token');
    });
  });

  group('WebAdminApp Session Hydration (F5) Tests', () {
    testWidgets('Tự động khôi phục phiên khi F5 và vào thẳng Dashboard (Session Hydration)', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Cài đặt trước phiên đã đăng nhập trong Storage
      final session = AdminSessionModel(
        accessToken: 'saved_access_token',
        refreshToken: 'saved_refresh_token',
        adminInfo: AdminInfo(
          userId: 'admin-1',
          email: 'admin@ewallet.com',
          fullName: 'Nguyễn Quản Trị',
          role: 'ADMIN',
        ),
      );
      final storage = AuthStorageService();
      await storage.saveSession(session);

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/me')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'code': 200,
              'data': {
                'admin_info': {
                  'user_id': 'admin-1',
                  'email': 'admin@ewallet.com',
                  'full_name': 'Nguyễn Quản Trị',
                  'role': 'ADMIN',
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{"status":"success","data":{}}', 200);
      });

      final authApi = AuthApiService(client: mockClient);

      // Khởi động WebAdminApp giống như khi người dùng vừa F5 reload trang
      await tester.pumpWidget(WebAdminApp(
        initialAuthenticated: false,
        authStorageService: storage,
        authApiService: authApi,
      ));

      await tester.pumpAndSettle();

      // Đã khôi phục thành công -> Hiển thị Dashboard mà không bắt đăng nhập lại
      expect(find.text('Tổng quan Dashboard'), findsWidgets);
      expect(find.text('Nguyễn Quản Trị'), findsOneWidget);
    });

    testWidgets('Tự động gia hạn ngầm (silent refresh) khi access token hết hạn lúc F5', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final session = AdminSessionModel(
        accessToken: 'expired_access_token',
        refreshToken: 'valid_refresh_token',
        adminInfo: AdminInfo(
          userId: 'admin-1',
          email: 'admin@ewallet.com',
          fullName: 'Nguyễn Quản Trị',
          role: 'ADMIN',
        ),
      );
      final storage = AuthStorageService();
      await storage.saveSession(session);

      var meCallCount = 0;
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/api/v2/admin/auth/me')) {
          meCallCount++;
          if (meCallCount == 1) {
            // Lần gọi đầu với expired_access_token trả lời 401
            return http.Response(
              jsonEncode({
                'status': 'error',
                'code': 401,
                'message': 'Token expired',
              }),
              401,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          } else {
            // Lần gọi thứ 2 với new_access_token thành công
            return http.Response(
              jsonEncode({
                'status': 'success',
                'code': 200,
                'data': {
                  'admin_info': {
                    'user_id': 'admin-1',
                    'email': 'admin@ewallet.com',
                    'full_name': 'Nguyễn Quản Trị Refreshed',
                    'role': 'ADMIN',
                  },
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
        }
        if (request.url.path.contains('/api/v2/admin/auth/refresh-token')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'code': 200,
              'data': {
                'token': {
                  'access_token': 'new_access_token',
                  'refresh_token': 'new_refresh_token',
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{"status":"success","data":{}}', 200);
      });

      final authApi = AuthApiService(client: mockClient);

      await tester.pumpWidget(WebAdminApp(
        initialAuthenticated: false,
        authStorageService: storage,
        authApiService: authApi,
      ));

      await tester.pumpAndSettle();

      // Vào Dashboard thành công sau khi refresh
      expect(find.text('Tổng quan Dashboard'), findsWidgets);
      expect(find.text('Nguyễn Quản Trị Refreshed'), findsOneWidget);

      // Kiểm tra storage đã được cập nhật token mới
      final updatedSession = await storage.getSession();
      expect(updatedSession?.accessToken, 'new_access_token');
      expect(updatedSession?.refreshToken, 'new_refresh_token');
    });

    testWidgets('Xóa storage và về LoginScreen khi cả access token và refresh token đều hết hạn', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final session = AdminSessionModel(
        accessToken: 'expired_access_token',
        refreshToken: 'expired_refresh_token',
        adminInfo: AdminInfo(
          userId: 'admin-1',
          email: 'admin@ewallet.com',
          fullName: 'Nguyễn Quản Trị',
          role: 'ADMIN',
        ),
      );
      final storage = AuthStorageService();
      await storage.saveSession(session);

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'code': 401,
            'message': 'Token invalid or expired',
          }),
          401,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final authApi = AuthApiService(client: mockClient);

      await tester.pumpWidget(WebAdminApp(
        initialAuthenticated: false,
        authStorageService: storage,
        authApiService: authApi,
      ));

      await tester.pumpAndSettle();

      // Hiển thị màn hình Login
      expect(find.text('Đăng nhập'), findsOneWidget);
      expect(find.text('E-Wallet Admin'), findsOneWidget);

      // Storage đã bị xóa sạch
      final remainingSession = await storage.getSession();
      expect(remainingSession, isNull);
    });

    testWidgets('Giữ session và cho thử lại khi kiểm tra phiên lỗi tạm thời', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final storage = AuthStorageService();
      await storage.saveSession(AdminSessionModel(
        accessToken: 'saved_access_token',
        refreshToken: 'saved_refresh_token',
        adminInfo: AdminInfo(
          userId: 'admin-1',
          email: 'admin@ewallet.com',
          fullName: 'Admin',
          role: 'ADMIN',
        ),
      ));

      var meCallCount = 0;
      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/admin/auth/me')) {
          meCallCount++;
          if (meCallCount == 1) {
            return http.Response(
              jsonEncode({'message': 'Temporarily unavailable'}),
              503,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({
              'data': {
                'admin_info': {
                  'user_id': 'admin-1',
                  'email': 'admin@ewallet.com',
                  'full_name': 'Admin',
                  'role': 'ADMIN',
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 404);
      });

      await tester.pumpWidget(WebAdminApp(
        authStorageService: storage,
        authApiService: AuthApiService(client: mockClient),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Không thể kết nối để khôi phục phiên đăng nhập.'),
          findsOneWidget);
      expect((await storage.getSession())?.refreshToken, 'saved_refresh_token');

      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();

      expect(find.text('Tổng quan Dashboard'), findsWidgets);
      expect(meCallCount, 2);
      expect((await storage.getSession())?.refreshToken, 'saved_refresh_token');
    });

    testWidgets(
      'F5 với JWT hết hạn chủ động gọi /refresh-token trước rồi gọi /auth/me đúng 1 lần bằng token mới',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(() {
          UserApiService.defaultToken = null;
          TransactionApiService.defaultToken = null;
          MerchantApiService.defaultToken = null;
          DashboardApiService.defaultToken = null;
        });

        final expiredJwt = _buildTestJwt(const Duration(minutes: -5));
        final freshJwt = _buildTestJwt(const Duration(minutes: 15));
        final backend = _FakeSessionStorageBackend();
        final storage = AuthStorageService(sessionBackend: backend);
        await storage.saveSession(
          AdminSessionModel(
            accessToken: expiredJwt,
            refreshToken: 'valid_refresh_token',
            adminInfo: AdminInfo(
              userId: 'admin-1',
              email: 'admin@ewallet.com',
              fullName: 'Admin Cũ',
              role: 'ADMIN',
            ),
          ),
        );

        final calls = <String>[];
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/admin/auth/refresh-token')) {
            calls.add('refresh');
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'token': {
                    'access_token': freshJwt,
                    'refresh_token': 'fresh_refresh_token',
                  },
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (request.url.path.endsWith('/admin/auth/me')) {
            expect(request.headers['Authorization'], 'Bearer $freshJwt');
            calls.add('me');
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'admin_info': {
                    'user_id': 'admin-1',
                    'email': 'admin@ewallet.com',
                    'full_name': 'Admin Proactive',
                    'role': 'ADMIN',
                  },
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response('{}', 200);
        });

        await tester.pumpWidget(WebAdminApp(
          initialAuthenticated: false,
          authStorageService: storage,
          authApiService: AuthApiService(client: mockClient),
        ));
        await tester.pumpAndSettle();

        expect(calls, ['refresh', 'me']);
        expect(find.text('Tổng quan Dashboard'), findsWidgets);
        expect(find.text('Admin Proactive'), findsOneWidget);
        expect((await storage.getSession())?.accessToken, freshJwt);
        expect(
          (await storage.getSession())?.refreshToken,
          'fresh_refresh_token',
        );
      },
    );

    testWidgets(
      'khởi động khi storage trống hiển thị LoginScreen và không gọi /auth/me',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final backend = _FakeSessionStorageBackend();
        backend.legacyLocalStore['flutter.admin_session_data'] =
            '{"access_token":"stale_local","refresh_token":"stale_ref"}';
        final storage = AuthStorageService(sessionBackend: backend);

        var authCalls = 0;
        final mockClient = MockClient((request) async {
          authCalls++;
          return http.Response('{}', 401);
        });

        await tester.pumpWidget(WebAdminApp(
          initialAuthenticated: false,
          authStorageService: storage,
          authApiService: AuthApiService(client: mockClient),
        ));
        await tester.pumpAndSettle();

        expect(authCalls, 0);
        expect(backend.legacyLocalStore, isEmpty);
        expect(find.text('Đăng nhập quản trị'), findsOneWidget);
      },
    );
  });

  group('Đăng xuất và đồng bộ phiên giữa các tab', () {
    final session = AdminSessionModel(
      accessToken: 'expired-access',
      refreshToken: 'current-refresh',
      adminInfo: AdminInfo(
        userId: 'admin-1', email: 'admin@example.com',
        fullName: 'Admin', role: 'ADMIN',
      ),
    );

    testWidgets('tab khác chuyển về đăng nhập khi session bị xóa', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final storage = AuthStorageService();
      await storage.saveSession(session);
      final events = StreamController<void>.broadcast();
      addTearDown(events.close);
      await tester.pumpWidget(WebAdminApp(
        initialAuthenticated: true,
        initialSession: session,
        authStorageService: storage,
        sessionChanges: events.stream,
      ));
      await tester.pumpAndSettle();
      await storage.clearSession();
      events.add(null);
      await tester.pumpAndSettle();
      expect(find.text('Đăng nhập'), findsOneWidget);
    });

    testWidgets('mất mạng khi logout vẫn xóa phiên cục bộ và báo chưa thu hồi', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final storage = AuthStorageService();
      await storage.saveSession(session);
      final authApi = AuthApiService(client: MockClient((request) async {
        if (request.url.path.endsWith('/logout')) {
          expect(jsonDecode(request.body)['refresh_token'], 'current-refresh');
          throw Exception('offline');
        }
        return http.Response('{}', 200);
      }));
      await tester.pumpWidget(WebAdminApp(
        initialAuthenticated: true,
        initialSession: session,
        authStorageService: storage,
        authApiService: authApi,
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Đăng xuất'));
      await tester.pumpAndSettle();
      expect(await storage.getSession(), isNull);
      expect(find.text('Đăng nhập'), findsOneWidget);
      expect(find.textContaining('chưa thể thu hồi phiên trên máy chủ'), findsOneWidget);
    });

    testWidgets('logout từ tab cũ giữ nguyên phiên mới trong storage', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final storage = AuthStorageService();
      await storage.saveSession(session);
      final authApi = AuthApiService(client: MockClient((request) async {
        if (request.url.path.endsWith('/logout')) {
          expect(jsonDecode(request.body)['refresh_token'], 'current-refresh');
          return http.Response('{}', 200);
        }
        if (request.url.path.endsWith('/me')) {
          return http.Response(jsonEncode({'data': {'admin_info': {
            'user_id': 'admin-1', 'email': 'admin@example.com',
            'full_name': 'Admin', 'role': 'ADMIN',
          }}}), 200);
        }
        return http.Response('{}', 200);
      }));
      await tester.pumpWidget(WebAdminApp(
        initialAuthenticated: true,
        initialSession: session,
        authStorageService: storage,
        authApiService: authApi,
      ));
      await tester.pumpAndSettle();
      await storage.saveSession(session.copyWith(
        accessToken: 'new-access', refreshToken: 'new-refresh',
      ));
      await tester.tap(find.byTooltip('Đăng xuất'));
      await tester.pumpAndSettle();
      expect((await storage.getSession())?.refreshToken, 'new-refresh');
      expect(find.text('Đăng nhập'), findsNothing);
    });

    testWidgets(
      'sau silent refresh trong tab bấm Đăng xuất gửi refresh_token mới, xóa storage, xóa defaultToken và về LoginScreen',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(() {
          UserApiService.defaultToken = null;
          TransactionApiService.defaultToken = null;
          MerchantApiService.defaultToken = null;
          DashboardApiService.defaultToken = null;
        });

        final storage = AuthStorageService();
        await storage.saveSession(session);
        String? refreshedWith;
        String? loggedOutWith;

        final authClient = MockClient((request) async {
          if (request.url.path.endsWith('/refresh-token')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            refreshedWith = body['refresh_token'] as String?;
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'token': {
                    'access_token': 'rotated-access',
                    'refresh_token': 'rotated-refresh',
                  },
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path.endsWith('/logout')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            loggedOutWith = body['refresh_token'] as String?;
            return http.Response('{}', 200);
          }
          return http.Response('{}', 200);
        });

        final businessClient = MockClient((request) async {
          final authHeader = request.headers['Authorization'];
          if (authHeader == 'Bearer expired-access') {
            return http.Response(
              jsonEncode({'status': 'fail', 'message': 'Token đã hết hạn'}),
              401,
              headers: {'content-type': 'application/json'},
            );
          }
          expect(authHeader, 'Bearer rotated-access');
          return http.Response(
            jsonEncode({'status': 'success', 'data': {}}),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        await http.runWithClient(() async {
          await tester.pumpWidget(WebAdminApp(
            initialAuthenticated: true,
            initialSession: session,
            authStorageService: storage,
            authApiService: AuthApiService(client: authClient),
          ));
          await tester.pumpAndSettle();
        }, () => businessClient);

        expect(refreshedWith, 'current-refresh');
        expect(UserApiService.defaultToken, 'rotated-access');
        expect(TransactionApiService.defaultToken, 'rotated-access');
        expect(MerchantApiService.defaultToken, 'rotated-access');
        expect(DashboardApiService.defaultToken, 'rotated-access');
        expect((await storage.getSession())?.refreshToken, 'rotated-refresh');

        await tester.tap(find.byTooltip('Đăng xuất'));
        await tester.pumpAndSettle();

        expect(loggedOutWith, 'rotated-refresh');
        expect(await storage.getSession(), isNull);
        expect(UserApiService.defaultToken, isNull);
        expect(TransactionApiService.defaultToken, isNull);
        expect(MerchantApiService.defaultToken, isNull);
        expect(DashboardApiService.defaultToken, isNull);
        expect(find.text('Đăng nhập'), findsOneWidget);
      },
    );
  });

  group('adminSessionChanges stream', () {
    test('trả về stream rỗng khi bỏ đồng bộ localStorage liên tab', () async {
      expect(await adminSessionChanges.isEmpty, isTrue);
    });
  });
}
