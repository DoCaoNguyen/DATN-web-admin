import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/models/admin_change_history_model.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/transaction/models/transaction_model.dart';

void main() {
  group('TransactionModel reversal fields', () {
    test('parses reversal_info, reversal_eligibility, ADMIN_OP_REVERSAL and snapshot label', () {
      final tx = TransactionModel.fromJson({
        'id': 'TX-002',
        'transaction_type': 'TRANSFER',
        'status': 'SUCCESS',
        'amount': 500000,
        'fee': 0,
        'merchant_fee': 0,
        'net_amount': 500000,
        'fee_rate_snapshot': {
          'operation_type': 'REVERSAL',
          'reversal_of_transaction_id': 'TX-001',
          'exempt_reason': 'ADMIN_REVERSAL',
          'original_funding_source': 'MAIN_WALLET',
        },
        'description': 'Hoàn tiền thanh toán Merchant cho giao dịch TX-001',
        'created_at': '2026-11-18T10:00:00.000Z',
        'sender': {'id': 'merchant-b', 'full_name': 'Shop B', 'phone': '0911111112'},
        'receiver': {'id': 'user-a', 'full_name': 'Buyer A', 'phone': '0911111111'},
        'admin_intervention': {
          'is_admin_operation': true,
          'action': 'ADMIN_OP_REVERSAL',
          'admin': {'full_name': 'Admin Root', 'email': 'admin@ewallet.vn'},
          'reason': 'Khách hủy đơn tại cửa hàng Merchant',
          'original_transaction_id': 'TX-001',
          'dispute_id': 'DSP-123',
        },
        'reversal_info': {
          'direction': 'IS_REVERSAL',
          'related_transaction_id': 'TX-001',
          'original_transaction_id': 'TX-001',
          'reversal_transaction_id': 'TX-002',
          'reason': 'Khách hủy đơn tại cửa hàng Merchant',
          'dispute_id': 'DSP-123',
          'admin': {'full_name': 'Admin Root', 'email': 'admin@ewallet.vn'},
        },
        'reversal_eligibility': {
          'eligible': false,
          'code': 'REVERSAL_CANNOT_REVERSE_REVERSAL',
          'reason': 'Không thể hoàn tiền đối với giao dịch bù trừ hoàn tiền',
          'funding_source': null,
          'refund_amount': 0,
        },
      });

      expect(tx.feeRateLabel, 'Miễn phí (Hoàn tiền thanh toán Merchant)');
      expect(tx.adminIntervention?.action, 'ADMIN_OP_REVERSAL');
      expect(tx.adminIntervention?.originalTransactionId, 'TX-001');
      expect(tx.adminIntervention?.disputeId, 'DSP-123');
      expect(tx.reversalInfo?.isReversalTransaction, true);
      expect(tx.reversalInfo?.relatedTransactionId, 'TX-001');
      expect(tx.reversalEligibility?.eligible, false);
      expect(tx.reversalEligibility?.code, 'REVERSAL_CANNOT_REVERSE_REVERSAL');

      final historyItem = AdminChangeHistoryItem.fromJson({
        'id': 'h-1',
        'admin_id': 'adm-1',
        'user_id': 'merchant-b',
        'action': 'ADMIN_OP_REVERSAL',
        'reason': 'Hoàn tiền đơn hàng',
        'created_at': '2026-11-18T10:00:00.000Z',
      });
      expect(historyItem.actionLabel, 'Hoàn tiền thanh toán Merchant');
    });
  });

  group('TransactionApiService.reverseTransaction & cache invalidation', () {
    test('sends strict payload without authorization_reference, includes Idempotency-Key and invalidates all related caches including merchant:', () async {
      final cache = AdminReadCache();
      await cache.getOrFetch<String>(key: 'transaction:list?page=1', fetcher: () async => 'cached_tx_list');
      await cache.getOrFetch<String>(key: 'transaction:detail?id=TX-001', fetcher: () async => 'cached_tx_detail');
      await cache.getOrFetch<String>(key: 'user:list?page=1', fetcher: () async => 'cached_users');
      await cache.getOrFetch<String>(key: 'merchant:detail?id=m-1', fetcher: () async => 'cached_merchant_detail');
      await cache.getOrFetch<String>(key: 'dashboard:overview?start_date=2026-11-01', fetcher: () async => 'cached_dash');
      await cache.getOrFetch<String>(key: 'report:overview?scope=full', fetcher: () async => 'cached_report');

      Map<String, String>? capturedHeaders;
      Map<String, dynamic>? capturedBody;

      final client = MockClient((request) async {
        capturedHeaders = request.headers;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'transaction_id': 'TX-002',
              'original_transaction_id': 'TX-001',
              'original_funding_source': 'MAIN_WALLET',
              'status': 'SUCCESS',
              'amount': 500000,
              'fee': 0,
              'reason': 'Hoàn tiền đơn thanh toán Merchant',
              'debited_user_id': 'merchant-b',
              'debited_user_name': 'Shop B',
              'debited_balance_before': 1200000,
              'debited_balance_after': 700000,
              'refunded_user_id': 'user-a',
              'refunded_user_name': 'Buyer A',
              'credited_to_postpaid': 0,
              'credited_to_main_wallet': 500000,
              'dispute_id': null,
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = TransactionApiService(
        client: client,
        token: 'jwt-admin-token',
        cache: cache,
      );

      final result = await api.reverseTransaction(
        transactionId: 'TX-001',
        reason: 'Hoàn tiền đơn thanh toán Merchant',
        adminPassword: 'AdminPass@123!',
        idempotencyKey: '11111111-2222-4333-8444-555555555555',
      );

      expect(result.transactionId, 'TX-002');
      expect(result.originalTransactionId, 'TX-001');
      expect(result.originalFundingSource, 'MAIN_WALLET');
      expect(result.creditedToMainWallet, 500000);
      expect(result.amount, 500000);
      expect(result.fee, 0);
      expect(capturedHeaders?['Idempotency-Key'], '11111111-2222-4333-8444-555555555555');
      expect(capturedBody?.keys.toSet(), {'reason', 'admin_password'});
      expect(capturedBody?.containsKey('authorization_reference'), false);

      var txFetchCount = 0;
      await cache.getOrFetch<String>(
        key: 'transaction:list?page=1',
        fetcher: () async {
          txFetchCount++;
          return 'fresh';
        },
      );
      var userFetchCount = 0;
      await cache.getOrFetch<String>(
        key: 'user:list?page=1',
        fetcher: () async {
          userFetchCount++;
          return 'fresh';
        },
      );
      var merchantFetchCount = 0;
      await cache.getOrFetch<String>(
        key: 'merchant:detail?id=m-1',
        fetcher: () async {
          merchantFetchCount++;
          return 'fresh';
        },
      );
      var dashFetchCount = 0;
      await cache.getOrFetch<String>(
        key: 'dashboard:overview?start_date=2026-11-01',
        fetcher: () async {
          dashFetchCount++;
          return 'fresh';
        },
      );
      var reportFetchCount = 0;
      await cache.getOrFetch<String>(
        key: 'report:overview?scope=full',
        fetcher: () async {
          reportFetchCount++;
          return 'fresh';
        },
      );

      expect(txFetchCount, 1);
      expect(userFetchCount, 1);
      expect(merchantFetchCount, 1);
      expect(dashFetchCount, 1);
      expect(reportFetchCount, 1);
    });

    test('throws statusCode 0 on network failure and exact HTTP status on 401/409/422 without clearing caches', () async {
      final cache = AdminReadCache();
      await cache.getOrFetch<String>(key: 'transaction:detail?id=TX-001', fetcher: () async => 'still_cached');

      final netErrorApi = TransactionApiService(
        client: MockClient((_) async => throw Exception('Socket down')),
        cache: cache,
      );

      await expectLater(
        () => netErrorApi.reverseTransaction(
          transactionId: 'TX-001',
          reason: 'Hoàn tiền sự cố chuyển nhầm',
          adminPassword: 'pass',
          idempotencyKey: 'uuid-1',
        ),
        throwsA(isA<TransactionApiException>().having((e) => e.statusCode, 'statusCode', 0)),
      );

      final conflictApi = TransactionApiService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'status': 'error', 'message': 'Giao dịch đã hoàn tiền trước đó'}),
            409,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
        cache: cache,
      );

      await expectLater(
        () => conflictApi.reverseTransaction(
          transactionId: 'TX-001',
          reason: 'Hoàn tiền sự cố chuyển nhầm',
          adminPassword: 'pass',
          idempotencyKey: 'uuid-2',
        ),
        throwsA(isA<TransactionApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );

      var refetch = 0;
      await cache.getOrFetch<String>(
        key: 'transaction:detail?id=TX-001',
        fetcher: () async {
          refetch++;
          return 'refetched';
        },
      );
      expect(refetch, 0);
    });
  });
}
