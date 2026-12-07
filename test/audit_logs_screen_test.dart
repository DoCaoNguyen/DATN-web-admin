import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/theme/app_theme.dart';
import 'package:web_admin/core/widgets/app_date_range_picker.dart';
import 'package:web_admin/core/widgets/app_shimmer_loading.dart';
import 'package:web_admin/features/audit_logs/data/audit_logs_api_service.dart';
import 'package:web_admin/features/audit_logs/presentation/audit_logs_screen.dart';
import 'package:web_admin/features/audit_logs/presentation/widgets/audit_change_diff_drawer.dart';

class _FakeAuditBackend {
  int actorsCalls = 0;
  int actionsCalls = 0;
  int summaryCalls = 0;
  int detailCalls = 0;
  int changesCalls = 0;
  int actionsTotalPages = 1;
  bool failMongo503 = false;
  bool returnEmptyActions = false;
  Uri? lastActionsUri;
  Uri? lastChangesUri;
  String Function(int callCount, Uri uri)? actionLabelBuilder;
  String Function(int callCount, Uri uri)? changeLabelBuilder;
  Future<void> Function(int callCount, Uri uri)? beforeActionsResponse;

  MockClient buildClient() {
    return MockClient((request) async {
      final path = request.url.path;

      if (path.endsWith('/admin/audit-logs/actors')) {
        actorsCalls++;
        return _jsonResponse({
          'status': 'success',
          'data': {
            'items': [
              {
                'id': 'adm-1',
                'full_name': 'Nguyễn Quản Trị',
                'email': 'admin1@lumapay.vn',
                'status': 'ACTIVE',
              },
            ],
          },
        });
      }

      if (path.endsWith('/admin/audit-logs/actions/summary')) {
        summaryCalls++;
        if (failMongo503) {
          return _jsonResponse({
            'status': 'error',
            'message': 'Dữ liệu nhật ký truy vấn tạm thời không khả dụng',
          }, statusCode: 503);
        }
        return _jsonResponse({
          'status': 'success',
          'data': {
            'summary': returnEmptyActions
                ? {
                    'total_requests': 0,
                    'write_requests': 0,
                    'failed_requests': 0,
                    'avg_duration_ms': 0,
                  }
                : {
                    'total_requests': 125,
                    'write_requests': 18,
                    'failed_requests': 3,
                    'avg_duration_ms': 44,
                  },
          },
        });
      }

      if (path.endsWith('/admin/audit-logs/actions')) {
        final callNum = ++actionsCalls;
        lastActionsUri = request.url;
        if (beforeActionsResponse != null) {
          await beforeActionsResponse!(callNum, request.url);
        }
        if (failMongo503) {
          return _jsonResponse({
            'status': 'error',
            'message': 'Dữ liệu nhật ký truy vấn tạm thời không khả dụng',
          }, statusCode: 503);
        }
        final currentPage =
            int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
        final label = actionLabelBuilder != null
            ? actionLabelBuilder!(callNum, request.url)
            : 'Khóa thủ công Ví trả sau';
        return _jsonResponse({
          'status': 'success',
          'data': {
            'items': returnEmptyActions
                ? []
                : [
                    {
                      'id': '6748512f8a9c1b0012ab34cd',
                      'admin': {
                        'id': 'adm-1',
                        'name': 'Nguyễn Quản Trị',
                        'email': 'admin1@lumapay.vn',
                      },
                      'module': 'postpaid',
                      'module_label': 'Ví trả sau',
                      'category': 'WRITE',
                      'category_label': 'Thay đổi dữ liệu',
                      'action_label': label,
                      'method': 'POST',
                      'route': '/api/v2/admin/postpaid/wallets/:userId/freeze',
                      'target_id': 'u-postpaid-1',
                      'status_code': 200,
                      'outcome': 'SUCCESS',
                      'outcome_label': 'Thành công',
                      'ip': '203.0.113.10',
                      'duration_ms': 52,
                      'occurred_at': '2026-11-28T10:15:00.000Z',
                    },
                  ],
            'pagination': {
              'total_items': returnEmptyActions
                  ? 0
                  : (actionsTotalPages > 1 ? actionsTotalPages * 20 : 1),
              'total_pages': actionsTotalPages,
              'current_page': currentPage,
              'limit': 20,
            },
          },
        });
      }

      if (path.contains('/admin/audit-logs/actions/')) {
        detailCalls++;
        return _jsonResponse({
          'status': 'success',
          'data': {
            'id': '6748512f8a9c1b0012ab34cd',
            'admin': {
              'id': 'adm-1',
              'name': 'Nguyễn Quản Trị',
              'email': 'admin1@lumapay.vn',
            },
            'module': 'postpaid',
            'module_label': 'Ví trả sau',
            'category': 'WRITE',
            'category_label': 'Thay đổi dữ liệu',
            'action_label': 'Khóa thủ công Ví trả sau',
            'method': 'POST',
            'route': '/api/v2/admin/postpaid/wallets/:userId/freeze',
            'target_id': 'u-postpaid-1',
            'status_code': 200,
            'outcome': 'SUCCESS',
            'outcome_label': 'Thành công',
            'ip': '203.0.113.10',
            'user_agent': 'Mozilla/5.0 Chrome/125',
            'email_hash': null,
            'environment': 'production',
            'duration_ms': 52,
            'occurred_at': '2026-11-28T10:15:00.000Z',
          },
        });
      }

      if (path.endsWith('/admin/audit-logs/changes')) {
        final callNum = ++changesCalls;
        lastChangesUri = request.url;
        final label = changeLabelBuilder != null
            ? changeLabelBuilder!(callNum, request.url)
            : 'Cập nhật cấu hình hệ thống';
        return _jsonResponse({
          'status': 'success',
          'data': {
            'items': [
              {
                'id': 'chg-1',
                'action': 'SYSTEM_CONFIG_UPDATED',
                'action_label': label,
                'action_group': 'CONFIG',
                'action_group_label': 'Cấu hình & Biểu phí',
                'reason': 'Điều chỉnh ngày đến hạn sao kê',
                'old_values': {
                  'key': 'POSTPAID_CONFIG',
                  'config': {'due_day': 5},
                },
                'new_values': {
                  'key': 'POSTPAID_CONFIG',
                  'config': {'due_day': 8},
                },
                'admin': {
                  'id': 'adm-1',
                  'name': 'Nguyễn Quản Trị',
                  'email': 'admin1@lumapay.vn',
                },
                'target': {
                  'type': 'CONFIG',
                  'id': 'POSTPAID_CONFIG',
                  'label': 'Cấu hình Ví trả sau',
                  'sublabel': 'POSTPAID_CONFIG',
                },
                'created_at': '2026-11-28T09:00:00.000Z',
              },
            ],
            'pagination': {
              'total_items': 1,
              'total_pages': 1,
              'current_page': 1,
              'limit': 20,
            },
          },
        });
      }

      return http.Response('Not found', 404);
    });
  }

