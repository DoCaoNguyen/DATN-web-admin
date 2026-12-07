import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/utils/date_time_utils.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';
import 'package:web_admin/features/user/models/user_model.dart';
import 'package:web_admin/features/user/presentation/widgets/user_data_table.dart';
import 'package:web_admin/features/user/presentation/widgets/user_detail_drawer.dart';

void main() {
  testWidgets(
    'UserDataTable hiển thị Ngày tham gia dạng dd/MM/yyyy theo local time',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final utcCreatedAt = DateTime.utc(2026, 11, 11, 18, 15, 30);
      final user = UserModel.fromJson({
        'id': 'USR-01A04',
        'full_name': 'Dương Gian',
        'phone': '0332330072',
        'email': 'duonggian@example.com',
        'balance': 1000000,
        'status': 'ACTIVE',
        'kyc_status': 'APPROVED',
        'bank_name': 'Vietcombank',
        'bank_account': '0332330072',
        'created_at': '2026-11-11T18:15:30Z',
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: UserDataTable(
                users: [user],
                onUserSelected: (_) {},
                onDeactivateTap: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(formatDateOnly(utcCreatedAt.toLocal())),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'UserDetailDrawer hiển thị ngày tạo (dd/MM/yyyy HH:mm:ss) và lịch sử giao dịch (dd/MM/yyyy HH:mm) theo local time',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final userCreatedUtc = DateTime.utc(2026, 11, 11, 18, 15, 30);
      final txCreatedUtc = DateTime.utc(2026, 11, 11, 18, 15, 0);

      final user = UserModel.fromJson({
        'id': 'USR-01A04',
        'name': 'Dương Gian',
        'phone': '0332330072',
        'email': 'duonggian@example.com',
        'balance': 1000000,
        'status': 'ACTIVE',
        'kyc_status': 'APPROVED',
        'bank_name': 'Vietcombank',
        'bank_account': '0332330072',
        'created_at': '2026-11-11T18:15:30Z',
      });

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'items': [
                {
                  'id': 'UTX-001',
                  'type': 'TRANSFER',
                  'direction': 'IN',
                  'amount': 100000,
                  'status': 'SUCCESS',
                  'counterparty_name': 'Nguyễn Văn A',
                  'counterparty_phone': '0912345678',
                  'payment_method': 'WALLET',
                  'created_at': '2026-11-11T18:15:00Z',
                },
              ],
              'pagination': {
                'total_items': 1,
                'total_pages': 1,
                'current_page': 1,
                'limit': 5,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final userApiService = UserApiService(
        client: mockClient,
        token: 'test_token',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserDetailDrawer(
              user: user,
              onClose: () {},
              onDeactivateTap: () {},
              apiService: userApiService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(formatDateTimeFull(userCreatedUtc.toLocal())),
        findsOneWidget,
      );
      expect(
        find.text(formatDateTimeShort(txCreatedUtc.toLocal())),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
