import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/features/merchant/data/merchant_api_service.dart';
import 'package:web_admin/features/merchant/models/merchant_model.dart';
import 'package:web_admin/features/merchant/presentation/merchant_screen.dart';
import 'package:web_admin/features/merchant/presentation/widgets/merchant_status_dialog.dart';
import 'package:web_admin/features/merchant/presentation/widgets/merchant_ui.dart';

const merchantId = '019f4b7a-1ef3-736c-ba4e-077b9ce03b59';
Map<String, dynamic> fixture(String status) => {
  'id': merchantId,
  'merchant_code': 'MER-TEST',
  'store_name': 'Merchant Test',
  'created_at': '2026-01-01T00:00:00Z',
  'raw_user_status': status,
  'operational_status': status == 'BLOCKED' ? 'SUSPENDED' : status,
  'approval_status': 'PENDING',
  'balance': 123456,
  'api_status': status == 'BLOCKED' ? 'LOCKED' : 'LINKED',
  'owner': {'user_id': merchantId, 'status': status, 'kyc_verified': false},
  'review_decision': {'approval_status': 'PENDING'},
  'integration': {
    'api_status': status == 'BLOCKED' ? 'LOCKED' : 'LINKED',
    'has_api_key': true,
    'has_secret_key': true,
    'api_key_masked': 'pk_***',
    'call_back_url': 'https://example.com/webhook',
  },
};
MerchantDetailModel detail(String status) =>
    MerchantDetailModel.fromJson(fixture(status));
