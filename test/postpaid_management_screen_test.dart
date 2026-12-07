import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/theme/app_theme.dart';
import 'package:web_admin/core/utils/date_time_utils.dart';
import 'package:web_admin/core/widgets/app_date_range_picker.dart';
import 'package:web_admin/core/widgets/app_shell.dart';
import 'package:web_admin/core/widgets/sidebar.dart';
import 'package:web_admin/features/dashboard/presentation/widgets/kpi_card_shell.dart';
import 'package:web_admin/features/postpaid/data/postpaid_admin_api_service.dart';
import 'package:web_admin/features/postpaid/models/postpaid_admin_models.dart';
import 'package:web_admin/features/postpaid/presentation/postpaid_management_screen.dart';
import 'package:web_admin/features/postpaid/presentation/widgets/postpaid_overview_header.dart';

final Uint8List _kSamplePng = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

class _FakePostpaidBackend {
  final List<Map<String, dynamic>> wallets = [
    {
      'user_id': 'u-active',
      'full_name': 'Nguyen Van An',
      'phone': '0901111111',
      'email': 'an@example.com',
      'user_status': 'ACTIVE',
      'status': 'ACTIVE',
      'lock_reason': null,
      'overdue_count': 1,
      'days_overdue': 0,
      'credit_limit': 1500000,
      'used_amount': 0,
      'available_limit': 1500000,
      'billed_amount': 0,
      'service_fee_amount': 0,
      'late_fee_amount': 0,
      'unbilled_amount': 0,
      'current_cycle_month': '2026-11',
      'due_date': '2026-12-05',
      'overdue_cycle_principal': 0,
      'activated_at': '2026-10-01T00:00:00Z',
      'updated_at': '2026-11-20T00:00:00Z',
    },
    {
      'user_id': 'u-pastdue',
      'full_name': 'Tran Thi Binh',
      'phone': '0902222222',
      'email': 'binh@example.com',
      'user_status': 'ACTIVE',
      'status': 'PAST_DUE',
      'lock_reason': null,
      'overdue_count': 1,
      'days_overdue': 10,
      'credit_limit': 2000000,
      'used_amount': 1200000,
      'available_limit': 0,
      'billed_amount': 1000000,
      'service_fee_amount': 20000,
      'late_fee_amount': 180000,
      'unbilled_amount': 0,
      'current_cycle_month': '2026-11',
      'due_date': '2026-11-05',
      'overdue_cycle_principal': 1000000,
      'activated_at': '2026-10-01T00:00:00Z',
      'updated_at': '2026-11-21T00:00:00Z',
    },
    {
      'user_id': 'u-repeat',
      'full_name': 'Le Van Cuong',
      'phone': '0903333333',
      'email': 'cuong@example.com',
      'user_status': 'ACTIVE',
      'status': 'FROZEN',
      'lock_reason': 'OVERDUE_REPEAT',
      'overdue_count': 2,
      'days_overdue': 0,
      'credit_limit': 1000000,
      'used_amount': 0,
      'available_limit': 0,
      'billed_amount': 0,
      'service_fee_amount': 0,
      'late_fee_amount': 0,
      'unbilled_amount': 0,
      'current_cycle_month': '2026-11',
      'due_date': '2026-12-05',
      'overdue_cycle_principal': 0,
      'activated_at': '2026-09-01T00:00:00Z',
      'updated_at': '2026-11-19T00:00:00Z',
    },
    {
      'user_id': 'u-user-freeze',
      'full_name': 'Pham Thi Dung',
      'phone': '0904444444',
      'email': 'dung@example.com',
      'user_status': 'ACTIVE',
      'status': 'FROZEN',
      'lock_reason': 'USER_FREEZE',
      'overdue_count': 0,
      'days_overdue': 0,
      'credit_limit': 2000000,
      'used_amount': 0,
      'available_limit': 0,
      'billed_amount': 0,
      'service_fee_amount': 0,
      'late_fee_amount': 0,
      'unbilled_amount': 0,
      'current_cycle_month': '2026-11',
      'due_date': '2026-12-05',
      'overdue_cycle_principal': 0,
      'activated_at': '2026-09-15T00:00:00Z',
      'updated_at': '2026-11-18T00:00:00Z',
    },
  ];

  final List<Map<String, dynamic>> unlockRequests = [
    {
      'id': 'req-1',
      'user_id': 'u-repeat',
      'full_name': 'Le Van Cuong',
      'phone': '0903333333',
      'email': 'cuong@example.com',
      'wallet_status': 'FROZEN',
      'wallet_lock_reason': 'OVERDUE_REPEAT',
      'status': 'PENDING',
      'user_note': 'Sao ke luong thang 11',
      'proof_count': 1,
      'proof_indexes': [0],
      'overdue_count_snapshot': 2,
      'credit_limit_snapshot': 1000000,
      'current_credit_limit': 1000000,
      'reviewer_name': null,
      'admin_note': null,
      'reviewed_at': null,
      'created_at': '2026-11-21T08:00:00Z',
    },
  ];

