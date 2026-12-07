import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_admin/app.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/features/auth/data/auth_api_service.dart';
import 'package:web_admin/features/auth/data/auth_storage_service.dart';
import 'package:web_admin/features/auth/models/admin_session_model.dart';
import 'package:web_admin/features/merchant/data/merchant_api_service.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';

class _TestCounters {
  int dashboardCalls = 0;
  int userStatsCalls = 0;
  int userListCalls = 0;
  int userLoginStatsCalls = 0;
  int txListCalls = 0;
  int txDetailCalls = 0;
  int merchantListCalls = 0;
}

MockClient _buildMockClient(_TestCounters counters) {
  return MockClient((request) async {
    final path = request.url.path;

    if (path.endsWith('/api/v2/admin/auth/logout')) {
      return http.Response(
        jsonEncode({'status': 'success', 'message': 'Đăng xuất thành công'}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path.endsWith('/api/v2/admin/auth/me')) {
      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {
            'admin_info': {
              'user_id': 'ADM-2',
              'email': 'admin2@ewallet.com',
              'full_name': 'Admin Two',
              'role': 'ADMIN',
            },
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path.startsWith('/api/v2/admin/dashboard/')) {
      counters.dashboardCalls++;
      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {
            'period': {
              'start_date': '2026-11-01',
              'end_date': '2026-11-14',
              'group_by': 'day',
            },
            'kpis': {
              'total_transactions': counters.dashboardCalls * 10,
              'total_topup': 5000000,
              'total_withdraw': 1000000,
              'net_cashflow': 4000000,
              'total_qr_payment': 500000,
            },
            'status_distribution': [],
            'total_count': 10,
            'buckets': [
              {
                'bucket_key': '2026-11-01',
                'label': '01/11',
                'topup': 5000000,
                'withdraw': 1000000,
                'qr_payment': 500000,
                'net_flow': 4000000,
                'count': 10,
              },
            ],
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path == '/api/v2/admin/user/stats') {
      counters.userStatsCalls++;
      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {'total_users': 12, 'active_users': 11, 'suspended_users': 1},
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path == '/api/v2/admin/user/login-stats') {
      counters.userLoginStatsCalls++;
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

    if (path == '/api/v2/admin/user') {
      counters.userListCalls++;
      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {
            'items': [
              {
                'id': 'U-01',
                'name': 'Trần Minh Quân',
                'phone': '0901234567',
                'email': 'quan@ewallet.com',
                'kyc_status': 'APPROVED',
                'status': 'ACTIVE',
                'balance': 3000000,
                'created_at': '2026-11-14T08:00:00Z',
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
    }

    if (path == '/api/v2/admin/transactions') {
      counters.txListCalls++;
      final page = int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
      final txId = page == 2 ? 'TX-PAGE2-01' : 'TX-PAGE1-01';
      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {
            'items': [
              {
                'id': txId,
                'type': 'PAYMENT',
                'status': 'SUCCESS',
                'amount': 250000,
                'fee': 0,
                'sender_name': 'Nguyễn Văn A',
                'sender_phone': '0911111111',
                'receiver_name': 'DigiMart',
                'receiver_phone': '0909000000',
                'payment_method': 'QR',
                'description': 'Thanh toán page $page',
                'created_at': '2026-11-14T09:00:00Z',
              },
            ],
            'pagination': {
              'total_items': 25,
              'total_pages': 2,
              'current_page': page,
              'limit': 20,
            },
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path.startsWith('/api/v2/admin/transactions/')) {
      counters.txDetailCalls++;
      final id = path.split('/').last;
      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {
            'id': id,
            'type': 'PAYMENT',
            'status': 'SUCCESS',
            'amount': 250000,
            'fee': 0,
            'sender_name': 'Nguyễn Văn A',
            'sender_phone': '0911111111',
            'receiver_name': 'DigiMart',
            'receiver_phone': '0909000000',
            'payment_method': 'QR',
            'description': 'Chi tiết $id',
            'created_at': '2026-11-14T09:00:00Z',
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    if (path == '/api/v2/admin/merchants') {
      counters.merchantListCalls++;
      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {
            'stats': {
              'total_merchants': 1,
              'linked_merchants': 1,
              'pending_merchants': 0,
              'unconfigured_merchants': 0,
              'suspended_merchants': 0,
            },
            'items': [
              {
                'id': 'MER-01',
                'merchant_code': 'MER-001',
                'store_name': 'DigiMart Store',
                'owner_name': 'Lê Thị Hoa',
                'initials': 'DS',
                'tax_code': '0101234567',
                'phone': '0908889999',
                'email': 'merchant@digimart.vn',
                'address': '123 Lê Lợi',
                'balance': 9000000,
                'approval_status': 'APPROVED',
                'operational_status': 'ACTIVE',
                'api_status': 'LINKED',
                'raw_user_status': 'ACTIVE',
                'has_api_key': true,
                'has_secret_key': true,
                'has_callback_url': true,
                'created_at': '2026-11-14T07:00:00Z',
                'updated_at': '2026-11-14T07:00:00Z',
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
    }

    return http.Response('{}', 404);
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'Lazy IndexedStack giữ sống 4 tab, tạm dừng timer Dashboard khi chuyển tab và bảo toàn trang 2 dưới TransactionDetailScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final counters = _TestCounters();
      final mockClient = _buildMockClient(counters);
      final cache = AdminReadCache();
      final sessionChanges = StreamController<void>.broadcast();
      addTearDown(sessionChanges.close);

      await tester.pumpWidget(
        WebAdminApp(
          initialAuthenticated: true,
          readCache: cache,
          userApiService: UserApiService(client: mockClient, token: 'tok', cache: cache),
          transactionApiService: TransactionApiService(client: mockClient, token: 'tok', cache: cache),
          merchantApiService: MerchantApiService(client: mockClient, token: 'tok', cache: cache),
          authApiService: AuthApiService(client: mockClient),
          sessionChanges: sessionChanges.stream,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Khi mới vào chỉ khởi tạo Dashboard
      expect(counters.dashboardCalls, 3);
      expect(counters.userStatsCalls, 0);
      expect(counters.userListCalls, 0);
      expect(counters.txListCalls, 0);
      expect(counters.merchantListCalls, 0);

      // 2. Mở lần lượt Users -> Transactions -> Merchants
      await tester.tap(find.text('Quản lý người dùng'));
      await tester.pumpAndSettle();
      expect(counters.userStatsCalls, 1);
      expect(counters.userListCalls, 1);
      expect(counters.txListCalls, 0);
      expect(counters.merchantListCalls, 0);

      // Trong lúc đang đứng ở Users > 65s -> timer Dashboard đã pause
      await tester.pump(const Duration(seconds: 65));
      await tester.pumpAndSettle();
      expect(counters.dashboardCalls, 3);

      await tester.tap(find.text('Quản lý giao dịch'));
      await tester.pumpAndSettle();
      expect(counters.txListCalls, 1);
      expect(find.text('TX-PAGE1-01'), findsOneWidget);

      // Chuyển sang trang 2 ở Transactions rồi mở Detail và quay lại
      await tester.tap(find.text('Sau'));
      await tester.pumpAndSettle();
      expect(counters.txListCalls, 2);
      expect(find.text('TX-PAGE2-01'), findsOneWidget);

      await tester.tap(find.text('TX-PAGE2-01'));
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết giao dịch'), findsWidgets);
      expect(counters.txDetailCalls, 1);

      await tester.tap(find.text('Danh sách giao dịch'));
      await tester.pumpAndSettle();
      expect(find.text('TX-PAGE2-01'), findsOneWidget);
      expect(counters.txListCalls, 2);

      // Mở Merchants lần đầu
      await tester.tap(find.text('Quản lý Merchant'));
      await tester.pumpAndSettle();
      expect(counters.merchantListCalls, 1);

      // 3. Chuyển qua lại giữa các tab đã mở -> KHÔNG gọi lại bất kỳ API nào
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quản lý người dùng'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quản lý giao dịch'));
      await tester.pumpAndSettle();
      expect(find.text('TX-PAGE2-01'), findsOneWidget);
      await tester.tap(find.text('Quản lý Merchant'));
      await tester.pumpAndSettle();

      expect(counters.dashboardCalls, 3);
      expect(counters.userStatsCalls, 1);
      expect(counters.userListCalls, 1);
      expect(counters.txListCalls, 2);
      expect(counters.merchantListCalls, 1);

      // 4. Quay lại Dashboard và chờ 30s -> auto-sync hoạt động trở lại
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(counters.dashboardCalls, 6);
    },
  );

  testWidgets(
    'Đăng xuất xóa sạch AdminReadCache, reset tab về Dashboard và đăng nhập lại tải dữ liệu mới',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const session1 = AdminSessionModel(
        accessToken: 'acc-1',
        refreshToken: 'ref-1',
        adminInfo: AdminInfo(
          userId: 'ADM-1',
          email: 'admin1@ewallet.com',
          fullName: 'Admin One',
          role: 'ADMIN',
        ),
      );
      const session2 = AdminSessionModel(
        accessToken: 'acc-2',
        refreshToken: 'ref-2',
        adminInfo: AdminInfo(
          userId: 'ADM-2',
          email: 'admin2@ewallet.com',
          fullName: 'Admin Two',
          role: 'ADMIN',
        ),
      );

      SharedPreferences.setMockInitialValues({
        'admin_session_data': jsonEncode(session1.toJson()),
      });

      final counters = _TestCounters();
      final mockClient = _buildMockClient(counters);
      final cache = AdminReadCache();
      final storage = AuthStorageService();
      final sessionChanges = StreamController<void>.broadcast();
      addTearDown(sessionChanges.close);

      await tester.pumpWidget(
        WebAdminApp(
          initialAuthenticated: true,
          initialSession: session1,
          readCache: cache,
          authStorageService: storage,
          authApiService: AuthApiService(client: mockClient),
          userApiService: UserApiService(client: mockClient, token: 'acc-1', cache: cache),
          transactionApiService: TransactionApiService(client: mockClient, token: 'acc-1', cache: cache),
          merchantApiService: MerchantApiService(client: mockClient, token: 'acc-1', cache: cache),
          sessionChanges: sessionChanges.stream,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Quản lý người dùng'));
      await tester.pumpAndSettle();
      expect(cache.debugEntryCount, greaterThan(0));
      expect(counters.dashboardCalls, 3);
      expect(counters.userListCalls, 1);

      // Đăng xuất -> quay về LoginScreen, xóa sạch cache và tab state
      await tester.tap(find.byTooltip('Đăng xuất'));
      await tester.pumpAndSettle();
      expect(find.text('Đăng nhập quản trị'), findsOneWidget);
      expect(cache.debugEntryCount, 0);

      // Giả lập đăng nhập phiên mới -> quay về Dashboard mặc định và gọi API mới hoàn toàn
      await storage.saveSession(session2);
      sessionChanges.add(null);
      await tester.pumpAndSettle();

      expect(find.text('Tổng quan Hệ thống Ví điện tử'), findsOneWidget);
      expect(counters.dashboardCalls, 6);
      expect(counters.userListCalls, 1);
    },
  );

  testWidgets(
    'WebAdminApp nối _readCache dùng chung: Dashboard không gọi /admin/reports/*, mở Báo cáo gọi /fee-revenue',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var reportFeeRevenueCalls = 0;
      var legacyReportCalls = 0;
      var feeReadCalls = 0;
      final mockClient = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/api/v2/admin/reports/fee-revenue')) {
          reportFeeRevenueCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': '2026-11-01',
                  'end_date': '2026-11-16',
                  'timezone': 'Asia/Ho_Chi_Minh',
                  'group_by': 'day',
                },
                'filters': {'fee_group': 'ALL'},
                'meta': {'bucket_count': 1, 'fee_sources': 6},
                'summary': {
                  'totals': {
                    'qr_fee_payment': 7500,
                    'qr_fee_transfer': 0,
                    'user_fee': 0,
                    'withdraw_fee': 0,
                    'postpaid_service_fee': 0,
                    'postpaid_late_fee': 0,
                    'total_fee': 7500,
                    'entry_count': 3,
                  },
                  'averages': {'total_fee': 7500, 'entry_count': 3},
                  'shares': {'qr_fee_payment': 100, 'total_fee': 100},
                },
                'chart': {
                  'buckets': [
                    {'key': '2026-11-01', 'label': '01/11'},
                  ],
                  'series': [
                    {
                      'key': 'merchant_qr',
                      'label': 'Phí Merchant QR',
                      'type': 'bar',
                      'stack': 'fee',
                      'values': [7500],
                    },
                  ],
                },
                'rows': [
                  {
                    'bucket_key': '2026-11-01',
                    'label': '01/11',
                    'start_date': '2026-11-01',
                    'end_date': '2026-11-01',
                    'qr_fee_payment': 7500,
                    'qr_fee_transfer': 0,
                    'user_fee': 0,
                    'withdraw_fee': 0,
                    'postpaid_service_fee': 0,
                    'postpaid_late_fee': 0,
                    'total_fee': 7500,
                    'entry_count': 3,
                  },
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.startsWith('/api/v2/admin/reports/')) {
          legacyReportCalls++;
          return http.Response('{}', 404);
        }
        if (path.endsWith('/api/v2/admin/merchants/fee-config/default')) {
          feeReadCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'config': {
                  'rate_bps': 150,
                  'min_fee': 200,
                  'max_fee': null,
                  'free_threshold_amount': 0,
                  'tiers': [],
                },
                'updated_at': '2026-11-16T00:00:00Z',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/v2/admin/merchants/fee-config/history')) {
          return http.Response(
            jsonEncode({'status': 'success', 'data': {'items': []}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.startsWith('/api/v2/admin/dashboard/')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
                'kpis': {
                  'total_transactions': 1,
                  'total_topup': 0,
                  'total_withdraw': 0,
                  'net_cashflow': 0,
                  'total_qr_payment': 0,
                },
                'merchant_fee_revenue': {
                  'total_revenue': 7500,
                  'payment_fee_revenue': 7500,
                  'transfer_fee_revenue': 0,
                  'fee_tx_count': 3,
                },
                'status_distribution': [],
                'total_count': 0,
                'buckets': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{}', 404);
      });

      final cache = AdminReadCache();
      await tester.pumpWidget(
        WebAdminApp(
          initialAuthenticated: true,
          readCache: cache,
          transactionApiService: TransactionApiService(
            client: mockClient,
            token: 'tok',
            cache: cache,
          ),
          authApiService: AuthApiService(client: mockClient),
        ),
      );
      await tester.pumpAndSettle();

      // Dashboard độc lập hoàn toàn: đọc merchant_fee_revenue từ /dashboard/overview, KHÔNG gọi /admin/reports/*
      expect(reportFeeRevenueCalls, 0);
      expect(legacyReportCalls, 0);

      // Mở Báo cáo & Thống kê -> chỉ khởi tạo Tab 1 và gọi /admin/reports/fee-revenue (lưu vào _readCache dùng chung)
      await tester.tap(find.text('Báo cáo & Thống kê'));
      await tester.pumpAndSettle();
      expect(reportFeeRevenueCalls, 1);
      expect(legacyReportCalls, 0);

      // Mở Cấu hình phí & chiết khấu -> gọi read + history và lưu vào cùng _readCache
      await tester.tap(find.text('Cấu hình phí & chiết khấu'));
      await tester.pumpAndSettle();
      expect(feeReadCalls, 1);
      expect(cache.debugEntryCount, greaterThanOrEqualTo(6));

      // Quay lại Báo cáo & Thống kê -> giữ nguyên state Tab 1, không gọi thêm HTTP
      await tester.tap(find.text('Báo cáo & Thống kê'));
      await tester.pumpAndSettle();
      expect(reportFeeRevenueCalls, 1);
      expect(legacyReportCalls, 0);
    },
  );
}
