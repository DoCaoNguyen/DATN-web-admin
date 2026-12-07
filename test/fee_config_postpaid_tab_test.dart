import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/theme/app_theme.dart';
import 'package:web_admin/features/fees/data/fee_api_service.dart';
import 'package:web_admin/features/fees/presentation/fee_config_screen.dart';
import 'package:web_admin/features/system_configs/data/system_config_api_service.dart';

class _FakeFeeAndPostpaidServer {
  Map<String, dynamic> postpaidConfig = {
    'enabled': true,
    'default_credit_limit': 2000000,
    'min_account_days': 1,
    'billing_day': 20,
    'due_day': 5,
    'late_fee_tier1_bps': 525,
    'late_fee_tier2_bps': 1050,
    'late_fee_tier3_bps': 1575,
    'late_fee_tier4_bps': 2100,
    'monthly_service_fee': 20000,
    'free_service_fee_tx_count': 1,
  };

  final List<Map<String, dynamic>> postpaidHistory = [
    {
      'id': 'pp-hist-1',
      'key': 'POSTPAID_CONFIG',
      'action': 'SYSTEM_CONFIG_UPDATED',
      'reason': 'Thiết lập cấu hình Ví trả sau ban đầu',
      'admin_name': 'Root Admin',
      'created_at': '2026-11-20T08:00:00Z',
      'old_values': {
        'key': 'POSTPAID_CONFIG',
        'config': {'default_credit_limit': 1000000},
      },
      'new_values': {
        'key': 'POSTPAID_CONFIG',
        'config': {'default_credit_limit': 2000000},
        'diff': [
          {
            'path': 'default_credit_limit',
            'old_value': 1000000,
            'new_value': 2000000,
          }
        ],
      },
    },
  ];

  String? lastPutReason;
  Map<String, dynamic>? lastPutConfig;

