import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_admin/features/transaction/models/transaction_model.dart';
import 'package:web_admin/features/transaction/presentation/widgets/tx_data_table.dart';

void main() {
  group('TransactionModel — funding_source, postpaid_action và postpaid_buyer', () {
    test('parse payload List cho giao dịch PURCHASE Ví trả sau', () {
      final tx = TransactionModel.fromJson({
        'id': '100025893255',
        'transaction_type': 'PAYMENT',
        'status': 'SUCCESS',
        'amount': 100000,
        'fee': 0,
        'merchant_fee': 600,
        'net_amount': 99400,
        'funding_source': 'POSTPAID',
        'postpaid_action': 'PURCHASE',
        'description': 'Thanh toán QR bằng Ví trả sau',
        'created_at': '2026-11-16T06:51:00.000Z',
        'source_user': {
          'id': '00000000-0000-7000-8000-000000000002',
          'full_name': 'SYSTEM_POSTPAID_WALLET',
          'phone': 'SYS_BNPL_1',
        },
        'postpaid_buyer': {
          'id': 'buyer-duong-gian',
          'full_name': 'Dương Gian',
          'phone': '0332330072',
        },
        'destination_user': {
          'id': 'merchant-2',
          'full_name': 'Merchant 0002',
          'phone': '0800000001',
        },
      });

      expect(tx.type, TransactionType.payment);
      expect(tx.rawTransactionType, 'PAYMENT');
      expect(tx.fundingSource, 'POSTPAID');
      expect(tx.postpaidAction, 'PURCHASE');
      expect(tx.isPostpaidTransaction, isTrue);
      expect(tx.isPostpaidPurchase, isTrue);
      expect(tx.isPostpaidRepay, isFalse);
      expect(tx.isRefundTransaction, isFalse);
      expect(tx.displayTypeLabel, 'Thanh toán QR');
      expect(tx.paymentMethod, 'Thanh toán QR · Ví trả sau');
      expect(tx.senderName, 'SYSTEM_POSTPAID_WALLET');
      expect(tx.senderPhone, 'SYS_BNPL_1');
      expect(tx.postpaidBuyerId, 'buyer-duong-gian');
      expect(tx.postpaidBuyerName, 'Dương Gian');
      expect(tx.postpaidBuyerPhone, '0332330072');
    });

    test('parse payload Detail cho giao dịch PURCHASE Ví trả sau (ưu tiên postpaid_refund)', () {
      final tx = TransactionModel.fromJson({
        'id': '100025893255',
        'transaction_type': 'PAYMENT',
        'status': 'SUCCESS',
        'amount': 100000,
        'fee': 0,
        'merchant_fee': 600,
        'net_amount': 99400,
        'funding_source': 'POSTPAID',
        'postpaid_action': 'PURCHASE',
        'created_at': '2026-11-16T06:51:00.000Z',
        'payer': {
          'id': '00000000-0000-7000-8000-000000000002',
          'full_name': 'SYSTEM_POSTPAID_WALLET',
          'phone': 'SYS_BNPL_1',
          'balance_before': 99999868000,
          'balance_after': 99999768000,
        },
        'merchant': {
          'id': 'merchant-2',
          'full_name': 'Merchant 0002',
          'phone': '0800000001',
        },
        'postpaid_refund': {
          'is_postpaid_payment': true,
          'buyer_user_id': 'buyer-duong-gian',
          'buyer_name': 'Dương Gian',
          'buyer_phone': '0332330072',
          'original_amount': 100000,
          'refunded_amount': 0,
          'remaining_refundable': 100000,
        },
      });

      expect(tx.fundingSource, 'POSTPAID');
      expect(tx.isPostpaidTransaction, isTrue);
      expect(tx.isPostpaidPurchase, isTrue);
      expect(tx.postpaidBuyerId, 'buyer-duong-gian');
      expect(tx.postpaidBuyerName, 'Dương Gian');
      expect(tx.postpaidBuyerPhone, '0332330072');
      expect(tx.sourceUser?.fullName, 'SYSTEM_POSTPAID_WALLET');
      expect(tx.sourceUser?.balanceBefore, 99999868000);
      expect(tx.sourceUser?.balanceAfter, 99999768000);
    });

    test('parse payload REPAY_PRINCIPAL (Trả nợ Ví trả sau) và REFUND (Hoàn tiền Ví trả sau)', () {
      final repayTx = TransactionModel.fromJson({
        'id': '100025893260',
        'transaction_type': 'PAYMENT',
        'status': 'SUCCESS',
        'amount': 4000,
        'fee': 10000,
        'funding_source': 'POSTPAID',
        'postpaid_action': 'REPAY_PRINCIPAL',
        'fee_rate_snapshot': {
          'cycle_month': '2026-10',
          'funding_source': 'POSTPAID',
          'postpaid_action': 'REPAY_PRINCIPAL',
        },
        'created_at': '2026-11-16T13:02:00.000Z',
        'source_user': {
          'id': 'buyer-duong-gian',
          'full_name': 'Dương Gian',
          'phone': '0332330072',
        },
        'destination_user': {
          'id': '00000000-0000-7000-8000-000000000002',
          'full_name': 'SYSTEM_POSTPAID_WALLET',
          'phone': 'SYS_BNPL_1',
        },
      });

      expect(repayTx.isPostpaidTransaction, isTrue);
      expect(repayTx.isPostpaidRepay, isTrue);
      expect(repayTx.isPostpaidPurchase, isFalse);
      expect(repayTx.isRefundTransaction, isFalse);
      expect(repayTx.displayTypeLabel, 'Trả nợ');
      expect(repayTx.paymentMethod, 'Trả nợ Ví trả sau');

      final refundTx = TransactionModel.fromJson({
        'id': '100025893999',
        'transaction_type': 'REFUND',
        'status': 'SUCCESS',
        'amount': 100000,
        'fee': 0,
        'funding_source': 'POSTPAID',
        'postpaid_action': 'REFUND',
        'fee_rate_snapshot': {
          'operation_type': 'REVERSAL',
          'original_funding_source': 'POSTPAID',
        },
        'created_at': '2026-11-17T08:00:00.000Z',
      });

      expect(refundTx.type, TransactionType.transfer);
      expect(refundTx.rawTransactionType, 'REFUND');
      expect(refundTx.isPostpaidTransaction, isTrue);
      expect(refundTx.isRefundTransaction, isTrue);
      expect(refundTx.isPostpaidPurchase, isFalse);
      expect(refundTx.displayTypeLabel, 'Hoàn tiền');
      expect(refundTx.paymentMethod, 'Hoàn tiền · Ví trả sau');
    });

    test('parse payload PAYMENT Ví chính không gắn cờ Ví trả sau', () {
      final mainWalletTx = TransactionModel.fromJson({
        'id': '100025893257',
        'transaction_type': 'PAYMENT',
        'status': 'SUCCESS',
        'amount': 15000,
        'fee': 0,
        'merchant_fee': 200,
        'funding_source': 'MAIN_WALLET',
        'postpaid_action': null,
        'postpaid_buyer': null,
        'created_at': '2026-11-16T11:23:00.000Z',
        'source_user': {
          'id': 'buyer-duong-gian',
          'full_name': 'Dương Gian',
          'phone': '0332330072',
        },
        'destination_user': {
          'id': 'merchant-2',
          'full_name': 'Merchant 0002',
          'phone': '0800000001',
        },
      });

      expect(mainWalletTx.fundingSource, 'MAIN_WALLET');
      expect(mainWalletTx.isPostpaidTransaction, isFalse);
      expect(mainWalletTx.isPostpaidPurchase, isFalse);
      expect(mainWalletTx.displayTypeLabel, 'Thanh toán QR');
      expect(mainWalletTx.paymentMethod, 'Thanh toán QR VietQR');
    });

    test('parse REFUND DEBT_RESTORATION, EXCESS_MAIN_WALLET và fallback dữ liệu cũ thiếu postpaid_leg', () {
      final debtRefund = TransactionModel.fromJson({
        'id': '100025894001',
        'transaction_type': 'REFUND',
        'status': 'SUCCESS',
        'amount': 100000,
        'fee': 0,
        'funding_source': 'POSTPAID',
        'postpaid_action': 'REFUND',
        'postpaid_leg': 'DEBT_RESTORATION',
        'created_at': '2026-11-17T08:00:00.000Z',
        'source_user': {
          'id': 'merchant-2',
          'full_name': 'Merchant 0002',
          'phone': '0800000001',
        },
        'destination_user': {
          'id': '00000000-0000-7000-8000-000000000002',
          'full_name': 'SYSTEM_POSTPAID_WALLET',
          'phone': 'SYS_BNPL_1',
        },
        'postpaid_buyer': {
          'id': 'buyer-duong-gian',
          'full_name': 'Dương Gian',
          'phone': '0332330072',
        },
      });
      expect(debtRefund.postpaidLeg, 'DEBT_RESTORATION');
      expect(debtRefund.isPostpaidDebtRestorationRefund, isTrue);
      expect(debtRefund.isPostpaidPurchase, isFalse);
      expect(debtRefund.postpaidBuyerId, 'buyer-duong-gian');
      expect(debtRefund.postpaidBuyerName, 'Dương Gian');
      expect(debtRefund.postpaidBuyerPhone, '0332330072');

      // Dữ liệu cũ không trả postpaid_leg nhưng đích là SYSTEM_POSTPAID_WALLET
      final legacyDebtRefund = TransactionModel.fromJson({
        'id': '100025894002',
        'transaction_type': 'REFUND',
        'status': 'SUCCESS',
        'amount': 50000,
        'fee': 0,
        'funding_source': 'POSTPAID',
        'postpaid_action': 'REFUND',
        'created_at': '2026-11-17T08:01:00.000Z',
        'destination_user': {
          'id': '00000000-0000-7000-8000-000000000002',
          'full_name': 'SYSTEM_POSTPAID_WALLET',
          'phone': 'SYS_BNPL_1',
        },
        'postpaid_buyer': {
          'id': 'buyer-duong-gian',
          'full_name': 'Dương Gian',
          'phone': '0332330072',
        },
      });
      expect(legacyDebtRefund.postpaidLeg, isNull);
      expect(legacyDebtRefund.isPostpaidDebtRestorationRefund, isTrue);

      // Nhánh hoàn phần dư về ví chính: không bật isPostpaidDebtRestorationRefund
      final excessRefund = TransactionModel.fromJson({
        'id': '100025894003',
        'transaction_type': 'REFUND',
        'status': 'SUCCESS',
        'amount': 20000,
        'fee': 0,
        'funding_source': 'POSTPAID',
        'postpaid_action': 'REFUND',
        'postpaid_leg': 'EXCESS_MAIN_WALLET',
        'created_at': '2026-11-17T08:02:00.000Z',
        'destination_user': {
          'id': 'buyer-duong-gian',
          'full_name': 'Dương Gian',
          'phone': '0332330072',
        },
        'postpaid_buyer': null,
      });
      expect(excessRefund.postpaidLeg, 'EXCESS_MAIN_WALLET');
      expect(excessRefund.isPostpaidDebtRestorationRefund, isFalse);
      expect(excessRefund.postpaidBuyerName, isNull);
    });

    testWidgets(
      'TxDataTable cột Ví đích hiển thị khách hàng giảm nợ kèm tooltip Quỹ nhận hoàn nợ cho REFUND DEBT_RESTORATION',
      (tester) async {
        tester.view.physicalSize = const Size(1600, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final debtRefundTx = TransactionModel.fromJson({
          'id': 'TX-REFUND-PP-1',
          'transaction_type': 'REFUND',
          'status': 'SUCCESS',
          'amount': 100000,
          'fee': 0,
          'funding_source': 'POSTPAID',
          'postpaid_action': 'REFUND',
          'postpaid_leg': 'DEBT_RESTORATION',
          'created_at': '2026-11-17T08:00:00.000Z',
          'source_user': {
            'id': 'merchant-2',
            'full_name': 'Merchant 0002',
            'phone': '0800000001',
          },
          'destination_user': {
            'id': '00000000-0000-7000-8000-000000000002',
            'full_name': 'SYSTEM_POSTPAID_WALLET',
            'phone': 'SYS_BNPL_1',
          },
          'postpaid_buyer': {
            'id': 'buyer-duong-gian',
            'full_name': 'Dương Gian',
            'phone': '0332330072',
          },
        });

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TxDataTable(
                transactions: [debtRefundTx],
                onTransactionSelected: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hoàn tiền'), findsOneWidget);
        expect(find.text('Ví trả sau'), findsOneWidget);
        expect(find.text('Merchant 0002'), findsOneWidget);
        expect(find.text('Dương Gian'), findsOneWidget);
        expect(find.text('0332330072'), findsOneWidget);
        expect(find.text('SYSTEM_POSTPAID_WALLET'), findsNothing);

        final destTooltip = tester.widgetList<Tooltip>(find.byType(Tooltip)).where(
          (t) =>
              t.message ==
              'Quỹ nhận hoàn nợ: SYSTEM_POSTPAID_WALLET (SYS_BNPL_1)',
        );
        expect(destTooltip.length, 1);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