  final List<Map<String, dynamic>> entries = [
    {
      'id': 'entry-1',
      'user_id': 'u-pastdue',
      'full_name': 'Tran Thi Binh',
      'phone': '0902222222',
      'tx_id': null,
      'ref_tx_id': null,
      'action': 'LATE_FEE',
      'amount': 160650,
      'delta_used': 160650,
      'used_before': 1020000,
      'used_after': 1180650,
      'cycle_month': '2026-11',
      'late_fee_tier': 3,
      'note': 'Phi cham tra bac 3 (10-13 ngay)',
      'created_at': '2026-11-21T01:00:00Z',
    },
    {
      'id': 'entry-2',
      'user_id': 'u-active',
      'full_name': 'Nguyen Van An',
      'phone': '0901111111',
      'tx_id': 'tx-purchase-1',
      'ref_tx_id': null,
      'action': 'PURCHASE',
      'amount': 500000,
      'delta_used': 500000,
      'used_before': 0,
      'used_after': 500000,
      'cycle_month': '2026-11',
      'late_fee_tier': null,
      'note': 'Thanh toan QR',
      'created_at': '2026-11-20T09:00:00Z',
    },
  ];

  final List<String> recordedCalls = [];
  final List<Map<String, String>> recordedWalletQueries = [];
  final List<Map<String, String>> recordedEntryQueries = [];
  bool filterEntriesByDate = false;
  int? overrideWalletsTotal;

