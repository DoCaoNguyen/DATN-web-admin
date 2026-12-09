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
import 'package:web_admin/features/audit_logs/models/audit_logs_models.dart';
import 'package:web_admin/features/audit_logs/presentation/audit_logs_screen.dart';
import 'package:web_admin/features/audit_logs/presentation/widgets/audit_change_diff_drawer.dart';
import 'package:web_admin/features/audit_logs/presentation/widgets/audit_change_diff_formatter.dart';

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
      find.descendant(
        of: drawerFinder,
        matching: find.text('Ngày đến hạn thanh toán'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: drawerFinder,
        matching: find.text('Ngày 5 hằng tháng'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: drawerFinder,
        matching: find.text('Ngày 8 hằng tháng'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('POSTPAID_CONFIG'), findsNothing);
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

  testWidgets(
    'AuditChangeDiffDrawer renders pure Vietnamese for SYSTEM_FEE_CONFIG_UPDATED without technical keys or raw JSON',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final item = AuditChangeLogItem.fromJson({
        'id': 'chg-fee-1',
        'action': 'SYSTEM_FEE_CONFIG_UPDATED',
        'action_label': 'Cập nhật biểu phí mặc định',
        'action_group': 'CONFIG',
        'action_group_label': 'Cấu hình & Biểu phí',
        'reason': 'Điều chỉnh phí chuyển tiền đối tác lên 0.5%',
        'old_values': {
          'key': 'MERCHANT_FEE_CONFIG',
          'actor': 'admin:683c1782-58fa-4baa-bd34-605b6a947344',
          'config': {
            'rate_bps': 100,
            'min_fee': 200,
            'max_fee': null,
            'free_threshold_amount': 0,
            'transfer_fee_bps': 0,
            'transfer_min_fee': 0,
            'transfer_max_fee': null,
            'withdraw_fee_bps': 50,
            'withdraw_free_quota_per_month': 50000000,
            'tiers': [
              {'rate_bps': 100, 'from_amount': 0, 'rate_percent': 1},
              {'rate_bps': 80, 'from_amount': 50000000, 'rate_percent': 0.8},
              {'rate_bps': 60, 'from_amount': 200000000, 'rate_percent': 0.6},
              {'rate_bps': 40, 'from_amount': 500000000, 'rate_percent': 0.4},
            ],
          },
        },
        'new_values': {
          'key': 'MERCHANT_FEE_CONFIG',
          'actor': 'admin:683c1782-58fa-4baa-bd34-605b6a947344',
          'config': {
            'rate_bps': 100,
            'min_fee': 200,
            'max_fee': null,
            'free_threshold_amount': 0,
            'transfer_fee_bps': 50,
            'transfer_min_fee': 0,
            'transfer_max_fee': null,
            'withdraw_fee_bps': 50,
            'withdraw_free_quota_per_month': 50000000,
            'tiers': [
              {'rate_bps': 100, 'from_amount': 0, 'rate_percent': 1},
              {'rate_bps': 80, 'from_amount': 50000000, 'rate_percent': 0.8},
              {'rate_bps': 60, 'from_amount': 200000000, 'rate_percent': 0.6},
              {'rate_bps': 40, 'from_amount': 500000000, 'rate_percent': 0.4},
            ],
          },
        },
        'admin': {
          'id': '683c1782-58fa-4baa-bd34-605b6a947344',
          'name': 'Nguyễn Quản Trị',
          'email': 'admin1@lumapay.vn',
        },
        'target': {
          'type': 'CONFIG',
          'id': 'MERCHANT_FEE_CONFIG',
          'label': 'Biểu phí Merchant mặc định',
          'sublabel': 'MERCHANT_FEE_CONFIG',
        },
        'created_at': '2026-12-09T03:00:00.000Z',
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: AuditChangeDiffDrawer(item: item)),
        ),
      );
      await tester.pumpAndSettle();

      // Vietnamese labels and formatted values are shown cleanly
      expect(find.text('Biểu phí Merchant mặc định'), findsOneWidget);
      expect(find.text('1 mục thay đổi'), findsOneWidget);
      expect(find.text('Tỷ lệ phí chuyển tiền'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('0.5%'), findsWidgets);
      expect(find.text('Hình thức tính phí'), findsOneWidget);
      expect(find.text('Theo bậc thang'), findsNWidgets(2));
      expect(find.text('Biểu phí bậc 1'), findsOneWidget);
      expect(find.text('Từ 0 đ: 1%'), findsNWidgets(2));
      expect(find.text('Biểu phí bậc 2'), findsOneWidget);
      expect(find.text('Từ 50.000.000 đ: 0.8%'), findsNWidgets(2));
      expect(find.text('Phí giao dịch tối thiểu'), findsOneWidget);
      expect(find.text('200 đ'), findsNWidgets(2));
      expect(find.text('Phí giao dịch tối đa'), findsOneWidget);
      expect(find.text('Không giới hạn'), findsWidgets);
      expect(find.text('Ngưỡng miễn phí giao dịch'), findsOneWidget);
      expect(find.text('Không áp dụng'), findsNWidgets(2));
      expect(find.text('Tỷ lệ phí rút tiền'), findsOneWidget);
      expect(find.text('Hạn mức rút miễn phí / tháng'), findsOneWidget);
      expect(find.text('50.000.000 đ/tháng'), findsNWidgets(2));

      // No technical keys, UUID actors, raw JSON, or bps jargon leak into UI
      expect(find.textContaining('config.'), findsNothing);
      expect(find.textContaining('actor'), findsNothing);
      expect(find.textContaining('admin:683c1782'), findsNothing);
      expect(find.textContaining('rate_bps'), findsNothing);
      expect(find.textContaining('from_amount'), findsNothing);
      expect(find.textContaining('(bps)'), findsNothing);
      expect(find.textContaining('MERCHANT_FEE_CONFIG'), findsNothing);
      expect(find.textContaining('[{"'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'AuditChangeDiffFormatter handles switching between tiered and flat fee modes cleanly',
    () {
      final item = AuditChangeLogItem.fromJson({
        'id': 'chg-fee-mode',
        'action': 'SYSTEM_FEE_CONFIG_UPDATED',
        'action_label': 'Cập nhật biểu phí mặc định',
        'action_group': 'CONFIG',
        'action_group_label': 'Cấu hình & Biểu phí',
        'reason': 'Chuyển từ biểu phí bậc thang sang biểu phí phẳng',
        'old_values': {
          'key': 'USER_FEE_CONFIG',
          'actor': 'admin:abc',
          'config': {
            'rate_bps': 100,
            'tiers': [
              {'from_amount': 0, 'rate_bps': 100},
              {'from_amount': 50000000, 'rate_bps': 80},
            ],
            'min_fee': 0,
            'max_fee': 50000,
            'free_threshold_amount': 100000,
            'transfer_fee_bps': 0,
            'transfer_min_fee': 0,
            'transfer_max_fee': null,
            'withdraw_fee_bps': 50,
            'withdraw_free_quota_per_month': 0,
          },
        },
        'new_values': {
          'key': 'USER_FEE_CONFIG',
          'actor': 'admin:abc',
          'config': {
            'rate_bps': 125,
            'tiers': [],
            'min_fee': 0,
            'max_fee': 50000,
            'free_threshold_amount': 100000,
            'transfer_fee_bps': 0,
            'transfer_min_fee': 0,
            'transfer_max_fee': null,
            'withdraw_fee_bps': 50,
            'withdraw_free_quota_per_month': 0,
          },
        },
        'admin': {
          'id': 'adm-1',
          'name': 'Admin',
          'email': 'admin@lumapay.vn',
        },
        'target': {
          'type': 'CONFIG',
          'id': 'USER_FEE_CONFIG',
          'label': 'Biểu phí người dùng mặc định',
          'sublabel': 'USER_FEE_CONFIG',
        },
        'created_at': '2026-12-09T03:00:00.000Z',
      });

      final rows = AuditChangeDiffFormatter.buildDiffRows(item);
      final byKey = {for (final r in rows) r.fieldKey: r};

      // Changed rows come first
      expect(rows.first.changed, isTrue);
      expect(byKey['fee_mode']?.fieldLabel, 'Hình thức tính phí');
      expect(byKey['fee_mode']?.oldValue, 'Theo bậc thang');
      expect(byKey['fee_mode']?.newValue, 'Phí phẳng');
      expect(byKey['fee_mode']?.changed, isTrue);

      expect(byKey['tiers.0']?.oldValue, 'Từ 0 đ: 1%');
      expect(byKey['tiers.0']?.newValue, '—');
      expect(byKey['tiers.1']?.oldValue, 'Từ 50.000.000 đ: 0.8%');
      expect(byKey['tiers.1']?.newValue, '—');

      expect(byKey['rate_bps']?.fieldLabel, 'Tỷ lệ phí phẳng');
      expect(byKey['rate_bps']?.oldValue, 'Theo bậc thang');
      expect(byKey['rate_bps']?.newValue, '1.25%');

      expect(byKey['max_fee']?.oldValue, '50.000 đ');
      expect(byKey['free_threshold_amount']?.oldValue, 'Miễn phí dưới 100.000 đ');
      expect(byKey['withdraw_free_quota_per_month']?.oldValue, 'Thu phí toàn bộ');
      expect(byKey.containsKey('actor'), isFalse);
      expect(byKey.containsKey('key'), isFalse);
    },
  );

  testWidgets(
    'AuditChangeDiffDrawer renders pure Vietnamese for ADMIN_OP_REVERSAL and pairs balance_before -> balance_after',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final item = AuditChangeLogItem.fromJson({
        'id': 'chg-rev-1',
        'action': 'ADMIN_OP_REVERSAL',
        'action_label': 'Hoàn tiền thanh toán Merchant',
        'action_group': 'TRANSACTION',
        'action_group_label': 'Giao dịch & Tra soát',
        'reason': 'Hoàn tiền do lỗi thanh toán đơn hàng',
        'old_values': {'balance_before': 405209874},
        'new_values': {
          'amount': 100000,
          'balance_after': 405109874,
          'credited_to_main_wallet': 100000,
          'credited_to_postpaid': 0,
          'destination_user_id': '019f4b7a-1ef3-736c-ba4e-077b9ce03b59',
          'excess_transaction_id': '100025893407',
          'original_funding_source': 'POSTPAID',
          'original_transaction_id': '100025893389',
          'postpaid_status': 'FROZEN',
          'reversal_type': 'FULL',
          'transaction_id': '100025893407',
          'dispute_id': null,
        },
        'admin': {
          'id': 'adm-1',
          'name': 'Nguyễn Quản Trị',
          'email': 'admin@lumapay.vn',
        },
        'target': {
          'type': 'TRANSACTION',
          'id': '100025893407',
          'label': 'Giao dịch #100025893407',
          'sublabel': 'Cửa hàng A • 0901234567',
        },
        'created_at': '2026-12-09T03:00:00.000Z',
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: AuditChangeDiffDrawer(item: item)),
        ),
      );
      await tester.pumpAndSettle();

      // Paired balance row + pure Vietnamese labels & values
      expect(find.text('Số dư ví đối tác'), findsOneWidget);
      expect(find.text('405.209.874 đ'), findsOneWidget);
      expect(find.text('405.109.874 đ'), findsOneWidget);
      expect(find.text('Số tiền hoàn'), findsOneWidget);
      expect(find.text('100.000 đ'), findsNWidgets(2));
      expect(find.text('Hoàn về ví chính'), findsOneWidget);
      expect(find.text('Hoàn về Ví trả sau'), findsOneWidget);
      expect(find.text('0 đ'), findsOneWidget);
      expect(find.text('Nguồn tiền thanh toán gốc'), findsOneWidget);
      expect(find.text('Ví trả sau'), findsOneWidget);
      expect(find.text('Trạng thái Ví trả sau'), findsOneWidget);
      expect(find.text('Đang tạm khóa'), findsOneWidget);
      expect(find.text('Hình thức hoàn tiền'), findsOneWidget);
      expect(find.text('Hoàn tiền toàn bộ'), findsOneWidget);
      expect(find.text('Mã giao dịch hoàn tiền'), findsOneWidget);
      expect(find.text('Mã giao dịch gốc'), findsOneWidget);

      // Zero raw technical keys or enums
      for (final raw in const [
        'balance_before',
        'balance_after',
        'credited_to_main_wallet',
        'credited_to_postpaid',
        'original_funding_source',
        'postpaid_status',
        'reversal_type',
        'POSTPAID',
        'FROZEN',
        'FULL',
      ]) {
        expect(find.textContaining(raw), findsNothing);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AuditChangeDiffDrawer renders pure Vietnamese for DISPUTE_RESOLVED',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final item = AuditChangeLogItem.fromJson({
        'id': 'chg-dsp-1',
        'action': 'DISPUTE_RESOLVED',
        'action_label': 'Đóng hồ sơ tra soát',
        'action_group': 'TRANSACTION',
        'action_group_label': 'Giao dịch & Tra soát',
        'reason': 'Xử lý lỗi kỹ thuật',
        'old_values': {'dispute_status': 'OPEN'},
        'new_values': {
          'dispute_id': '01a21824-53e5-7335-986c-33555130e439',
          'dispute_status': 'RESOLVED',
          'dispute_type': 'STUCK_PENDING',
          'note': 'Xử lý lỗi kỹ thuật',
          'resolution_result': 'VALID_TRANSACTION',
          'transaction_id': '100025893388',
          'authorization_reference': null,
        },
        'admin': {
          'id': 'adm-1',
          'name': 'Administrator',
          'email': 'admin@ewallet.com',
        },
        'target': {
          'type': 'TRANSACTION',
          'id': '100025893388',
          'label': 'Giao dịch #100025893388',
          'sublabel': 'Dương Gian • 0332330072',
        },
        'created_at': '2026-11-26T13:57:05.000Z',
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: AuditChangeDiffDrawer(item: item)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đang mở'), findsOneWidget);
      expect(find.text('Đã kết luận và đóng'), findsOneWidget);
      expect(find.text('Giao dịch treo quá hạn'), findsOneWidget);
      expect(find.text('Giao dịch hợp lệ'), findsOneWidget);
      expect(find.text('Mã tham chiếu tra soát'), findsOneWidget);

      expect(find.textContaining('STUCK_PENDING'), findsNothing);
      expect(find.textContaining('VALID_TRANSACTION'), findsNothing);
      expect(find.textContaining('RESOLVED'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'AuditChangeDiffFormatter translates credentials, admin bank operations, and postpaid unlock records into pure Vietnamese',
    () {
      final credItem = AuditChangeLogItem.fromJson({
        'id': 'chg-cred-1',
        'action': 'MERCHANT_CREDENTIALS_ISSUED',
        'action_label': 'Cấp khóa tích hợp lần đầu',
        'action_group': 'MERCHANT',
        'action_group_label': 'Merchant',
        'reason': 'Cấp khóa API cho đối tác mới',
        'old_values': {
          'merchant_id': 'm-1',
          'state': 'UNCONFIGURED',
          'revision': '0',
          'api_key_masked': null,
        },
        'new_values': {
          'merchant_id': 'm-1',
          'state': 'ACTIVE',
          'revision': '1',
          'api_key_masked': 'pk_••••9a8b',
          'cancelled_payments': 2,
          'failed_webhooks': 0,
        },
        'admin': {'id': 'adm-1', 'name': 'Admin', 'email': 'a@b.vn'},
        'target': {
          'type': 'MERCHANT',
          'id': 'm-1',
          'label': 'Shop A',
          'sublabel': '0901111222',
        },
        'created_at': '2026-12-09T03:00:00.000Z',
      });

      final credRows = AuditChangeDiffFormatter.buildDiffRows(credItem);
      final credMap = {for (final r in credRows) r.fieldKey: r};
      expect(credMap.containsKey('merchant_id'), isFalse);
      expect(credMap['state']?.fieldLabel, 'Trạng thái khóa tích hợp');
      expect(credMap['state']?.oldValue, 'Chưa cấu hình');
      expect(credMap['state']?.newValue, 'Đang hoạt động');
      expect(credMap['revision']?.oldValue, 'Phiên bản 0');
      expect(credMap['revision']?.newValue, 'Phiên bản 1');
      expect(credMap['api_key_masked']?.fieldLabel, 'Khóa tích hợp (đã che)');
      expect(credMap['cancelled_payments']?.newValue, '2 đơn');
      expect(credMap['failed_webhooks']?.fieldLabel, 'Thông báo tự động bị hủy');
      expect(credMap['failed_webhooks']?.newValue, '0 lượt');

      final topupItem = AuditChangeLogItem.fromJson({
        'id': 'chg-topup-1',
        'action': 'ADMIN_OP_TOPUP',
        'action_label': 'Nạp tiền hộ người dùng',
        'action_group': 'USER',
        'action_group_label': 'Người dùng',
        'reason': 'Hỗ trợ nạp tiền',
        'old_values': {'balance_before': 500000},
        'new_values': {
          'balance_after': 1500000,
          'transaction_id': '1000999',
          'transaction_type': 'TOPUP',
          'amount': 1000000,
          'fee': 0,
          'linked_bank_account_id': 'bank-uuid-1',
          'bank_name': 'Vietcombank',
          'bank_account': '0123456789',
          'authorization_reference': 'UQ-001',
          'execution_mode': 'SIMULATED_ADMIN_TOPUP',
        },
        'admin': {'id': 'adm-1', 'name': 'Admin', 'email': 'a@b.vn'},
        'target': {
          'type': 'USER',
          'id': 'u-1',
          'label': 'Nguyễn Văn A',
          'sublabel': '0901111222',
        },
        'created_at': '2026-12-09T03:00:00.000Z',
      });

      final topupRows = AuditChangeDiffFormatter.buildDiffRows(topupItem);
      final topupMap = {for (final r in topupRows) r.fieldKey: r};
      expect(topupMap.containsKey('linked_bank_account_id'), isFalse);
      expect(topupMap['balance_pair']?.fieldLabel, 'Số dư ví');
      expect(topupMap['balance_pair']?.oldValue, '500.000 đ');
      expect(topupMap['balance_pair']?.newValue, '1.500.000 đ');
      expect(topupMap['transaction_type']?.newValue, 'Nạp tiền');
      expect(topupMap['fee']?.newValue, '0 đ');
      expect(
        topupMap['execution_mode']?.newValue,
        'Quản trị viên nạp tiền hộ',
      );
      expect(topupMap['bank_name']?.fieldLabel, 'Ngân hàng liên kết');
      expect(topupMap['bank_account']?.fieldLabel, 'Số tài khoản ngân hàng');

      final unfrozenItem = AuditChangeLogItem.fromJson({
        'id': 'chg-postpaid-unfrozen-1',
        'action': 'POSTPAID_WALLET_UNFROZEN',
        'action_label': 'Mở khóa thủ công Ví trả sau',
        'action_group': 'POSTPAID',
        'action_group_label': 'Ví trả sau',
        'reason': 'Duyệt mở khóa Ví trả sau',
        'old_values': {
          'status': 'FROZEN',
          'lock_reason': 'OVERDUE_REPEAT',
          'overdue_count': 3,
          'request_status': null,
          'pending_request_ids': [],
        },
        'new_values': {
          'status': 'ACTIVE',
          'lock_reason': null,
          'overdue_count': 3,
          'request_status': null,
        },
        'admin': {'id': 'adm-1', 'name': 'Admin', 'email': 'a@b.vn'},
        'target': {
          'type': 'USER',
          'id': 'u-2',
          'label': 'Phan Văn Thống',
          'sublabel': '0855313436',
        },
        'created_at': '2026-11-23T13:37:05.000Z',
      });

      final unfrozenRows = AuditChangeDiffFormatter.buildDiffRows(unfrozenItem);
      final unfrozenMap = {for (final r in unfrozenRows) r.fieldKey: r};
      expect(
        unfrozenMap['pending_request_ids']?.fieldLabel,
        'Hồ sơ mở khóa chờ duyệt',
      );
      expect(unfrozenMap['pending_request_ids']?.oldValue, 'Không có');
      expect(unfrozenMap['pending_request_ids']?.newValue, 'Không có');
      expect(unfrozenMap['pending_request_ids']?.changed, isFalse);
      expect(unfrozenMap['status']?.oldValue, 'Đang tạm khóa');
      expect(unfrozenMap['status']?.newValue, 'Đang hoạt động');
      expect(unfrozenMap['lock_reason']?.oldValue, 'Quá hạn lặp lại');
      expect(unfrozenMap['lock_reason']?.newValue, '—');
    },
  );
}
