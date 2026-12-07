import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/transaction/models/transaction_model.dart';
import 'package:web_admin/features/transaction/presentation/transaction_detail_screen.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  testWidgets(
    'Bấm nút Mở tra soát mới chỉ hiển thị thông báo Tính năng đang được phát triển và không mở hộp thoại hay gọi API',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int disputePostCalls = 0;

      final api = TransactionApiService(
        cache: AdminReadCache(),
        token: 'adm-tok',
        client: MockClient((request) async {
          if (request.url.path.contains('/disputes')) {
            disputePostCalls++;
          }
          return http.Response('{}', 200);
        }),
      );

      final tx = TransactionModel.fromJson({
        'id': 'TXN-DISPUTE-001',
        'transaction_type': 'TRANSFER',
        'status': 'SUCCESS',
        'amount': 150000,
        'fee': 0,
        'description': 'Chuyển tiền nội bộ',
        'created_at': '2026-11-28T10:00:00.000Z',
        'source_user': {
          'id': 'u-1',
          'full_name': 'Nguyễn Văn A',
          'phone': '0901000111',
          'balance_before': 500000,
          'balance_after': 350000,
        },
        'target_user': {
          'id': 'u-2',
          'full_name': 'Trần Thị B',
          'phone': '0902000222',
          'balance_before': 100000,
          'balance_after': 250000,
        },
        'is_balance_consistent': true,
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionDetailScreen(
              transaction: tx,
              apiService: api,
              onBack: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final openDisputeButton = find.byKey(const ValueKey('open_dispute_button'));
      expect(openDisputeButton, findsOneWidget);

      await tester.ensureVisible(openDisputeButton);
      await tester.pumpAndSettle();
      await tester.tap(openDisputeButton);
      await tester.pumpAndSettle();

      expect(find.text('Tính năng đang được phát triển'), findsOneWidget);
      expect(find.text('Mở hồ sơ tra soát giao dịch'), findsNothing);
      expect(disputePostCalls, 0);
    },
  );
}
