import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/theme/app_theme.dart';
import 'package:web_admin/core/utils/date_time_utils.dart';
import 'package:web_admin/core/widgets/app_shell.dart';
import 'package:web_admin/core/widgets/sidebar.dart';
import 'package:web_admin/features/fees/data/fee_api_service.dart';
import 'package:web_admin/features/fees/presentation/fee_config_screen.dart';

void main() {
  final config = {
    'rate_bps': 150,
    'min_fee': 200,
    'max_fee': null,
    'free_threshold_amount': 0,
    'tiers': [
      {'from_amount': 0, 'rate_bps': 150},
      {'from_amount': 200001, 'rate_bps': 120},
      {'from_amount': 1000001, 'rate_bps': 100},
    ],
  };
  http.Response ok(Object data) => http.Response(
    jsonEncode({'data': data}),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
  Future<void> open(WidgetTester tester, FeeApiService api) async {
    tester.view.physicalSize = const Size(1400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FeeConfigScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'loads real API values, validates, previews, confirms reason and refreshes history',
    (tester) async {
      int puts = 0, previews = 0;
      final api = FeeApiService(
        token: 'admin-test',
        client: MockClient((req) async {
          expect(req.headers['Authorization'], 'Bearer admin-test');
          if (req.url.path.endsWith('history')) {
            return ok({
              'items': puts == 0
                  ? []
                  : [
                      {
                        'actor': 'Admin A',
                        'reason': 'Đổi biểu phí',
                        'created_at': '2026-11-15T00:00:00Z',
                        'old_values': {'config': config},
                        'new_values': {
                          'key': 'MERCHANT_FEE_CONFIG',
                          'config': config,
                        },
                      },
                    ],
            });
          }
          if (req.method == 'PUT') {
            puts++;
            expect(jsonDecode(req.body)['reason'], 'Đổi biểu phí');
            return ok({});
          }
          if (req.method == 'POST') {
            previews++;
            expect(
              jsonDecode(req.body)['sample_amounts'],
              FeeApiService.samples,
            );
            return ok({
              'simulation': [
                {
                  'amount': 500000,
                  'qr_payment': {
                    'old_fee': 5000,
                    'new_fee': 6000,
                    'new_net': 494000,
                  },
                },
              ],
            });
          }
          return ok({'config': config, 'updated_at': '2026-11-15T00:00:00Z'});
        }),
      );
      await open(tester, api);
      expect(find.text('Cấu hình phí & chiết khấu'), findsOneWidget);
      expect(find.text('Công thức áp dụng:'), findsNothing);
      expect(find.text('Cách tính phí áp dụng'), findsNothing);
      expect(find.text('Chính sách tính phí người dùng'), findsNothing);
      expect(find.textContaining('Phí_sàn'), findsNothing);
      expect(find.textContaining('max('), findsNothing);
      expect(find.textContaining('QR đang chờ giữ phí'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Lưu cấu hình'),
            )
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byKey(const ValueKey('fee-rate-0')), '101');
      await tester.tap(find.text('Xem trước'));
      await tester.pumpAndSettle();
      expect(previews, 0);
      expect(find.textContaining('Tỷ lệ 0–100%'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('fee-rate-0')), '1.5');
      await tester.tap(find.text('Xem trước'));
      await tester.pumpAndSettle();
      expect(find.text('6000đ'), findsOneWidget);
      expect(find.text('494000đ'), findsOneWidget);
      await tester.tap(find.text('Lưu cấu hình'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xác nhận'));
      await tester.pumpAndSettle();
      expect(puts, 0);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        'Đổi biểu phí',
      );
      await tester.tap(find.text('Xác nhận'));
      await tester.pumpAndSettle();
      expect(puts, 1);
      expect(find.text('Đã cập nhật biểu phí chung'), findsOneWidget);
      expect(find.text('Admin A'), findsOneWidget);
      expect(find.text('Đổi biểu phí'), findsOneWidget);
      expect(find.text('Đang áp dụng'), findsOneWidget);
      expect(find.text('Phiên bản hiệu lực'), findsOneWidget);
      expect(find.text('Chu kỳ áp dụng'), findsOneWidget);
      expect(find.text('Theo thời gian thực'), findsOneWidget);
      expect(find.text('Phạm vi áp dụng tiêu chuẩn'), findsOneWidget);
      expect(find.text('Quyền hạn: Siêu Quản trị viên'), findsOneWidget);
      final diffBtn = find.byKey(const ValueKey('fee-history-diff-0'));
      expect(find.text('Xem lại cấu hình'), findsOneWidget);
      expect(find.text('Diff'), findsNothing);
      expect(find.text('JSON'), findsNothing);
      await tester.ensureVisible(diffBtn);
      await tester.tap(diffBtn);
      await tester.pumpAndSettle();
      expect(find.text('Trước thay đổi'), findsOneWidget);
      expect(find.text('Sau thay đổi'), findsOneWidget);
      expect(find.text('Biểu phí bậc 1'), findsWidgets);
      expect(find.text('Phí tối thiểu'), findsWidgets);
      expect(find.text('Phí tối đa'), findsWidgets);
      expect(find.textContaining('"rate_bps"'), findsNothing);
      expect(find.textContaining('"min_fee"'), findsNothing);
    },
  );
  testWidgets('load error offers retry and changes invalidate preview', (
    tester,
  ) async {
    bool fail = true;
    final api = FeeApiService(
      client: MockClient((req) async {
        if (fail) {
          return http.Response(
            jsonEncode({'message': 'Lỗi tải cấu hình'}),
            500,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (req.url.path.endsWith('history')) return ok({'items': []});
        if (req.method == 'POST') {
          return ok({'simulation': []});
        }
        return ok({'config': config});
      }),
    );
    await open(tester, api);
    expect(find.textContaining('Lỗi tải cấu hình'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem trước'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Lưu cấu hình'),
          )
          .onPressed,
      isNotNull,
    );
    await tester.enterText(find.byKey(const ValueKey('fee-rate-0')), '2');
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Lưu cấu hình'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('hiển thị an toàn ở nhiều độ phân giải 1024/1366/1600px với bảng lịch sử nhiều phiên bản', (
    tester,
  ) async {
    final api = FeeApiService(
      client: MockClient((req) async {
        if (req.url.path.endsWith('history')) {
          return ok({
            'items': [
              {
                'id': 'h2',
                'actor': 'nguyen@ewallet.com',
                'admin': {'full_name': 'Nguyễn Minh Tuấn'},
                'reason': 'Điều chỉnh Bậc 2 từ 1.0% xuống 0.8%',
                'created_at': '2026-11-01T01:30:00Z',
                'old_values': {'config': config},
                'new_values': {'key': 'MERCHANT_FEE_CONFIG', 'config': config},
              },
              {
                'id': 'h1',
                'actor': 'admin@ewallet.com',
                'admin': {'full_name': 'Lê Hoàng Long'},
                'reason': 'Thiết lập biểu phí mặc định',
                'created_at': '2026-08-15T07:15:00Z',
                'old_values': {'config': config},
                'new_values': {'key': 'MERCHANT_FEE_CONFIG', 'config': config},
              },
            ],
          });
        }
        return ok({'config': config, 'updated_at': '2026-11-01T08:30:00+07:00'});
      }),
    );

    for (final size in const [
      Size(1024, 900),
      Size(1366, 900),
      Size(1600, 1800),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: FeeConfigScreen(api: api)),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    expect(find.text('v2.0'), findsWidgets);
    expect(find.text('v2.0 (PROD)'), findsNothing);
    expect(find.text('Đang áp dụng'), findsOneWidget);
    expect(find.text('Lịch sử'), findsOneWidget);
    expect(find.text('Hiển thị 2 phiên bản cấu hình'), findsOneWidget);
  });

  testWidgets(
    'hỗ trợ chuyển đổi MERCHANT/USER, 4 nhóm phí (gồm chế độ Phẳng), bảng mô phỏng 3 luồng, pagination.total_items và updated_at formatDateTimeFull',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final requests = <http.Request>[];
      Map<String, dynamic>? savedPayload;

      final api = FeeApiService(
        token: 'admin-test',
        client: MockClient((req) async {
          requests.add(req);
          if (req.url.path.endsWith('/history')) {
            final key = req.url.queryParameters['key'];
            return ok({
              'items': [
                {
                  'id': 'h-top',
                  'actor': 'Admin Root',
                  'reason': 'Thiết lập ban đầu ($key)',
                  'created_at': '2026-11-15T01:00:00Z',
                  'old_values': {'config': config},
                  'new_values': {'key': key, 'config': config},
                },
              ],
              'pagination': {'total_items': key == 'USER_FEE_CONFIG' ? 5 : 12, 'limit': 50, 'offset': 0},
            });
          }
          if (req.method == 'POST') {
            return ok({
              'simulation': [
                {
                  'amount': 500000,
                  'qr_payment': {'old_fee': 5000, 'new_fee': 7500, 'new_net': 492500},
                  'transfer_outbound': {'old_fee': 1000, 'new_fee': 2500, 'new_total_debit': 502500},
                  'withdraw': {'old_fee': 0, 'new_fee': 3000, 'new_total_debit': 503000},
                },
              ],
            });
          }
          if (req.method == 'PUT') {
            savedPayload = jsonDecode(req.body) as Map<String, dynamic>;
            return ok({});
          }
          return ok({
            'config': {
              ...config,
              'transfer_fee_bps': 50,
              'transfer_min_fee': 1000,
              'transfer_max_fee': 20000,
              'withdraw_fee_bps': 60,
              'withdraw_free_quota_per_month': 50000000,
              'monthly_plan_enabled': false,
              'monthly_plan_fee': 0,
              'monthly_grace_days': 7,
            },
            'updated_at': '2026-11-18T08:30:00.000Z',
          });
        }),
      );

      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: FeeConfigScreen(api: api))),
      );
      await tester.pumpAndSettle();

      // Kiểm tra version từ pagination.total_items (12) & updated_at theo formatDateTimeFull
      expect(find.text('v12.0'), findsWidgets);
      expect(find.text('v12.0 (PROD)'), findsNothing);
      final expectedUpdated = formatDateTimeFull(
        DateTime.utc(2026, 11, 18, 8, 30).toLocal(),
      );
      expect(find.text(expectedUpdated), findsOneWidget);

      // Hiển thị đủ 3 nhóm phí hiệu lực (QR/Chuyển/Rút VND) và không hiển thị khối Gói tháng
      expect(find.byKey(const ValueKey('fee_group_transfer')), findsOneWidget);
      expect(find.byKey(const ValueKey('fee_group_withdraw')), findsOneWidget);
      expect(find.byKey(const ValueKey('fee_group_monthly_plan')), findsNothing);
      expect(
        find.text('Hạn mức rút miễn phí / tháng (VND)'),
        findsOneWidget,
      );
      expect(find.text('lượt'), findsNothing);

      expect(
        find.text('Lịch sử thay đổi cấu hình phí chiết khấu đối tác'),
        findsOneWidget,
      );

      // Chuyển sang USER_FEE_CONFIG
      await tester.tap(find.byKey(const ValueKey('fee_role_user')));
      await tester.pumpAndSettle();
      expect(find.text('v5.0'), findsWidgets);
      expect(find.text('v5.0 (PROD)'), findsNothing);
      expect(find.text('Biểu phí ví người dùng cá nhân'), findsOneWidget);
      expect(find.text('Giới hạn & Ngưỡng miễn phí (Người dùng)'), findsOneWidget);
      expect(
        find.text('Hạn mức rút tiền về ngân hàng liên kết'),
        findsOneWidget,
      );
      expect(
        find.text('Lịch sử thay đổi cấu hình phí người dùng'),
        findsOneWidget,
      );
      expect(
        find.text('Thiết lập ban đầu (USER_FEE_CONFIG)'),
        findsOneWidget,
      );
      expect(
        requests.any(
          (r) =>
              r.url.path.endsWith('/default') &&
              r.url.queryParameters['role'] == 'USER',
        ),
        isTrue,
      );
      expect(
        requests.any(
          (r) =>
              r.url.path.endsWith('/history') &&
              r.url.queryParameters['key'] == 'USER_FEE_CONFIG',
        ),
        isTrue,
      );

      // Chọn chế độ Phẳng (%), chỉnh sửa hạn mức rút (VND) và Xem trước 3 luồng
      await tester.tap(find.byKey(const ValueKey('fee_mode_flat')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('fee_flat_rate_field')),
        '1.25',
      );
      await tester.enterText(
        find.byKey(const ValueKey('fee_withdraw_quota_field')),
        '25000000',
      );
      await tester.tap(find.text('Xem trước'));
      await tester.pumpAndSettle();

      expect(find.text('7500đ'), findsOneWidget);
      expect(find.text('1000đ → 2500đ'), findsOneWidget);
      expect(find.text('502500đ'), findsOneWidget);
      expect(find.text('0đ → 3000đ'), findsOneWidget);
      expect(find.text('503000đ'), findsOneWidget);

      // Lưu cấu hình & xác nhận payload
      await tester.tap(find.text('Lưu cấu hình'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        'Cập nhật biểu phí User 3 nhóm',
      );
      await tester.tap(find.text('Xác nhận'));
      await tester.pumpAndSettle();

      expect(savedPayload, isNotNull);
      final sentCfg = savedPayload!['config'] as Map<String, dynamic>;
      expect(sentCfg['rate_bps'], 125);
      expect(sentCfg['tiers'], isEmpty);
      expect(sentCfg['transfer_fee_bps'], 50);
      expect(sentCfg['withdraw_free_quota_per_month'], 25000000);
      expect(sentCfg.containsKey('monthly_plan_enabled'), isFalse);
      expect(sentCfg.containsKey('monthly_plan_fee'), isFalse);
      expect(sentCfg.containsKey('monthly_grace_days'), isFalse);
    },
  );

  testWidgets('hiển thị Dark Mode và bên trong AdminShell ở 1024px không tràn khung hình', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = FeeApiService(
      token: 'admin-test',
      client: MockClient((req) async {
        if (req.url.path.endsWith('/history')) {
          final key = req.url.queryParameters['key'];
          return ok({
            'items': [
              {
                'id': 'h-dark-1',
                'actor': 'admin@ewallet.com',
                'admin': {'full_name': 'Administrator', 'email': 'admin@ewallet.com'},
                'reason': 'Cập nhật cấu hình chế độ tối ($key)',
                'created_at': '2026-11-21T10:37:37Z',
                'old_values': {'config': config},
                'new_values': {'key': key, 'config': config},
              },
            ],
            'pagination': {'total_items': 2, 'limit': 50, 'offset': 0},
          });
        }
        return ok({
          'config': {
            ...config,
            'transfer_fee_bps': 0,
            'transfer_min_fee': 0,
            'transfer_max_fee': null,
            'withdraw_fee_bps': 50,
            'withdraw_free_quota_per_month': 50000000,
          },
          'updated_at': '2026-11-21T10:37:37Z',
        });
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: AdminShell(
          currentItem: AdminNavItem.fees,
          onItemSelected: (_) {},
          title: 'Cấu hình phí & chiết khấu',
          isDarkMode: true,
          child: FeeConfigScreen(api: api),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('fee_role_user')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Biểu phí ví người dùng cá nhân'), findsOneWidget);
    expect(
      find.text('Lịch sử thay đổi cấu hình phí người dùng'),
      findsOneWidget,
    );
  });
}
