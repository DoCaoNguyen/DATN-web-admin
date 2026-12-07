import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/theme/app_colors.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/transaction/models/transaction_model.dart';
import 'package:web_admin/features/transaction/presentation/transaction_detail_screen.dart';
import 'package:web_admin/features/transaction/presentation/widgets/reverse_transaction_dialog.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  Map<String, dynamic> buildPostpaidPaymentTx({
    num refundedAmount = 0,
    num remainingRefundable = 300000,
    bool reversed = false,
    String? ineligibleReason,
  }) {
    return {
      'id': 'TX-PP-1001',
      'transaction_type': 'PAYMENT',
      'status': 'SUCCESS',
      'amount': 300000,
      'fee': 0,
      'merchant_fee': 3000,
      'net_amount': 297000,
      'description': 'Thanh toán QR bằng Ví trả sau',
      'created_at': '2026-11-18T08:00:00.000Z',
      'payer': {
        'id': '00000000-0000-7000-8000-000000000002',
        'full_name': 'SYSTEM_POSTPAID_WALLET',
        'phone': 'SYS_BNPL_1',
        'balance_before': 10000000,
        'balance_after': 9700000,
      },
      'merchant': {
        'id': 'merchant-1',
        'full_name': 'Highlands Coffee',
        'phone': '0988000888',
        'balance_before': 500000,
        'balance_after': 797000,
      },
      'is_balance_consistent': true,
      'reversal_eligibility': {
        'eligible': !reversed && remainingRefundable > 0,
        'code': reversed ? 'TRANSACTION_ALREADY_REVERSED' : null,
        'reason': reversed
            ? (ineligibleReason ?? 'Giao dịch này đã được hoàn tiền trước đó')
            : null,
        'funding_source': 'POSTPAID',
        'refund_amount': remainingRefundable,
      },
      'postpaid_refund': {
        'is_postpaid_payment': true,
        'buyer_user_id': 'buyer-1',
        'buyer_name': 'Nguyễn Minh An',
        'buyer_phone': '0911000111',
        'original_amount': 300000,
        'refunded_amount': refundedAmount,
        'remaining_refundable': remainingRefundable,
        'refund_count': refundedAmount > 0 ? 1 : 0,
        'eligible': !reversed && remainingRefundable > 0,
        'code': reversed ? 'TRANSACTION_ALREADY_REVERSED' : null,
        'reason': reversed ? ineligibleReason : null,
      },
    };
  }

  testWidgets(
    'BANK PAYMENT hiển thị nguồn ngân hàng và hoàn 100% về Ví chính Mio qua hộp thoại thống nhất',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final bankTx = TransactionModel.fromJson({
        'id': 'TX-BANK-1001',
        'transaction_type': 'PAYMENT',
        'status': 'SUCCESS',
        'amount': 400000,
        'fee': 0,
        'merchant_fee': 4000,
        'net_amount': 396000,
        'description': 'Thanh toán QR bằng Ngân hàng liên kết',
        'created_at': '2026-11-18T08:00:00.000Z',
        'payer': {
          'id': 'buyer-bank',
          'full_name': 'Lê Bảo Bình',
          'phone': '0912000111',
        },
        'merchant': {
          'id': 'merchant-1',
          'full_name': 'Phúc Long',
          'phone': '0988000888',
        },
        'bank': {
          'bank_name': 'Vietcombank',
          'bank_code': 'VCB',
          'account_number': '1234567890',
        },
        'reversal_eligibility': {
          'eligible': true,
          'code': null,
          'reason': null,
          'funding_source': 'BANK',
          'refund_amount': 400000,
        },
      });

      final api = TransactionApiService(
        cache: AdminReadCache(),
        token: 'adm-tok',
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReverseTransactionDialog(
              transaction: bankTx,
              apiService: api,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Ngân hàng liên kết (Hoàn về Ví chính Mio)'),
        findsOneWidget,
      );
      expect(find.text('Cộng trực tiếp vào Ví chính Mio'), findsOneWidget);
      expect(find.text('Lê Bảo Bình (0912000111)'), findsOneWidget);
      expect(find.text('400.000 đ'), findsOneWidget);
    },
  );

  testWidgets(
    'TransactionDetailScreen hợp nhất hoàn tiền Ví trả sau dùng chung 1 nút Hoàn tiền giao dịch, giữ thẻ chỉ đọc, gửi POST /reverse kèm admin_password & Idempotency-Key',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int postAttempt = 0;
      final seenIdemKeys = <String>[];
      int mutationCount = 0;
      bool hasRefunded = false;
      Map<String, dynamic>? lastBody;

      final api = TransactionApiService(
        cache: AdminReadCache(),
        token: 'adm-tok',
        client: MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path.endsWith('/api/v2/admin/transactions/TX-PP-1001')) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': buildPostpaidPaymentTx(
                  refundedAmount: hasRefunded ? 300000 : 100000,
                  remainingRefundable: hasRefunded ? 0 : 200000,
                  reversed: hasRefunded,
                  ineligibleReason:
                      hasRefunded ? 'Giao dịch này đã được hoàn tiền trước đó' : null,
                ),
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          if (request.method == 'POST' &&
              request.url.path.endsWith('/api/v2/admin/transactions/TX-PP-1001/reverse')) {
            postAttempt++;
            seenIdemKeys.add(request.headers['Idempotency-Key'] ?? '');
            lastBody = jsonDecode(request.body) as Map<String, dynamic>;
            if (postAttempt == 1) {
              throw http.ClientException('Network interrupted');
            }
            if (postAttempt == 2) {
              return http.Response(
                jsonEncode({
                  'status': 'error',
                  'code': 422,
                  'message': 'Ví Merchant hiện không đủ số dư để thực hiện hoàn tiền 100% giá trị giao dịch',
                }),
                422,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }
            hasRefunded = true;
            return http.Response(
              jsonEncode({
                'status': 'success',
                'code': 200,
                'data': {
                  'transaction_id': 'TX-PP-REV-OK',
                  'original_transaction_id': 'TX-PP-1001',
                  'original_funding_source': 'POSTPAID',
                  'status': 'SUCCESS',
                  'amount': 200000,
                  'fee': 0,
                  'reason': 'Merchant đồng ý hoàn trả đơn hàng',
                  'debited_user_id': 'merchant-1',
                  'debited_user_name': 'Highlands Coffee',
                  'debited_balance_before': 500000,
                  'debited_balance_after': 300000,
                  'refunded_user_id': 'buyer-1',
                  'refunded_user_name': 'Nguyễn Minh An',
                  'credited_to_postpaid': 200000,
                  'credited_to_main_wallet': 0,
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          return http.Response('Not Found', 404);
        }),
      );

      final initialTx = TransactionModel.fromJson(
        buildPostpaidPaymentTx(refundedAmount: 100000, remainingRefundable: 200000),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionDetailScreen(
              transaction: initialTx,
              apiService: api,
              onBack: () {},
              onTransactionMutated: () => mutationCount++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Thẻ thông tin Ví trả sau chỉ đọc được giữ nguyên, không còn nút hoàn tiền trùng lặp
      expect(
        find.byKey(const ValueKey('postpaid_refund_status_card')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('postpaid_refund_action_button')), findsNothing);
      expect(find.byKey(const ValueKey('postpaid_refund_card_button')), findsNothing);

      // Hero banner có tag Ví trả sau, phương thức giao dịch đúng ngữ cảnh và khối Ví nguồn tách bạch Chủ Ví trả sau + Quỹ chi hộ
      expect(find.byKey(const ValueKey('tx_detail_postpaid_tag')), findsOneWidget);
      expect(find.text('Thanh toán QR · Ví trả sau'), findsOneWidget);
      expect(find.byKey(const ValueKey('postpaid_source_panel_block')), findsOneWidget);
      expect(find.byKey(const ValueKey('postpaid_accounting_pool_box')), findsOneWidget);
      expect(find.text('Nguyễn Minh An'), findsOneWidget);
      expect(find.text('0911000111'), findsOneWidget);
      expect(find.text('buyer-1'), findsOneWidget);
      expect(find.text('SYSTEM_POSTPAID_WALLET'), findsOneWidget);
      expect(find.text('SYS_BNPL_1'), findsOneWidget);
      expect(find.text('10.000.000 đ'), findsOneWidget);
      expect(find.text('9.700.000 đ'), findsOneWidget);

      // Duy nhất 1 nút Hoàn tiền giao dịch thống nhất
      final actionBtn = find.byKey(const ValueKey('reverse_tx_action_button'));
      expect(actionBtn, findsOneWidget);
      expect(tester.widget<OutlinedButton>(actionBtn).onPressed, isNotNull);

      await tester.tap(actionBtn);
      await tester.pumpAndSettle();

      // Dialog thống nhất hiển thị đúng người mua thực (Nguyễn Minh An) và 100% remaining_refundable (200.000 đ)
      expect(
        find.descendant(
          of: find.byType(ReverseTransactionDialog),
          matching: find.text('Ví trả sau'),
        ),
        findsOneWidget,
      );
      expect(find.text('Ví trả sau (BNPL)'), findsNothing);
      expect(find.text('Nguyễn Minh An (0911000111)'), findsOneWidget);
      expect(find.text('200.000 đ'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('reverse_reason_field')),
        'Merchant đồng ý hoàn trả đơn hàng',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reverse_password_field')),
        'AdminPass@123!',
      );

      // Lần 1: Lỗi mạng (statusCode == 0) -> giữ nguyên Idempotency-Key
      await tester.tap(find.byKey(const ValueKey('reverse_submit_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('mã chống trùng lặp'), findsOneWidget);
      expect(find.text('Thử lại hoàn tiền'), findsOneWidget);

      // Lần 2: Retry -> dùng lại key cũ, server trả 422 -> cấp key mới cho lần tiếp theo
      await tester.tap(find.byKey(const ValueKey('reverse_submit_button')));
      await tester.pumpAndSettle();
      expect(seenIdemKeys.length, 2);
      expect(seenIdemKeys[1], equals(seenIdemKeys[0]));
      expect(find.textContaining('Ví Merchant hiện không đủ số dư'), findsOneWidget);

      // Lần 3: Submit sau 422 -> sinh key MỚI, gửi qua /reverse và thành công
      await tester.tap(find.byKey(const ValueKey('reverse_submit_button')));
      await tester.pumpAndSettle();
      expect(seenIdemKeys.length, 3);
      expect(seenIdemKeys[2], isNot(equals(seenIdemKeys[1])));
      expect(lastBody?['admin_password'], 'AdminPass@123!');
      expect(mutationCount, 1);

      // Reload đã khóa nút hoàn tiền thống nhất
      final updatedBtn = tester.widget<OutlinedButton>(actionBtn);
      expect(updatedBtn.onPressed, isNull);
    },
  );

  testWidgets(
    'TransactionDetailScreen hiển thị số tiền màu xám trung tính không dấu +/- cho giao dịch FAILED',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final failedTx = TransactionModel.fromJson({
        'id': 'TX-FAIL-001',
        'transaction_type': 'TOPUP',
        'status': 'FAILED',
        'amount': 500000,
        'fee': 0,
        'funding_source': 'BANK',
        'description': 'Nạp tiền lỗi từ ngân hàng',
        'created_at': '2026-11-18T09:00:00.000Z',
        'user': {
          'id': 'u-fail',
          'full_name': 'Phan Văn Thống',
          'phone': '0855313436',
        },
      });

      final api = TransactionApiService(
        cache: AdminReadCache(),
        token: 'adm-tok',
        client: MockClient((_) async => http.Response('Not Found', 404)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionDetailScreen(
              transaction: failedTx,
              apiService: api,
              onBack: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final heroAmountFinder = find.byKey(const ValueKey('tx_detail_hero_amount'));
      expect(heroAmountFinder, findsOneWidget);
      final heroAmountText = tester.widget<Text>(heroAmountFinder);
      expect(heroAmountText.data, '500.000 đ');
      expect(heroAmountText.style?.color, AppColors.textMuted);
    },
  );

  testWidgets(
    'TransactionDetailScreen tách bạch Khách hàng được hoàn giảm nợ và Ví hạch toán đích cho REFUND DEBT_RESTORATION',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final refundDebtTx = TransactionModel.fromJson({
        'id': 'TX-PP-REFUND-DEBT-1',
        'transaction_type': 'REFUND',
        'status': 'SUCCESS',
        'amount': 100000,
        'fee': 0,
        'merchant_fee': 0,
        'net_amount': 100000,
        'funding_source': 'POSTPAID',
        'postpaid_action': 'REFUND',
        'postpaid_leg': 'DEBT_RESTORATION',
        'fee_rate_snapshot': {
          'operation_type': 'REVERSAL',
          'original_funding_source': 'POSTPAID',
          'postpaid_leg': 'DEBT_RESTORATION',
        },
        'description': 'Hoàn tiền thanh toán QR Ví trả sau',
        'created_at': '2026-11-18T10:00:00.000Z',
        'sender': {
          'id': 'merchant-2',
          'full_name': 'Merchant 0002',
          'phone': '0800000001',
          'balance_before': 1099400,
          'balance_after': 999400,
        },
        'receiver': {
          'id': '00000000-0000-7000-8000-000000000002',
          'full_name': 'SYSTEM_POSTPAID_WALLET',
          'phone': 'SYS_BNPL_1',
          'balance_before': 99999780000,
          'balance_after': 99999880000,
        },
        'postpaid_buyer': {
          'id': 'buyer-duong-gian',
          'full_name': 'Dương Gian',
          'phone': '0332330072',
        },
        'is_balance_consistent': true,
      });

      final api = TransactionApiService(
        cache: AdminReadCache(),
        token: 'adm-tok',
        client: MockClient((_) async => http.Response('Not Found', 404)),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionDetailScreen(
              transaction: refundDebtTx,
              apiService: api,
              onBack: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bên hoàn tiền (Merchant)'), findsOneWidget);
      expect(find.text('Merchant 0002'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('postpaid_dest_panel_block')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('postpaid_dest_accounting_pool_box')),
        findsOneWidget,
      );
      expect(find.text('Khách hàng được hoàn giảm nợ'), findsOneWidget);
      expect(find.text('Hoàn giảm nợ Ví trả sau'), findsOneWidget);
      expect(find.text('Dương Gian'), findsOneWidget);
      expect(find.text('0332330072'), findsOneWidget);
      expect(find.text('buyer-duong-gian'), findsOneWidget);
      expect(find.text('Ví hạch toán đích (Quỹ nhận hoàn nợ)'), findsOneWidget);
      expect(find.text('SYSTEM_POSTPAID_WALLET'), findsOneWidget);
      expect(find.text('SYS_BNPL_1'), findsOneWidget);
      expect(find.text('99.999.780.000 đ'), findsOneWidget);
      expect(find.text('99.999.880.000 đ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
