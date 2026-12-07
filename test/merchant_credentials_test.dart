import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/features/merchant/data/merchant_api_service.dart';
import 'package:web_admin/features/merchant/models/merchant_credentials.dart';
import 'package:web_admin/features/merchant/presentation/merchant_credentials_view.dart';
import 'merchant_status_update_test.dart' as fixtures;

Map<String, dynamic> meta(String state, [String revision = '0']) => {
  'merchant_id': fixtures.merchantId,
  'state': state,
  'revision': revision,
  'api_key_masked': state == 'UNCONFIGURED' ? null : 'pk_••••1234',
};
http.Response response(Object data, [int status = 200]) => http.Response(
  jsonEncode({'data': data}),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
final emptyHistory = {
  'items': [],
  'pagination': {'total_pages': 0, 'total_items': 0},
};
Future<void> open(
  WidgetTester tester,
  MerchantApiService api, {
  Future<void> Function()? onChanged,
  ValueNotifier<bool>? visible,
}) async {
  tester.view.physicalSize = const Size(1400, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  Widget content() => SingleChildScrollView(
    child: MerchantCredentialsView(
      detail: fixtures.detail('ACTIVE'),
      apiService: api,
      onChanged: onChanged,
    ),
  );
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: visible == null
            ? content()
            : ValueListenableBuilder<bool>(
                valueListenable: visible,
                builder: (_, show, child) =>
                    show ? content() : const Text('Other page'),
              ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> submit(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(FilledButton, label));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField), 'Thay đổi theo yêu cầu');
  await tester.tap(find.text('Xác nhận'));
  await tester.pumpAndSettle();
}

void main() {
  test('metadata supports all states and rejects invalid responses', () {
    for (final state in ['UNCONFIGURED', 'ACTIVE', 'REVOKED']) {
      expect(MerchantCredentials.fromJson(meta(state)).state, state);
    }
    expect(
      () => MerchantCredentials.fromJson(meta('UNKNOWN')),
      throwsFormatException,
    );
  });
  test(
    'mutation uses revision/reason and secret can only be taken once',
    () async {
      final api = MerchantApiService(
        token: 'test-token',
        client: MockClient((req) async {
          expect(req.method, 'POST');
          expect(req.url.path.endsWith('/credentials/rotate'), isTrue);
          expect(req.headers['Authorization'], 'Bearer test-token');
          expect(jsonDecode(req.body), {
            'expected_revision': '1',
            'reason': 'Lý do xoay khóa',
          });
          return response({
            ...meta('ACTIVE', '2'),
            'secret_key': 'test-once-secret',
            'cancelled_payments': 2,
          });
        }),
      );
      final result = await api.mutateCredentials(
        fixtures.merchantId,
        'rotate',
        revision: '1',
        reason: ' Lý do xoay khóa ',
      );
      expect(result.takeSecret(), 'test-once-secret');
      expect(result.takeSecret(), isNull);
      expect(result.cancelledPayments, 2);
    },
  );
  testWidgets('revoke validates reason and refreshes state/history/detail', (
    tester,
  ) async {
    String state = 'ACTIVE';
    int historyReads = 0, changed = 0, posts = 0;
    final api = MerchantApiService(
      client: MockClient((req) async {
        if (req.method == 'POST') {
          posts++;
          state = 'REVOKED';
          return response(meta(state));
        }
        if (req.url.path.endsWith('audit-logs')) {
          historyReads++;
          return response(emptyHistory);
        }
        return response(meta(state));
      }),
    );
    await open(
      tester,
      api,
      onChanged: () async {
        changed++;
      },
    );
    expect(find.text('Chưa có lịch sử credentials'), findsOneWidget);
    expect(find.text('Sao chép'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Thu hồi khóa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác nhận'));
    await tester.pumpAndSettle();
    expect(posts, 0);
    expect(find.text('Nhập lý do từ 5 đến 500 ký tự'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Thu hồi do yêu cầu');
    await tester.tap(find.text('Xác nhận'));
    await tester.pumpAndSettle();
    expect(find.text('REVOKED'), findsOneWidget);
    expect(changed, 1);
    expect(historyReads, greaterThan(1));
    expect(
      find.widgetWithText(FilledButton, 'Cấp lại sau thu hồi'),
      findsOneWidget,
    );
  });
  testWidgets('UNCONFIGURED shows self-issue notice and rotate shows secret once without revealing on reload', (
    tester,
  ) async {
    String state = 'UNCONFIGURED';
    int changed = 0;
    final api = MerchantApiService(
      client: MockClient((req) async {
        if (req.method == 'POST') {
          state = 'ACTIVE';
          return response({
            ...meta(state, '2'),
            'secret_key': 'one-time-value',
          });
        }
        return response(
          req.url.path.endsWith('audit-logs') ? emptyHistory : meta(state, state == 'UNCONFIGURED' ? '0' : '2'),
        );
      }),
    );
    await open(
      tester,
      api,
      onChanged: () async {
        changed++;
      },
    );
    expect(find.widgetWithText(FilledButton, 'Cấp khóa lần đầu'), findsNothing);
    expect(
      find.textContaining('Merchant chưa tự khởi tạo bộ khóa tích hợp'),
      findsOneWidget,
    );

    // Once Merchant has self-issued and state becomes ACTIVE, ADMIN can rotate
    state = 'ACTIVE';
    await tester.tap(find.byTooltip('Tải lại credentials'));
    await tester.pumpAndSettle();

    await submit(tester, 'Cấp lại bộ khóa');
    expect(find.text('one-time-value'), findsOneWidget);
    await tester.tap(find.text('Đã lưu, đóng'));
    await tester.pumpAndSettle();
    expect(find.text('one-time-value'), findsNothing);
    expect(changed, 1);
    await tester.tap(find.byTooltip('Tải lại credentials'));
    await tester.pumpAndSettle();
    expect(find.text('one-time-value'), findsNothing);
  });
  testWidgets('409 refreshes current metadata and shows actionable error', (
    tester,
  ) async {
    String state = 'ACTIVE';
    int changed = 0;
    final api = MerchantApiService(
      client: MockClient((req) async {
        if (req.method == 'POST') {
          state = 'REVOKED';
          return http.Response(
            jsonEncode({'message': 'Khóa đã thay đổi, hãy tải lại'}),
            409,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return response(
          req.url.path.endsWith('audit-logs') ? emptyHistory : meta(state),
        );
      }),
    );
    await open(
      tester,
      api,
      onChanged: () async {
        changed++;
      },
    );
    await submit(tester, 'Cấp lại bộ khóa');
    expect(find.text('REVOKED'), findsOneWidget);
    expect(find.text('Khóa đã thay đổi, hãy tải lại'), findsOneWidget);
    expect(changed, 1);
  });
  testWidgets('leaving the credentials view removes the secret dialog', (
    tester,
  ) async {
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    final api = MerchantApiService(
      client: MockClient(
        (req) async => response(
          req.method == 'POST'
              ? {...meta('ACTIVE', '2'), 'secret_key': 'discard-this-secret'}
              : req.url.path.endsWith('audit-logs')
              ? emptyHistory
              : meta('ACTIVE', '1'),
        ),
      ),
    );
    await open(tester, api, visible: visible);
    await submit(tester, 'Cấp lại bộ khóa');
    expect(find.text('discard-this-secret'), findsOneWidget);
    visible.value = false;
    await tester.pumpAndSettle();
    expect(find.text('discard-this-secret'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('metadata errors can be retried', (tester) async {
    bool fail = true;
    final api = MerchantApiService(
      client: MockClient((req) async {
        if (fail) {
          return http.Response(
            jsonEncode({'message': 'Không thể tải khóa'}),
            500,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return response(
          req.url.path.endsWith('audit-logs') ? emptyHistory : meta('ACTIVE'),
        );
      }),
    );
    await open(tester, api);
    expect(find.text('Không thể tải khóa'), findsWidgets);
    fail = false;
    await tester.tap(find.byTooltip('Tải lại credentials'));
    await tester.pumpAndSettle();
    expect(find.text('ACTIVE'), findsOneWidget);
  });
}