MerchantStatusUpdateResult result(String status) => MerchantStatusUpdateResult(
  id: merchantId,
  status: status,
  updatedAt: DateTime.utc(2026, 11, 11),
);
http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Future<void> openDialog(
  WidgetTester tester, {
  String status = 'ACTIVE',
  required SaveMerchantStatus onSave,
  Future<MerchantDetailModel> Function()? onReload,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => MerchantStatusDialog.show(
                context,
                merchant: detail(status),
                onSave: onSave,
                onReload: onReload ?? () async => detail(status),
              ),
              child: const Text('Open'),
            );
          },
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  test(
    'Status PATCH uses authenticated endpoint and raw states, trims reason',
    () async {
      final api = MerchantApiService(
        token: 'admin-token',
        client: MockClient((request) async {
          expect(request.method, 'PATCH');
          expect(
            request.url.path,
            '/api/v2/admin/merchants/$merchantId/status',
          );
          expect(request.headers['Authorization'], 'Bearer admin-token');
          expect(jsonDecode(request.body), {
            'status': 'ACTIVE',
            'expected_status': 'BLOCKED',
            'reason': 'Đã kiểm tra hồ sơ',
          });
          return jsonResponse({
            'data': {
              'merchant': {
                'id': merchantId,
                'status': 'ACTIVE',
                'updated_at': '2026-11-11T10:00:00Z',
              },
            },
          });
        }),
      );
      final updated = await api.updateMerchantStatus(
        id: merchantId,
        status: 'ACTIVE',
        expectedStatus: 'BLOCKED',
        reason: '  Đã kiểm tra hồ sơ  ',
      );
      expect(updated.status, 'ACTIVE');
      expect(updated.id, merchantId);
      expect(updated.updatedAt.isUtc, isFalse);
      expect(updated.updatedAt, DateTime.utc(2026, 11, 11, 10, 0).toLocal());
    },
  );

  for (final code in [400, 401, 403, 404, 409, 500]) {
    test('API preserves HTTP $code and message', () async {
      final api = MerchantApiService(
        client: MockClient(
          (_) async => jsonResponse({'message': 'Lỗi kiểm thử'}, code),
        ),
      );
      await expectLater(
        api.updateMerchantStatus(
          id: merchantId,
          status: 'BLOCKED',
          expectedStatus: 'ACTIVE',
          reason: 'Lý do kiểm thử',
        ),
        throwsA(
          isA<MerchantApiException>()
              .having((e) => e.statusCode, 'code', code)
              .having((e) => e.message, 'message', 'Lỗi kiểm thử'),
        ),
      );
    });
  }

  test('API rejects a success with the wrong identity or state', () async {
    for (final merchant in [
      {
        'id': 'wrong-id',
        'status': 'BLOCKED',
        'updated_at': '2026-11-11T10:00:00Z',
      },
      {
        'id': merchantId,
        'status': 'SUSPENDED',
        'updated_at': '2026-11-11T10:00:00Z',
      },
      {'id': merchantId, 'status': 'BLOCKED'},
    ]) {
      final api = MerchantApiService(
        client: MockClient(
          (_) async => jsonResponse({
            'data': {'merchant': merchant},
          }),
        ),
      );
      await expectLater(
        api.updateMerchantStatus(
          id: merchantId,
          status: 'BLOCKED',
          expectedStatus: 'ACTIVE',
          reason: 'Lý do kiểm thử',
        ),
        throwsA(isA<MerchantApiException>()),
      );
    }
  });

  test('Network failure is distinguishable from API rejection', () async {
    final api = MerchantApiService(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    await expectLater(
      api.updateMerchantStatus(
        id: merchantId,
        status: 'BLOCKED',
        expectedStatus: 'ACTIVE',
        reason: 'Lý do kiểm thử',
      ),
      throwsA(
        isA<MerchantApiException>().having((e) => e.statusCode, 'code', 0),
      ),
    );
  });

  test(
    'Status result updates all displayed states and preserves KYC, keys and balance',
    () {
      final before = detail('ACTIVE');
      final blocked = before.copyWithStatus(
        status: 'BLOCKED',
        updatedAt: result('BLOCKED').updatedAt,
      );
      expect(blocked.operationalStatus, 'SUSPENDED');
      expect(blocked.owner.status, 'BLOCKED');
      expect(blocked.reviewDecision.operationalStatus, 'SUSPENDED');
      expect(blocked.integration.apiStatus, 'LOCKED');
      expect(blocked.approvalStatus, 'PENDING');
      expect(blocked.owner.kycVerified, false);
      expect(blocked.balance, 123456);
      expect(blocked.integration.apiKeyMasked, before.integration.apiKeyMasked);
      final active = blocked.copyWithStatus(
        status: 'ACTIVE',
        updatedAt: result('ACTIVE').updatedAt,
      );
      expect(active.apiStatus, 'LINKED');
      final missingKey = MerchantDetailModel.fromJson(
        fixture('BLOCKED')
          ..['integration'] = {'has_api_key': true, 'has_secret_key': false},
      );
      expect(
        missingKey
            .copyWithStatus(
              status: 'ACTIVE',
              updatedAt: result('ACTIVE').updatedAt,
            )
            .apiStatus,
        'PENDING_KEY',
      );
      expect(MerchantDetailModel.fromJson({}).canChangeStatus, false);
      expect(detail('SUSPENDED').canChangeStatus, false);
    },
  );

  testWidgets(
    'Reason validation, no duplicate requests and cannot dismiss while saving',
    (tester) async {
      final pending = Completer<MerchantStatusUpdateResult>();
      var calls = 0;
      await openDialog(
        tester,
        onSave: ({required status, required expectedStatus, required reason}) {
          calls++;
          expect(status, 'BLOCKED');
          expect(expectedStatus, 'ACTIVE');
          expect(reason, 'Kiểm tra rủi ro');
          return pending.future;
        },
      );
      await tester.tap(find.text('Xác nhận tạm khóa'));
      await tester.pump();
      expect(calls, 0);
      expect(find.text('Lý do phải có từ 5 đến 500 ký tự.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '  Kiểm tra rủi ro  ');
      await tester.tap(find.text('Xác nhận tạm khóa'));
      await tester.pump();
      await tester.tap(find.text('Đang xử lý...'));
      await tester.pump();
      expect(calls, 1);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Đóng'))
            .onPressed,
        isNull,
      );
      final context = tester.element(find.byType(MerchantStatusDialog));
      await Navigator.of(context).maybePop();
      await tester.pump();
      expect(find.byType(MerchantStatusDialog), findsOneWidget);
      pending.complete(result('BLOCKED'));
      await tester.pumpAndSettle();
      expect(find.byType(MerchantStatusDialog), findsNothing);
    },
  );

  testWidgets(
    'Cancel never submits and unblock sends BLOCKED as expected state',
    (tester) async {
      var calls = 0;
      Future<MerchantStatusUpdateResult> save({
        required String status,
        required String expectedStatus,
        required String reason,
      }) async {
        calls++;
        expect(status, 'ACTIVE');
        expect(expectedStatus, 'BLOCKED');
        return result(status);
      }

      await openDialog(tester, status: 'BLOCKED', onSave: save);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
      expect(calls, 0);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Đã kiểm tra hồ sơ');
      await tester.tap(find.text('Xác nhận mở khóa'));
      await tester.pumpAndSettle();
      expect(calls, 1);
    },
  );

  for (final sameTarget in [true, false]) {
    testWidgets(
      '409 reload requires review, never reverses action (same target=$sameTarget)',
      (tester) async {
        var calls = 0;
        var reloads = 0;
        await openDialog(
          tester,
          onSave:
              ({
                required status,
                required expectedStatus,
                required reason,
              }) async {
                calls++;
                expect(status, 'BLOCKED');
                expect(expectedStatus, 'ACTIVE');
                if (calls == 1) {
                  throw const MerchantApiException('Conflict', statusCode: 409);
                }
                return result(status);
              },
          onReload: () async {
            reloads++;
            if (reloads == 1) throw const MerchantApiException('Offline');
            return detail(sameTarget ? 'BLOCKED' : 'ACTIVE');
          },
        );
        await tester.enterText(find.byType(TextFormField), 'Kiểm tra rủi ro');
        await tester.tap(find.text('Xác nhận tạm khóa'));
        await tester.pumpAndSettle();
        expect(find.text('Xác nhận tạm khóa'), findsNothing);
        await tester.tap(find.text('Tải lại trạng thái'));
        await tester.pumpAndSettle();
        expect(
          find.text('Chưa tải lại được trạng thái. Vui lòng thử tải lại.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Tải lại trạng thái'));
        await tester.pumpAndSettle();
        expect(calls, 1);
        expect(find.text('Kiểm tra rủi ro'), findsOneWidget);
        expect(find.text('Xác nhận mở khóa'), findsNothing);
        final confirm = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Xác nhận tạm khóa'),
        );
        if (sameTarget) {
          expect(confirm.onPressed, isNull);
        } else {
          expect(confirm.onPressed, isNotNull);
          await tester.tap(find.text('Xác nhận tạm khóa'));
          await tester.pumpAndSettle();
          expect(calls, 2);
        }
      },
    );
  }

  testWidgets('Validation error keeps modal and reason for correction', (
    tester,
  ) async {
    await openDialog(
      tester,
      onSave:
          ({required status, required expectedStatus, required reason}) async {
            throw const MerchantApiException(
              'Lý do không hợp lệ',
              statusCode: 400,
            );
          },
    );
    await tester.enterText(find.byType(TextFormField), 'Kiểm tra rủi ro');
    await tester.tap(find.text('Xác nhận tạm khóa'));
    await tester.pumpAndSettle();
    expect(find.text('Lý do không hợp lệ'), findsOneWidget);
    expect(find.text('Kiểm tra rủi ro'), findsOneWidget);
    expect(find.text('Xác nhận tạm khóa'), findsOneWidget);
  });

  for (final refreshFails in [false, true]) {
    testWidgets(
      'Screen updates status and reloads list/KPI on return (refresh fails=$refreshFails)',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1100);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var state = 'ACTIVE';
        var listReads = 0;
        var detailReads = 0;
        final api = MerchantApiService(
          client: MockClient((request) async {
            if (request.method == 'PATCH') {
              state = jsonDecode(request.body)['status'] as String;
              return jsonResponse({
                'data': {
                  'merchant': {
                    'id': merchantId,
                    'status': state,
                    'updated_at': '2026-11-11T10:00:00Z',
                  },
                },
              });
            }
            if (request.url.path.endsWith('/merchants')) {
              listReads++;
              return jsonResponse({
                'data': {
                  'items': [fixture(state)],
                  'stats': {
                    'total_merchants': 1,
                    'suspended_merchants': state == 'BLOCKED' ? 1 : 0,
                  },
                  'pagination': {
                    'total_items': 1,
                    'total_pages': 1,
                    'current_page': 1,
                    'limit': 10,
                  },
                },
              });
            }
            if (request.url.path.endsWith('/fee-config')) {
              return jsonResponse({'data': {}});
            }
            if (request.url.path.endsWith('/history') ||
                request.url.path.endsWith('/audit-logs')) {
              return jsonResponse({
                'data': {
                  'items': [],
                  'pagination': {'total_items': 0, 'total_pages': 1},
                },
              });
            }
            detailReads++;
            if (refreshFails && detailReads > 1) {
              return jsonResponse({'message': 'Offline'}, 500);
            }
            return jsonResponse({'data': fixture(state)});
          }),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: MerchantScreen(apiService: api)),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Merchant Test').first);
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(MerchantButton, 'Tạm khóa hoạt động'),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), 'Kiểm tra rủi ro');
        await tester.tap(find.text('Xác nhận tạm khóa'));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(MerchantButton, 'Mở khóa hoạt động'),
          findsOneWidget,
        );
        expect(find.text('TẠM KHÓA'), findsWidgets);
        if (refreshFails) {
          expect(
            find.textContaining('Chưa tải lại được thông tin chi tiết khác'),
            findsOneWidget,
          );
        }
        await tester.tap(find.text('Quản lý Merchant'));
        await tester.pumpAndSettle();
        expect(listReads, 2);
        expect(detailReads, 2);
        expect(find.text('Tạm khóa (1)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