  http.Response _json(Object data, {int statusCode = 200}) => http.Response(
        jsonEncode({'data': data}),
        statusCode,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  http.Response _err(String message, {int statusCode = 400}) => http.Response(
        jsonEncode({'message': message}),
        statusCode,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  PostpaidAdminApiService buildApi() {
    return PostpaidAdminApiService(
      token: 'admin-jwt-token',
      client: MockClient((req) async {
        recordedCalls.add('${req.method} ${req.url.path}${req.url.hasQuery ? '?${req.url.query}' : ''}');
        final path = req.url.path;

        if (req.method == 'GET' && path.endsWith('/admin/postpaid/overview')) {
          final open = wallets.where((w) => w['status'] != 'INACTIVE').length;
          final active = wallets.where((w) => w['status'] == 'ACTIVE').length;
          final pastDue = wallets.where((w) => w['status'] == 'PAST_DUE').length;
          final frozen = wallets.where((w) => w['status'] == 'FROZEN').length;
          final pendingUnlocks = unlockRequests.where((r) => r['status'] == 'PENDING').length;
          return _json({
            'pool_wallet': {
              'id': 'pool-1',
              'full_name': 'SYSTEM_POSTPAID_WALLET',
              'phone': '0000000000',
              'status': 'ACTIVE',
              'balance': 98500000,
            },
            'kpis': {
              'total_wallets_count': wallets.length,
              'open_wallets_count': open,
              'active_wallets_count': active,
              'past_due_wallets_count': pastDue,
              'frozen_wallets_count': frozen,
              'frozen_repeat_wallets_count': wallets
                  .where((w) => w['status'] == 'FROZEN' && w['lock_reason'] == 'OVERDUE_REPEAT')
                  .length,
              'inactive_wallets_count': 0,
              'total_credit_limit': 6500000,
              'total_used_amount': 1200000,
              'past_due_debt_amount': 1200000,
              'pending_unlock_requests_count': pendingUnlocks,
            },
          });
        }

        if (req.method == 'GET' && path.endsWith('/admin/postpaid/wallets')) {
          recordedWalletQueries.add(
            Map<String, String>.from(req.url.queryParameters),
          );
          final status = req.url.queryParameters['status'];
          final search = (req.url.queryParameters['search'] ?? '').trim().toLowerCase();
          final offset =
              int.tryParse(req.url.queryParameters['offset'] ?? '0') ?? 0;
          final filtered = wallets.where((w) {
            if (status != null && status.isNotEmpty && w['status'] != status) {
              return false;
            }
            if (search.isNotEmpty) {
              final haystack = '${w['full_name']} ${w['phone']} ${w['user_id']}'.toLowerCase();
              return haystack.contains(search);
            }
            return true;
          }).toList();
          final totalItems = overrideWalletsTotal ?? filtered.length;
          return _json({
            'items': filtered,
            'pagination': {
              'limit': 20,
              'offset': offset,
              'total_items': totalItems,
              'has_more': offset + filtered.length < totalItems,
            },
          });
        }

        if (req.method == 'GET' && path.contains('/admin/postpaid/wallets/')) {
          final userId = path.split('/').last;
          final wallet = wallets.firstWhere((w) => w['user_id'] == userId);
          return _json({
            'wallet': wallet,
            'entries': entries.where((e) => e['user_id'] == userId).toList(),
            'unlock_requests': unlockRequests.where((r) => r['user_id'] == userId).toList(),
            'audit_history': const [],
          });
        }

        if (req.method == 'POST' && path.endsWith('/limit-adjust')) {
          final segments = path.split('/');
          final userId = segments[segments.length - 2];
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final newLimit = (body['credit_limit'] as num).toInt();
          final wallet = wallets.firstWhere((w) => w['user_id'] == userId);
          if (newLimit < 2000000) {
            return _err('Hạn mức do Admin điều chỉnh tối thiểu 2.000.000đ', statusCode: 400);
          }
          wallet['credit_limit'] = newLimit;
          wallet['available_limit'] = newLimit - (wallet['used_amount'] as int);
          return _json({'wallet': wallet});
        }

        if (req.method == 'POST' && path.endsWith('/freeze')) {
          final segments = path.split('/');
          final userId = segments[segments.length - 2];
          final wallet = wallets.firstWhere((w) => w['user_id'] == userId);
          wallet['status'] = 'FROZEN';
          wallet['lock_reason'] = 'ADMIN_FREEZE';
          wallet['available_limit'] = 0;
          return _json({'wallet': wallet});
        }

        if (req.method == 'POST' && path.endsWith('/unfreeze')) {
          final segments = path.split('/');
          final userId = segments[segments.length - 2];
          final wallet = wallets.firstWhere((w) => w['user_id'] == userId);
          if (wallet['lock_reason'] == 'OVERDUE_REPEAT') {
            return _err('Ví khóa OVERDUE_REPEAT chỉ mở qua xét duyệt hồ sơ', statusCode: 409);
          }
          wallet['status'] = 'ACTIVE';
          wallet['lock_reason'] = null;
          wallet['available_limit'] = (wallet['credit_limit'] as int) - (wallet['used_amount'] as int);
          return _json({'wallet': wallet});
        }

        if (req.method == 'GET' && path.endsWith('/admin/postpaid/entries')) {
          recordedEntryQueries.add(Map<String, String>.from(req.url.queryParameters));
          final action = req.url.queryParameters['action'];
          final search = (req.url.queryParameters['search'] ?? '').trim().toLowerCase();
          final startDateStr = req.url.queryParameters['start_date'];
          final endDateStr = req.url.queryParameters['end_date'];
          final filtered = entries.where((e) {
            if (action != null && action.isNotEmpty && e['action'] != action) {
              return false;
            }
            if (search.isNotEmpty) {
              final haystack =
                  '${e['full_name'] ?? ''} ${e['phone'] ?? ''} ${e['tx_id'] ?? ''} ${e['note'] ?? ''}'
                      .toLowerCase();
              if (!haystack.contains(search)) return false;
            }
            if (filterEntriesByDate && startDateStr != null && endDateStr != null) {
              final created = DateTime.tryParse('${e['created_at'] ?? ''}');
              if (created != null) {
                final createdLocal = created.toLocal();
                final createdYmd = formatApiDate(createdLocal);
                if (createdYmd.compareTo(startDateStr) < 0 ||
                    createdYmd.compareTo(endDateStr) > 0) {
                  return false;
                }
              }
            }
            return true;
          }).toList();
          final usageCount =
              filtered.where((e) => e['action'] == 'PURCHASE').length;
          return _json({
            'items': filtered,
            'pagination': {
              'limit': 25,
              'offset': 0,
              'total_items': filtered.length,
              'has_more': false,
            },
            'summary': {
              'usage_count': usageCount,
            },
          });
        }

        if (req.method == 'GET' && path.endsWith('/admin/postpaid/unlock-requests')) {
          final status = req.url.queryParameters['status'] ?? 'PENDING';
          final filtered = unlockRequests.where((r) {
            if (status == 'ALL') return true;
            return r['status'] == status;
          }).toList();
          return _json({
            'items': filtered,
            'pagination': {
              'limit': 20,
              'offset': 0,
              'total_items': filtered.length,
              'has_more': false,
            },
          });
        }

        if (req.method == 'GET' && path.contains('/proof/')) {
          return http.Response.bytes(
            _kSamplePng,
            200,
            headers: {'content-type': 'image/png'},
          );
        }

        if (req.method == 'POST' && (path.endsWith('/approve') || path.endsWith('/reject'))) {
          final segments = path.split('/');
          final reqId = segments[segments.length - 2];
          final approve = path.endsWith('/approve');
          final reqItem = unlockRequests.firstWhere((r) => r['id'] == reqId);
          reqItem['status'] = approve ? 'APPROVED' : 'REJECTED';
          if (approve) {
            final wallet = wallets.firstWhere((w) => w['user_id'] == reqItem['user_id']);
            wallet['status'] = 'ACTIVE';
            wallet['lock_reason'] = null;
            wallet['available_limit'] = wallet['credit_limit'];
          }
          return _json({'unlock_request': reqItem});
        }

        return _err('Unhandled route: ${req.method} $path', statusCode: 404);
      }),
    );
  }
}

void main() {
  testWidgets('Sidebar renders Quản lý Ví trả sau and selects AdminNavItem.postpaid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    AdminNavItem? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: AdminShell(
          currentItem: AdminNavItem.merchants,
          onItemSelected: (item) => selected = item,
          title: 'Tổng quan',
          child: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Quản lý Ví trả sau'), findsOneWidget);
    await tester.tap(find.text('Quản lý Ví trả sau'));
    await tester.pumpAndSettle();

    expect(selected, AdminNavItem.postpaid);
  });

  testWidgets('KPI Pool, wallet filter, limit adjust >= 2M enforcement, freeze & unfreeze', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final backend = _FakePostpaidBackend();
    final api = backend.buildApi();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PostpaidManagementScreen(apiService: api),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // KPI pool + overdue metrics visible (thuần tiếng Việt, không lộ SYSTEM_POSTPAID_WALLET)
    expect(find.text('SYSTEM_POSTPAID_WALLET'), findsNothing);
    expect(find.text('98.500.000 ₫'), findsOneWidget);
    expect(find.text('4 ví'), findsOneWidget);
    expect(find.text('1.200.000 ₫'), findsOneWidget);
    expect(find.text('1 hồ sơ'), findsOneWidget);
    expect(find.textContaining('Khóa vì vi phạm lặp lại'), findsNothing);
    expect(find.text('Tự động rà soát an toàn'), findsNothing);
    expect(find.text('Cần xét duyệt'), findsNothing);
    expect(find.byKey(const Key('wallet-row-u-active')), findsOneWidget);
    expect(find.byKey(const Key('wallet-row-u-pastdue')), findsOneWidget);
    final activeChipRect = tester.getRect(
      find.byKey(const Key('wallet-status-chip-u-active')),
    );
    final userFreezeChipRect = tester.getRect(
      find.byKey(const Key('wallet-status-chip-u-user-freeze')),
    );
    expect(activeChipRect.left, closeTo(userFreezeChipRect.left, 0.5));
    expect(activeChipRect.height, closeTo(userFreezeChipRect.height, 1.0));

    // Filter PAST_DUE
    await tester.tap(find.byKey(const Key('filter-postpaid-wallet-status')));
    await tester.pumpAndSettle();
    expect(find.text('Đang hoạt động (ACTIVE)'), findsNothing);
    expect(find.text('Quá hạn (PAST_DUE)'), findsNothing);
    expect(find.text('Đang khóa (FROZEN)'), findsNothing);
    expect(find.text('Chưa kích hoạt (INACTIVE)'), findsNothing);
    await tester.tap(find.text('Quá hạn').last);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wallet-row-u-pastdue')), findsOneWidget);
    expect(find.byKey(const Key('wallet-row-u-active')), findsNothing);

    // Switch back to ALL and open u-active drawer to test limit adjust floor & freeze
    await tester.tap(find.byKey(const Key('filter-postpaid-wallet-status')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tất cả trạng thái').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('wallet-row-u-active')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('drawer-postpaid-wallet-detail')), findsOneWidget);

    // Open limit adjust dialog
    await tester.tap(find.byKey(const Key('btn-drawer-limit-adjust')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dialog-postpaid-limit-adjust')), findsOneWidget);

    // Try setting < 2,000,000 -> blocked locally with error text
    await tester.enterText(find.byKey(const Key('input-postpaid-limit')), '1800000');
    await tester.enterText(
      find.byKey(const Key('input-postpaid-limit-reason')),
      'Thu khong hop le duoi 2 trieu',
    );
    await tester.tap(find.byKey(const Key('btn-postpaid-limit-confirm')));
    await tester.pumpAndSettle();
    expect(
      find.text('Hạn mức do Quản trị viên điều chỉnh phải tối thiểu 2.000.000đ'),
      findsOneWidget,
    );

    // Valid restore to 2,500,000
    await tester.enterText(find.byKey(const Key('input-postpaid-limit')), '2500000');
    await tester.enterText(
      find.byKey(const Key('input-postpaid-limit-reason')),
      'Khoi phuc han muc sau khi kiem tra',
    );
    await tester.tap(find.byKey(const Key('btn-postpaid-limit-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('2.500.000đ'), findsWidgets);

    // Freeze wallet manually
    await tester.tap(find.byKey(const Key('btn-drawer-freeze')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('input-postpaid-reason')),
      'Tam khoa do dau hieu rui ro',
    );
    await tester.tap(find.byKey(const Key('btn-postpaid-reason-confirm')));
    await tester.pumpAndSettle();

    expect(backend.wallets.firstWhere((w) => w['user_id'] == 'u-active')['status'], 'FROZEN');
    expect(find.byKey(const Key('btn-drawer-unfreeze')), findsOneWidget);

    // Manual unfreeze of ADMIN_FREEZE wallet succeeds
    await tester.tap(find.byKey(const Key('btn-drawer-unfreeze')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('input-postpaid-reason')),
      'Mo khoa sau xac minh',
    );
    await tester.tap(find.byKey(const Key('btn-postpaid-reason-confirm')));
    await tester.pumpAndSettle();
    expect(backend.wallets.firstWhere((w) => w['user_id'] == 'u-active')['status'], 'ACTIVE');
  });

  testWidgets('OVERDUE_REPEAT hides manual unfreeze, Ledger filters action, Proof dialog approves unlock keeping lowered limit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final backend = _FakePostpaidBackend();
    final api = backend.buildApi();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PostpaidManagementScreen(apiService: api),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify OVERDUE_REPEAT wallet hides btn-drawer-unfreeze
    await tester.tap(find.byKey(const Key('wallet-row-u-repeat')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('drawer-postpaid-wallet-detail')), findsOneWidget);
    expect(find.byKey(const Key('btn-drawer-unfreeze')), findsNothing);
    // Close drawer via close icon
    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();

    // Check Global Ledger tab + redesigned content + usage_count badge + filter LATE_FEE
    await tester.tap(find.byKey(const Key('tab-postpaid-entries')));
    await tester.pumpAndSettle();
    expect(find.text('Sổ cái biến động toàn hệ thống'), findsOneWidget);
    expect(find.text('2 bút toán'), findsOneWidget);
    expect(find.text('1 lượt dùng'), findsOneWidget);
    expect(find.byKey(const Key('input-postpaid-entry-cycle')), findsNothing);
    expect(find.byKey(const Key('filter-postpaid-entry-date-range')), findsOneWidget);
    expect(
      find.text('Hiển thị 1 - 2 trên tổng số 2 bút toán sổ cái'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('entry-row-entry-1')), findsOneWidget);
    expect(find.byKey(const Key('entry-row-entry-2')), findsOneWidget);
    expect(find.text('+160.650đ nợ'), findsOneWidget);
    expect(find.text('tx-purchase-1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter-postpaid-entry-action')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Phí chậm trả').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('entry-row-entry-1')), findsOneWidget);
    expect(find.byKey(const Key('entry-row-entry-2')), findsNothing);
    expect(find.text('1 bút toán'), findsOneWidget);
    expect(find.text('0 lượt dùng'), findsOneWidget);

    // Reset filter to ALL & verify tapping entry row opens user wallet drawer
    await tester.tap(find.byKey(const Key('filter-postpaid-entry-action')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tất cả loại biến động').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry-row-entry-2')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('drawer-postpaid-wallet-detail')),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();

    // Switch to Unlock Requests tab, open proof viewer, verify image & approve
    await tester.tap(find.byKey(const Key('tab-postpaid-unlocks')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('unlock-row-req-1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn-view-unlock-req-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dialog-unlock-proof-viewer')), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn-unlock-approve')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('input-postpaid-reason')),
      'Hop le sao ke luong hang thang',
    );
    await tester.tap(find.byKey(const Key('btn-postpaid-reason-confirm')));
    await tester.pumpAndSettle();

    final uRepeat = backend.wallets.firstWhere((w) => w['user_id'] == 'u-repeat');
    expect(uRepeat['status'], 'ACTIVE');
    expect(uRepeat['credit_limit'], 1000000);
    expect(
      backend.recordedCalls.any((c) => c.contains('/unlock-requests/req-1/approve')),
      isTrue,
    );
  });

  testWidgets('Redesign renders cleanly at 1024/1366/1600px in Light/Dark Mode without toolbar Cấp hạn mức CTA', (
    tester,
  ) async {
    final backend = _FakePostpaidBackend();
    final api = backend.buildApi();

    for (final spec in const [
      (size: Size(1024, 900), dark: true),
      (size: Size(1366, 900), dark: false),
      (size: Size(1600, 1080), dark: false),
    ]) {
      tester.view.physicalSize = spec.size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: spec.dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          home: AdminShell(
            currentItem: AdminNavItem.postpaid,
            onItemSelected: (_) {},
            title: 'Quản lý Ví trả sau',
            isDarkMode: spec.dark,
            child: PostpaidManagementScreen(apiService: api),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Verify Global Ledger tab renders without overflow at this viewport & theme
      await tester.tap(find.byKey(const Key('tab-postpaid-entries')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('entry-row-entry-1')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Verify Unlock Requests tab & primary high-contrast CTA button render cleanly
      await tester.tap(find.byKey(const Key('tab-postpaid-unlocks')));
      await tester.pumpAndSettle();
      final viewUnlockFinder = find.byKey(const Key('btn-view-unlock-req-1'));
      expect(viewUnlockFinder, findsOneWidget);
      final viewUnlockBtn = tester.widget<ElevatedButton>(viewUnlockFinder);
      expect(
        viewUnlockBtn.style?.foregroundColor?.resolve(<WidgetState>{}),
        Colors.white,
      );
      expect(tester.takeException(), isNull);

      // Return to Wallets tab
      await tester.tap(find.byKey(const Key('tab-postpaid-wallets')));
      await tester.pumpAndSettle();
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    expect(find.text('Quỹ nguồn Ví trả sau'), findsOneWidget);
    expect(find.text('Tổng ví đã mở'), findsOneWidget);
    expect(find.text('Tổng dư nợ đang dùng'), findsOneWidget);
    expect(find.text('Hồ sơ chờ duyệt'), findsOneWidget);
    expect(find.text('QUỸ NGUỒN VÍ TRẢ SAU'), findsNothing);
    expect(find.text('SYSTEM_POSTPAID_WALLET'), findsNothing);
    expect(find.textContaining('Khóa vì vi phạm lặp lại'), findsNothing);
    expect(find.text('Tự động rà soát an toàn'), findsNothing);
    expect(find.text('Cần xét duyệt'), findsNothing);
    expect(find.textContaining('Dữ liệu thời gian thực'), findsOneWidget);
    expect(find.byKey(const Key('btn-postpaid-refresh')), findsOneWidget);
    expect(find.byKey(const Key('btn-postpaid-grant-limit')), findsNothing);
    expect(find.text('Cấp hạn mức'), findsNothing);
    expect(find.byType(AppDateRangePicker), findsNothing);
    expect(
      find.text('Hiển thị 1 - 4 trên tổng số 4 ví trả sau'),
      findsOneWidget,
    );

    // Clicking a user opens redesigned PostpaidWalletDetailDrawer cleanly and accesses limit adjust there
    await tester.tap(find.byKey(const Key('wallet-row-u-pastdue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('drawer-postpaid-wallet-detail')), findsOneWidget);
    expect(find.text('HẠN MỨC & DƯ NỢ VÍ TRẢ SAU'), findsOneWidget);
    expect(find.text('Chi tiết nghĩa vụ & Chu kỳ thanh toán'), findsOneWidget);
    expect(find.byKey(const Key('btn-drawer-limit-adjust')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('btn-drawer-limit-adjust')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dialog-postpaid-limit-adjust')), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();
  });

  testWidgets(
    'PostpaidOverviewHeader hiển thị tỷ lệ Nợ xấu và Khả dụng chính xác không làm tròn giả',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Widget buildHeader(PostpaidOverviewModel overview) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: PostpaidOverviewHeader(
              lastUpdated: DateTime(2026, 11, 29, 20, 0),
              overview: overview,
              isOverviewLoading: false,
              overviewError: null,
              tabIndex: 0,
              walletsTotal: 4,
              pendingCount: 0,
              onSelectTab: (_) {},
              onRefresh: () {},
            ),
          ),
        ),
      );

      // 1. Dư nợ quá hạn rất nhỏ (10.000 / 100.000.000 = 0.01%) -> không làm tròn về 0.0%
      await tester.pumpWidget(
        buildHeader(
          const PostpaidOverviewModel(
            poolWallet: PostpaidPoolWallet(
              id: 'pool-1',
              fullName: 'SYSTEM_POSTPAID_WALLET',
              phone: '000',
              status: 'ACTIVE',
              balance: 1000000000,
            ),
            totalWalletsCount: 10,
            openWalletsCount: 10,
            activeWalletsCount: 9,
            pastDueWalletsCount: 1,
            frozenWalletsCount: 0,
            frozenRepeatWalletsCount: 0,
            inactiveWalletsCount: 0,
            totalCreditLimit: 200000000,
            totalUsedAmount: 100000000,
            pastDueDebtAmount: 10000,
            pendingUnlockRequestsCount: 0,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nợ xấu 0.01%'), findsOneWidget);
      expect(find.text('Nợ xấu 0.0%'), findsNothing);
      expect(find.text('Khả dụng 90%'), findsOneWidget);

      // 2. Quỹ nguồn đã dùng 1.000.000 / 1.000.000.000 (99.9%) -> không làm tròn thành Khả dụng 100%
      await tester.pumpWidget(
        buildHeader(
          const PostpaidOverviewModel(
            poolWallet: PostpaidPoolWallet(
              id: 'pool-1',
              fullName: 'SYSTEM_POSTPAID_WALLET',
              phone: '000',
              status: 'ACTIVE',
              balance: 1000000000,
            ),
            totalWalletsCount: 10,
            openWalletsCount: 10,
            activeWalletsCount: 10,
            pastDueWalletsCount: 0,
            frozenWalletsCount: 0,
            frozenRepeatWalletsCount: 0,
            inactiveWalletsCount: 0,
            totalCreditLimit: 200000000,
            totalUsedAmount: 1000000,
            pastDueDebtAmount: 0,
            pendingUnlockRequestsCount: 0,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Khả dụng 99.9%'), findsOneWidget);
      expect(find.text('Khả dụng 100%'), findsNothing);
      expect(find.text('Nợ xấu 0%'), findsOneWidget);

      // 3. Chưa sử dụng dư nợ (0 / 1.000.000.000) -> Khả dụng 100% và Nợ xấu 0%
      await tester.pumpWidget(
        buildHeader(
          const PostpaidOverviewModel(
            poolWallet: PostpaidPoolWallet(
              id: 'pool-1',
              fullName: 'SYSTEM_POSTPAID_WALLET',
              phone: '000',
              status: 'ACTIVE',
              balance: 1000000000,
            ),
            totalWalletsCount: 10,
            openWalletsCount: 10,
            activeWalletsCount: 10,
            pastDueWalletsCount: 0,
            frozenWalletsCount: 0,
            frozenRepeatWalletsCount: 0,
            inactiveWalletsCount: 0,
            totalCreditLimit: 200000000,
            totalUsedAmount: 0,
            pastDueDebtAmount: 0,
            pendingUnlockRequestsCount: 0,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Khả dụng 100%'), findsOneWidget);
      expect(find.text('Nợ xấu 0%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PostpaidOverviewHeader hiển thị 4 thẻ KPI thuần tiếng Việt, Thẻ 4 không chân thẻ và 4 giá trị chính thẳng hàng ngang trên desktop',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final scenario in const [
        (pending: 0, repeatFrozen: 0, dark: false),
        (pending: 2, repeatFrozen: 3, dark: true),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: scenario.dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: PostpaidOverviewHeader(
                  lastUpdated: DateTime(2026, 12, 1, 13, 22),
                  overview: PostpaidOverviewModel(
                    poolWallet: const PostpaidPoolWallet(
                      id: 'pool-1',
                      fullName: 'SYSTEM_POSTPAID_WALLET',
                      phone: '0000000000',
                      status: 'ACTIVE',
                      balance: 100000474000,
                    ),
                    totalWalletsCount: 4,
                    openWalletsCount: 4,
                    activeWalletsCount: 3,
                    pastDueWalletsCount: 1,
                    frozenWalletsCount: 0,
                    frozenRepeatWalletsCount: scenario.repeatFrozen,
                    inactiveWalletsCount: 0,
                    totalCreditLimit: 8000000,
                    totalUsedAmount: 298400,
                    pastDueDebtAmount: 26400,
                    pendingUnlockRequestsCount: scenario.pending,
                  ),
                  isOverviewLoading: false,
                  overviewError: null,
                  tabIndex: 0,
                  walletsTotal: 4,
                  pendingCount: scenario.pending,
                  onSelectTab: (_) {},
                  onRefresh: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Quỹ nguồn Ví trả sau'), findsOneWidget);
        expect(find.text('Tổng ví đã mở'), findsOneWidget);
        expect(find.text('Tổng dư nợ đang dùng'), findsOneWidget);
        expect(find.text('Hồ sơ chờ duyệt'), findsOneWidget);
        expect(find.text('100.000.474.000 ₫'), findsOneWidget);
        expect(find.text('4 ví'), findsOneWidget);
        expect(find.text('298.400 ₫'), findsOneWidget);
        expect(find.text('${scenario.pending} hồ sơ'), findsOneWidget);
        expect(find.text('Nợ quá hạn: 26.400 ₫'), findsOneWidget);

        // Thuần tiếng Việt: không lộ SYSTEM_POSTPAID_WALLET và Thẻ 4 trống chân thẻ
        expect(find.text('SYSTEM_POSTPAID_WALLET'), findsNothing);
        expect(find.textContaining('Khóa vì vi phạm lặp lại'), findsNothing);
        expect(find.text('Tự động rà soát an toàn'), findsNothing);
        expect(find.text('Cần xét duyệt'), findsNothing);

        // Cả 4 giá trị chính dùng KpiValueText và thẳng hàng ngang dù Thẻ 4 không có footer
        final valueFinder = find.byType(KpiValueText);
        expect(valueFinder, findsNWidgets(4));
        final y0 = tester.getTopLeft(valueFinder.at(0)).dy;
        final y1 = tester.getTopLeft(valueFinder.at(1)).dy;
        final y2 = tester.getTopLeft(valueFinder.at(2)).dy;
        final y3 = tester.getTopLeft(valueFinder.at(3)).dy;
        expect(y1, closeTo(y0, 1.5));
        expect(y2, closeTo(y0, 1.5));
        expect(y3, closeTo(y0, 1.5));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Sổ cái Ví trả sau dùng AppDateRangePicker mặc định Tháng này, đồng bộ huy hiệu lượt dùng theo lịch/từ khóa/loại và không overflow ở 1024/1366/1600px Light/Dark',
    (tester) async {
      final defaultRange = currentMonthRangeInVietnam();
      final todayIso =
          '${formatApiDate(defaultRange.end)}T04:00:00Z';
      const oldMonthIso = '2024-06-15T04:00:00Z';

      final backend = _FakePostpaidBackend()..filterEntriesByDate = true;
      backend.entries
        ..clear()
        ..addAll([
          {
            'id': 'e-cur-purchase',
            'user_id': 'u-active',
            'full_name': 'Dương Gian',
            'phone': '0332330072',
            'tx_id': 'tx-cur-1',
            'ref_tx_id': null,
            'action': 'PURCHASE',
            'amount': 350000,
            'delta_used': 350000,
            'used_before': 0,
            'used_after': 350000,
            'cycle_month': '2026-12',
            'late_fee_tier': null,
            'note': 'Thanh toán QR hiện tại',
            'created_at': todayIso,
          },
          {
            'id': 'e-cur-late',
            'user_id': 'u-pastdue',
            'full_name': 'Phan Văn Thống',
            'phone': '0855313436',
            'tx_id': null,
            'ref_tx_id': null,
            'action': 'LATE_FEE',
            'amount': 1200,
            'delta_used': 1200,
            'used_before': 25200,
            'used_after': 26400,
            'cycle_month': '2026-12',
            'late_fee_tier': 2,
            'note': 'Phí chậm trả bậc 2',
            'created_at': todayIso,
          },
          {
            'id': 'e-old-purchase',
            'user_id': 'u-active',
            'full_name': 'Dương Gian',
            'phone': '0332330072',
            'tx_id': 'tx-old-1',
            'ref_tx_id': null,
            'action': 'PURCHASE',
            'amount': 200000,
            'delta_used': 200000,
            'used_before': 0,
            'used_after': 200000,
            'cycle_month': '2024-06',
            'late_fee_tier': null,
            'note': 'Thanh toán QR cũ',
            'created_at': oldMonthIso,
          },
        ]);

      final api = backend.buildApi();
      tester.view.physicalSize = const Size(1366, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: PostpaidManagementScreen(apiService: api)),
        ),
      );
      await tester.pumpAndSettle();

      // Mặc định gọi /entries với start_date & end_date của Tháng này (UTC+7)
      expect(backend.recordedEntryQueries, isNotEmpty);
      expect(
        backend.recordedEntryQueries.last['start_date'],
        formatApiDate(defaultRange.start),
      );
      expect(
        backend.recordedEntryQueries.last['end_date'],
        formatApiDate(defaultRange.end),
      );
      expect(backend.recordedEntryQueries.last.containsKey('cycle_month'), isFalse);

      // Mở tab Sổ cái toàn hệ thống
      await tester.tap(find.byKey(const Key('tab-postpaid-entries')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('input-postpaid-entry-cycle')), findsNothing);
      expect(find.text('Kỳ YYYY-MM'), findsNothing);
      expect(
        find.byKey(const Key('filter-postpaid-entry-date-range')),
        findsOneWidget,
      );
      expect(find.byType(AppDateRangePicker), findsOneWidget);
      expect(find.text('2 bút toán'), findsOneWidget);
      expect(find.text('1 lượt dùng'), findsOneWidget);

      // Chuyển bộ lọc lịch sang "Toàn thời gian" (từ 01/01/2022) -> gồm cả giao dịch cũ 2024
      await tester.tap(find.byKey(const Key('filter-postpaid-entry-date-range')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toàn thời gian'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(backend.recordedEntryQueries.last['start_date'], '2022-01-01');
      expect(find.text('3 bút toán'), findsOneWidget);
      expect(find.text('2 lượt dùng'), findsOneWidget);

      // Tìm theo tên khách hàng Dương Gian -> 2 bút toán, 2 lượt dùng
      await tester.enterText(
        find.byKey(const Key('input-postpaid-entry-search')),
        'Dương Gian',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('2 bút toán'), findsOneWidget);
      expect(find.text('2 lượt dùng'), findsOneWidget);

      // Lọc loại biến động Phí chậm trả -> 0 bút toán, 0 lượt dùng cho Dương Gian
      await tester.tap(find.byKey(const Key('filter-postpaid-entry-action')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Phí chậm trả').last);
      await tester.pumpAndSettle();
      expect(find.text('0 bút toán'), findsOneWidget);
      expect(find.text('0 lượt dùng'), findsOneWidget);

      // Kiểm tra không tràn layout ở 1024 / 1366 / 1600px cả Light và Dark Mode
      for (final width in const [1024.0, 1366.0, 1600.0]) {
        for (final dark in const [false, true]) {
          tester.view.physicalSize = Size(width, 960);
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              home: Scaffold(body: PostpaidManagementScreen(apiService: api)),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('tab-postpaid-entries')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('badge-postpaid-entry-usage-count')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets(
    'Danh sách Ví trả sau và ngăn chi tiết hiển thị mã VTS-XXXX kèm ngày kích hoạt thật, không còn WAL-POST hay HD-',
    (tester) async {
      final backend = _FakePostpaidBackend();
      final api = backend.buildApi();

      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: PostpaidManagementScreen(apiService: api)),
        ),
      );
      await tester.pumpAndSettle();

      // Thẻ ví hiển thị Mã ví: VTS-... và ngày kích hoạt thật (không còn WAL-POST hay Hợp đồng: HD-)
      expect(find.text('Mã ví: VTS-TIVE'), findsOneWidget);
      expect(find.text('• Kích hoạt: 01/10/2026'), findsWidgets);
      expect(find.textContaining('WAL-POST'), findsNothing);
      expect(find.textContaining('Hợp đồng:'), findsNothing);

      // Mở ngăn chi tiết ví -> hiển thị VTS-TIVE và ngày kích hoạt thật
      await tester.tap(find.byKey(const Key('wallet-row-u-active')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('drawer-postpaid-wallet-detail')),
        findsOneWidget,
      );
      expect(find.text('VTS-TIVE'), findsOneWidget);
      expect(find.textContaining('WAL-POST'), findsNothing);
      expect(find.textContaining('Hợp đồng:'), findsNothing);
    },
  );

  testWidgets(
    'Tab Danh sách ví bổ sung sắp xếp Ngày kích hoạt mới nhất/cũ nhất trong dropdown, giữ 3 lựa chọn sẵn có và reset offset=0',
    (tester) async {
      final backend = _FakePostpaidBackend()..overrideWalletsTotal = 25;
      final api = backend.buildApi();

      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: PostpaidManagementScreen(apiService: api)),
        ),
      );
      await tester.pumpAndSettle();

      // Mặc định ban đầu: used_amount DESC, offset=0
      expect(backend.recordedWalletQueries.last['sort_by'], 'used_amount');
      expect(backend.recordedWalletQueries.last['sort_dir'], 'desc');
      expect(backend.recordedWalletQueries.last['offset'], '0');

      // Sang trang 2 (offset=20)
      await tester.ensureVisible(find.text('Trang sau'));
      await tester.tap(find.text('Trang sau'));
      await tester.pumpAndSettle();
      expect(backend.recordedWalletQueries.last['offset'], '20');

      // Mở dropdown Sắp xếp -> đủ 5 lựa chọn (3 cũ + 2 Ngày kích hoạt mới)
      final sortDropdown = find.byKey(const Key('filter-postpaid-wallet-sort'));
      await tester.ensureVisible(sortDropdown);
      await tester.tap(sortDropdown);
      await tester.pumpAndSettle();
      expect(find.text('Sắp xếp: Dư nợ cao nhất'), findsWidgets);
      expect(find.text('Sắp xếp: Hạn thanh toán gần nhất'), findsOneWidget);
      expect(find.text('Sắp xếp: Cập nhật gần nhất'), findsOneWidget);
      expect(find.text('Sắp xếp: Ngày kích hoạt mới nhất'), findsOneWidget);
      expect(find.text('Sắp xếp: Ngày kích hoạt cũ nhất'), findsOneWidget);

      // Chọn Ngày kích hoạt mới nhất -> reset offset=0, sort_by=activated_at, sort_dir=desc
      await tester.tap(find.text('Sắp xếp: Ngày kích hoạt mới nhất').last);
      await tester.pumpAndSettle();
      expect(backend.recordedWalletQueries.last['offset'], '0');
      expect(backend.recordedWalletQueries.last['sort_by'], 'activated_at');
      expect(backend.recordedWalletQueries.last['sort_dir'], 'desc');

      // Sang trang 2 lại -> giữ activated_at DESC tại offset=20
      await tester.ensureVisible(find.text('Trang sau'));
      await tester.tap(find.text('Trang sau'));
      await tester.pumpAndSettle();
      expect(backend.recordedWalletQueries.last['offset'], '20');
      expect(backend.recordedWalletQueries.last['sort_by'], 'activated_at');
      expect(backend.recordedWalletQueries.last['sort_dir'], 'desc');

      // Chọn Ngày kích hoạt cũ nhất -> reset offset=0, sort_by=activated_at, sort_dir=asc
      await tester.ensureVisible(sortDropdown);
      await tester.tap(sortDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sắp xếp: Ngày kích hoạt cũ nhất').last);
      await tester.pumpAndSettle();
      expect(backend.recordedWalletQueries.last['offset'], '0');
      expect(backend.recordedWalletQueries.last['sort_by'], 'activated_at');
      expect(backend.recordedWalletQueries.last['sort_dir'], 'asc');

      // Chọn lại Hạn thanh toán gần nhất -> vẫn dùng due_date ASC
      await tester.tap(sortDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sắp xếp: Hạn thanh toán gần nhất').last);
      await tester.pumpAndSettle();
      expect(backend.recordedWalletQueries.last['offset'], '0');
      expect(backend.recordedWalletQueries.last['sort_by'], 'due_date');
      expect(backend.recordedWalletQueries.last['sort_dir'], 'asc');

      // Đảm bảo không tràn layout ở 1024/1366/1600px với nhãn dài nhất (Light & Dark)
      await tester.tap(sortDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sắp xếp: Ngày kích hoạt mới nhất').last);
      await tester.pumpAndSettle();
      for (final width in const [1024.0, 1366.0, 1600.0]) {
        for (final dark in const [false, true]) {
          tester.view.physicalSize = Size(width, 960);
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              home: AdminShell(
                currentItem: AdminNavItem.postpaid,
                onItemSelected: (_) {},
                title: 'Quản lý Ví trả sau',
                isDarkMode: dark,
                child: PostpaidManagementScreen(apiService: api),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    },
  );
}
