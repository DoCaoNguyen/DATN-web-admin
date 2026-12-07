import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/widgets/app_shimmer_loading.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';
import 'package:web_admin/features/user/presentation/user_list_screen.dart';

void main() {
  testWidgets(
    'UserListScreen tách _loadStats và _loadUsers độc lập (stats hiển thị trước khi users xong, và lỗi stats không chặn danh sách)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final usersCompleter = Completer<http.Response>();

      final client = MockClient((request) async {
        if (request.url.path == '/api/v2/admin/user/stats') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'total_users': 42,
                'active_users': 40,
                'suspended_users': 2,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/user/login-stats') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14'},
                'buckets': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return usersCompleter.future;
      });

      final service = UserApiService(
        client: client,
        token: 'test_token',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserListScreen(apiService: service),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      // getStats() đã xong dù getUsers() vẫn đang chờ -> phải hiển thị Tổng cộng: 42
      expect(find.textContaining('Tổng cộng: 42 người dùng'), findsOneWidget);
      expect(find.byType(AppShimmerLoading), findsWidgets);

      usersCompleter.complete(
        http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                {
                  'id': 'U-01',
                  'name': 'Nguyễn Văn A',
                  'phone': '0911111111',
                  'email': 'a@example.com',
                  'kyc_status': 'APPROVED',
                  'status': 'ACTIVE',
                  'balance': 100000,
                  'created_at': '2026-11-14T10:00:00Z',
                },
              ],
              'pagination': {
                'total_items': 1,
                'total_pages': 1,
                'current_page': 1,
                'limit': 10,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nguyễn Văn A'), findsOneWidget);
    },
  );

  testWidgets(
    'UserListScreen không gọi lại /stats khi phân trang hoặc tìm kiếm, nhưng gọi cả /stats và /user với forceRefresh khi bấm Làm mới',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var statsCalls = 0;
      var usersCalls = 0;
      final requestedPages = <String?>[];
      final requestedSearches = <String?>[];

      final client = MockClient((request) async {
        if (request.url.path == '/api/v2/admin/user/stats') {
          statsCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'total_users': 15 + statsCalls,
                'active_users': 14,
                'suspended_users': 1,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/user/login-stats') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14'},
                'buckets': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        usersCalls++;
        final page = request.url.queryParameters['page'] ?? '1';
        final search = request.url.queryParameters['search'];
        requestedPages.add(page);
        requestedSearches.add(search);

        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                {
                  'id': 'U-P$page',
                  'name': search != null ? 'User Search $search' : 'User Trang $page',
                  'phone': '091200000$page',
                  'email': 'u$page@example.com',
                  'kyc_status': 'APPROVED',
                  'status': 'ACTIVE',
                  'balance': 50000,
                  'created_at': '2026-11-14T10:00:00Z',
                },
              ],
              'pagination': {
                'total_items': 15,
                'total_pages': 2,
                'current_page': int.parse(page),
                'limit': 10,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(
        client: client,
        token: 'test_token',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserListScreen(apiService: service),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(statsCalls, 1);
      expect(usersCalls, 1);
      expect(find.text('User Trang 1'), findsOneWidget);

      // Chuyển sang trang 2 -> chỉ gọi /user, KHÔNG gọi lại /stats
      await tester.tap(find.text('Sau'));
      await tester.pumpAndSettle();

      expect(statsCalls, 1);
      expect(usersCalls, 2);
      expect(requestedPages.last, '2');
      expect(find.text('User Trang 2'), findsOneWidget);

      // Tìm kiếm debounced 350ms -> chỉ gọi /user, KHÔNG gọi lại /stats
      await tester.enterText(find.byType(TextField).first, 'Minh');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(statsCalls, 1);
      expect(usersCalls, 3);
      expect(requestedSearches.last, 'Minh');
      expect(find.text('User Search Minh'), findsOneWidget);

      // Bấm Làm mới thủ công trong TTL 30s -> bypass cache, gọi lại cả /stats và /user
      await tester.tap(find.text('Làm mới'));
      await tester.pumpAndSettle();

      expect(statsCalls, 2);
      expect(usersCalls, 4);
    },
  );

  testWidgets(
    'UserListScreen vẫn hiển thị danh sách khi /stats trả về lỗi 500',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final client = MockClient((request) async {
        if (request.url.path == '/api/v2/admin/user/stats') {
          return http.Response(
            jsonEncode({'status': 'error', 'message': 'Stats error'}),
            500,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/user/login-stats') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14'},
                'buckets': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                {
                  'id': 'U-ERR',
                  'name': 'Lê Thị Bình',
                  'phone': '0922222222',
                  'email': 'binh@example.com',
                  'kyc_status': 'APPROVED',
                  'status': 'ACTIVE',
                  'balance': 200000,
                  'created_at': '2026-11-14T10:00:00Z',
                },
              ],
              'pagination': {
                'total_items': 1,
                'total_pages': 1,
                'current_page': 1,
                'limit': 10,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(
        client: client,
        token: 'test_token',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserListScreen(apiService: service),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lê Thị Bình'), findsOneWidget);
      expect(find.textContaining('Tổng cộng: 1 người dùng'), findsOneWidget);
    },
  );

  testWidgets(
    'UserListScreen mở CreateUserDialog khi bấm Thêm người dùng mới, hiển thị cảnh báo email_sent=false và forceRefresh /stats + /user',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1600, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var statsCalls = 0;
      var usersCalls = 0;
      Map<String, dynamic>? postedBody;

      final client = MockClient((request) async {
        if (request.url.path == '/api/v2/admin/user/stats') {
          statsCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'total_users': statsCalls == 1 ? 10 : 11,
                'active_users': statsCalls == 1 ? 10 : 11,
                'suspended_users': 0,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/user/login-stats') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14'},
                'buckets': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'POST' && request.url.path == '/api/v2/admin/user') {
          postedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'code': 201,
              'message': 'Tạo tài khoản người dùng mới thành công',
              'data': {
                'id': 'U-CREATED-99',
                'full_name': 'Phạm Quốc Bảo',
                'phone': '0911223344',
                'email': 'bao@example.vn',
                'status': 'ACTIVE',
                'balance': 0,
                'must_change_password': true,
                'email_sent': false,
                'email_error': 'SMTP error',
                'created_at': '2026-11-15T10:00:00Z',
              },
            }),
            201,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        usersCalls++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                if (usersCalls > 1)
                  {
                    'id': 'U-CREATED-99',
                    'full_name': 'Phạm Quốc Bảo',
                    'phone': '0911223344',
                    'email': 'bao@example.vn',
                    'kyc_status': null,
                    'status': 'ACTIVE',
                    'balance': 0,
                    'created_at': '2026-11-15T10:00:00Z',
                  },
              ],
              'pagination': {
                'total_items': usersCalls == 1 ? 0 : 1,
                'total_pages': 1,
                'current_page': 1,
                'limit': 10,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(
        client: client,
        token: 'test_token',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserListScreen(apiService: service),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(statsCalls, 1);
      expect(usersCalls, 1);

      await tester.tap(find.text('Thêm người dùng mới'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('create_user_full_name')),
        'Phạm Quốc Bảo',
      );
      await tester.enterText(
        find.byKey(const Key('create_user_phone')),
        '0911223344',
      );
      await tester.enterText(
        find.byKey(const Key('create_user_email')),
        'bao@example.vn',
      );
      await tester.enterText(
        find.byKey(const Key('create_user_reason')),
        'Tạo mới từ màn hình quản lý người dùng',
      );

      await tester.tap(find.byKey(const Key('create_user_submit_button')));
      await tester.pumpAndSettle();

      expect(postedBody, {
        'full_name': 'Phạm Quốc Bảo',
        'phone': '0911223344',
        'email': 'bao@example.vn',
        'reason': 'Tạo mới từ màn hình quản lý người dùng',
      });
      expect(statsCalls, 2);
      expect(usersCalls, 2);
      expect(find.text('Phạm Quốc Bảo'), findsOneWidget);
      expect(
        find.textContaining('gửi email mật khẩu tạm thất bại (SMTP error)'),
        findsOneWidget,
      );
      expect(find.textContaining('Tổng cộng: 11 người dùng'), findsOneWidget);
    },
  );

  testWidgets(
    'UserListScreen hỗ trợ lọc trạng thái ACTIVE / BLOCKED qua dropdown trên toolbar',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final capturedStatuses = <String?>[];
      final capturedPages = <String?>[];

      final client = MockClient((request) async {
        if (request.url.path == '/api/v2/admin/user/stats') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'total_users': 5,
                'active_users': 3,
                'suspended_users': 2,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/user/login-stats') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14'},
                'buckets': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        capturedStatuses.add(request.url.queryParameters['status']);
        capturedPages.add(request.url.queryParameters['page']);
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [],
              'pagination': {
                'total_items': 0,
                'total_pages': 1,
                'current_page': 1,
                'limit': 10,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(
        client: client,
        token: 'test_token',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserListScreen(apiService: service),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('user_status_filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đã khóa').last);
      await tester.pumpAndSettle();

      expect(capturedStatuses.last, 'BLOCKED');
      expect(capturedPages.last, '1');
    },
  );

  testWidgets(
    'UserListScreen đồng bộ sắp xếp ngày tham gia giữa tiêu đề cột và dropdown, reset trang 1 và không gọi lại stats/login-stats',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var statsCalls = 0;
      var loginStatsCalls = 0;
      final capturedQueries = <Map<String, String>>[];

      final client = MockClient((request) async {
        if (request.url.path == '/api/v2/admin/user/stats') {
          statsCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'total_users': 20,
                'active_users': 20,
                'suspended_users': 0,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/user/login-stats') {
          loginStatsCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14'},
                'buckets': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        capturedQueries.add(Map<String, String>.from(request.url.queryParameters));
        final page = int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                {
                  'id': 'U-$page',
                  'name': 'User Trang $page',
                  'phone': '091111111$page',
                  'email': 'u$page@example.com',
                  'kyc_status': 'APPROVED',
                  'status': 'ACTIVE',
                  'balance': 100000,
                  'created_at': '2026-11-14T10:00:00Z',
                },
              ],
              'pagination': {
                'total_items': 20,
                'total_pages': 2,
                'current_page': page,
                'limit': 10,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(
        client: client,
        token: 'test_token',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: UserListScreen(apiService: service)),
        ),
      );
      await tester.pumpAndSettle();

      expect(capturedQueries.last['sort_by'], 'created_at');
      expect(capturedQueries.last['sort_dir'], 'desc');
      expect(statsCalls, 1);
      expect(loginStatsCalls, 1);

      // Chuyển sang trang 2
      await tester.ensureVisible(find.text('Sau'));
      await tester.tap(find.text('Sau'));
      await tester.pumpAndSettle();
      expect(capturedQueries.last['page'], '2');

      // Nhấp trực tiếp tiêu đề cột NGÀY THAM GIA -> đảo sang asc và reset về trang 1
      await tester.ensureVisible(
        find.byKey(const ValueKey('table_sort_header_created_at')),
      );
      await tester.tap(find.byKey(const ValueKey('table_sort_header_created_at')));
      await tester.pumpAndSettle();

      expect(capturedQueries.last['sort_by'], 'created_at');
      expect(capturedQueries.last['sort_dir'], 'asc');
      expect(capturedQueries.last['page'], '1');
      expect(find.text('Ngày tham gia: Cũ nhất'), findsOneWidget);
      expect(statsCalls, 1);
      expect(loginStatsCalls, 1);

      // Đổi lại qua dropdown trên toolbar -> desc và reset trang 1
      await tester.tap(find.byKey(const ValueKey('user_sort_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ngày tham gia: Mới nhất').last);
      await tester.pumpAndSettle();

      expect(find.text('Ngày tham gia: Mới nhất'), findsOneWidget);
      expect(statsCalls, 1);
      expect(loginStatsCalls, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
