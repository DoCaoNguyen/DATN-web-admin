import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/features/merchant/data/merchant_api_service.dart';
import 'package:web_admin/features/merchant/presentation/merchant_list_view.dart';
import 'package:web_admin/features/merchant/presentation/widgets/create_merchant_dialog.dart';

void main() {
  const newMerchantId = '01950000-0000-7000-8000-000000000999';

  test(
    'MerchantApiService.createMerchant sends allowlisted POST payload, parses HTTP 201, and invalidates list cache',
    () async {
      var listFetches = 0;
      Map<String, dynamic>? capturedBody;

      final api = MerchantApiService(
        token: 'admin-jwt',
        client: MockClient((req) async {
          if (req.method == 'GET' && req.url.path.endsWith('/admin/merchants')) {
            listFetches++;
            return http.Response(
              jsonEncode({
                'data': {
                  'stats': {
                    'total_merchants': listFetches,
                    'linked_merchants': 0,
                    'pending_merchants': 0,
                    'unconfigured_merchants': listFetches,
                    'suspended_merchants': 0,
                  },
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
          }

          if (req.method == 'POST' && req.url.path.endsWith('/admin/merchants')) {
            capturedBody = jsonDecode(req.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'id': newMerchantId,
                  'merchant_code': 'MER-00999',
                  'full_name': 'Công ty TNHH Sao Khuê',
                  'phone': '0912345678',
                  'email': 'contact@saokhue.vn',
                  'tax_code': '0101234567',
                  'address': 'Số 10 Trần Hưng Đạo, Hà Nội',
                  'call_back_url': 'https://saokhue.vn/webhook',
                  'status': 'ACTIVE',
                  'password_initialized': false,
                  'must_change_password': true,
                  'email_sent': true,
                  'api_status': 'PENDING_KEY',
                  'credentials_status': 'UNCONFIGURED',
                  'credentials_revoked': false,
                  'credentials_revision': 0,
                  'created_at': '2026-11-15T06:00:00.000Z',
                },
              }),
              201,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          return http.Response('{}', 404);
        }),
      );

      // Warm cache
      await api.getMerchants();
      await api.getMerchants();
      expect(listFetches, 1);

      final result = await api.createMerchant(
        fullName: '  Công ty TNHH Sao Khuê ',
        taxCode: ' 0101234567 ',
        phone: '0912345678',
        email: ' contact@saokhue.vn ',
        callBackUrl: ' https://saokhue.vn/webhook ',
        address: ' Số 10 Trần Hưng Đạo, Hà Nội ',
        reason: ' Tạo mới đối tác theo hợp đồng ',
      );

      expect(capturedBody, isNotNull);
      expect(capturedBody!.keys.toSet(), {
        'full_name',
        'tax_code',
        'phone',
        'email',
        'call_back_url',
        'address',
        'reason',
      });
      expect(capturedBody!.containsKey('password'), isFalse);
      expect(capturedBody!.containsKey('api_key'), isFalse);
      expect(capturedBody!.containsKey('secret_key'), isFalse);
      expect(capturedBody!.containsKey('balance'), isFalse);

      expect(result.id, newMerchantId);
      expect(result.status, 'ACTIVE');
      expect(result.passwordInitialized, isFalse);
      expect(result.mustChangePassword, isTrue);
      expect(result.emailSent, isTrue);
      expect(result.apiStatus, 'PENDING_KEY');
      expect(result.credentialsStatus, 'UNCONFIGURED');
      expect(result.credentialsRevoked, isFalse);
      expect(result.credentialsRevision, 0);

      // Cache must be invalidated so next getMerchants() fetches fresh data
      await api.getMerchants();
      expect(listFetches, 2);
    },
  );

  testWidgets(
    'CreateMerchantDialog validates fields, prevents duplicate submit while loading, and preserves form data on HTTP 409',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var callCount = 0;
      Completer<MerchantCreateResult>? pendingCompleter;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CreateMerchantDialog(
              onCreate: ({
                required String fullName,
                required String taxCode,
                required String phone,
                required String email,
                String? callBackUrl,
                String? address,
                required String reason,
              }) {
                callCount++;
                return pendingCompleter!.future;
              },
            ),
          ),
        ),
      );

      // Ensure no forbidden fields exist in dialog UI
      expect(find.text('Mật khẩu *'), findsNothing);
      expect(find.text('API Key *'), findsNothing);
      expect(find.text('Secret Key *'), findsNothing);
      expect(find.text('Số dư *'), findsNothing);
      expect(find.byType(TextFormField), findsNWidgets(7));

      // Empty submit triggers validation errors and does not call API
      await tester.tap(find.byKey(const Key('create_merchant_submit_button')));
      await tester.pump();
      expect(callCount, 0);
      expect(find.text('Tên Merchant cần từ 2 đến 50 ký tự.'), findsOneWidget);
      expect(
        find.text('Mã số thuế không hợp lệ (10 chữ số hoặc 10 số-3 số).'),
        findsOneWidget,
      );

      // Fill valid fields
      await tester.enterText(
        find.byKey(const Key('create_merchant_full_name')),
        'Công ty Cổ phần Á Châu',
      );
      await tester.enterText(
        find.byKey(const Key('create_merchant_tax_code')),
        '0312345678',
      );
      await tester.enterText(
        find.byKey(const Key('create_merchant_phone')),
        '0988776655',
      );
      await tester.enterText(
        find.byKey(const Key('create_merchant_email')),
        'contact@achau.vn',
      );
      await tester.enterText(
        find.byKey(const Key('create_merchant_callback_url')),
        'https://achau.vn/webhook',
      );
      await tester.enterText(
        find.byKey(const Key('create_merchant_address')),
        'Quận 3, TP.HCM',
      );
      await tester.enterText(
        find.byKey(const Key('create_merchant_reason')),
        'Khởi tạo đối tác mới trên hệ thống',
      );

      // Submit and keep pending to verify loading state and duplicate submit prevention
      pendingCompleter = Completer<MerchantCreateResult>();
      await tester.tap(find.byKey(const Key('create_merchant_submit_button')));
      await tester.pump();

      expect(callCount, 1);
      expect(find.text('Đang tạo...'), findsOneWidget);

      // Tapping again while loading does not trigger a second call
      await tester.tap(find.byKey(const Key('create_merchant_submit_button')));
      await tester.pump();
      expect(callCount, 1);

      // Simulate HTTP 409 Conflict
      pendingCompleter.completeError(
        const MerchantApiException(
          'Số điện thoại đã được đăng ký bởi tài khoản khác',
          statusCode: 409,
        ),
      );
      await tester.pumpAndSettle();

      // Error message is displayed and form inputs are preserved
      expect(find.byKey(const Key('create_merchant_error_box')), findsOneWidget);
      expect(
        find.text('Số điện thoại đã được đăng ký bởi tài khoản khác'),
        findsOneWidget,
      );
      expect(find.text('Công ty Cổ phần Á Châu'), findsOneWidget);
      expect(find.text('0312345678'), findsOneWidget);
      expect(find.text('contact@achau.vn'), findsOneWidget);
    },
  );

  testWidgets(
    'MerchantListView opens CreateMerchantDialog, refreshes list/KPIs, and navigates to created Merchant Detail',
    (tester) async {
      tester.view.physicalSize = const Size(1600, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var listCalls = 0;
      String? openedMerchantId;
      int? openedTab;

      final api = MerchantApiService(
        token: 'admin-jwt',
        client: MockClient((req) async {
          if (req.method == 'GET' && req.url.path.endsWith('/admin/merchants')) {
            listCalls++;
            return http.Response(
              jsonEncode({
                'data': {
                  'stats': {
                    'total_merchants': listCalls == 1 ? 1 : 2,
                    'linked_merchants': 1,
                    'pending_merchants': 0,
                    'unconfigured_merchants': listCalls == 1 ? 0 : 1,
                    'suspended_merchants': 0,
                  },
                  'items': [
                    if (listCalls > 1)
                      {
                        'id': newMerchantId,
                        'merchant_code': 'MER-00999',
                        'store_name': 'Đối tác Mới Tạo',
                        'owner_name': 'Đối tác Mới Tạo',
                        'initials': 'ĐT',
                        'tax_code': '0109876543',
                        'phone': '0911223344',
                        'email': 'new@merchant.vn',
                        'balance': '0',
                        'approval_status': 'APPROVED',
                        'operational_status': 'ACTIVE',
                        'api_status': 'PENDING_KEY',
                        'raw_user_status': 'ACTIVE',
                        'has_api_key': false,
                        'has_secret_key': false,
                        'has_callback_url': false,
                        'created_at': '2026-11-15T06:00:00.000Z',
                      },
                  ],
                  'pagination': {
                    'total_items': listCalls == 1 ? 0 : 1,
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

          if (req.method == 'POST' && req.url.path.endsWith('/admin/merchants')) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'id': newMerchantId,
                  'merchant_code': 'MER-00999',
                  'full_name': 'Đối tác Mới Tạo',
                  'phone': '0911223344',
                  'email': 'new@merchant.vn',
                  'tax_code': '0109876543',
                  'status': 'ACTIVE',
                  'password_initialized': false,
                  'must_change_password': true,
                  'email_sent': true,
                  'api_status': 'PENDING_KEY',
                  'credentials_status': 'UNCONFIGURED',
                  'credentials_revoked': false,
                  'credentials_revision': 0,
                  'created_at': '2026-11-15T06:00:00.000Z',
                },
              }),
              201,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          return http.Response('{}', 404);
        }),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MerchantListView(
                apiService: api,
                onOpenDetail: (_) {},
                onOpenMerchantDetail: (id, tab) {
                  openedMerchantId = id;
                  openedTab = tab;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(listCalls, 1);

      // Tap "Thêm Merchant Mới"
      await tester.tap(find.text('Thêm Merchant Mới'));
      await tester.pumpAndSettle();
      expect(find.text('Thêm mới đối tác Merchant'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('create_merchant_full_name')),
        'Đối tác Mới Tạo',
      );
      await tester.enterText(
        find.byKey(const Key('create_merchant_tax_code')),
        '0109876543',
      );
      await tester.enterText(
        find.byKey(const Key('create_merchant_phone')),
        '0911223344',
      );
      await tester.enterText(
        find.byKey(const Key('create_merchant_email')),
        'new@merchant.vn',
      );
      await tester.enterText(
        find.byKey(const Key('create_merchant_reason')),
        'Tạo mới đối tác kiểm thử E2E UI',
      );

      await tester.tap(find.byKey(const Key('create_merchant_submit_button')));
      await tester.pumpAndSettle();

      expect(listCalls, 2);
      expect(openedMerchantId, newMerchantId);
      expect(openedTab, 0);
    },
  );
}
