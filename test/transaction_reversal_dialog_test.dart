import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/transaction/models/transaction_model.dart';
import 'package:web_admin/features/transaction/presentation/transaction_detail_screen.dart';
import 'package:web_admin/features/transaction/presentation/transaction_list_screen.dart';
import 'package:web_admin/features/transaction/presentation/widgets/reverse_transaction_dialog.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  Map<String, dynamic> buildEligibleTxJson({
    bool reversed = false,
  }) {
    return {
      'id': 'TX-1001',
      'transaction_type': 'PAYMENT',
      'status': 'SUCCESS',
      'amount': 500000,
      'fee': 0,
      'merchant_fee': 5000,
      'net_amount': 495000,
      'description': 'Thanh toán QR tại Shop B',
      'created_at': '2026-11-18T08:00:00.000Z',
      'payer': {
        'id': 'user-a',
        'full_name': 'Nguyễn Văn A',
        'phone': '0911111111',
        'balance_before': 2000000,
        'balance_after': 1500000,
        'difference': -500000,
      },
      'merchant': {
        'id': 'merchant-b',
        'full_name': 'Shop B Merchant',
        'phone': '0922222222',
        'balance_before': 300000,
        'balance_after': 795000,
        'difference': 495000,
      },
      'is_balance_consistent': true,
      'reversal_info': reversed
          ? {
              'direction': 'ORIGINAL_REVERSED',
              'related_transaction_id': 'TX-1002',
              'original_transaction_id': 'TX-1001',
              'reversal_transaction_id': 'TX-1002',
              'reason': 'Khách hàng hủy đơn tại Merchant',
              'admin': {'full_name': 'Admin One', 'email': 'admin@ewallet.vn'},
            }
          : null,
      'reversal_eligibility': reversed
          ? {
              'eligible': false,
              'code': 'TRANSACTION_ALREADY_REVERSED',
              'reason': 'Giao dịch này đã được hoàn tiền trước đó',
              'funding_source': 'MAIN_WALLET',
              'refund_amount': 500000,
            }
          : {
              'eligible': true,
              'code': null,
              'reason': null,
              'funding_source': 'MAIN_WALLET',
              'refund_amount': 500000,
            },
    };
  }

  Map<String, dynamic> buildReversalTxJson() {
    return {
      'id': 'TX-1002',
      'transaction_type': 'TRANSFER',
      'status': 'SUCCESS',
      'amount': 500000,
      'fee': 0,
      'merchant_fee': 0,
      'net_amount': 500000,
      'fee_rate_snapshot': {
        'operation_type': 'REVERSAL',
        'reversal_of_transaction_id': 'TX-1001',
        'exempt_reason': 'ADMIN_REVERSAL',
        'original_funding_source': 'MAIN_WALLET',
      },
      'description': 'Hoàn tiền thanh toán Merchant cho giao dịch TX-1001',
      'created_at': '2026-11-18T09:00:00.000Z',
      'sender': {
        'id': 'merchant-b',
        'full_name': 'Shop B Merchant',
        'phone': '0922222222',
        'balance_before': 795000,
        'balance_after': 295000,
        'difference': -500000,
      },
      'receiver': {
        'id': 'user-a',
        'full_name': 'Nguyễn Văn A',
        'phone': '0911111111',
        'balance_before': 1500000,
        'balance_after': 2000000,
        'difference': 500000,
      },
      'is_balance_consistent': true,
      'admin_intervention': {
        'is_admin_operation': true,
        'action': 'ADMIN_OP_REVERSAL',
        'admin': {'full_name': 'Admin One', 'email': 'admin@ewallet.vn'},
        'reason': 'Khách hàng hủy đơn tại Merchant',
        'original_transaction_id': 'TX-1001',
        'dispute_id': null,
      },
      'reversal_info': {
        'direction': 'IS_REVERSAL',
        'related_transaction_id': 'TX-1001',
        'original_transaction_id': 'TX-1001',
        'reversal_transaction_id': 'TX-1002',
        'reason': 'Khách hàng hủy đơn tại Merchant',
        'admin': {'full_name': 'Admin One', 'email': 'admin@ewallet.vn'},
      },
      'reversal_eligibility': {
        'eligible': false,
        'code': 'REVERSAL_CANNOT_REVERSE_REVERSAL',
        'reason': 'Không thể hoàn tiền đối với giao dịch bù trừ hoàn tiền',
      },
    };
  }

  testWidgets(
    'ReverseTransactionDialog displays read-only details, omits auth ref, preserves Idempotency-Key on network error and rotates after 401',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final recordedKeys = <String>[];
      int attempt = 0;

      final api = TransactionApiService(
        cache: AdminReadCache(),
        client: MockClient((request) async {
          recordedKeys.add(request.headers['Idempotency-Key'] ?? '');
          attempt++;
          if (attempt == 1) {
            throw Exception('Network timeout');
          }
          if (attempt == 2) {
            return http.Response(
              jsonEncode({'status': 'error', 'message': 'Mật khẩu xác nhận không đúng'}),
              401,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'transaction_id': 'TX-1002',
                'original_transaction_id': 'TX-1001',
                'status': 'SUCCESS',
                'amount': 500000,
                'fee': 0,
                'reason': 'Hoàn tiền chuyển nhầm',
                'debited_user_id': 'user-b',
                'debited_user_name': 'Trần Thị B',
                'debited_balance_before': 800000,
                'debited_balance_after': 300000,
                'refunded_user_id': 'user-a',
                'refunded_user_name': 'Nguyễn Văn A',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final tx = TransactionModel.fromJson(buildEligibleTxJson());
      AdminReversalResult? poppedResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  poppedResult = await showDialog<AdminReversalResult>(
                    context: context,
                    builder: (_) => ReverseTransactionDialog(
                      transaction: tx,
                      apiService: api,
                    ),
                  );
                },
                child: const Text('Mở hoàn tiền'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở hoàn tiền'));
      await tester.pumpAndSettle();

      expect(find.text('Xác nhận hoàn tiền thanh toán Merchant'), findsOneWidget);
      expect(find.text('TX-1001'), findsOneWidget);
      expect(find.text('Ví chính Mio'), findsOneWidget);
      expect(find.text('0 đ'), findsOneWidget);
      expect(find.textContaining('authorization_reference'), findsNothing);
      expect(find.textContaining('Mã văn bản ủy quyền'), findsNothing);
      expect(find.textContaining('không được hoàn lại'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('reverse_reason_field')),
        'Khách hàng hủy đơn tại Merchant',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reverse_password_field')),
        'WrongPass!',
      );

      // Attempt 1: network error -> preserves key
      await tester.tap(find.byKey(const ValueKey('reverse_submit_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('mã chống trùng lặp'), findsOneWidget);
      expect(find.text('Thử lại hoàn tiền'), findsOneWidget);

      // Attempt 2: retry hits 401 -> uses SAME key as Attempt 1, then clears key for next submit
      await tester.tap(find.byKey(const ValueKey('reverse_submit_button')));
      await tester.pumpAndSettle();
      expect(recordedKeys.length, 2);
      expect(recordedKeys[0], isNotEmpty);
      expect(recordedKeys[1], recordedKeys[0]);
      expect(find.text('Mật khẩu xác nhận không đúng'), findsOneWidget);

      // Attempt 3: fix password -> submits with NEW Idempotency-Key and succeeds
      await tester.enterText(
        find.byKey(const ValueKey('reverse_password_field')),
        'CorrectPass@123!',
      );
      await tester.tap(find.byKey(const ValueKey('reverse_submit_button')));
      await tester.pumpAndSettle();

      expect(recordedKeys.length, 3);
      expect(recordedKeys[2], isNotEmpty);
      expect(recordedKeys[2], isNot(recordedKeys[0]));
      expect(poppedResult?.transactionId, 'TX-1002');
    },
  );

  testWidgets(
    'TransactionDetailScreen handles reversal execution, forceRefresh, list mutation callback, and bi-directional link navigation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      bool isReversed = false;
      int mutationTicks = 0;

      final api = TransactionApiService(
        cache: AdminReadCache(),
        client: MockClient((request) async {
          if (request.method == 'POST' &&
              request.url.path.endsWith('/TX-1001/reverse')) {
            isReversed = true;
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'transaction_id': 'TX-1002',
                  'original_transaction_id': 'TX-1001',
                  'status': 'SUCCESS',
                  'amount': 500000,
                  'fee': 0,
                  'reason': 'Khách hàng hủy đơn tại Merchant',
                  'debited_user_id': 'merchant-b',
                  'debited_user_name': 'Shop B Merchant',
                  'debited_balance_before': 795000,
                  'debited_balance_after': 295000,
                  'refunded_user_id': 'user-a',
                  'refunded_user_name': 'Nguyễn Văn A',
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          if (request.method == 'GET' && request.url.path.endsWith('/TX-1001')) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': buildEligibleTxJson(reversed: isReversed),
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          if (request.method == 'GET' && request.url.path.endsWith('/TX-1002')) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': buildReversalTxJson(),
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }

          return http.Response(jsonEncode({'status': 'error'}), 404);
        }),
      );

      final initialTx = TransactionModel.fromJson(buildEligibleTxJson());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionDetailScreen(
              transaction: initialTx,
              apiService: api,
              onBack: () {},
              onTransactionMutated: () {
                mutationTicks++;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Reverse button enabled initially
      final revBtnFinder = find.byKey(const ValueKey('reverse_tx_action_button'));
      expect(tester.widget<OutlinedButton>(revBtnFinder).onPressed, isNotNull);

      await tester.tap(revBtnFinder);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('reverse_reason_field')),
        'Khách hàng hủy đơn tại Merchant',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reverse_password_field')),
        'AdminPass@123!',
      );
      await tester.tap(find.byKey(const ValueKey('reverse_submit_button')));
      await tester.pumpAndSettle();

      // List mutation triggered, button disabled, banner displayed!
      expect(mutationTicks, 1);
      expect(tester.widget<OutlinedButton>(revBtnFinder).onPressed, isNull);
      expect(find.byKey(const ValueKey('reversal_link_banner')), findsOneWidget);
      expect(find.textContaining('Xem giao dịch bù trừ (TX-1002)'), findsOneWidget);

      // Navigate across bi-directional link to TX-1002
      await tester.tap(find.byKey(const ValueKey('reversal_navigate_related_button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('ADMIN_OP_REVERSAL'), findsWidgets);
      expect(find.text('GIAO DỊCH BÙ TRỪ HOÀN TIỀN THANH TOÁN MERCHANT'), findsOneWidget);
      expect(find.textContaining('Xem giao dịch gốc (TX-1001)'), findsOneWidget);
    },
  );

  testWidgets(
    'TransactionListScreen reloads fresh data when refreshTick increments under Visibility maintainState',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int listCalls = 0;
      final api = TransactionApiService(
        cache: AdminReadCache(),
        client: MockClient((request) async {
          listCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'items': [
                  {
                    'id': listCalls >= 2 ? 'TX-1002' : 'TX-1001',
                    'transaction_type': 'TRANSFER',
                    'status': 'SUCCESS',
                    'amount': 500000,
                    'fee': 0,
                    'merchant_fee': 0,
                    'created_at': '2026-11-18T09:00:00.000Z',
                    'initiated_by': {
                      'role': listCalls >= 2 ? 'ADMIN' : 'USER',
                      'action': listCalls >= 2 ? 'ADMIN_OP_REVERSAL' : null,
                    },
                  },
                ],
                'pagination': {'page': 1, 'limit': 20, 'total': 1, 'total_pages': 1},
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final refreshTick = ValueNotifier<int>(0);
      addTearDown(refreshTick.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<int>(
              valueListenable: refreshTick,
              builder: (_, tick, child) => Visibility(
                visible: true,
                maintainState: true,
                child: TransactionListScreen(
                  apiService: api,
                  refreshTick: tick,
                  onOpenDetail: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(listCalls, 1);
      expect(find.text('TX-1001'), findsOneWidget);

      refreshTick.value++;
      await tester.pumpAndSettle();
      expect(listCalls, 2);
      expect(find.text('TX-1002'), findsOneWidget);
    },
  );
}
