import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/utils/date_time_utils.dart';
import 'package:web_admin/core/widgets/app_shell.dart';
import 'package:web_admin/core/widgets/sidebar.dart';
import 'package:web_admin/features/merchant/data/merchant_api_service.dart';
import 'package:web_admin/features/merchant/presentation/merchant_detail_view.dart';
import 'package:web_admin/features/merchant/presentation/merchant_screen.dart';

MerchantApiService _buildMockMerchantApiService({
  String operationalStatus = 'ACTIVE',
  String approvalStatus = 'APPROVED',
  AdminReadCache? cache,
  void Function(http.Request request)? onRequest,
  int totalRequests = 120,
  int successRequests = 119,
  num? successRate = 99.17,
  bool includeNullSuccessRate = false,
}) {
  const testMerchantId = '019f4b7a-1ef3-736c-ba4e-077b9ce03b59';

  final mockClient = MockClient((request) async {
    onRequest?.call(request);
    if (request.url.path.endsWith('/credentials')) {
      return http.Response(
        jsonEncode({
          'data': {
            'merchant_id': testMerchantId,
            'state': 'ACTIVE',
            'revision': '2',
            'api_key_masked': 'pk_••••0e7b',
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (request.url.path.endsWith('/audit-logs')) {
      return http.Response(
        jsonEncode({
          'data': {
            'items': [],
            'pagination': {'total_items': 0, 'total_pages': 0},
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (request.url.path == '/api/v2/admin/merchants') {
      return http.Response(
        jsonEncode({
          'status': 'success',
          'code': 200,
          'message': 'Lấy danh sách đối tác merchant thành công',
          'data': {
            'stats': {
              'total_merchants': 4,
              'linked_merchants': 3,
              'pending_merchants': 1,
              'unconfigured_merchants': 1,
              'suspended_merchants': 0,
            },
            'items': [
              {
                'id': testMerchantId,
                'merchant_code': 'MER-20481',
                'store_name': 'Công ty CP Bán lẻ DigiMart',
                'owner_name': 'Nguyễn Minh Quân',
                'initials': 'DM',
                'tax_code': '0108923415',
                'phone': '0901234888',
                'email': 'contact@digimart.vn',
                'address': '125 Nguyễn Huệ, Quận 1, TP. Hồ Chí Minh',
                'balance': 15200000,
                'approval_status': approvalStatus,
                'operational_status': operationalStatus,
                'api_status': 'LINKED',
                'raw_user_status': 'ACTIVE',
                'has_api_key': true,
                'has_secret_key': true,
                'has_callback_url': true,
                'call_back_url':
                    'https://api.digimart.vn/webhooks/ewallet/v2/payment-result',
                'created_at': '2026-03-14T10:00:00Z',
                'updated_at': '2026-03-15T14:22:00Z',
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

    if (request.url.path.startsWith('/api/v2/admin/merchants/')) {
      return http.Response(
        jsonEncode({
          'status': 'success',
          'code': 200,
          'message': 'Lấy thông tin chi tiết đối tác merchant thành công',
          'data': {
            'id': testMerchantId,
            'merchant_code': 'MER-20481',
            'store_name': 'Công ty Cổ phần Bán lẻ DigiMart',
            'initials': 'DM',
            'tax_code': '0108923415',
            'business_type': 'Bán lẻ & Siêu thị tiện lợi (Omnichannel)',
            'phone': '0901234888',
            'email': 'contact@digimart.vn',
            'address':
                '125 Nguyễn Huệ, Phường Bến Nghé, Quận 1, TP. Hồ Chí Minh',
            'balance': 15200000,
            'approval_status': 'APPROVED',
            'operational_status': operationalStatus,
            'api_status': 'LINKED',
            'raw_user_status': 'ACTIVE',
            'totp_enabled': true,
            'created_at': '2026-03-14T10:00:00Z',
            'updated_at': '2026-03-15T14:22:18Z',
            'owner': {
              'user_id': testMerchantId,
              'user_code': 'USR-998120',
              'full_name': 'Nguyễn Minh Quân',
              'phone': '0901234888',
              'email': 'quan.nguyen@digimart.vn',
              'status': 'ACTIVE',
              'kyc_verified': true,
              'dob': '1990-05-12',
              'gender': 'Nam',
              'address': 'Quận 1, TP. Hồ Chí Minh',
              'linked_banks': [
                {
                  'id': '019f4b7a-1ef3-736c-ba4e-077b9ce03b99',
                  'bank_name': 'Vietcombank',
                  'bank_code': 'VCB',
                  'logo_url': null,
                  'account_number': '0071001293845',
                  'account_holder_name': 'NGUYEN MINH QUAN',
                  'is_default': true,
                  'status': 'ACTIVE',
                  'created_at': '2026-03-14T11:00:00Z',
                },
              ],
            },
            'review_decision': {
              'approval_status': 'APPROVED',
              'operational_status': operationalStatus,
              'reviewed_by': {
                'id': '019f4b7a-1ef3-736c-ba4e-000000000001',
                'full_name': 'Trần Hoàng Admin',
                'email': 'admin@epay.vn',
                'role': 'ADMIN',
              },
              'reviewed_at': '2026-03-15T14:22:18Z',
              'action': 'APPROVE_MERCHANT',
              'reason':
                  'Đã đối chiếu GPKD và xác thực tài khoản ngân hàng thụ hưởng.',
            },
            'integration': {
              'api_status': 'LINKED',
              'has_api_key': true,
              'has_secret_key': true,
              'api_key_masked': 'pk_live_d••••0e7b',
              'call_back_url':
                  'https://api.digimart.vn/webhooks/ewallet/v2/payment-result',
              'webhook_configured': true,
              'total_requests': totalRequests,
              'success_requests': successRequests,
              'success_rate': includeNullSuccessRate ? null : successRate,
              'last_api_call_at': '2026-10-18T10:42:09Z',
              'last_payment_reference': 'ORD-20261018-9921',
              'last_transaction_id': 'TXN-001',
              'last_webhook_status': 200,
            },
            'metrics': {
              'current_month_volume': 1245800000,
              'previous_month_volume': 1054000000,
              'mom_growth_percent': 18.2,
            },
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    return http.Response('Not Found', 404);
  });

  return MerchantApiService(
    client: mockClient,
    token: 'test_token',
    cache: cache,
  );
}

void main() {
  testWidgets('Unknown operational status stays unknown in list and detail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final apiService = _buildMockMerchantApiService(
      operationalStatus: 'UNKNOWN',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MerchantScreen(apiService: apiService)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chưa xác định'), findsOneWidget);

    await tester.tap(find.text('Công ty CP Bán lẻ DigiMart'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa xác định'), findsNWidgets(2));
    expect(find.text('Chờ kích hoạt'), findsNothing);
    expect(find.text('CHỜ KÍCH HOẠT'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final width in [1024.0, 1440.0, 1920.0]) {
    testWidgets('Merchant layouts fit a ${width.toInt()}px desktop viewport', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final apiService = _buildMockMerchantApiService();

      Widget shell(Widget child) => MaterialApp(
        home: AdminShell(
          currentItem: AdminNavItem.merchants,
          onItemSelected: (_) {},
          title: 'Quản lý Merchant',
          child: child,
        ),
      );

      await tester.pumpWidget(shell(MerchantScreen(apiService: apiService)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (var tab = 0; tab < 3; tab++) {
        await tester.pumpWidget(
          shell(
            SingleChildScrollView(
              child: MerchantDetailView(
                merchantId: '019f4b7a-1ef3-736c-ba4e-077b9ce03b59',
                tab: tab,
                onTabChanged: (_) {},
                onBack: () {},
                apiService: apiService,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Detail tab $tab at width $width',
        );
      }
    });
  }

  testWidgets('Merchant list loads real data and navigates to detail view', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final apiService = _buildMockMerchantApiService();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MerchantScreen(apiService: apiService)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Công ty CP Bán lẻ DigiMart'), findsOneWidget);
    expect(find.text('Nguyễn Minh Quân'), findsOneWidget);
    expect(
      find.text(formatDateOnly(DateTime.utc(2026, 3, 14, 10, 0).toLocal())),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Công ty CP Bán lẻ DigiMart'));
    await tester.tap(find.text('Công ty CP Bán lẻ DigiMart'));
    await tester.pumpAndSettle();
    expect(find.text('Hồ sơ Doanh nghiệp & Điểm bán'), findsOneWidget);
    expect(find.text('1.245.800.000 ₫'), findsOneWidget);
    expect(
      find.text(
        'Tham gia: ${formatDateOnly(DateTime.utc(2026, 3, 14, 10, 0).toLocal())}',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        formatDateTimeFull(DateTime.utc(2026, 3, 15, 14, 22, 18).toLocal()),
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        '${formatDateTimeFull(DateTime.utc(2026, 3, 14, 10, 0).toLocal())} (Từ cổng Merchant Online)',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('GMT+7'), findsNothing);
    expect(find.textContaining('Hôm nay,'), findsNothing);
    expect(find.textContaining('lúc'), findsNothing);

    final headerFinder = find.text('Công ty Cổ phần Bán lẻ DigiMart').first;
    final tabBarFinder = find.text('API Credentials');
    final initialHeaderTop = tester.getTopLeft(headerFinder).dy;
    final initialTabBarTop = tester.getTopLeft(tabBarFinder).dy;

    await tester.tap(tabBarFinder);
    await tester.pumpAndSettle();
    expect(find.text('Quản lý API Credentials'), findsOneWidget);
    expect(find.text('pk_live_digimart_98a2f4c10e7b'), findsNothing);
    expect(find.text('pk_••••0e7b'), findsOneWidget);
    expect(find.text('V2'), findsOneWidget);
    expect(find.textContaining('lúc'), findsNothing);
    expect(tester.getTopLeft(headerFinder).dy, equals(initialHeaderTop));
    expect(tester.getTopLeft(tabBarFinder).dy, equals(initialTabBarTop));
    for (final label in ['Cấp lại bộ khóa', 'Thu hồi khóa']) {
      final action = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, label),
      );
      expect(action.onPressed, isNotNull);
    }

    await tester.tap(find.text('Lịch sử quản trị'));
    await tester.pumpAndSettle();
    expect(find.text('Lịch sử API Credentials'), findsOneWidget);
    expect(find.text('Chưa có lịch sử credentials'), findsOneWidget);
    expect(tester.getTopLeft(headerFinder).dy, equals(initialHeaderTop));
    expect(tester.getTopLeft(tabBarFinder).dy, equals(initialTabBarTop));

    await tester.tap(find.text('Quản lý Merchant'));
    await tester.pumpAndSettle();
    expect(find.text('Danh sách Đối tác Merchant'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Merchant list displays eKYC header, no manual approval buttons, and uniform view detail action',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final apiService = _buildMockMerchantApiService(
        operationalStatus: 'ACTIVE',
        approvalStatus: 'PENDING',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: MerchantScreen(apiService: apiService)),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Table Column Header & synchronized eKYC / API filter copy
      expect(find.text('HỒ SƠ EKYC'), findsOneWidget);
      expect(find.text('XÉT DUYỆT'), findsNothing);
      expect(find.text('Chờ xác thực eKYC (1)'), findsOneWidget);
      expect(find.text('Chờ xác thực eKYC'), findsOneWidget);
      expect(find.text('Hồ sơ eKYC: Tất cả'), findsOneWidget);
      expect(find.text('Liên kết API: Tất cả'), findsOneWidget);
      expect(find.textContaining('Chờ phê duyệt'), findsNothing);
      expect(find.textContaining('Đã phê duyệt'), findsNothing);
      expect(find.text('Xét duyệt: Tất cả'), findsNothing);
      expect(find.text('API: Tất cả'), findsNothing);

      // Verify eKYC dropdown options
      await tester.tap(find.text('Hồ sơ eKYC: Tất cả'));
      await tester.pumpAndSettle();
      expect(find.text('Đã xác thực eKYC'), findsOneWidget);
      expect(find.text('Chờ xác thực eKYC'), findsWidgets);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Verify specialized management shortcut block is removed
      expect(find.text('CHỨC NĂNG QUẢN LÝ CHUYÊN BIỆT'), findsNothing);
      expect(find.text('Vận hành và giám sát cổng giao dịch'), findsNothing);
      expect(find.text('Giám sát hồ sơ eKYC'), findsNothing);
      expect(find.text('Quản lý trạng thái'), findsNothing);
      expect(find.text('Quản lý API Credentials'), findsNothing);
      expect(find.text('Lịch sử quản trị'), findsNothing);
      expect(find.text('Phê duyệt Merchant'), findsNothing);

      // Verify Toolbar has NO "Duyệt nhanh" button
      expect(find.textContaining('Duyệt nhanh'), findsNothing);
      expect(find.text('Xuất dữ liệu'), findsOneWidget);
      expect(find.text('Thêm Merchant Mới'), findsOneWidget);

      // Verify Row has NO "Duyệt" or "Từ chối" action buttons despite PENDING status
      expect(find.widgetWithText(Container, 'Duyệt'), findsNothing);
      expect(find.widgetWithText(Container, 'Từ chối'), findsNothing);

      // Verify View Detail icon exists in row action
      final viewIconFinder = find.byIcon(Icons.visibility_outlined);
      expect(viewIconFinder, findsWidgets);

      // Tap View Detail icon navigates to detail view
      await tester.tap(viewIconFinder.first);
      await tester.pumpAndSettle();
      expect(find.text('Hồ sơ Doanh nghiệp & Điểm bán'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MerchantDetailView tái sử dụng AdminReadCache khi mở lại và chỉ bypass cache khi bấm Làm mới',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const testMerchantId = '019f4b7a-1ef3-736c-ba4e-077b9ce03b59';
      var detailCalls = 0;
      final cache = AdminReadCache();
      final apiService = _buildMockMerchantApiService(
        cache: cache,
        onRequest: (request) {
          if (request.url.path == '/api/v2/admin/merchants/$testMerchantId') {
            detailCalls++;
          }
        },
      );

      Widget buildDetail({required Key viewKey}) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MerchantDetailView(
              key: viewKey,
              merchantId: testMerchantId,
              tab: 0,
              onTabChanged: (_) {},
              onBack: () {},
              apiService: apiService,
            ),
          ),
        ),
      );

      await tester.pumpWidget(buildDetail(viewKey: const ValueKey('detail-1')));
      await tester.pumpAndSettle();
      expect(detailCalls, 1);

      // Mở lại màn hình chi tiết khác key trong TTL -> cache hit, không gọi HTTP thêm
      await tester.pumpWidget(buildDetail(viewKey: const ValueKey('detail-2')));
      await tester.pumpAndSettle();
      expect(detailCalls, 1);

      // Nhấn nút Làm mới dữ liệu chi tiết -> forceRefresh: true
      await tester.tap(find.byTooltip('Làm mới dữ liệu chi tiết'));
      await tester.pumpAndSettle();
      expect(detailCalls, 2);
    },
  );

  testWidgets(
    'MerchantListView lọc khoảng ngày (start_date/end_date), Xuất dữ liệu Excel và MerchantDetailView hiển thị KYC, Biểu phí, Lịch sử & Menu more_vert',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const testMerchantId = '019f4b7a-1ef3-736c-ba4e-077b9ce03b59';
      const tinyPng = <int>[
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
        0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
        0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
        0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
        0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
        0x42, 0x60, 0x82,
      ];
      final listQueries = <Map<String, String>>[];
      List<int>? exportedBytes;
      String? exportedFileName;

      final client = MockClient((request) async {
        if (request.url.path == '/api/v2/admin/merchants/export') {
          return http.Response.bytes(
            [80, 75, 3, 4],
            200,
            headers: {
              'content-type':
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              'content-disposition':
                  'attachment; filename="merchants-export.xlsx"',
            },
          );
        }
        if (request.url.path == '/api/v2/admin/merchants') {
          listQueries.add(request.url.queryParameters);
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'stats': {'total_merchants': 1, 'linked_merchants': 1},
                'items': [
                  {
                    'id': testMerchantId,
                    'merchant_code': 'MER-20481',
                    'store_name': 'Công ty CP Bán lẻ DigiMart',
                    'owner_name': 'Nguyễn Minh Quân',
                    'initials': 'DM',
                    'phone': '0901234888',
                    'approval_status': 'APPROVED',
                    'operational_status': 'ACTIVE',
                    'api_status': 'LINKED',
                    'raw_user_status': 'ACTIVE',
                    'created_at': '2026-03-14T10:00:00Z',
                  },
                ],
                'pagination': {'total_items': 1, 'total_pages': 1, 'current_page': 1, 'limit': 10},
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/merchants/$testMerchantId/fee-config') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'plan_setting': {
                  'fee_plan': 'PER_TRANSACTION',
                  'monthly_plan_enabled': false,
                  'monthly_status': 'INACTIVE',
                  'overdue_amount': 0,
                },
                'effective_config': {
                  'pricing_mode': 'TIERED_BPS',
                  'tiers': [{'from_amount': 0, 'rate_bps': 150}],
                },
                'withdraw_quota': {
                  'month_key': '2026-11',
                  'quota_per_month': 50000000,
                  'already_withdrawn': 10000000,
                  'remaining_free_quota': 40000000,
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.contains('/kyc/')) {
          return http.Response.bytes(tinyPng, 200);
        }
        if (request.url.path == '/api/v2/admin/user/$testMerchantId/history') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'items': [
                  {
                    'id': 'hist-m-1',
                    'action': 'MERCHANT_CREATED',
                    'reason': 'Đăng ký đối tác chuẩn eKYC',
                    'created_at': '2026-03-14T10:00:00Z',
                    'admin': {'full_name': 'Trần Hoàng Admin', 'email': 'admin@epay.vn'},
                  },
                ],
                'pagination': {'total_items': 1, 'total_pages': 1, 'current_page': 1, 'limit': 10},
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/audit-logs')) {
          return http.Response(
            jsonEncode({'data': {'items': [], 'pagination': {'total_items': 0, 'total_pages': 0}}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/merchants/$testMerchantId') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'id': testMerchantId,
                'merchant_code': 'MER-20481',
                'store_name': 'Công ty CP Bán lẻ DigiMart',
                'initials': 'DM',
                'business_type': 'Bán lẻ',
                'phone': '0901234888',
                'approval_status': 'APPROVED',
                'operational_status': 'ACTIVE',
                'api_status': 'LINKED',
                'raw_user_status': 'ACTIVE',
                'created_at': '2026-03-14T10:00:00Z',
                'kyc_documents': {
                  'front_image_url': '/admin/merchants/$testMerchantId/kyc/front',
                  'back_image_url': '/admin/merchants/$testMerchantId/kyc/back',
                  'face_image_url': '/admin/merchants/$testMerchantId/kyc/face',
                  'face_match_score': 96.4,
                },
                'owner': {
                  'user_id': testMerchantId,
                  'user_code': 'USR-1',
                  'full_name': 'Nguyễn Minh Quân',
                  'phone': '0901234888',
                  'status': 'ACTIVE',
                },
                'review_decision': {
                  'approval_status': 'APPROVED',
                  'operational_status': 'ACTIVE',
                },
                'integration': {
                  'api_status': 'LINKED',
                  'has_api_key': true,
                  'has_secret_key': true,
                  'api_key_masked': 'pk_••••0e7b',
                },
                'metrics': {'current_month_volume': 1000000},
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final api = MerchantApiService(
        client: client,
        token: 'tok',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MerchantScreen(
              apiService: api,
              onExportExcel: (bytes, name) {
                exportedBytes = bytes;
                exportedFileName = name;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Test AppDateRangePicker cập nhật start_date / end_date
      final defaultRange = currentMonthRangeInVietnam();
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

      expect(listQueries.last['start_date'], isNotNull);
      expect(listQueries.last['end_date'], isNotNull);

      // Test Xuất dữ liệu gọi exportMerchants
      await tester.tap(find.byKey(const ValueKey('merchant_export_excel_button')));
      await tester.pumpAndSettle();
      expect(exportedFileName, 'merchants-export.xlsx');
      expect(exportedBytes, [80, 75, 3, 4]);

      // Mở chi tiết -> kiểm tra KYC Gallery, Biểu phí hiệu lực & Menu more_vert
      await tester.tap(find.text('Công ty CP Bán lẻ DigiMart'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('merchant_kyc_gallery_card')),
        findsOneWidget,
      );
      expect(find.textContaining('96.4%'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('merchant_fee_config_summary_card')),
        findsOneWidget,
      );
      expect(
        find.text('Còn 40.000.000 ₫ / 50.000.000 ₫'),
        findsOneWidget,
      );
      expect(find.text('Gói tháng'), findsNothing);
      expect(find.textContaining('lượt còn lại'), findsNothing);

      // Menu more_vert hoạt động
      await tester.tap(find.byKey(const ValueKey('merchant_detail_more_menu')));
      await tester.pumpAndSettle();
      expect(find.text('Làm mới dữ liệu'), findsOneWidget);
      await tester.tap(find.text('Làm mới dữ liệu'));
      await tester.pumpAndSettle();

      // Tab Lịch sử quản trị có cả change history + credentials audit logs
      await tester.tap(find.text('Lịch sử quản trị'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('merchant_change_history_section')),
        findsOneWidget,
      );
      expect(find.text('Tạo đối tác Merchant'), findsOneWidget);
      expect(find.text('Lịch sử API Credentials'), findsOneWidget);
    },
  );

  testWidgets(
    'MerchantDetailView hiển thị tỷ lệ thành công chính xác 99.99% (9999/10000), 100% (100/100) và Chưa phát sinh (0)',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const testId = '019f4b7a-1ef3-736c-ba4e-077b9ce03b59';

      // 1. 9999/10000 -> 99.99% (không làm tròn thành 100%)
      final nearFullApi = _buildMockMerchantApiService(
        cache: AdminReadCache(),
        totalRequests: 10000,
        successRequests: 9999,
        successRate: 99.99,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MerchantDetailView(
                merchantId: testId,
                apiService: nearFullApi,
                tab: 0,
                onTabChanged: (_) {},
                onBack: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('99.99% (9999/10000)'), findsOneWidget);
      expect(find.text('100% (9999/10000)'), findsNothing);

      // 2. 100/100 -> 100% (100/100)
      final fullApi = _buildMockMerchantApiService(
        cache: AdminReadCache(),
        totalRequests: 100,
        successRequests: 100,
        successRate: 100.0,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MerchantDetailView(
                key: const ValueKey('merchant-full-success'),
                merchantId: testId,
                apiService: fullApi,
                tab: 0,
                onTabChanged: (_) {},
                onBack: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('100% (100/100)'), findsOneWidget);

      // 3. 0/0 -> Chưa phát sinh (0)
      final emptyApi = _buildMockMerchantApiService(
        cache: AdminReadCache(),
        totalRequests: 0,
        successRequests: 0,
        includeNullSuccessRate: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MerchantDetailView(
                key: const ValueKey('merchant-empty-requests'),
                merchantId: testId,
                apiService: emptyApi,
                tab: 0,
                onTabChanged: (_) {},
                onBack: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa phát sinh (0)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MerchantListView: đồng bộ sắp xếp cột MÃ MERCHANT & NGÀY ĐĂNG KÝ với thanh công cụ, đồng bộ Xuất dữ liệu và reset khi bấm Đặt lại',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const testId = '019f4b7a-1ef3-736c-ba4e-077b9ce03b59';
      final listQueries = <Map<String, String>>[];
      final exportQueries = <Map<String, String>>[];

      final client = MockClient((request) async {
        if (request.url.path == '/api/v2/admin/merchants/export') {
          exportQueries.add(request.url.queryParameters);
          return http.Response.bytes(
            [80, 75, 3, 4],
            200,
            headers: {
              'content-type':
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              'content-disposition': 'attachment; filename="merchants-sorted.xlsx"',
            },
          );
        }
        if (request.url.path == '/api/v2/admin/merchants') {
          listQueries.add(request.url.queryParameters);
          final page =
              int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'stats': {
                  'total_merchants': 20,
                  'linked_merchants': 12,
                  'pending_merchants': 4,
                  'unconfigured_merchants': 2,
                  'suspended_merchants': 2,
                },
                'items': [
                  {
                    'id': testId,
                    'merchant_code': 'MER-0012A',
                    'store_name': 'Đối tác Trang $page',
                    'owner_name': 'Nguyễn Minh Quân',
                    'initials': 'DT',
                    'phone': '0901234888',
                    'approval_status': 'APPROVED',
                    'operational_status': 'ACTIVE',
                    'api_status': 'LINKED',
                    'raw_user_status': 'ACTIVE',
                    'created_at': '2026-03-14T10:00:00Z',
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
        }
        return http.Response('Not Found', 404);
      });

      final cache = AdminReadCache();
      final apiService = MerchantApiService(
        client: client,
        token: 'test_token',
        cache: cache,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MerchantScreen(
              apiService: apiService,
              onExportExcel: (_, _) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Mặc định: created_at DESC
      expect(listQueries.length, 1);
      expect(listQueries.last['sort_by'], 'created_at');
      expect(listQueries.last['sort_dir'], 'desc');
      expect(find.text('Sắp xếp: Ngày đăng ký'), findsOneWidget);
      expect(find.text('Giảm dần'), findsOneWidget);

      // Qua trang 2
      await tester.ensureVisible(find.text('2').last);
      await tester.tap(find.text('2').last);
      await tester.pumpAndSettle();
      expect(listQueries.last['page'], '2');

      // Nhấp cột MÃ MERCHANT lần 1 -> merchant_code ASC tại page 1 + đồng bộ toolbar
      final codeHeader = find.byKey(
        const ValueKey('merchant_table_sort_header_merchant_code'),
      );
      await tester.ensureVisible(codeHeader);
      await tester.tap(codeHeader);
      await tester.pumpAndSettle();
      expect(listQueries.last['page'], '1');
      expect(listQueries.last['sort_by'], 'merchant_code');
      expect(listQueries.last['sort_dir'], 'asc');
      expect(find.text('Sắp xếp: Mã Merchant'), findsOneWidget);
      expect(find.text('Tăng dần'), findsOneWidget);

      // Xuất dữ liệu giữ đúng sort_by=merchant_code&sort_dir=asc
      final exportBtn = find.byKey(const ValueKey('merchant_export_excel_button'));
      await tester.ensureVisible(exportBtn);
      await tester.tap(exportBtn);
      await tester.pumpAndSettle();
      expect(exportQueries.length, 1);
      expect(exportQueries.last['sort_by'], 'merchant_code');
      expect(exportQueries.last['sort_dir'], 'asc');

      // Nhấp cột MÃ MERCHANT lần 2 -> đảo sang merchant_code DESC tại page 1
      await tester.ensureVisible(codeHeader);
      await tester.tap(codeHeader);
      await tester.pumpAndSettle();
      expect(listQueries.last['page'], '1');
      expect(listQueries.last['sort_by'], 'merchant_code');
      expect(listQueries.last['sort_dir'], 'desc');
      expect(find.text('Giảm dần'), findsOneWidget);

      // Nhấp nút Đặt lại -> reset sắp xếp về created_at DESC
      cache.invalidatePrefix('merchant:');
      final resetBtn = find.text('Đặt lại');
      await tester.ensureVisible(resetBtn);
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();
      expect(listQueries.last['page'], '1');
      expect(listQueries.last['sort_by'], 'created_at');
      expect(listQueries.last['sort_dir'], 'desc');
      expect(find.text('Sắp xếp: Ngày đăng ký'), findsOneWidget);
      expect(find.text('Giảm dần'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
