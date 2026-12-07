import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/utils/date_time_utils.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';
import 'package:web_admin/features/user/presentation/user_list_screen.dart';
import 'package:web_admin/features/user/presentation/widgets/user_login_stats_card.dart';

void main() {
  group('UserLoginStatsCard & UserListScreen Date Filter Tests', () {
    testWidgets(
      'Hiển thị đầy đủ tiêu đề, chú thích và các bucket theo tháng hiện tại, không có nút phân đoạn con',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final defaultRange = currentMonthRangeInVietnam();
        final firstLabel =
            '01/${defaultRange.start.month.toString().padLeft(2, '0')}';

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: UserLoginStatsCard(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Kiểm tra Header
        expect(find.text('Thống kê đăng nhập App'), findsOneWidget);
        expect(
          find.text(
            'Lượt đăng nhập thành công và người dùng duy nhất trên Mobile App',
          ),
          findsOneWidget,
        );

        // Kiểm tra Chú thích
        expect(find.text('Tổng lượt đăng nhập'), findsOneWidget);
        expect(find.text('Người dùng duy nhất'), findsOneWidget);

        // Không còn các nút phân đoạn con Ngày/Tuần/Tháng
        expect(find.text('Ngày'), findsNothing);
        expect(find.text('Tuần'), findsNothing);

        // Mặc định hiển thị mốc đầu tháng hiện tại
        expect(find.text(firstLabel), findsOneWidget);
      },
    );

    testWidgets(
      'Tương tác tap vào cột hiển thị Tooltip chi tiết',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: UserLoginStatsCard(
                  buckets: [
                    UserLoginStatPoint(
                      label: '01/11',
                      fullTitle: 'Ngày 01/11',
                      totalLogins: 28,
                      uniqueUsers: 19,
                    ),
                    UserLoginStatPoint(
                      label: '02/11',
                      fullTitle: 'Ngày 02/11',
                      totalLogins: 12,
                      uniqueUsers: 10,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('01/11'));
        await tester.pumpAndSettle();

        expect(find.text('Ngày 01/11'), findsOneWidget);
        expect(find.text('Tổng: 28'), findsOneWidget);
        expect(find.text('Duy nhất: 19'), findsOneWidget);
      },
    );

    testWidgets(
      'UserListScreen: chọn khoảng ngày trên Calendar và nhấn Áp dụng chỉ gọi API login-stats, không tải lại danh sách user',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final defaultRange = currentMonthRangeInVietnam();
        int userStatsCalls = 0;
        int userListCalls = 0;
        bool loginUnavailable = false;
        bool emptyPeriod = false;
        bool networkFailure = false;
        Completer<http.Response>? delayed;
        final loginStatsQueries = <Map<String, String>>[];

        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/user/login-stats')) {
            loginStatsQueries.add(request.url.queryParameters);
            if (delayed != null) {
              final pending = delayed!;
              delayed = null;
              return pending.future;
            }
            if (networkFailure) throw Exception('network unavailable');
            if (emptyPeriod) {
              return http.Response('{"data":{"summary":{"total_logins":0,"unique_users":0},"buckets":[]}}', 200);
            }
            if (loginUnavailable) {
              return http.Response('{"message":"unavailable"}', 503);
            }
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'period': {
                    'start_date': request.url.queryParameters['start_date'],
                    'end_date': request.url.queryParameters['end_date'],
                    'timezone': 'Asia/Ho_Chi_Minh',
                    'group_by': 'day',
                  },
                  'summary': {'total_logins': 18, 'unique_users': 11},
                  'buckets': [
                    {
                      'bucket_key': '2026-11-01',
                      'label': '01/11',
                      'start_date': '2026-11-01',
                      'end_date': '2026-11-01',
                      'total_logins': 18,
                      'unique_users': 11,
                    },
                  ],
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          if (request.url.path.endsWith('/user/stats')) {
            userStatsCalls++;
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'total_users': 1,
                  'active_users': 1,
                  'suspended_users': 0,
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          userListCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'items': [
                  {
                    'id': 'USR-001',
                    'full_name': 'Nguyễn Văn A',
                    'phone': '0901234567',
                    'email': 'a@example.com',
                    'balance': 1000000,
                    'status': 'ACTIVE',
                    'kyc_status': 'APPROVED',
                    'created_at': '2026-11-01T08:00:00Z',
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

        final apiService = UserApiService(
          client: mockClient,
          token: 'test_token',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: UserListScreen(apiService: apiService),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(userStatsCalls, 1);
        expect(userListCalls, 1);
        expect(loginStatsQueries.length, 1);
        expect(
          loginStatsQueries.first['start_date'],
          formatApiDate(defaultRange.start),
        );
        expect(
          loginStatsQueries.first['end_date'],
          formatApiDate(defaultRange.end),
        );

        // Mở Calendar chọn '7 ngày qua' và nhấn 'Áp dụng'
        await tester.tap(
          find.text(
            '${formatDateOnly(defaultRange.start)} – ${formatDateOnly(defaultRange.end)}',
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('7 ngày qua'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Áp dụng'));
        await tester.pumpAndSettle();

        // Chỉ gọi lại login-stats, KHÔNG gọi lại userStats hay userList
        expect(userStatsCalls, 1);
        expect(userListCalls, 1);
        expect(loginStatsQueries.length, 2);
        expect(
          loginStatsQueries[1]['start_date'],
          formatApiDate(defaultRange.end.subtract(const Duration(days: 6))),
        );
        expect(
          loginStatsQueries[1]['end_date'],
          formatApiDate(defaultRange.end),
        );
        expect(find.textContaining('Cập nhật lúc'), findsOneWidget);
        expect(find.textContaining('12 tháng trong năm nay'), findsNothing);
        loginUnavailable = true;
        await tester.tap(find.text('Làm mới').first);
        await tester.pumpAndSettle();
        expect(loginStatsQueries.length, 3);
        expect(find.text('Không thể tải thống kê đăng nhập. Vui lòng thử lại.'), findsOneWidget);
        expect(find.textContaining('Cập nhật lúc'), findsNothing);
        loginUnavailable = false;
        await tester.tap(find.text('Thử lại'));
        await tester.pumpAndSettle();
        expect(loginStatsQueries.length, 4);
        expect(find.textContaining('Cập nhật lúc'), findsOneWidget);
        expect(find.text('Thử lại'), findsNothing);
        final stale = Completer<http.Response>();
        delayed = stale;
        await tester.tap(find.text('Làm mới').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(CircularProgressIndicator), findsWidgets);
        await tester.tap(find.text('Làm mới').first);
        await tester.pumpAndSettle();
        stale.complete(http.Response('{"message":"old failure"}', 503));
        await tester.pumpAndSettle();
        expect(find.text('Thử lại'), findsNothing);
        emptyPeriod = true;
        await tester.tap(find.text('Làm mới').first);
        await tester.pumpAndSettle();
        expect(find.text('Chưa có lượt đăng nhập trong khoảng thời gian này'), findsOneWidget);
        networkFailure = true;
        await tester.tap(find.text('Làm mới').first);
        await tester.pumpAndSettle();
        expect(find.text('Thử lại'), findsOneWidget);
        expect(find.text('Chưa có lượt đăng nhập trong khoảng thời gian này'), findsNothing);
      },
    );
  });
}
