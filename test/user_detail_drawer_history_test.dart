import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/theme/app_colors.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';
import 'package:web_admin/features/user/models/user_model.dart';
import 'package:web_admin/features/user/models/user_transaction_model.dart';
import 'package:web_admin/features/user/presentation/widgets/user_detail_drawer.dart';

void main() {
  // 1x1 transparent PNG
  final onePxPng = Uint8List.fromList([
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  testWidgets(
    'UserDetailDrawer hiển thị ảnh KYC, face_match_score, lịch sử quản trị và cập nhật khi refreshTick tăng',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var historyCalls = 0;
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/kyc/front')) {
          return http.Response.bytes(onePxPng, 200);
        }
        if (request.url.path.contains('/kyc/back') ||
            request.url.path.contains('/kyc/face')) {
          return http.Response('Missing', 404);
        }
        if (request.url.path.endsWith('/history')) {
          historyCalls++;
          final items = historyCalls == 1
              ? [
                  {
                    'id': 'hist-1',
                    'action': 'USER_CREATED',
                    'role_in_operation': 'SOURCE',
                    'reason': 'Khởi tạo tài khoản ví mới',
                    'admin': {'id': 'adm-1', 'name': 'Admin Root', 'email': 'root@mio.vn'},
                    'created_at': '2026-11-18T08:00:00Z',
                  },
                ]
              : [
                  {
                    'id': 'hist-2',
                    'action': 'USER_BLOCKED',
                    'role_in_operation': 'SOURCE',
                    'reason': 'Tạm khóa xác minh giao dịch',
                    'old_values': {'status': 'ACTIVE'},
                    'new_values': {'status': 'BLOCKED'},
                    'admin': {'id': 'adm-1', 'name': 'Admin Root', 'email': 'root@mio.vn'},
                    'created_at': '2026-11-18T09:00:00Z',
                  },
                ];
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'items': items,
                'pagination': {
                  'total_items': items.length,
                  'total_pages': 1,
                  'current_page': 1,
                  'limit': 5,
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
            'data': {
              'items': [],
              'pagination': {'total_items': 0, 'total_pages': 1, 'current_page': 1, 'limit': 5},
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final apiService = UserApiService(
        client: mockClient,
        token: 'tok',
        cache: AdminReadCache(),
      );

      final user = UserModel.fromJson({
        'id': 'u-kyc-1',
        'name': 'Trần Kiểm Chứng',
        'phone': '0912345678',
        'email': 'kc@mio.vn',
        'balance': 500000,
        'status': 'ACTIVE',
        'kyc_status': 'APPROVED',
        'kyc': {
          'cccd_number': '079099001234',
          'front_image_url': '/api/v2/admin/user/u-kyc-1/kyc/front',
          'back_image_url': '/api/v2/admin/user/u-kyc-1/kyc/back',
          'face_image_url': '/api/v2/admin/user/u-kyc-1/kyc/face',
          'face_match_score': 96.4,
          'status': 'APPROVED',
        },
        'created_at': '2026-11-10T07:00:00Z',
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserDetailDrawer(
              user: user,
              onClose: () {},
              onDeactivateTap: () {},
              apiService: apiService,
              transactionRefreshTick: 0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('user_kyc_gallery_card')), findsOneWidget);
      expect(find.text('Khớp khuôn mặt: 96.4%'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Không tìm thấy'), findsNWidgets(2));
      expect(find.text('Tạo tài khoản User'), findsOneWidget);
      expect(find.text('Lý do: Khởi tạo tài khoản ví mới'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserDetailDrawer(
              user: user,
              onClose: () {},
              onDeactivateTap: () {},
              apiService: apiService,
              transactionRefreshTick: 1,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(historyCalls, 2);
      expect(find.text('Khóa tài khoản User'), findsOneWidget);
      expect(find.text('Lý do: Tạm khóa xác minh giao dịch'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'UserTransactionModel parse funding_source, postpaid_action, postpaid_leg và typeLabel thuần tiếng Việt',
    () {
      final purchase = UserTransactionModel.fromJson({
        'id': 'tx-pp-1',
        'type': 'PAYMENT',
        'funding_source': 'POSTPAID',
        'postpaid_action': 'PURCHASE',
        'postpaid_leg': null,
        'direction': 'OUT',
        'amount': 100000,
        'balance_before': null,
        'balance_after': null,
        'status': 'SUCCESS',
        'counterparty_name': 'Merchant 0002',
        'counterparty_phone': '0800000001',
        'created_at': '2026-11-16T06:51:00Z',
      });
      expect(purchase.isPostpaid, isTrue);
      expect(purchase.isPostpaidRepay, isFalse);
      expect(purchase.isRefund, isFalse);
      expect(purchase.typeLabel, 'Thanh toán QR');
      expect(purchase.balanceBefore, isNull);
      expect(purchase.balanceAfter, isNull);

      final repay = UserTransactionModel.fromJson({
        'id': 'tx-pp-2',
        'type': 'PAYMENT',
        'funding_source': 'POSTPAID',
        'postpaid_action': 'REPAY_PRINCIPAL',
        'direction': 'OUT',
        'amount': 50000,
        'balance_before': 200000,
        'balance_after': 150000,
        'status': 'SUCCESS',
        'counterparty_name': 'Quỹ Ví trả sau',
        'created_at': '2026-11-16T08:00:00Z',
      });
      expect(repay.isPostpaid, isTrue);
      expect(repay.isPostpaidRepay, isTrue);
      expect(repay.typeLabel, 'Trả nợ');

      final refund = UserTransactionModel.fromJson({
        'id': 'tx-pp-3',
        'type': 'REFUND',
        'funding_source': 'POSTPAID',
        'postpaid_action': 'REFUND',
        'postpaid_leg': 'DEBT_RESTORATION',
        'direction': 'IN',
        'amount': 50000,
        'balance_before': null,
        'balance_after': null,
        'status': 'SUCCESS',
        'counterparty_name': 'Merchant 0002',
        'created_at': '2026-11-16T09:00:00Z',
      });
      expect(refund.isPostpaid, isTrue);
      expect(refund.isRefund, isTrue);
      expect(refund.postpaidLeg, 'DEBT_RESTORATION');
      expect(refund.typeLabel, 'Hoàn tiền');

      final topupFailed = UserTransactionModel.fromJson({
        'id': 'tx-topup-fail',
        'type': 'TOPUP',
        'funding_source': 'BANK',
        'direction': 'IN',
        'amount': 500000,
        'status': 'FAILED',
        'created_at': '2026-11-16T10:00:00Z',
      });
      expect(topupFailed.isPostpaid, isFalse);
      expect(topupFailed.isFailed, isTrue);
      expect(topupFailed.typeLabel, 'Nạp tiền');
    },
  );

  testWidgets(
    'UserDetailDrawer hiển thị tag Ví trả sau, nhãn nghiệp vụ chuẩn và số tiền màu xám không dấu cho giao dịch FAILED',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/transactions')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'items': [
                  {
                    'id': 'tx-pp-buy',
                    'type': 'PAYMENT',
                    'funding_source': 'POSTPAID',
                    'postpaid_action': 'PURCHASE',
                    'postpaid_leg': null,
                    'direction': 'OUT',
                    'amount': 100000,
                    'balance_before': null,
                    'balance_after': null,
                    'status': 'SUCCESS',
                    'counterparty_name': 'Merchant 0002',
                    'counterparty_phone': '0800000001',
                    'created_at': '2026-11-16T06:51:00Z',
                  },
                  {
                    'id': 'tx-pp-repay',
                    'type': 'PAYMENT',
                    'funding_source': 'POSTPAID',
                    'postpaid_action': 'REPAY_PRINCIPAL',
                    'postpaid_leg': null,
                    'direction': 'OUT',
                    'amount': 50000,
                    'balance_before': 200000,
                    'balance_after': 150000,
                    'status': 'SUCCESS',
                    'counterparty_name': 'Quỹ Ví trả sau',
                    'counterparty_phone': '',
                    'created_at': '2026-11-16T08:00:00Z',
                  },
                  {
                    'id': 'tx-pp-refund',
                    'type': 'REFUND',
                    'funding_source': 'POSTPAID',
                    'postpaid_action': 'REFUND',
                    'postpaid_leg': 'DEBT_RESTORATION',
                    'direction': 'IN',
                    'amount': 40000,
                    'balance_before': null,
                    'balance_after': null,
                    'status': 'SUCCESS',
                    'counterparty_name': 'Merchant 0002',
                    'counterparty_phone': '0800000001',
                    'created_at': '2026-11-16T09:00:00Z',
                  },
                  {
                    'id': 'tx-topup-fail',
                    'type': 'TOPUP',
                    'funding_source': 'BANK',
                    'direction': 'IN',
                    'amount': 500000,
                    'status': 'FAILED',
                    'bank_name': 'Vietcombank',
                    'created_at': '2026-11-16T10:00:00Z',
                  },
                  {
                    'id': 'tx-pay-fail',
                    'type': 'PAYMENT',
                    'funding_source': 'MAIN_WALLET',
                    'direction': 'OUT',
                    'amount': 120000,
                    'status': 'FAILED',
                    'counterparty_name': 'Merchant 0002',
                    'created_at': '2026-11-16T11:00:00Z',
                  },
                ],
                'pagination': {
                  'total_items': 5,
                  'total_pages': 1,
                  'current_page': 1,
                  'limit': 5,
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
            'data': {
              'items': [],
              'pagination': {'total_items': 0, 'total_pages': 1, 'current_page': 1, 'limit': 5},
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final apiService = UserApiService(
        client: mockClient,
        token: 'tok',
        cache: AdminReadCache(),
      );

      final user = UserModel.fromJson({
        'id': 'u-pp-1',
        'name': 'Dương Gian',
        'phone': '0332330072',
        'email': 'dg@mio.vn',
        'balance': 200000,
        'status': 'ACTIVE',
        'kyc_status': 'APPROVED',
        'created_at': '2026-11-10T07:00:00Z',
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserDetailDrawer(
              user: user,
              onClose: () {},
              onDeactivateTap: () {},
              apiService: apiService,
              transactionRefreshTick: 0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 3 giao dịch Ví trả sau đều gắn tag 'Ví trả sau', 2 giao dịch thường không gắn
      expect(find.text('Ví trả sau'), findsNWidgets(3));
      expect(find.text('Thanh toán QR'), findsNWidgets(2));
      expect(find.text('Trả nợ'), findsOneWidget);
      expect(find.text('Hoàn tiền'), findsOneWidget);
      expect(find.text('Nạp tiền'), findsOneWidget);
      expect(find.text('Quỹ Ví trả sau'), findsOneWidget);
      expect(find.textContaining('SYSTEM_POSTPAID_WALLET'), findsNothing);

      // Giao dịch SUCCESS giữ dấu +/-
      expect(find.text('-100.000 đ'), findsOneWidget);
      expect(find.text('-50.000 đ'), findsOneWidget);
      expect(find.text('+40.000 đ'), findsOneWidget);

      // Giao dịch FAILED hiển thị không dấu và bằng màu xám trung tính
      final topupFailText = tester.widget<Text>(find.text('500.000 đ'));
      final payFailText = tester.widget<Text>(find.text('120.000 đ'));
      expect(find.text('+500.000 đ'), findsNothing);
      expect(find.text('-120.000 đ'), findsNothing);
      expect(topupFailText.style?.color, AppColors.textMuted);
      expect(payFailText.style?.color, AppColors.textMuted);
      expect(tester.takeException(), isNull);
    },
  );
}
