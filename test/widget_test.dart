import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_admin/app.dart';
import 'package:web_admin/core/utils/date_time_utils.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/transaction/models/transaction_model.dart';
import 'package:web_admin/features/transaction/presentation/transaction_detail_screen.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('WebAdminApp ban đầu hiển thị màn hình Đăng nhập Quản trị', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const WebAdminApp());
    await tester.pumpAndSettle();

    expect(find.text('E-Wallet Admin'), findsOneWidget);
    expect(find.text('Đăng nhập quản trị'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
  });

  testWidgets('E-Wallet Web Admin comprehensive feature test sau khi đã xác thực', (WidgetTester tester) async {
    // Set standard Desktop Web Viewport (1440x900)
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requestedPaths = <String>[];

    final mockClient = MockClient((request) async {
      requestedPaths.add(request.url.path);
      if (request.url.path.endsWith('/api/v2/admin/reports/overview')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'overview': {'revenue': 6000},
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.url.path.contains('/api/v2/admin/dashboard/')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'period': {
                'start_date': '2026-11-01',
                'end_date': '2026-11-14',
                'timezone': 'Asia/Ho_Chi_Minh',
                'group_by': 'day',
              },
              'kpis': {
                'total_transactions': 1,
                'total_topup': 2500000,
                'total_withdraw': 0,
                'net_cashflow': 2500000,
                'total_qr_payment': 0,
              },
              'status_distribution': [],
              'total_count': 1,
              'buckets': [
                {
                  'bucket_key': '2026-11-01',
                  'label': '01/11',
                  'topup': 2500000,
                  'withdraw': 0,
                  'qr_payment': 0,
                  'net_flow': 2500000,
                  'count': 1,
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.url.path.contains('/api/v2/admin/transactions')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'items': [
                {
                  'id': 'TXN-20241028-98412',
                  'type': 'TRANSFER',
                  'status': 'SUCCESS',
                  'amount': 2500000,
                  'fee': 0,
                  'sender_name': 'Nguyễn Văn An',
                  'sender_phone': '0912345678',
                  'receiver_name': 'Trần Thị Bình',
                  'receiver_phone': '0987654321',
                  'payment_method': 'Ví E-Wallet',
                  'description': 'Chuyển tiền mua sắm',
                  'created_at': '2024-10-28T10:15:00Z',
                }
              ],
              'pagination': {
                'total_items': 1,
                'total_pages': 1,
                'current_page': 1,
                'limit': 20,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.url.path.contains('/api/v2/admin/user/stats')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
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
      if (request.url.path.endsWith('/api/v2/admin/user')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'items': [
                {
                  'id': 'USR-001',
                  'name': 'Nguyễn Văn An',
                  'phone': '0912345678',
                  'email': 'nguyenvanan@gmail.com',
                  'kyc_status': 'APPROVED',
                  'status': 'ACTIVE',
                  'balance': 15000000,
                  'bank_name': 'Vietcombank',
                  'bank_account': '1012345678',
                  'daily_limit': 50000000,
                  'daily_used': 5000000,
                  'monthly_limit': 200000000,
                  'monthly_used': 25000000,
                  'created_at': '2024-01-15T08:30:00Z',
                  'audit_logs': [
                    {
                      'timestamp': '2024-10-28T10:15:00Z',
                      'action': 'Đăng nhập ứng dụng',
                      'device': 'iPhone 15 Pro',
                      'ip_address': '192.168.1.1',
                    }
                  ],
                }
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
      return http.Response(
        jsonEncode({
          'status': 'success',
          'code': 200,
          'data': {
            'id': 'USR-001',
            'name': 'Nguyễn Văn An',
            'phone': '0912345678',
            'email': 'nguyenvanan@gmail.com',
            'kyc_status': 'APPROVED',
            'status': 'ACTIVE',
            'balance': 15000000,
            'bank_name': 'Vietcombank',
            'bank_account': '1012345678',
            'daily_limit': 50000000,
            'daily_used': 5000000,
            'monthly_limit': 200000000,
            'monthly_used': 25000000,
            'created_at': '2024-01-15T08:30:00Z',
            'audit_logs': [
              {
                'timestamp': '2024-10-28T10:15:00Z',
                'action': 'Đăng nhập ứng dụng',
                'device': 'iPhone 15 Pro',
                'ip_address': '192.168.1.1',
              }
            ],
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final mockUserService = UserApiService(client: mockClient, token: 'test_token');
    final mockTxService = TransactionApiService(client: mockClient, token: 'test_token');

    // 1. Build WebAdminApp với initialAuthenticated = true
    await tester.pumpWidget(WebAdminApp(
      initialAuthenticated: true,
      userApiService: mockUserService,
      transactionApiService: mockTxService,
    ));
    await tester.pumpAndSettle();

    // Verify Shell & Branding
    expect(find.text('E-Wallet Admin'), findsOneWidget);
    expect(find.text('Tổng quan Dashboard'), findsWidgets);

    // Khi mới mở Dashboard: chỉ gọi API của Dashboard + KPI Doanh thu phí, chưa gọi API User hay Transactions
    expect(
      requestedPaths.every(
        (p) =>
            p.contains('/api/v2/admin/dashboard/') ||
            p.contains('/api/v2/admin/reports/overview'),
      ),
      isTrue,
    );

    // 2. Verify EXACTLY 5 KPI Cards on Dashboard
    expect(find.text('Số giao dịch trong kỳ'), findsOneWidget);
    expect(find.text('Tổng tiền nạp'), findsOneWidget);
    expect(find.text('Tổng tiền rút'), findsOneWidget);
    expect(find.text('Dòng tiền ròng'), findsWidgets);
    expect(find.text('Thanh toán QR'), findsWidgets);

    // Verify Chart Section B & Section C
    expect(find.text('Thống kê dòng tiền & giao dịch'), findsOneWidget);
    expect(find.text('Số lượng giao dịch theo thời gian'), findsOneWidget);
    expect(find.text('Trạng thái giao dịch theo loại'), findsOneWidget);

    // 3. Test Navigation to Quản lý người dùng
    await tester.tap(find.text('Quản lý người dùng'));
    await tester.pumpAndSettle();

    expect(find.text('Danh sách Tài khoản Người dùng Ví'), findsOneWidget);
    expect(find.text('Nguyễn Văn An'), findsOneWidget);

    // Click on User row -> Opens User Detail Drawer (480px)
    await tester.tap(find.text('Nguyễn Văn An'));
    await tester.pumpAndSettle();
    expect(find.text('Hồ sơ Chi tiết Người dùng'), findsOneWidget);
    expect(find.text('SỐ DƯ KHẢ DỤNG VÍ'), findsOneWidget);
    expect(find.text('THÔNG TIN ĐỊNH DANH & BẢO MẬT'), findsOneWidget);
    expect(find.text('Vô hiệu hóa tài khoản'), findsOneWidget);

    // Close Drawer
    await tester.tap(find.byTooltip('Đóng ngăn chi tiết'));
    await tester.pumpAndSettle();
    expect(find.text('Hồ sơ Chi tiết Người dùng'), findsNothing);

    // 4. Test Navigation to Quản lý giao dịch
    await tester.tap(find.text('Quản lý giao dịch'));
    await tester.pumpAndSettle();

    expect(find.text('Sổ cái Giao dịch Toàn hệ thống'), findsOneWidget);
    expect(find.text('Xuất file Excel'), findsOneWidget);
    expect(find.text('TXN-20241028-98412'), findsOneWidget);

    // Click on Transaction row -> Opens Transaction Detail Page
    await tester.tap(find.text('TXN-20241028-98412'));
    await tester.pumpAndSettle();

    expect(find.text('Chi tiết giao dịch'), findsWidgets);
    expect(find.text('THÔNG TIN CÁC BÊN THAM GIA'), findsOneWidget);
    expect(find.text('TIẾN TRÌNH XỬ LÝ'), findsOneWidget);

    // Back to transaction list
    await tester.tap(find.text('Danh sách giao dịch'));
    await tester.pumpAndSettle();
    expect(find.text('Sổ cái Giao dịch Toàn hệ thống'), findsOneWidget);
  });

  group('Transaction datetime localization & formatting', () {
    test(
      'TransactionModel và các nested models chuyển đổi UTC/offset sang local time',
      () {
        final tx = TransactionModel.fromJson({
          'id': 'TXN-UNIT-001',
          'transaction_type': 'TRANSFER',
          'status': 'SUCCESS',
          'amount': 250000,
          'fee': 0,
          'description': 'Kiểm thử múi giờ',
          'created_at': '2026-11-11T18:15:30Z',
          'integrity_checks': {
            'overall_status': 'OK',
            'source_snapshot_status': 'OK',
            'dest_snapshot_status': 'OK',
            'checked_at': '2026-11-11T18:16:00+02:00',
          },
          'admin_intervention': {
            'reason': 'Can thiệp kiểm thử',
            'executed_at': '2026-11-11T18:17:05Z',
          },
          'timeline': [
            {
              'id': 'EV-1',
              'timestamp': '2026-11-11T18:16:15Z',
              'source': 'CORE',
              'event_type': 'SETTLED',
              'title': 'Hoàn tất hạch toán',
              'description': 'Đã ghi có ví nhận',
            },
          ],
          'dispute': {
            'current_status': 'OPEN',
            'active_dispute_id': 'DSP-1',
            'history': [
              {
                'id': 'DE-1',
                'dispute_id': 'DSP-1',
                'action': 'DISPUTE_OPENED',
                'dispute_status': 'OPEN',
                'reason': 'Khiếu nại chậm nhận tiền',
                'note': 'Mở hồ sơ tra soát',
                'admin': {'full_name': 'Admin QA', 'email': 'qa@ewallet.vn'},
                'created_at': '2026-11-11T18:20:45-03:00',
              },
            ],
          },
        });

        expect(tx.createdAt.isUtc, isFalse);
        expect(tx.createdAt, DateTime.utc(2026, 11, 11, 18, 15, 30).toLocal());

        expect(tx.integrityChecks?.checkedAt, isNotNull);
        expect(tx.integrityChecks!.checkedAt!.isUtc, isFalse);
        expect(
          tx.integrityChecks!.checkedAt,
          DateTime.utc(2026, 11, 11, 16, 16, 0).toLocal(),
        );

        expect(tx.adminIntervention?.executedAt, isNotNull);
        expect(tx.adminIntervention!.executedAt!.isUtc, isFalse);
        expect(
          tx.adminIntervention!.executedAt,
          DateTime.utc(2026, 11, 11, 18, 17, 5).toLocal(),
        );

        expect(tx.realTimeline.single.timestamp.isUtc, isFalse);
        expect(
          tx.realTimeline.single.timestamp,
          DateTime.utc(2026, 11, 11, 18, 16, 15).toLocal(),
        );

        expect(tx.dispute!.history.single.createdAt.isUtc, isFalse);
        expect(
          tx.dispute!.history.single.createdAt,
          DateTime.utc(2026, 11, 11, 21, 20, 45).toLocal(),
        );

        final noCheck = IntegrityChecksModel.fromJson(const {});
        expect(noCheck.checkedAt, isNull);
        final noIntervention = AdminInterventionModel.fromJson(const {});
        expect(noIntervention.executedAt, isNull);
      },
    );

    testWidgets(
      'TransactionDetailScreen hiển thị banner, timeline và tranh chấp chuẩn dd/MM/yyyy HH:mm:ss local time, không còn GMT+7',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 2200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final createdUtc = DateTime.utc(2026, 11, 11, 18, 15, 30);
        final eventUtc = DateTime.utc(2026, 11, 11, 18, 16, 5);
        final disputeUtc = DateTime.utc(2026, 11, 11, 18, 20, 45);

        final tx = TransactionModel.fromJson({
          'id': 'TXN-TIME-001',
          'transaction_type': 'TRANSFER',
          'status': 'SUCCESS',
          'amount': 250000,
          'fee': 0,
          'description': 'Giao dịch test detail múi giờ',
          'created_at': '2026-11-11T18:15:30Z',
          'timeline': [
            {
              'id': 'EV-1',
              'timestamp': '2026-11-11T18:16:05Z',
              'source': 'CORE',
              'event_type': 'SETTLED',
              'title': 'Hoàn tất hạch toán',
              'description': 'Đã ghi có',
            },
          ],
          'dispute': {
            'current_status': 'OPEN',
            'active_dispute_id': 'DSP-1',
            'history': [
              {
                'id': 'DE-1',
                'dispute_id': 'DSP-1',
                'action': 'DISPUTE_OPENED',
                'dispute_status': 'OPEN',
                'reason': 'Kiểm tra múi giờ',
                'note': 'Mở hồ sơ',
                'admin': {'full_name': 'Admin A', 'email': 'admin@ewallet.vn'},
                'created_at': '2026-11-11T18:20:45Z',
              },
            ],
          },
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TransactionDetailScreen(
                transaction: tx,
                onBack: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining(formatDateTimeFull(createdUtc.toLocal())),
          findsWidgets,
        );
        expect(
          find.textContaining(formatDateTimeFull(eventUtc.toLocal())),
          findsOneWidget,
        );
        expect(
          find.text(formatDateTimeFull(disputeUtc.toLocal())),
          findsOneWidget,
        );
        expect(find.textContaining('GMT+7'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
