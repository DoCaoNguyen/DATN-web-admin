import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/transaction/models/transaction_model.dart';
import 'package:web_admin/features/transaction/presentation/transaction_detail_screen.dart';
import 'package:web_admin/features/transaction/presentation/widgets/tx_data_table.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';
import 'package:web_admin/features/user/models/user_model.dart';
import 'package:web_admin/features/user/models/user_transaction_model.dart';
import 'package:web_admin/features/user/presentation/widgets/user_detail_drawer.dart';

void main() {
  group('3.1 Models - parse merchant_fee, net_amount và fee_rate_snapshot', () {
    test('TransactionModel.fromJson hỗ trợ list, detail, net_amount null và cả 2 mô hình snapshot', () {
      final paymentTx = TransactionModel.fromJson({
        'id': '100024888395',
        'transaction_type': 'PAYMENT',
        'status': 'SUCCESS',
        'amount': 500000,
        'fee': 0,
        'merchant_fee': 6000,
        'net_amount': 494000,
        'fee_rate_snapshot': {
          'pricing_model': 'MERCHANT_INVOICE_BOUNDARY_V1',
          'selected_rate_bps': 120,
          'rate_percent': 1.5,
          'raw_fee': 6000,
          'boundary_floor': 3000,
          'min_fee': 200,
          'max_fee': null,
        },
        'created_at': '2026-11-13T09:03:00Z',
      });

      expect(paymentTx.merchantFee, 6000);
      expect(paymentTx.effectiveNetAmount, 494000);
      expect(paymentTx.feeRateLabel, '1,2% (Min 200 đ, Max Không giới hạn)');

      // Boundary floor case (250.000 đ -> 1.2% áp dụng sàn ranh giới 3.000 đ)
      final boundaryTx = TransactionModel.fromJson({
        'id': 'TX-BOUNDARY',
        'transaction_type': 'PAYMENT',
        'status': 'SUCCESS',
        'amount': 250000,
        'fee': 0,
        'merchant_fee': 3000,
        'fee_rate_snapshot': {
          'pricing_model': 'MERCHANT_INVOICE_BOUNDARY_V1',
          'selected_rate_bps': 120,
          'raw_fee': 2500,
          'boundary_floor': 3000,
          'min_fee': 200,
          'max_fee': null,
        },
        'created_at': '2026-11-13T09:03:00Z',
      });
      expect(boundaryTx.effectiveNetAmount, 247000);
      expect(
        boundaryTx.feeRateLabel,
        '1,2% · Sàn ranh giới 3.000 đ (Min 200 đ, Max Không giới hạn)',
      );

      // Legacy tier_breakdown snapshot & net_amount = null
      final legacyTx = TransactionModel.fromJson({
        'id': '100024888396',
        'transaction_type': 'TRANSFER',
        'status': 'SUCCESS',
        'amount': 100000,
        'fee': 0,
        'merchant_fee': 1000,
        'net_amount': null,
        'fee_rate_snapshot': {
          'fee_type': 'QR_FEE',
          'rate_percent': 1,
          'min_fee': 200,
          'max_fee': null,
          'tier_breakdown': [
            {'from_amount': 0, 'to_amount': 50000000, 'rate_percent': 1, 'slice_amount': 100000},
          ],
        },
        'created_at': '2026-11-13T09:10:44Z',
      });
      expect(legacyTx.effectiveNetAmount, 99000);
      expect(legacyTx.feeRateLabel, '1% (Min 200 đ, Max Không giới hạn)');

      // WITHDRAW with fee > 0 and net_amount = null => net_amount = amount
      final withdrawTx = TransactionModel.fromJson({
        'id': 'TX-WD-1',
        'transaction_type': 'WITHDRAW',
        'status': 'SUCCESS',
        'amount': 500000,
        'fee': 2500,
        'merchant_fee': 0,
        'net_amount': null,
        'created_at': '2026-11-13T10:00:00Z',
      });
      expect(withdrawTx.effectiveNetAmount, 500000);
      expect(withdrawTx.totalDeduction, 502500);
    });

    test('UserTransactionModel.fromJson parse đúng merchant_fee và net_amount chiều IN/OUT', () {
      final inWithFee = UserTransactionModel.fromJson({
        'id': '100024888395',
        'type': 'PAYMENT',
        'direction': 'IN',
        'amount': 178000,
        'fee': 0,
        'merchant_fee': 1780,
        'net_amount': 176220,
        'status': 'SUCCESS',
        'created_at': '2026-11-13T09:03:00Z',
      });
      expect(inWithFee.hasMerchantFee, isTrue);
      expect(inWithFee.merchantFee, 1780);
      expect(inWithFee.effectiveNetAmount, 176220);

      final inNullNet = UserTransactionModel.fromJson({
        'id': '100024888396',
        'type': 'TRANSFER',
        'direction': 'IN',
        'amount': 100000,
        'fee': 0,
        'merchant_fee': 1000,
        'status': 'SUCCESS',
        'created_at': '2026-11-13T09:10:44Z',
      });
      expect(inNullNet.effectiveNetAmount, 99000);

      final outWithFee = UserTransactionModel.fromJson({
        'id': 'TX-OUT-1',
        'type': 'WITHDRAW',
        'direction': 'OUT',
        'amount': 200000,
        'fee': 1500,
        'merchant_fee': 0,
        'status': 'SUCCESS',
        'created_at': '2026-11-13T10:00:00Z',
      });
      expect(outWithFee.hasMerchantFee, isFalse);
      expect(outWithFee.effectiveNetAmount, 200000);
    });
  });

  group('3.2 TxDataTable - cột Phí / Chiết khấu', () {
    testWidgets('Hiển thị đủ 4 tổ hợp phí trên viewport 1440px và màn hẹp không overflow', (tester) async {
      final txs = [
        TransactionModel.fromJson({
          'id': 'TX-ZERO',
          'transaction_type': 'TOPUP',
          'status': 'SUCCESS',
          'amount': 100000,
          'fee': 0,
          'merchant_fee': 0,
          'created_at': '2026-11-13T08:00:00Z',
        }),
        TransactionModel.fromJson({
          'id': 'TX-USER-FEE',
          'transaction_type': 'WITHDRAW',
          'status': 'SUCCESS',
          'amount': 200000,
          'fee': 2000,
          'merchant_fee': 0,
          'created_at': '2026-11-13T08:30:00Z',
        }),
        TransactionModel.fromJson({
          'id': 'TX-MERCHANT-FEE',
          'transaction_type': 'PAYMENT',
          'status': 'SUCCESS',
          'amount': 178000,
          'fee': 0,
          'merchant_fee': 1780,
          'net_amount': 176220,
          'created_at': '2026-11-13T09:03:00Z',
        }),
        TransactionModel.fromJson({
          'id': 'TX-DUAL-FEE',
          'transaction_type': 'TRANSFER',
          'status': 'SUCCESS',
          'amount': 300000,
          'fee': 2000,
          'merchant_fee': 3000,
          'net_amount': 297000,
          'created_at': '2026-11-13T09:10:00Z',
        }),
      ];

      for (final size in [const Size(1440, 900), const Size(900, 800)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: TxDataTable(
                  transactions: txs,
                  onTransactionSelected: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('PHÍ / CHIẾT KHẤU'), findsOneWidget);
        expect(find.text('0 ₫'), findsOneWidget);
        expect(find.text('2.000 ₫'), findsOneWidget);
        expect(find.text('Phí GD'), findsOneWidget);
        expect(find.text('1.780 ₫'), findsOneWidget);
        expect(find.text('Phí sàn'), findsOneWidget);
        expect(find.text('GD: 2.000 ₫'), findsOneWidget);
        expect(find.text('Sàn: 3.000 ₫'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('3.3 TransactionDetailScreen - bóc tách 4 loại giao dịch', () {
    Future<void> pumpDetail(WidgetTester tester, Map<String, dynamic> rawJson) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = TransactionApiService(
        client: MockClient((_) async => http.Response(jsonEncode({'data': rawJson}), 200)),
        token: 'mock',
      );
      final tx = TransactionModel.fromJson(rawJson);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: TransactionDetailScreen(
                key: ValueKey(tx.id),
                transaction: tx,
                onBack: () {},
                apiService: api,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Hiển thị đúng PAYMENT có phí sàn từ snapshot mới', (tester) async {
      await pumpDetail(tester, {
        'id': '100024888395',
        'transaction_type': 'PAYMENT',
        'status': 'SUCCESS',
        'amount': 500000,
        'fee': 0,
        'merchant_fee': 6000,
        'net_amount': 494000,
        'fee_rate_snapshot': {
          'pricing_model': 'MERCHANT_INVOICE_BOUNDARY_V1',
          'selected_rate_bps': 120,
          'rate_percent': 1.5,
          'raw_fee': 6000,
          'boundary_floor': 3000,
          'min_fee': 200,
          'max_fee': null,
        },
        'is_balance_consistent': true,
        'payer': {
          'id': 'u1',
          'full_name': 'Khách A',
          'phone': '0901000001',
          'balance_before': 1000000,
          'balance_after': 500000,
        },
        'merchant': {
          'id': 'm1',
          'full_name': 'Merchant A',
          'phone': '0902000002',
          'balance_before': 100000,
          'balance_after': 594000,
        },
        'created_at': '2026-11-13T09:03:00Z',
      });

      expect(find.text('Phí dịch vụ (Ví nguồn):'), findsOneWidget);
      expect(find.text('(Miễn phí)'), findsNothing);
      expect(find.text('Phí chiết khấu sàn (Merchant):'), findsOneWidget);
      expect(find.text('6.000 đ'), findsOneWidget);
      expect(find.text('1,2% (Min 200 đ, Max Không giới hạn)'), findsOneWidget);
      expect(find.text('Tổng thực trừ ví nguồn:'), findsOneWidget);
      expect(find.text('Tổng thực nhận ví đích:'), findsOneWidget);
      expect(find.text('494.000 đ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Hiển thị đúng TRANSFER vào Merchant, WITHDRAW và TOPUP', (tester) async {
      await pumpDetail(tester, {
        'id': '100024888396',
        'transaction_type': 'TRANSFER',
        'status': 'SUCCESS',
        'amount': 100000,
        'fee': 0,
        'merchant_fee': 1000,
        'net_amount': 99000,
        'is_balance_consistent': true,
        'sender': {
          'id': 'u1',
          'full_name': 'User A',
          'phone': '0901000001',
          'balance_before': 7131830,
          'balance_after': 7031830,
        },
        'receiver': {
          'id': 'm1',
          'full_name': 'Merchant A',
          'phone': '0902000002',
          'balance_before': 12749091,
          'balance_after': 12848091,
        },
        'created_at': '2026-11-13T09:10:44Z',
      });
      expect(find.text('Phí chiết khấu sàn (Merchant):'), findsOneWidget);
      expect(find.text('1.000 đ'), findsOneWidget);
      expect(find.text('99.000 đ'), findsOneWidget);

      await pumpDetail(tester, {
        'id': 'TX-WD-DETAIL',
        'transaction_type': 'WITHDRAW',
        'status': 'SUCCESS',
        'amount': 200000,
        'fee': 1500,
        'merchant_fee': 0,
        'user': {
          'id': 'm1',
          'full_name': 'Merchant A',
          'phone': '0902000002',
          'balance_before': 500000,
          'balance_after': 298500,
        },
        'bank': {'bank_name': 'Vietcombank', 'account_number': '1234567890'},
        'created_at': '2026-11-13T10:00:00Z',
      });
      expect(find.text('Thực chuyển về ngân hàng:'), findsOneWidget);
      expect(find.text('201.500 đ'), findsOneWidget);

      await pumpDetail(tester, {
        'id': 'TX-TOPUP-DETAIL',
        'transaction_type': 'TOPUP',
        'status': 'SUCCESS',
        'amount': 300000,
        'fee': 0,
        'merchant_fee': 0,
        'user': {
          'id': 'u1',
          'full_name': 'User A',
          'phone': '0901000001',
          'balance_before': 100000,
          'balance_after': 400000,
        },
        'bank': {'bank_name': 'ACB', 'account_number': '99887766'},
        'created_at': '2026-11-13T11:00:00Z',
      });
      expect(find.text('Tổng thực nhận vào ví:'), findsOneWidget);
      expect(find.text('Tổng thực trừ ví nguồn:'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('3.4 UserDetailDrawer - hiển thị phí sàn và thực nhận', () {
    testWidgets('Hiển thị Phí sàn và Thực nhận cho chiều IN Merchant, giữ sạch giao dịch không phí', (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final user = UserModel.fromJson({
        'id': '01a149f6-8154-7244-b887-4596f8ce4311',
        'full_name': 'Merchant Test',
        'phone': '0909123123',
        'email': 'merchant@test.vn',
        'balance': 12848091,
        'status': 'ACTIVE',
        'kyc_status': 'APPROVED',
        'created_at': '2026-11-01T00:00:00Z',
      });

      final mockApi = UserApiService(
        client: MockClient((req) async {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'code': 200,
              'data': {
                'items': [
                  {
                    'id': '100024888395',
                    'type': 'PAYMENT',
                    'direction': 'IN',
                    'amount': 178000,
                    'fee': 0,
                    'merchant_fee': 1780,
                    'net_amount': 176220,
                    'status': 'SUCCESS',
                    'counterparty_name': 'Khách A',
                    'created_at': '2026-11-13T09:03:00Z',
                  },
                  {
                    'id': 'TX-OUT-WD',
                    'type': 'WITHDRAW',
                    'direction': 'OUT',
                    'amount': 200000,
                    'fee': 1000,
                    'merchant_fee': 0,
                    'net_amount': 200000,
                    'status': 'SUCCESS',
                    'bank_name': 'Vietcombank',
                    'created_at': '2026-11-13T08:00:00Z',
                  },
                  {
                    'id': '100014226914',
                    'type': 'TRANSFER',
                    'direction': 'IN',
                    'amount': 30000,
                    'fee': 0,
                    'merchant_fee': 0,
                    'net_amount': 30000,
                    'status': 'SUCCESS',
                    'counterparty_name': 'User B',
                    'created_at': '2026-11-12T15:44:05Z',
                  },
                ],
                'pagination': {
                  'total_items': 3,
                  'total_pages': 1,
                  'current_page': 1,
                  'limit': 10,
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
        token: 'mock',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topRight,
              child: SizedBox(
                width: 480,
                height: 900,
                child: UserDetailDrawer(
                  user: user,
                  onClose: () {},
                  onDeactivateTap: () {},
                  apiService: mockApi,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('+178.000 đ'), findsOneWidget);
      expect(find.text('Phí sàn: -1.780 đ'), findsOneWidget);
      expect(find.text('Thực nhận: 176.220 đ'), findsOneWidget);
      expect(find.text('-200.000 đ'), findsOneWidget);
      expect(find.text('Phí GD: -1.000 đ'), findsOneWidget);
      expect(find.text('+30.000 đ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