  MockClient createClient() {
    return MockClient((request) async {
      final path = request.url.path;

      // Legacy Fee endpoints (MERCHANT / USER)
      if (request.method == 'GET' &&
          path.endsWith('/admin/merchants/fee-config/default')) {
        final role = request.url.queryParameters['role'] ?? 'MERCHANT';
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'key': role == 'USER' ? 'USER_FEE_CONFIG' : 'MERCHANT_FEE_CONFIG',
              'role': role,
              'updated_at': '2026-11-20T08:00:00Z',
              'config': {
                'rate_bps': 100,
                'min_fee': 0,
                'max_fee': 50000,
                'free_threshold_amount': 0,
                'transfer_fee_bps': 50,
                'transfer_min_fee': 0,
                'transfer_max_fee': null,
                'withdraw_fee_bps': 50,
                'withdraw_free_quota_per_month': 0,
                'tiers': role == 'USER'
                    ? []
                    : [
                        {'from_amount': 0, 'rate_bps': 150},
                        {'from_amount': 200001, 'rate_bps': 120},
                      ],
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'GET' &&
          path.endsWith('/admin/merchants/fee-config/history')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [],
              'pagination': {'total_items': 0, 'limit': 50, 'offset': 0},
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      // POSTPAID_CONFIG endpoints
      if (request.method == 'GET' &&
          path.endsWith('/admin/system-configs/POSTPAID_CONFIG')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'key': 'POSTPAID_CONFIG',
              'label': 'Cấu hình Ví trả sau',
              'effective_scope':
                  'Áp dụng cho lượt mở Ví trả sau mới và các kỳ chốt sao kê / tính phí tự động sắp tới; không hồi tố các sao kê đã chốt.',
              'updated_at': '2026-11-20T08:00:00Z',
              'updated_by_name': 'Root Admin',
              'config': postpaidConfig,
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'POST' &&
          path.endsWith('/admin/system-configs/POSTPAID_CONFIG/preview')) {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final proposed = Map<String, dynamic>.from(body['config'] as Map);
        final hasChanges =
            proposed['default_credit_limit'] != postpaidConfig['default_credit_limit'];
        final changes = hasChanges
            ? [
                {
                  'path': 'default_credit_limit',
                  'old_value': postpaidConfig['default_credit_limit'],
                  'new_value': proposed['default_credit_limit'],
                }
              ]
            : <Map<String, dynamic>>[];
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'key': 'POSTPAID_CONFIG',
              'label': 'Cấu hình Ví trả sau',
              'effective_scope':
                  'Áp dụng cho lượt mở Ví trả sau mới và các kỳ chốt sao kê / tính phí tự động sắp tới; không hồi tố các sao kê đã chốt.',
              'dry_run': true,
              'has_changes': hasChanges,
              'changed_count': changes.length,
              'old_config': postpaidConfig,
              'proposed_config': proposed,
              'diff': {
                'has_changes': hasChanges,
                'changed_count': changes.length,
                'changes': changes,
              },
              'simulation': {
                'vn_current_date': '2026-12-03',
                'open_wallets_count': 8,
                'tier_simulations': [
                  {
                    'tier': 1,
                    'label': '1–4 ngày',
                    'old_bps': 525,
                    'proposed_bps': 525,
                    'old_fee': 52500,
                    'proposed_fee': 52500,
                  },
                  {
                    'tier': 2,
                    'label': '5–9 ngày',
                    'old_bps': 1050,
                    'proposed_bps': 1050,
                    'old_fee': 105000,
                    'proposed_fee': 105000,
                  },
                  {
                    'tier': 3,
                    'label': '10–13 ngày',
                    'old_bps': 1575,
                    'proposed_bps': 1575,
                    'old_fee': 157500,
                    'proposed_fee': 157500,
                  },
                  {
                    'tier': 4,
                    'label': 'Từ 14 ngày trở lên',
                    'old_bps': 2100,
                    'proposed_bps': 2100,
                    'old_fee': 210000,
                    'proposed_fee': 210000,
                  },
                ],
              },
              'warnings': [
                'Ngày đến hạn thanh toán (ngày 5) nhỏ hơn hoặc bằng ngày chốt sao kê (ngày 20): hạn thanh toán sẽ được tính vào ngày 5 của tháng kế tiếp sau kỳ chốt sao kê.',
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'PUT' &&
          path.endsWith('/admin/system-configs/POSTPAID_CONFIG')) {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        lastPutReason = body['reason']?.toString();
        lastPutConfig = Map<String, dynamic>.from(body['config'] as Map);
        final prev = postpaidConfig;
        postpaidConfig = lastPutConfig!;
        postpaidHistory.insert(0, {
          'id': 'pp-hist-${postpaidHistory.length + 1}',
          'key': 'POSTPAID_CONFIG',
          'action': 'SYSTEM_CONFIG_UPDATED',
          'reason': lastPutReason,
          'admin_name': 'Root Admin',
          'created_at': '2026-11-21T07:30:00Z',
          'old_values': {'key': 'POSTPAID_CONFIG', 'config': prev},
          'new_values': {'key': 'POSTPAID_CONFIG', 'config': postpaidConfig, 'diff': []},
        });
        return http.Response(
          jsonEncode({'success': true, 'data': {'key': 'POSTPAID_CONFIG', 'updated': true}}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'GET' &&
          path.endsWith('/admin/system-configs/history')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': postpaidHistory,
              'pagination': {
                'limit': 10,
                'offset': 0,
                'total_items': postpaidHistory.length,
                'has_more': false,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      return http.Response(jsonEncode({'success': false}), 404);
    });
  }
}

void main() {
  Future<void> pumpFeeWithPostpaid(
    WidgetTester tester, {
    required Size size,
    required ThemeData theme,
    required _FakeFeeAndPostpaidServer server,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final client = server.createClient();
    final sharedCache = AdminReadCache();
    final feeApi = FeeApiService(client: client, token: 'tok', cache: sharedCache);
    final sysApi =
        SystemConfigApiService(client: client, token: 'tok', cache: sharedCache);

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: FeeConfigScreen(api: feeApi, systemConfigApi: sysApi),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final width in const [1024.0, 1366.0, 1600.0]) {
    testWidgets('FeeConfigScreen Postpaid tab renders cleanly without overflow at ${width.toInt()}px', (
      tester,
    ) async {
      final server = _FakeFeeAndPostpaidServer();
      await pumpFeeWithPostpaid(
        tester,
        size: Size(width, 960),
        theme: AppTheme.lightTheme,
        server: server,
      );

      // Default tab remains MERCHANT
      expect(find.byKey(const ValueKey('fee_role_merchant')), findsOneWidget);
      expect(find.byKey(const ValueKey('fee_role_user')), findsOneWidget);
      expect(find.byKey(const ValueKey('fee_role_postpaid')), findsOneWidget);

      // Switch to POSTPAID tab
      await tester.tap(find.byKey(const ValueKey('fee_role_postpaid')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('field-postpaid-enabled')), findsOneWidget);
      expect(find.byKey(const Key('field-postpaid-billing_day')), findsOneWidget);

      // Switch back to USER / MERCHANT smoothly
      await tester.tap(find.byKey(const ValueKey('fee_role_user')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fee_group_transfer')), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('FeeConfigScreen Postpaid tab supports Dark Mode cleanly', (
    tester,
  ) async {
    final server = _FakeFeeAndPostpaidServer();
    await pumpFeeWithPostpaid(
      tester,
      size: const Size(1366, 960),
      theme: AppTheme.darkTheme,
      server: server,
    );

    await tester.tap(find.byKey(const ValueKey('fee_role_postpaid')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('field-postpaid-late_fee_tier1_bps')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('field-postpaid-late_fee_tier2_bps')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('field-postpaid-late_fee_tier3_bps')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('field-postpaid-late_fee_tier4_bps')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('FeeConfigScreen Postpaid tab enforces preview -> edit invalidates -> save with reason and expands history', (
    tester,
  ) async {
    final server = _FakeFeeAndPostpaidServer();
    await pumpFeeWithPostpaid(
      tester,
      size: const Size(1366, 960),
      theme: AppTheme.lightTheme,
      server: server,
    );

    await tester.tap(find.byKey(const ValueKey('fee_role_postpaid')));
    await tester.pumpAndSettle();

    final saveBtn = find.byKey(const Key('btn-save-config'));
    final previewBtn = find.byKey(const Key('btn-preview-config'));
    expect(tester.widget<ButtonStyleButton>(saveBtn).onPressed, isNull);

    await tester.ensureVisible(previewBtn);
    await tester.tap(previewBtn);
    await tester.pumpAndSettle();
    final previewCard = find.byKey(const Key('preview-result-card'));
    expect(previewCard, findsOneWidget);
    expect(
      find.descendant(
        of: previewCard,
        matching: find.text('Kết quả xem trước thay đổi cấu hình Ví trả sau'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: previewCard,
        matching: find.text(
          'Bản xem trước ở chế độ chạy thử (chưa lưu vào cơ sở dữ liệu).',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: previewCard,
        matching: find.text('Không có thay đổi so với hiện tại'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: previewCard,
        matching: find.text('Ngày hiện tại (Việt Nam)'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('POSTPAID_CONFIG'), findsNothing);
    expect(find.textContaining('dry-run'), findsNothing);
    expect(find.textContaining('so với DB'), findsNothing);
    expect(find.textContaining('chạy job'), findsNothing);
    expect(find.textContaining('BNPL'), findsNothing);
    expect(tester.widget<ButtonStyleButton>(saveBtn).onPressed, isNotNull);

    // Editing field re-locks save button
    await tester.enterText(
      find.byKey(const Key('field-postpaid-default_credit_limit')),
      '3000000',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('preview-result-card')), findsNothing);
    expect(tester.widget<ButtonStyleButton>(saveBtn).onPressed, isNull);

    // Preview again with changed value and verify pure-Vietnamese diff labels
    await tester.ensureVisible(previewBtn);
    await tester.tap(previewBtn);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: previewCard,
        matching: find.text('Hạn mức mặc định'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: previewCard,
        matching: find.text('Hiện tại: 2.000.000 đ'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: previewCard,
        matching: find.text('Đề xuất: 3.000.000 đ'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('default_credit_limit'), findsNothing);
    expect(tester.widget<ButtonStyleButton>(saveBtn).onPressed, isNotNull);

    // Open confirm dialog
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dialog-confirm-system-config')), findsOneWidget);

    // Reason < 5 chars blocked
    await tester.enterText(find.byKey(const Key('input-save-reason')), '123');
    await tester.tap(find.byKey(const Key('btn-confirm-save')));
    await tester.pumpAndSettle();
    expect(find.text('Lý do thay đổi phải từ 5 đến 500 ký tự'), findsOneWidget);

    // Valid reason 5-500 chars commits
    await tester.enterText(
      find.byKey(const Key('input-save-reason')),
      'Tăng hạn mức mặc định Ví trả sau lên 3 triệu',
    );
    await tester.tap(find.byKey(const Key('btn-confirm-save')));
    await tester.pumpAndSettle();

    expect(
      server.lastPutReason,
      equals('Tăng hạn mức mặc định Ví trả sau lên 3 triệu'),
    );
    expect(server.lastPutConfig?['default_credit_limit'], equals(3000000));

    // Verify history card matches FeeHistoryCard (pure Vietnamese badge, 6-column table, version, status, Diff/JSON)
    final historyCard = find.byKey(const Key('history-section-card'));
    expect(historyCard, findsOneWidget);
    expect(
      find.descendant(
        of: historyCard,
        matching: find.text('Cập nhật cấu hình hệ thống'),
      ),
      findsOneWidget,
    );
    expect(find.text('SYSTEM_CONFIG_UPDATED'), findsNothing);
    expect(
      find.descendant(of: historyCard, matching: find.text('MÃ VERSION')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: historyCard, matching: find.text('NGÀY GIỜ ÁP DỤNG')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: historyCard, matching: find.text('NGƯỜI CẬP NHẬT')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: historyCard, matching: find.text('NỘI DUNG THAY ĐỔI')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: historyCard, matching: find.text('TRẠNG THÁI')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: historyCard, matching: find.text('THAO TÁC')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: historyCard, matching: find.text('v2.0')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: historyCard, matching: find.text('v1.0')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: historyCard, matching: find.text('Đang áp dụng')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: historyCard, matching: find.text('Lịch sử')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: historyCard,
        matching: find.text('Hiển thị 2 phiên bản cấu hình'),
      ),
      findsOneWidget,
    );

    // Expand newest history item to verify pure-Vietnamese Trước thay đổi / Sau thay đổi (no JSON)
    expect(
      find.descendant(
        of: historyCard,
        matching: find.text('Xem lại cấu hình'),
      ),
      findsNWidgets(2),
    );
    expect(find.text('Diff'), findsNothing);
    expect(find.text('JSON'), findsNothing);
    final histTile = find.byKey(const Key('history-item-pp-hist-2'));
    await tester.ensureVisible(histTile);
    await tester.tap(histTile);
    await tester.pumpAndSettle();
    expect(find.text('Trước thay đổi'), findsOneWidget);
    expect(find.text('Sau thay đổi'), findsOneWidget);
    expect(
      find.descendant(
        of: historyCard,
        matching: find.text('Hạn mức mặc định'),
      ),
      findsNWidgets(2),
    );
    expect(
      find.descendant(of: historyCard, matching: find.text('2.000.000 đ')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: historyCard, matching: find.text('3.000.000 đ')),
      findsOneWidget,
    );
    expect(find.textContaining('"default_credit_limit"'), findsNothing);
  });

  testWidgets('FeeConfigScreen Postpaid tab empty history state matches Tab 1 & Tab 2 without raw config keys', (
    tester,
  ) async {
    final server = _FakeFeeAndPostpaidServer()..postpaidHistory.clear();
    await pumpFeeWithPostpaid(
      tester,
      size: const Size(1366, 960),
      theme: AppTheme.lightTheme,
      server: server,
    );

    await tester.tap(find.byKey(const ValueKey('fee_role_postpaid')));
    await tester.pumpAndSettle();

    expect(find.text('Lịch sử thay đổi cấu hình Ví trả sau'), findsOneWidget);
    expect(find.text('Cập nhật cấu hình hệ thống'), findsOneWidget);
    expect(find.text('SYSTEM_CONFIG_UPDATED'), findsNothing);
    expect(find.text('Chưa có lịch sử thay đổi'), findsOneWidget);
    expect(
      find.text(
        'Các cập nhật cấu hình Ví trả sau sau khi xác nhận sẽ được lưu lại tại đây để đối soát.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('POSTPAID_CONFIG'), findsNothing);
    expect(find.text('Hiển thị 0 phiên bản cấu hình'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