  http.Response _jsonResponse(
    Map<String, dynamic> body, {
    int statusCode = 200,
  }) {
    return http.Response(
      jsonEncode(body),
      statusCode,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

Widget _wrapScreen(AuditLogsApiService service, {ThemeMode mode = ThemeMode.light}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: mode,
    home: Scaffold(body: AuditLogsScreen(apiService: service)),
  );
}

void main() {
  testWidgets('Tab 1 renders Vietnamese rows without KPI cards, detail drawer, self-read toggle, and refresh bypasses cache', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = _FakeAuditBackend();
    final service = AuditLogsApiService(
      client: backend.buildClient(),
      token: 'tok',
      cache: AdminReadCache(),
    );

    await tester.pumpWidget(_wrapScreen(service));
    await tester.pumpAndSettle();

    // Tab 1 only fetches actions list (no summary KPI request) and Tab 2 is lazy
    expect(backend.actionsCalls, 1);
    expect(backend.summaryCalls, 0);
    expect(backend.changesCalls, 0);

    // 4 KPI cards removed; table row still renders cleanly
    expect(find.text('Tổng truy vấn'), findsNothing);
    expect(find.text('Thao tác thay đổi dữ liệu'), findsNothing);
    expect(find.text('Lỗi & Thất bại'), findsNothing);
    expect(find.text('Thời gian phản hồi TB'), findsNothing);
    expect(find.text('Khóa thủ công Ví trả sau'), findsOneWidget);
    expect(find.text('203.0.113.10'), findsOneWidget);

    // Tap row -> opens Tab 1 detail drawer with IP & User-Agent
    await tester.tap(find.text('Khóa thủ công Ví trả sau'));
    await tester.pumpAndSettle();
    expect(backend.detailCalls, 1);
    expect(find.text('Chi tiết nhật ký truy vấn'), findsOneWidget);
    expect(find.text('Mozilla/5.0 Chrome/125'), findsOneWidget);
    expect(find.text('/api/v2/admin/postpaid/wallets/:userId/freeze'), findsOneWidget);

    // Close drawer
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();

    // Toggle "Ẩn lượt xem nhật ký" -> sends exclude_self_read=false
    await tester.tap(find.text('Ẩn lượt xem nhật ký'));
    await tester.pumpAndSettle();
    expect(backend.lastActionsUri?.queryParameters['exclude_self_read'], 'false');
    expect(backend.actionsCalls, 2);

    // Toggle back within 30s -> hits cache (no new HTTP call)
    await tester.tap(find.text('Ẩn lượt xem nhật ký'));
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, 2);

    // Manual Refresh bypasses cache
    await tester.tap(find.text('Làm mới').first);
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, 3);
  });

  testWidgets('Tab 2 loads lazily, works when Tab 1 fails 503, and opens old->new diff drawer in Dark Mode', (tester) async {
    tester.view.physicalSize = const Size(1024, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = _FakeAuditBackend()..failMongo503 = true;
    final service = AuditLogsApiService(
      client: backend.buildClient(),
      token: 'tok',
      cache: AdminReadCache(),
    );

    await tester.pumpWidget(_wrapScreen(service, mode: ThemeMode.dark));
    await tester.pumpAndSettle();

    // Tab 1 shows 503 error state cleanly
    expect(
      find.text('Dữ liệu nhật ký truy vấn tạm thời không khả dụng'),
      findsOneWidget,
    );
    expect(find.text('Thử lại'), findsOneWidget);

    // Switch to Tab 2 -> loads PostgreSQL changes independently
    await tester.tap(find.text('Lịch sử thay đổi dữ liệu'));
    await tester.pumpAndSettle();
    expect(backend.changesCalls, 1);
    expect(find.text('Cập nhật cấu hình hệ thống'), findsOneWidget);
    expect(find.text('Cấu hình Ví trả sau'), findsOneWidget);

    // Tap row -> opens old -> new diff drawer
    await tester.tap(find.text('Cập nhật cấu hình hệ thống'));
    await tester.pumpAndSettle();
    final drawerFinder = find.byType(AuditChangeDiffDrawer);
    expect(drawerFinder, findsOneWidget);
    expect(
      find.descendant(
        of: drawerFinder,
        matching: find.text('Đối chiếu lịch sử thay đổi dữ liệu'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: drawerFinder,
        matching: find.text('Điều chỉnh ngày đến hạn sao kê'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: drawerFinder, matching: find.text('Ngày đến hạn')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: drawerFinder, matching: find.text('5')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: drawerFinder, matching: find.text('8')),
      findsOneWidget,
    );
  });

  testWidgets('Empty state renders reset button when no action logs match', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = _FakeAuditBackend()..returnEmptyActions = true;
    final service = AuditLogsApiService(
      client: backend.buildClient(),
      token: 'tok',
      cache: AdminReadCache(),
    );

    await tester.pumpWidget(_wrapScreen(service));
    await tester.pumpAndSettle();

    expect(find.text('Không có bản ghi nhật ký phù hợp'), findsOneWidget);
    expect(find.text('Đặt lại bộ lọc'), findsOneWidget);
  });

  testWidgets('Silent refresh runs immediately on isActive false -> true and inner tab switch without Shimmer flicker', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Completer<void>? secondCallGate;
    final backend = _FakeAuditBackend();
    backend.actionLabelBuilder = (call, _) => 'Thao tác #$call';
    backend.changeLabelBuilder = (call, _) => 'Thay đổi #$call';
    backend.beforeActionsResponse = (call, _) async {
      if (call == 2 && secondCallGate != null) {
        await secondCallGate.future;
      }
    };

    final service = AuditLogsApiService(
      client: backend.buildClient(),
      token: 'tok',
      cache: AdminReadCache(),
    );

    final isActiveNotifier = ValueNotifier<bool>(true);
    addTearDown(isActiveNotifier.dispose);

    final fixedNow = DateTime.utc(2026, 12, 6, 10, 0); // 17:00 VN
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: isActiveNotifier,
            builder: (_, active, _) => AuditLogsScreen(
              apiService: service,
              isActive: active,
              nowProvider: () => fixedNow,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(backend.actionsCalls, 1);
    expect(backend.lastActionsUri?.queryParameters.containsKey('poll'), isFalse);
    expect(find.text('Thao tác #1'), findsOneWidget);
    expect(find.textContaining('Tự động cập nhật (30s)'), findsOneWidget);

    // Leave Audit Logs tab -> 65s passes with zero polls
    isActiveNotifier.value = false;
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 65));
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, 1);

    // Return to Audit Logs tab -> immediate silent poll with poll=1, NO Shimmer while in-flight
    secondCallGate = Completer<void>();
    isActiveNotifier.value = true;
    await tester.pump();
    expect(backend.actionsCalls, 2);
    expect(backend.lastActionsUri?.queryParameters['poll'], '1');
    expect(find.byType(AppShimmerLoading), findsNothing);
    expect(find.text('Thao tác #1'), findsOneWidget);

    secondCallGate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Thao tác #2'), findsOneWidget);

    // Switch to Tab 2 first time -> initial non-poll load
    await tester.tap(find.text('Lịch sử thay đổi dữ liệu'));
    await tester.pumpAndSettle();
    expect(backend.changesCalls, 1);
    expect(backend.lastChangesUri?.queryParameters.containsKey('poll'), isFalse);
    expect(find.text('Thay đổi #1'), findsOneWidget);

    // Switch back to Tab 1 -> immediate silent refresh with poll=1
    await tester.tap(find.text('Nhật ký truy vấn & thao tác'));
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, 3);
    expect(backend.lastActionsUri?.queryParameters['poll'], '1');
    expect(find.text('Thao tác #3'), findsOneWidget);

    // Switch back to Tab 2 -> immediate silent refresh with poll=1
    await tester.tap(find.text('Lịch sử thay đổi dữ liệu'));
    await tester.pumpAndSettle();
    expect(backend.changesCalls, 2);
    expect(backend.lastChangesUri?.queryParameters['poll'], '1');
    expect(find.text('Thay đổi #2'), findsOneWidget);
  });

  testWidgets('30s periodic polling only calls active sub-tab and respects auto-refresh toggle in Dark Mode', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = _FakeAuditBackend();
    backend.actionLabelBuilder = (call, _) => 'Thao tác #$call';
    backend.changeLabelBuilder = (call, _) => 'Thay đổi #$call';
    final service = AuditLogsApiService(
      client: backend.buildClient(),
      token: 'tok',
      cache: AdminReadCache(),
    );

    final fixedNow = DateTime.utc(2026, 12, 6, 10, 0);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        home: Scaffold(
          body: AuditLogsScreen(
            apiService: service,
            nowProvider: () => fixedNow,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(backend.actionsCalls, 1);
    expect(backend.changesCalls, 0);

    // 30s tick on Tab 1 -> polls actions only
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, 2);
    expect(backend.lastActionsUri?.queryParameters['poll'], '1');
    expect(backend.changesCalls, 0);
    expect(find.text('Thao tác #2'), findsOneWidget);

    // Switch to Tab 2 -> initial load, then 30s tick polls changes only
    await tester.tap(find.text('Lịch sử thay đổi dữ liệu'));
    await tester.pumpAndSettle();
    expect(backend.changesCalls, 1);

    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(backend.changesCalls, 2);
    expect(backend.lastChangesUri?.queryParameters['poll'], '1');
    expect(backend.actionsCalls, 2);
    expect(find.text('Thay đổi #2'), findsOneWidget);

    // Toggle auto-refresh OFF -> badge updates and 65s passes with zero polls
    await tester.tap(find.byKey(const Key('audit-auto-refresh-switch')));
    await tester.pumpAndSettle();
    expect(find.text('Tự động cập nhật: Tắt'), findsOneWidget);

    await tester.pump(const Duration(seconds: 65));
    await tester.pumpAndSettle();
    expect(backend.changesCalls, 2);

    // Toggle auto-refresh back ON -> immediate silent poll + 30s polling resumes
    await tester.tap(find.byKey(const Key('audit-auto-refresh-switch')));
    await tester.pumpAndSettle();
    expect(backend.changesCalls, 3);
    expect(backend.lastChangesUri?.queryParameters['poll'], '1');
    expect(find.textContaining('Tự động cập nhật (30s)'), findsOneWidget);

    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(backend.changesCalls, 4);
  });

  testWidgets('Auto-refresh pauses on page 2+ and on historical date ranges (endDate < today VN)', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final backend = _FakeAuditBackend()..actionsTotalPages = 2;
    final service = AuditLogsApiService(
      client: backend.buildClient(),
      token: 'tok',
      cache: AdminReadCache(),
    );

    final fixedNow = DateTime.utc(2026, 12, 6, 10, 0); // VN: 2026-12-06
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: AuditLogsScreen(
            apiService: service,
            nowProvider: () => fixedNow,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, 1);

    // Move to page 2 -> pauses polling and shows paused badge
    await tester.tap(find.text('Sau').first);
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, 2);
    expect(find.text('Tạm dừng tự động • Trang 2'), findsOneWidget);

    await tester.pump(const Duration(seconds: 65));
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, 2);

    // Return to page 1 -> polling resumes
    await tester.tap(find.text('Trước').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Tự động cập nhật (30s)'), findsOneWidget);
    final callsAtPage1 = backend.actionsCalls;
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, callsAtPage1 + 1);

    // Apply historical date range (endDate < 2026-12-06) -> pauses polling
    final picker = tester.widget<AppDateRangePicker>(
      find.byType(AppDateRangePicker).first,
    );
    picker.onDateRangeSelected!(DateTime(2026, 11, 1), DateTime(2026, 11, 30));
    await tester.pumpAndSettle();
    expect(find.text('Tạm dừng tự động • Dữ liệu lịch sử'), findsOneWidget);

    final callsOnHistory = backend.actionsCalls;
    await tester.pump(const Duration(seconds: 65));
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, callsOnHistory);
  });

  testWidgets('Silent poll 503 error preserves existing table and stale in-flight poll response is discarded on filter change', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Completer<void>? stalePollGate;
    final backend = _FakeAuditBackend();
    backend.actionLabelBuilder = (call, uri) {
      if (uri.queryParameters['exclude_self_read'] == 'false') {
        return 'Kết quả lọc mới';
      }
      return 'Thao tác #$call';
    };
    backend.beforeActionsResponse = (call, uri) async {
      if (uri.queryParameters['poll'] == '1' && stalePollGate != null) {
        await stalePollGate.future;
      }
    };

    final service = AuditLogsApiService(
      client: backend.buildClient(),
      token: 'tok',
      cache: AdminReadCache(),
    );

    final fixedNow = DateTime.utc(2026, 12, 6, 10, 0);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: AuditLogsScreen(
            apiService: service,
            nowProvider: () => fixedNow,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thao tác #1'), findsOneWidget);

    // 1) Silent poll hits 503 -> table keeps existing row and does NOT show full-screen error
    backend.failMongo503 = true;
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, 2);
    expect(find.text('Thao tác #1'), findsOneWidget);
    expect(
      find.text('Dữ liệu nhật ký truy vấn tạm thời không khả dụng'),
      findsNothing,
    );

    // 2) Start an in-flight silent poll, then change filter before the poll completes
    backend.failMongo503 = false;
    stalePollGate = Completer<void>();
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    expect(backend.actionsCalls, 3); // poll #3 in flight

    // User toggles filter -> triggers request #4 which resolves immediately
    await tester.tap(find.text('Ẩn lượt xem nhật ký'));
    await tester.pumpAndSettle();
    expect(backend.actionsCalls, 4);
    expect(find.text('Kết quả lọc mới'), findsOneWidget);

    // Now release the stale poll #3 -> must be ignored and NOT overwrite 'Kết quả lọc mới'
    stalePollGate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Kết quả lọc mới'), findsOneWidget);
    expect(find.text('Thao tác #3'), findsNothing);
  });
}
