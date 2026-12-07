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

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  testWidgets(
    'Thẻ kiểm tra toàn vẹn số dư hiển thị thuần Việt cho giao dịch treo quá hạn (NOT_APPLICABLE + STUCK_PENDING)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final detailJson = {
        'id': 'TX-PENDING-01',
        'transaction_type': 'PAYMENT',
        'status': 'PENDING',
        'amount': 250000,
        'fee': 0,
        'merchant_fee': 0,
        'net_amount': 250000,
        'description': 'Thanh toán đơn hàng chờ xử lý',
        'created_at': '2026-12-06T08:00:00.000Z',
        'is_balance_consistent': null,
        'integrity_checks': {
          'overall_status': 'OK',
          'source_snapshot_status': 'NOT_APPLICABLE',
          'dest_snapshot_status': 'NOT_APPLICABLE',
          'checked_at': '2026-12-06T09:00:00.000Z',
        },
        'anomalies': [
          {
            'code': 'STUCK_PENDING',
            'severity': 'WARNING',
            'message': 'Giao dịch ở trạng thái PENDING quá 15 phút chưa hoàn tất',
          },
        ],
      };

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'success', 'data': detailJson}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = TransactionApiService(
        client: mockClient,
        token: 'test-token',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionDetailScreen(
              transaction: TransactionModel.fromJson(detailJson),
              apiService: api,
              onBack: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Kiểm tra toàn vẹn số dư: Chưa áp dụng đối soát'),
        findsOneWidget,
      );
      expect(
        find.text('Ví nguồn: Không áp dụng | Ví đích: Không áp dụng'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Treo quá hạn: Giao dịch ở trạng thái Đang xử lý quá 15 phút chưa hoàn tất',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('NOT_APPLICABLE'), findsNothing);
      expect(find.textContaining('STUCK_PENDING'), findsNothing);
      expect(find.textContaining('trạng thái PENDING'), findsNothing);
    },
  );

  testWidgets(
    'Thẻ kiểm tra toàn vẹn số dư hiển thị thuần Việt cho giao dịch hợp lệ (VALID + HIGH_VALUE_TX)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final detailJson = {
        'id': 'TX-OK-01',
        'transaction_type': 'TRANSFER',
        'status': 'SUCCESS',
        'amount': 15000000,
        'fee': 0,
        'merchant_fee': 0,
        'net_amount': 15000000,
        'description': 'Chuyển tiền giá trị lớn',
        'created_at': '2026-12-06T08:00:00.000Z',
        'is_balance_consistent': true,
        'integrity_checks': {
          'overall_status': 'OK',
          'source_snapshot_status': 'VALID',
          'dest_snapshot_status': 'VALID',
          'checked_at': '2026-12-06T09:00:00.000Z',
        },
        'anomalies': [
          {
            'code': 'HIGH_VALUE_TX',
            'severity': 'INFO',
            'message': 'Giao dịch có giá trị lớn (≥ 10.000.000 ₫)',
          },
        ],
      };

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'success', 'data': detailJson}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = TransactionApiService(
        client: mockClient,
        token: 'test-token',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionDetailScreen(
              transaction: TransactionModel.fromJson(detailJson),
              apiService: api,
              onBack: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Tính toàn vẹn số dư: HỢP LỆ (Khớp 100%)'),
        findsOneWidget,
      );
      expect(
        find.text('Ví nguồn: Hợp lệ | Ví đích: Hợp lệ'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Giao dịch giá trị lớn: Giao dịch có giá trị lớn (≥ 10.000.000 ₫)',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('VALID'), findsNothing);
      expect(find.textContaining('HIGH_VALUE_TX'), findsNothing);
    },
  );
}
