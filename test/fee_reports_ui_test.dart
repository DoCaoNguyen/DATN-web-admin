import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/theme/app_theme.dart';
import 'package:web_admin/core/widgets/app_date_range_picker.dart';
import 'package:web_admin/features/reports/data/report_api_service.dart';
import 'package:web_admin/features/reports/presentation/reports_screen.dart';
import 'package:web_admin/features/reports/presentation/widgets/report_chart_card.dart';

class _ReportMockServer {
  final List<Uri> requests = [];
  bool mongoOnline = true;

  MockClient buildClient() {
    return MockClient((request) async {
      requests.add(request.url);
      final path = request.url.path;

      if (path.endsWith('/admin/reports/fee-revenue')) {
        final feeGroup = request.url.queryParameters['fee_group'] ?? 'ALL';
        final isPostpaid = feeGroup == 'POSTPAID';
        return _jsonResponse({
          'period': {
            'start_date': '2026-11-01',
            'end_date': '2026-11-02',
            'timezone': 'Asia/Ho_Chi_Minh',
            'group_by': request.url.queryParameters['group_by'] ?? 'day',
          },
          'filters': {'fee_group': feeGroup},
          'meta': {'bucket_count': 2, 'fee_sources': 6},
          'summary': {
            'totals': {
              'qr_fee_payment': isPostpaid ? 0 : 62000,
              'qr_fee_transfer': isPostpaid ? 0 : 3000,
              'user_fee': isPostpaid ? 0 : 2000,
              'withdraw_fee': isPostpaid ? 0 : 5000,
              'postpaid_service_fee': 10000,
              'postpaid_late_fee': 18000,
              'total_fee': isPostpaid ? 28000 : 100000,
              'entry_count': isPostpaid ? 4 : 14,
            },
            'averages': {
              'qr_fee_payment': isPostpaid ? 0 : 31000,
              'qr_fee_transfer': isPostpaid ? 0 : 1500,
              'user_fee': isPostpaid ? 0 : 1000,
              'withdraw_fee': isPostpaid ? 0 : 2500,
              'postpaid_service_fee': 5000,
              'postpaid_late_fee': 9000,
              'total_fee': isPostpaid ? 14000 : 50000,
              'entry_count': isPostpaid ? 2 : 7,
            },
            'shares': {
              'qr_fee_payment': isPostpaid ? 0 : 62,
              'qr_fee_transfer': isPostpaid ? 0 : 3,
              'user_fee': isPostpaid ? 0 : 2,
              'withdraw_fee': isPostpaid ? 0 : 5,
              'postpaid_service_fee': isPostpaid ? 35.71 : 10,
              'postpaid_late_fee': isPostpaid ? 64.29 : 18,
              'total_fee': 100,
            },
          },
          'chart': {
            'buckets': [
              {'key': '2026-11-01', 'label': '01/11'},
              {'key': '2026-11-02', 'label': '02/11'},
            ],
            'series': [
              {
                'key': 'merchant_qr',
                'label': 'Phí Merchant QR',
                'type': 'bar',
                'stack': 'fee',
                'values': [isPostpaid ? 0 : 65000, 0],
              },
              {
                'key': 'user_withdraw',
                'label': 'Phí Người dùng & Rút tiền',
                'type': 'bar',
                'stack': 'fee',
                'values': [isPostpaid ? 0 : 7000, 0],
              },
              {
                'key': 'postpaid',
                'label': 'Phí Ví trả sau',
                'type': 'bar',
                'stack': 'fee',
                'values': [20000, 8000],
              },
              {
                'key': 'total_fee',
                'label': 'Tổng phí thực thu',
                'type': 'line',
                'axis': 'left',
                'values': [isPostpaid ? 20000 : 92000, 8000],
              },
            ],
          },
          'rows': [
            {
              'bucket_key': '2026-11-01',
              'label': '01/11',
              'start_date': '2026-11-01',
              'end_date': '2026-11-01',
              'qr_fee_payment': isPostpaid ? 0 : 62000,
              'qr_fee_transfer': isPostpaid ? 0 : 3000,
              'user_fee': isPostpaid ? 0 : 2000,
              'withdraw_fee': isPostpaid ? 0 : 5000,
              'postpaid_service_fee': 10000,
              'postpaid_late_fee': 10000,
              'total_fee': isPostpaid ? 20000 : 92000,
              'entry_count': isPostpaid ? 3 : 13,
            },
            {
              'bucket_key': '2026-11-02',
              'label': '02/11',
              'start_date': '2026-11-02',
              'end_date': '2026-11-02',
              'qr_fee_payment': 0,
              'qr_fee_transfer': 0,
              'user_fee': 0,
              'withdraw_fee': 0,
              'postpaid_service_fee': 0,
              'postpaid_late_fee': 8000,
              'total_fee': 8000,
              'entry_count': 1,
            },
          ],
        });
      }

      if (path.endsWith('/admin/reports/cashflow')) {
        final txType = request.url.queryParameters['transaction_type'] ?? 'ALL';
        return _jsonResponse({
          'period': {
            'start_date': '2026-11-01',
            'end_date': '2026-11-02',
            'timezone': 'Asia/Ho_Chi_Minh',
            'group_by': 'day',
          },
          'filters': {'transaction_type': txType},
          'meta': {'bucket_count': 2},
          'liquidity_snapshot': {
            'snapshot_at': '2026-12-02T03:53:00.000Z',
            'user_wallet_count': 23411,
            'user_balance': 988135482067,
            'merchant_wallet_count': 2607,
            'merchant_balance': 377755702064,
            'customer_wallet_count': 26018,
            'customer_float_balance': 1365891184131,
            'system_fee_wallet_count': 1,
            'system_fee_balance': 14469653559,
            'system_postpaid_wallet_count': 1,
            'system_postpaid_balance': 100000474000,
            'system_other_wallet_count': 0,
            'system_other_balance': 0,
            'system_wallet_count': 2,
            'system_total_balance': 114470127559,
            'other_balance': 0,
            'total_wallet_count': 26020,
            'total_system_balance': 1480361311690,
          },
          'summary': {
            'totals': {
              'topup': txType == 'PAYMENT' ? 0 : 1000000,
              'withdraw': txType == 'PAYMENT' ? 0 : 400000,
              'net_flow': txType == 'PAYMENT' ? 0 : 600000,
              'payment': 500000,
              'transfer': txType == 'PAYMENT' ? 0 : 200000,
              'payment_reversal': txType == 'PAYMENT' ? 0 : 300000,
              'total_volume': txType == 'PAYMENT' ? 500000 : 2400000,
              'total_count': 10000,
              'success_count': 9999,
              'pending_count': 0,
              'failed_count': 1,
              'success_rate': 99.99,
            },
            'averages': {
              'topup': 500000,
              'withdraw': 200000,
              'net_flow': 300000,
              'payment': 250000,
              'transfer': 100000,
              'payment_reversal': 150000,
              'total_volume': 1200000,
              'total_count': 5000,
              'success_count': 4999.5,
              'pending_count': 0,
              'failed_count': 0.5,
              'success_rate': 99.99,
            },
            'shares': {
              'topup': 41.67,
              'withdraw': 16.67,
              'payment': 20.83,
              'transfer': 8.33,
              'payment_reversal': 12.5,
              'total_volume': 100,
              'success_rate': 99.99,
            },
          },
          'chart': {
            'buckets': [
              {'key': '2026-11-01', 'label': '01/11'},
              {'key': '2026-11-02', 'label': '02/11'},
            ],
            'series': [
              {
                'key': 'topup',
                'label': 'Nạp tiền',
                'type': 'bar',
                'stack': 'cashflow',
                'values': [1000000, 0],
              },
              {
                'key': 'payment',
                'label': 'Thanh toán QR',
                'type': 'bar',
                'stack': 'cashflow',
                'values': [500000, 0],
              },
              {
                'key': 'success_rate',
                'label': 'Tỷ lệ thành công (%)',
                'type': 'line',
                'axis': 'right',
                'unit': '%',
                'values': [99.99, null],
              },
            ],
          },
          'rows': [
            {
              'bucket_key': '2026-11-01',
              'label': '01/11',
              'start_date': '2026-11-01',
              'end_date': '2026-11-01',
              'topup': txType == 'PAYMENT' ? 0 : 1000000,
              'withdraw': txType == 'PAYMENT' ? 0 : 400000,
              'net_flow': txType == 'PAYMENT' ? 0 : 600000,
              'payment': 500000,
              'transfer': txType == 'PAYMENT' ? 0 : 200000,
              'payment_reversal': txType == 'PAYMENT' ? 0 : 300000,
              'total_volume': 2400000,
              'total_count': 10000,
              'success_count': 9999,
              'pending_count': 0,
              'failed_count': 1,
              'success_rate': 99.99,
            },
          ],
        });
      }

      if (path.endsWith('/admin/reports/merchants')) {
        final page =
            int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
        final search = request.url.queryParameters['search'];
        final merchantRow = search != null && search.isNotEmpty
            ? [
                {
                  'merchant_id': '00000000-0000-7000-8000-0000000abcde',
                  'merchant_code': 'MER-ABCDE',
                  'merchant_name': 'Cà phê Mộc',
                  'phone': '0912345678',
                  'payment_fee': 5000,
                  'transfer_fee': 1000,
                  'total_fee': 6000,
                  'gross': 600000,
                  'tx_count': 3,
                  'effective_fee_rate': 1,
                  'revenue_share': 100,
                },
              ]
            : [
                {
                  'merchant_id':
                      '00000000-0000-7000-8000-0000000000${page == 2 ? '21' : '01'}',
                  'merchant_code': page == 2 ? 'MER-00021' : 'MER-00001',
                  'merchant_name': page == 2
                      ? 'Cửa hàng Trang 2'
                      : 'Cửa hàng Trang 1',
                  'phone': '0900000001',
                  'payment_fee': 6000,
                  'transfer_fee': 4000,
                  'total_fee': 10000,
                  'gross': 1000000,
                  'tx_count': 10,
                  'effective_fee_rate': 1,
                  'revenue_share': 2.22,
                },
              ];

        final totalMerchants = search != null && search.isNotEmpty ? 1 : 45;
        return _jsonResponse({
          'period': {
            'start_date': '2026-11-01',
            'end_date': '2026-11-30',
            'timezone': 'Asia/Ho_Chi_Minh',
          },
          'filters': {
            'transaction_type':
                request.url.queryParameters['transaction_type'] ?? 'ALL',
            'merchant_id': request.url.queryParameters['merchant_id'],
            'search': search,
            'sort_by': request.url.queryParameters['sort_by'] ?? 'revenue',
          },
          'meta': {'total_merchants': totalMerchants, 'top_chart_limit': 10},
          'summary': {
            'totals': {
              'merchant_count': totalMerchants,
              'payment_fee': search != null ? 5000 : 270000,
              'transfer_fee': search != null ? 1000 : 180000,
              'total_fee': search != null ? 6000 : 450000,
              'gross': search != null ? 600000 : 45000000,
              'tx_count': search != null ? 3 : 450,
              'effective_fee_rate': 1,
              'revenue_share': 100,
            },
            'averages': {
              'payment_fee': 6000,
              'transfer_fee': 4000,
              'total_fee': 10000,
              'gross': 1000000,
              'tx_count': 10,
              'effective_fee_rate': 1,
              'revenue_share': 2.22,
            },
            'shares': {
              'payment_fee': 60,
              'transfer_fee': 40,
              'total_fee': 100,
              'effective_fee_rate': 1,
              'revenue_share': 100,
            },
          },
          'chart': {
            'buckets': [
              {
                'key': search != null && search.isNotEmpty
                    ? '00000000-0000-7000-8000-0000000abcde'
                    : 'm1',
                'label': search != null && search.isNotEmpty
                    ? 'Cà phê Mộc'
                    : 'Cửa hàng Trang 1',
                'merchant_code': search != null && search.isNotEmpty
                    ? 'MER-ABCDE'
                    : 'MER-00001',
                'revenue_share': search != null && search.isNotEmpty
                    ? 100
                    : 2.22,
                'gross': search != null && search.isNotEmpty ? 600000 : 1000000,
                'tx_count': search != null && search.isNotEmpty ? 3 : 10,
              },
            ],
            'series': [
              {
                'key': 'payment_fee',
                'label': 'Phí Thanh toán QR',
                'type': 'bar',
                'stack': 'merchant_fee',
                'values': [6000],
              },
              {
                'key': 'transfer_fee',
                'label': 'Phí Chuyển tiền',
                'type': 'bar',
                'stack': 'merchant_fee',
                'values': [4000],
              },
              {
                'key': 'effective_fee_rate',
                'label': 'Tỷ suất phí hiệu dụng (%)',
                'type': 'line',
                'axis': 'right',
                'unit': '%',
                'values': [1],
              },
            ],
          },
          'rows': merchantRow,
          'pagination': {
            'page': page,
            'limit': 20,
            'total': totalMerchants,
            'total_pages': totalMerchants > 20 ? 3 : 1,
          },
        });
      }

      if (path.endsWith('/admin/reports/gateway')) {
        return _jsonResponse({
          'period': {
            'start_date': '2026-11-01',
            'end_date': '2026-11-02',
            'timezone': 'Asia/Ho_Chi_Minh',
            'group_by': 'day',
          },
          'filters': {
            'merchant_id': request.url.queryParameters['merchant_id'],
          },
          'meta': {'bucket_count': 2, 'cohort': 'order_id_not_null'},
          'summary': {
            'totals': {
              'total': 100012,
              'success': 99999,
              'pending': 12,
              'expired': 1,
              'failed': 0,
              'cancelled': 0,
              'resolved': 100000,
              'success_rate': 99.999,
            },
            'averages': {
              'total': 50006,
              'success': 49999.5,
              'pending': 6,
              'expired': 0.5,
              'failed': 0,
              'cancelled': 0,
              'resolved': 50000,
              'success_rate': 99.999,
            },
            'shares': {
              'total': 100,
              'success': 99.987,
              'pending': 0.012,
              'expired': 0.001,
              'failed': 0,
              'cancelled': 0,
              'resolved': 99.988,
              'success_rate': 99.999,
            },
          },
          'chart': {
            'buckets': [
              {'key': '2026-11-01', 'label': '01/11'},
              {'key': '2026-11-02', 'label': '02/11'},
            ],
            'series': [
              {
                'key': 'success',
                'label': 'Thành công',
                'type': 'bar',
                'stack': 'gateway',
                'values': [99999, 0],
              },
              {
                'key': 'pending',
                'label': 'Đang chờ',
                'type': 'bar',
                'stack': 'gateway',
                'values': [5, 7],
              },
              {
                'key': 'success_rate',
                'label': 'Tỷ lệ thành công (%)',
                'type': 'line',
                'axis': 'right',
                'unit': '%',
                'values': [99.999, null],
              },
            ],
          },
          'rows': [
            {
              'bucket_key': '2026-11-01',
              'label': '01/11',
              'start_date': '2026-11-01',
              'end_date': '2026-11-01',
              'total': 100005,
              'success': 99999,
              'pending': 5,
              'expired': 1,
              'failed': 0,
              'cancelled': 0,
              'resolved': 100000,
              'success_rate': 99.999,
            },
            {
              'bucket_key': '2026-11-02',
              'label': '02/11',
              'start_date': '2026-11-02',
              'end_date': '2026-11-02',
              'total': 7,
              'success': 0,
              'pending': 7,
              'expired': 0,
              'failed': 0,
              'cancelled': 0,
              'resolved': 0,
              'success_rate': null,
            },
          ],
        });
      }

      if (path.endsWith('/admin/reports/growth-activity')) {
        final online = mongoOnline;
        return _jsonResponse({
          'period': {
            'start_date': '2026-11-01',
            'end_date': '2026-11-03',
            'timezone': 'Asia/Ho_Chi_Minh',
            'group_by': 'day',
          },
          'filters': {'role': request.url.queryParameters['role'] ?? 'ALL'},
          'meta': {
            'bucket_count': 3,
            'logins_available': online,
            'previous_period': {
              'start_date': '2026-10-29',
              'end_date': '2026-10-31',
              'timezone': 'Asia/Ho_Chi_Minh',
            },
          },
          'summary': {
            'totals': {
              'new_users': 10,
              'new_merchants': 2,
              'total_new_accounts': 12,
              'total_logins': online ? 3 : null,
              'unique_users': online ? 1 : null,
              'tx_success_count': 15,
              'tx_success_gross': 1500000,
            },
            'averages': {
              'new_users': 3.33,
              'new_merchants': 0.67,
              'total_new_accounts': 4,
              'total_logins': online ? 1 : null,
              'unique_users': online ? 1 : null,
              'tx_success_count': 5,
              'tx_success_gross': 500000,
            },
            'shares': {
              'new_users': 83.33,
              'new_merchants': 16.67,
              'total_new_accounts': 100,
            },
            'previous_totals': {
              'new_users': 5,
              'new_merchants': 1,
              'total_new_accounts': 6,
              'total_logins': online ? 2 : null,
              'unique_users': online ? 2 : null,
              'tx_success_count': 10,
              'tx_success_gross': 1000000,
            },
            'growth_percent': {
              'new_users': 100,
              'new_merchants': 100,
              'total_new_accounts': 100,
              'total_logins': online ? 50 : null,
              'unique_users': online ? -50 : null,
              'tx_success_count': 50,
              'tx_success_gross': 50,
            },
          },
          'chart': {
            'buckets': [
              {'key': '2026-11-01', 'label': '01/11'},
              {'key': '2026-11-02', 'label': '02/11'},
              {'key': '2026-11-03', 'label': '03/11'},
            ],
            'series': [
              {
                'key': 'new_users',
                'label': 'Người dùng mới',
                'type': 'bar',
                'stack': 'accounts',
                'values': [5, 3, 2],
              },
              {
                'key': 'new_merchants',
                'label': 'Merchant mới',
                'type': 'bar',
                'stack': 'accounts',
                'values': [1, 0, 1],
              },
              {
                'key': 'tx_success_count',
                'label': 'Giao dịch thành công',
                'type': 'line',
                'axis': 'right',
                'values': [8, 2, 5],
              },
              {
                'key': 'unique_users',
                'label': 'Người dùng đăng nhập (DAU)',
                'type': 'line',
                'axis': 'right',
                'unit': 'DAU',
                'values': online ? [1, 1, 1] : [null, null, null],
              },
            ],
          },
          'rows': [
            {
              'bucket_key': '2026-11-01',
              'label': '01/11',
              'start_date': '2026-11-01',
              'end_date': '2026-11-01',
              'new_users': 5,
              'new_merchants': 1,
              'total_new_accounts': 6,
              'total_logins': online ? 1 : null,
              'unique_users': online ? 1 : null,
              'tx_success_count': 8,
              'tx_success_gross': 800000,
            },
            {
              'bucket_key': '2026-11-02',
              'label': '02/11',
              'start_date': '2026-11-02',
              'end_date': '2026-11-02',
              'new_users': 3,
              'new_merchants': 0,
              'total_new_accounts': 3,
              'total_logins': online ? 1 : null,
              'unique_users': online ? 1 : null,
              'tx_success_count': 2,
              'tx_success_gross': 200000,
            },
            {
              'bucket_key': '2026-11-03',
              'label': '03/11',
              'start_date': '2026-11-03',
              'end_date': '2026-11-03',
              'new_users': 2,
              'new_merchants': 1,
              'total_new_accounts': 3,
              'total_logins': online ? 1 : null,
              'unique_users': online ? 1 : null,
              'tx_success_count': 5,
              'tx_success_gross': 500000,
            },
          ],
        });
      }

      if (path.endsWith('/admin/merchants')) {
        final search = request.url.queryParameters['search']?.trim() ?? '';
        final items = search.isNotEmpty
            ? [
                {
                  'id': '00000000-0000-7000-8000-0000000abcde',
                  'merchant_code': 'MER-ABCDE',
                  'store_name': 'Cà phê Mộc',
                  'phone': '0912345678',
                },
              ]
            : [
                {
                  'id': '00000000-0000-7000-8000-000000000001',
                  'merchant_code': 'MER-00001',
                  'store_name': 'Cửa hàng Trang 1',
                  'phone': '0900000001',
                },
                {
                  'id': '00000000-0000-7000-8000-000000000021',
                  'merchant_code': 'MER-00021',
                  'store_name': 'Cửa hàng Trang 2',
                  'phone': '0900000021',
                },
              ];
        return _jsonResponse({
          'stats': {'total': items.length},
          'items': items,
          'pagination': {
            'total_items': items.length,
            'total_pages': 1,
            'current_page': 1,
            'limit': 20,
          },
        });
      }

      if (path.endsWith('/admin/reports/export')) {
        return http.Response.bytes(
          [80, 75, 3, 4, 10, 20],
          200,
          headers: {
            'content-type':
                'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            'content-disposition':
                'attachment; filename="Bao_cao_quan_tri_vi_dien_tu_20261101_20261130.xlsx"',
          },
        );
      }

      return http.Response('{"message":"Not found"}', 404);
    });
  }

  http.Response _jsonResponse(Map<String, dynamic> data) {
    return http.Response(
      jsonEncode({'status': 'success', 'data': data}),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

Widget _wrapScreen({
  required ReportApiService api,
  void Function(List<int>, String)? onDownload,
  bool darkMode = false,
}) {
  return MaterialApp(
    theme: darkMode ? AppTheme.darkTheme : AppTheme.lightTheme,
    home: Scaffold(
      body: ReportsScreen(api: api, download: onDownload ?? (_, _) {}),
    ),
  );
}

void main() {
  testWidgets(
    'Task 6.1 & 6.2: Khởi tạo lười chỉ gọi Tab 1, không có nút Lọc, tự lọc ngay khi đổi bộ lọc hoặc bấm Áp dụng ngày, xuất Excel 6 sheet và Tab 2 Dòng tiền',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final server = _ReportMockServer();
      final api = ReportApiService(
        client: server.buildClient(),
        token: 'tok',
        cache: AdminReadCache(),
      );
      String? downloadedName;
      List<int>? downloadedBytes;

      await tester.pumpWidget(
        _wrapScreen(
          api: api,
          onDownload: (bytes, name) {
            downloadedBytes = bytes;
            downloadedName = name;
          },
        ),
      );
      await tester.pumpAndSettle();

      // 1. Breadcrumb + 5 Tab + Lazy init chỉ gọi /fee-revenue
      expect(find.text('Trang chủ'), findsOneWidget);
      expect(find.text('Báo cáo & Thống kê'), findsNWidgets(2));
      expect(find.text('Doanh thu phí'), findsNWidgets(2)); // breadcrumb + tab
      expect(find.text('Dòng tiền & Giao dịch'), findsOneWidget);
      expect(find.text('Đối tác Merchant'), findsOneWidget);
      expect(find.text('Cổng thanh toán'), findsOneWidget);
      expect(find.text('Tăng trưởng & Hoạt động'), findsOneWidget);

      expect(server.requests.length, 1);
      expect(
        server.requests.first.path,
        endsWith('/admin/reports/fee-revenue'),
      );

      // 2. Tab 1 không còn biểu đồ & không còn nút bật/tắt biểu đồ; bảng hiển thị đủ 3 dòng tổng hợp
      expect(find.text('Xu hướng doanh thu phí thực thu'), findsNothing);
      expect(find.text('Cơ cấu các nguồn phí'), findsNothing);
      expect(find.text('Theo nhóm phí'), findsNothing);
      expect(
        find.text('Cơ cấu nhóm phí thực thu theo thời gian'),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('report-global-chart-toggle')),
        findsNothing,
      );

      expect(find.text('[1]'), findsNothing);
      expect(find.text('[8 = 2+..+7]'), findsNothing);
      expect(find.text('Nhóm thời gian'), findsNothing);
      expect(find.textContaining('Chọn cột'), findsNothing);
      expect(find.textContaining('Gói dịch vụ'), findsNothing);
      expect(find.textContaining('7 nguồn phí'), findsNothing);
      expect(find.text('Tổng'), findsOneWidget);
      expect(find.text('Trung bình'), findsNothing);
      expect(find.text('Tỷ lệ'), findsOneWidget);
      expect(find.text('100.000 ₫'), findsOneWidget);

      // 3. Không còn nút Lọc; đổi dropdown Nhóm phí và bấm Áp dụng ngày đều lọc dữ liệu ngay lập tức
      expect(find.widgetWithText(ElevatedButton, 'Lọc'), findsNothing);
      await tester.tap(find.text('Tất cả nguồn phí'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Phí Ví trả sau').last);
      await tester.pumpAndSettle();
      expect(server.requests.length, 2);
      expect(server.requests.last.queryParameters['fee_group'], 'POSTPAID');
      expect(find.text('28.000 ₫'), findsOneWidget);
      expect(find.text('Thời gian'), findsOneWidget);

      // Mở bộ chọn ngày -> chọn Tháng trước -> bấm Áp dụng -> tự gọi lại /fee-revenue ngay
      await tester.tap(find.byType(AppDateRangePicker).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tháng trước'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();
      expect(server.requests.length, 3);
      expect(server.requests.last.path, endsWith('/admin/reports/fee-revenue'));
      expect(server.requests.last.queryParameters['fee_group'], 'POSTPAID');
      final appliedStartDate =
          server.requests.last.queryParameters['start_date'];
      final appliedEndDate = server.requests.last.queryParameters['end_date'];

      // 4. Xuất Excel báo cáo trực tiếp -> tải Workbook 6 sheet + hiển thị thông báo 6 sheet
      await tester.tap(find.text('Xuất Excel báo cáo'));
      await tester.pumpAndSettle();
      expect(
        downloadedName,
        'Bao_cao_quan_tri_vi_dien_tu_20261101_20261130.xlsx',
      );
      expect(downloadedBytes, [80, 75, 3, 4, 10, 20]);
      expect(
        find.text(
          'Đã xuất báo cáo quản trị 6 sheet: Bao_cao_quan_tri_vi_dien_tu_20261101_20261130.xlsx',
        ),
        findsOneWidget,
      );

      // 6. Mở Tab 2 Dòng tiền & Giao dịch -> tự dùng chung khoảng ngày vừa áp dụng ở Tab 1, gọi /cashflow 1 lần, bảng hiển thị đủ Hoàn tiền Merchant & SR thích ứng 99.99%
      await tester.tap(find.text('Dòng tiền & Giao dịch'));
      await tester.pumpAndSettle();
      final cashflowReqs = server.requests
          .where((u) => u.path.endsWith('/cashflow'))
          .toList();
      expect(cashflowReqs.length, 1);
      expect(cashflowReqs.first.queryParameters['start_date'], appliedStartDate);
      expect(cashflowReqs.first.queryParameters['end_date'], appliedEndDate);
      expect(find.text('Nạp / Rút & Ròng'), findsNothing);
      expect(find.text('Lưu lượng GMV'), findsNothing);
      expect(find.text('Nạp tiền (vào ↑)'), findsNothing);
      expect(find.text('Rút tiền (ra ↓)'), findsNothing);
      expect(find.text('Cơ cấu khối lượng giao dịch'), findsNothing);
      expect(
        find.byKey(const ValueKey('report-global-chart-toggle')),
        findsNothing,
      );
      expect(find.text('Hoàn tiền Merchant'), findsWidgets);
      expect(find.text('+600.000 ₫'), findsWidgets);
      expect(find.text('99.99%'), findsWidgets);

      // Lọc Thanh toán QR -> tự gọi lại /cashflow ngay với transaction_type=PAYMENT
      await tester.tap(find.text('Tất cả'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thanh toán QR').last);
      await tester.pumpAndSettle();
      expect(
        server.requests.last.queryParameters['transaction_type'],
        'PAYMENT',
      );

      // Quay lại Tab 1 -> giữ nguyên bộ lọc & dữ liệu, KHÔNG gọi thêm API
      final reqCountBeforeReturn = server.requests.length;
      await tester.tap(find.text('Doanh thu phí').last);
      await tester.pumpAndSettle();
      expect(server.requests.length, reqCountBeforeReturn);
      expect(find.text('28.000 ₫'), findsOneWidget);
    },
  );

  testWidgets(
    'Task 6.3: Tab 3 Merchant phân trang giữ tổng toàn tập, Tab 4 không lọc loại GD, Tab 5 MongoDB offline + Dark Mode + Responsive 1024px',
    (WidgetTester tester) async {
      // Kiểm tra Responsive Laptop 1024px + Dark Mode
      tester.view.physicalSize = const Size(1024, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final server = _ReportMockServer();
      final api = ReportApiService(
        client: server.buildClient(),
        token: 'tok',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(_wrapScreen(api: api, darkMode: true));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 1. Tab 3 Đối tác Merchant: không còn biểu đồ Top 10, phân trang sang trang 2 vẫn giữ dòng Tổng toàn tập
      await tester.tap(find.text('Đối tác Merchant'));
      await tester.pumpAndSettle();
      expect(
        find.text('Top 10 đối tác Merchant đóng góp doanh thu phí'),
        findsNothing,
      );
      expect(find.text('#1'), findsNothing);
      expect(find.text('Cửa hàng Trang 1'), findsOneWidget);
      expect(find.text('Tổng (45 đối tác)'), findsOneWidget);
      expect(find.text('450.000 ₫'), findsOneWidget);

      final nextPageBtn = find.byTooltip('Trang sau');
      await tester.ensureVisible(nextPageBtn);
      await tester.pumpAndSettle();
      await tester.tap(nextPageBtn);
      await tester.pumpAndSettle();
      expect(find.text('Cửa hàng Trang 2'), findsOneWidget);
      expect(find.text('MER-00021'), findsOneWidget);
      expect(find.text('Cửa hàng Trang 1'), findsNothing);
      expect(find.text('Tổng (45 đối tác)'), findsOneWidget);
      expect(find.text('450.000 ₫'), findsOneWidget);

      // Tìm Merchant theo mã MER-ABCDE không cần UUID -> tự lọc sau debounce không cần nút Lọc
      expect(find.widgetWithText(ElevatedButton, 'Lọc'), findsNothing);
      final searchField = find.widgetWithText(
        TextField,
        'Tên cửa hàng hoặc MER-...',
      );
      await tester.ensureVisible(searchField);
      await tester.pumpAndSettle();
      await tester.enterText(searchField, 'MER-ABCDE');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Cà phê Mộc'), findsWidgets);
      expect(find.text('MER-ABCDE'), findsWidgets);

      // 2. Tab 4 Cổng thanh toán: không còn biểu đồ/phễu, KHÔNG lọc Loại GD, SR 99.999% và Chưa đủ dữ liệu khi resolved=0
      final gwTab = find.text('Cổng thanh toán');
      await tester.ensureVisible(gwTab);
      await tester.pumpAndSettle();
      await tester.tap(gwTab);
      await tester.pumpAndSettle();
      expect(find.text('Phễu xử lý yêu cầu'), findsNothing);
      expect(
        find.text('Diễn biến yêu cầu Cổng thanh toán & SLA theo thời gian'),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(ReportsScreen),
          matching: find.text('Đã kết thúc'),
        ),
        findsOneWidget,
      );
      expect(find.text('99.999%'), findsWidgets);
      expect(find.text('Chưa đủ dữ liệu'), findsOneWidget);
      final gatewayCalls = server.requests
          .where((u) => u.path.endsWith('/gateway'))
          .toList();
      expect(gatewayCalls.length, 1);
      expect(
        gatewayCalls.first.queryParameters.containsKey('transaction_type'),
        isFalse,
      );

      // 3. Tab 5 Tăng trưởng & Hoạt động khi MongoDB OFFLINE -> tách 2 biểu đồ, ẩn đường DAU kèm ghi chú mềm, hiển thị Không khả dụng
      server.mongoOnline = false;
      final growthTab = find.text('Tăng trưởng & Hoạt động');
      await tester.ensureVisible(growthTab);
      await tester.pumpAndSettle();
      await tester.tap(growthTab);
      await tester.pumpAndSettle();
      expect(find.text('Tăng trưởng tài khoản mới'), findsOneWidget);
      expect(find.text('Hoạt động giao dịch & Đăng nhập App'), findsOneWidget);
      expect(find.text('DAU tạm không khả dụng'), findsOneWidget);
      expect(find.text('Người dùng đăng nhập (DAU)'), findsNothing);
      expect(find.textContaining('So với kỳ trước'), findsOneWidget);
      expect(find.text('Không khả dụng'), findsWidgets);
      expect(find.textContaining('MongoDB'), findsWidgets);
      expect(find.text('+100.0%'), findsOneWidget);

      // 4. Đảm bảo không còn bất kỳ nhãn giả / tiếng Anh thừa nào từ màn hình cũ
      const forbiddenLabels = [
        'Live Audit',
        'Gateway Live Feed',
        '30 giây/lần',
        'Mã từ chối thẻ',
        'Sẵn sàng: 100%',
        'OTP SMS / Biometric',
        'KYC Tier 1-3',
        'Clickable rows',
      ];
      for (final label in forbiddenLabels) {
        expect(
          find.textContaining(label),
          findsNothing,
          reason:
              'Nhãn cũ "$label" không được phép xuất hiện trên màn hình mới',
        );
      }

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Tab 5 Tăng trưởng khi MongoDB online hiển thị unique_users toàn kỳ không cộng dồn và Tab 4 dùng ReportMerchantPicker lọc đối tác',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final server = _ReportMockServer()..mongoOnline = true;
      final api = ReportApiService(
        client: server.buildClient(),
        token: 'tok',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(_wrapScreen(api: api));
      await tester.pumpAndSettle();

      // Mở Tab 5 khi MongoDB online -> cặp biểu đồ tách đôi có đường DAU + dòng Tổng unique_users = 1 (toàn kỳ), total_logins = 3
      await tester.tap(find.text('Tăng trưởng & Hoạt động'));
      await tester.pumpAndSettle();
      expect(find.text('Tăng trưởng tài khoản mới'), findsOneWidget);
      expect(find.text('Hoạt động giao dịch & Đăng nhập App'), findsOneWidget);
      expect(find.text('Người dùng đăng nhập (DAU)'), findsOneWidget);
      expect(find.text('DAU tạm không khả dụng'), findsNothing);
      expect(find.text('Không khả dụng'), findsNothing);
      expect(find.text('Toàn kỳ'), findsOneWidget);
      expect(find.text('+50.0%'), findsWidgets);
      expect(find.text('-50.0%'), findsOneWidget);

      // Mở Tab 4 -> chọn Merchant qua ReportMerchantPicker (gọi /admin/merchants, có cache 30s, không gọi /admin/reports/merchants)
      await tester.tap(find.text('Cổng thanh toán'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tất cả đối tác Merchant'));
      await tester.pumpAndSettle();
      expect(find.text('Chọn đối tác Merchant'), findsOneWidget);
      expect(
        server.requests.where((u) => u.path.endsWith('/admin/merchants')).length,
        1,
      );
      expect(
        server.requests
            .where((u) => u.path.endsWith('/admin/reports/merchants'))
            .length,
        0,
      );

      // Gọi lại cùng bộ lọc trong TTL 30s -> đọc từ AdminReadCache, không phát sinh request mới
      final cachedOpts = await api.searchMerchantOptions();
      expect(cachedOpts.length, 2);
      expect(
        server.requests.where((u) => u.path.endsWith('/admin/merchants')).length,
        1,
      );

      await tester.tap(find.text('Cửa hàng Trang 1'));
      await tester.pumpAndSettle();
      expect(find.text('Cửa hàng Trang 1 (MER-00001)'), findsOneWidget);

      // Chọn đối tác xong -> tự gọi ngay /gateway với merchant_id mà không cần bấm nút Lọc
      final gwCalls = server.requests
          .where((u) => u.path.endsWith('/gateway'))
          .toList();
      expect(gwCalls.length, 2);
      expect(
        gwCalls.last.queryParameters['merchant_id'],
        '00000000-0000-7000-8000-000000000001',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Bộ lọc khoảng thời gian dùng chung: bấm Áp dụng 1 lần tự đồng bộ cho cả 5 tab (kể cả tab chưa mở và tab đã mở trước đó)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final server = _ReportMockServer();
      final api = ReportApiService(
        client: server.buildClient(),
        token: 'tok',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(_wrapScreen(api: api));
      await tester.pumpAndSettle();
      expect(server.requests.length, 1);

      // 1. Trên Tab 1 chọn "Năm nay" và bấm "Áp dụng" -> chỉ gọi lại Tab 1, không gọi trước 4 tab chưa mở
      await tester.tap(find.byType(AppDateRangePicker));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Năm nay'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(server.requests.length, 2);
      final thisYearStart = server.requests.last.queryParameters['start_date'];
      final thisYearEnd = server.requests.last.queryParameters['end_date'];

      // 2. Chuyển lần lượt sang 4 tab còn lại -> cả 4 tab tự tải đúng khoảng "Năm nay" mà không cần bấm Áp dụng lại
      await tester.tap(find.text('Dòng tiền & Giao dịch'));
      await tester.pumpAndSettle();
      expect(server.requests.last.path, endsWith('/admin/reports/cashflow'));
      expect(server.requests.last.queryParameters['start_date'], thisYearStart);
      expect(server.requests.last.queryParameters['end_date'], thisYearEnd);

      await tester.tap(find.text('Đối tác Merchant'));
      await tester.pumpAndSettle();
      expect(server.requests.last.path, endsWith('/admin/reports/merchants'));
      expect(server.requests.last.queryParameters['start_date'], thisYearStart);
      expect(server.requests.last.queryParameters['end_date'], thisYearEnd);

      // Sang trang 2 ở Tab 3 để kiểm tra khi đổi ngày từ tab khác thì trang tự reset về 1
      final nextPageBtn = find.byTooltip('Trang sau');
      await tester.ensureVisible(nextPageBtn);
      await tester.pumpAndSettle();
      await tester.tap(nextPageBtn);
      await tester.pumpAndSettle();
      expect(server.requests.last.queryParameters['page'], '2');

      await tester.tap(find.text('Cổng thanh toán'));
      await tester.pumpAndSettle();
      expect(server.requests.last.path, endsWith('/admin/reports/gateway'));
      expect(server.requests.last.queryParameters['start_date'], thisYearStart);
      expect(server.requests.last.queryParameters['end_date'], thisYearEnd);

      await tester.tap(find.text('Tăng trưởng & Hoạt động'));
      await tester.pumpAndSettle();
      expect(
        server.requests.last.path,
        endsWith('/admin/reports/growth-activity'),
      );
      expect(server.requests.last.queryParameters['start_date'], thisYearStart);
      expect(server.requests.last.queryParameters['end_date'], thisYearEnd);

      // 3. Đổi ngày sang "Tháng trước" ngay trên Tab 5 -> chỉ gọi lại Tab 5 ngay (không spam 4 tab đang ẩn)
      final countBeforeChangeOnTab5 = server.requests.length;
      await tester.tap(find.byType(AppDateRangePicker));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tháng trước'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(server.requests.length, countBeforeChangeOnTab5 + 1);
      expect(
        server.requests.last.path,
        endsWith('/admin/reports/growth-activity'),
      );
      final lastMonthStart = server.requests.last.queryParameters['start_date'];
      final lastMonthEnd = server.requests.last.queryParameters['end_date'];
      expect(lastMonthStart, isNot(thisYearStart));

      // 4. Quay lại Tab 1 & Tab 3 đã mở trước đó -> tự động tải lại đúng khoảng "Tháng trước" (Tab 3 tự về page=1)
      await tester.tap(find.text('Doanh thu phí').last);
      await tester.pumpAndSettle();
      expect(server.requests.last.path, endsWith('/admin/reports/fee-revenue'));
      expect(
        server.requests.last.queryParameters['start_date'],
        lastMonthStart,
      );
      expect(server.requests.last.queryParameters['end_date'], lastMonthEnd);

      await tester.tap(find.text('Đối tác Merchant'));
      await tester.pumpAndSettle();
      expect(server.requests.last.path, endsWith('/admin/reports/merchants'));
      expect(
        server.requests.last.queryParameters['start_date'],
        lastMonthStart,
      );
      expect(server.requests.last.queryParameters['end_date'], lastMonthEnd);
      expect(server.requests.last.queryParameters['page'], '1');

      // 5. Quay lại Tab 5 khi khoảng ngày không đổi -> không gọi thêm API thừa
      final countBeforeReturnTab5 = server.requests.length;
      await tester.tap(find.text('Tăng trưởng & Hoạt động'));
      await tester.pumpAndSettle();
      expect(server.requests.length, countBeforeReturnTab5);

      // 6. Bấm "Đặt lại" trên Tab 5 -> đồng bộ đặt lại khoảng ngày về mặc định cho cả các tab khác
      await tester.tap(find.text('Đặt lại'));
      await tester.pumpAndSettle();
      expect(
        server.requests.last.path,
        endsWith('/admin/reports/growth-activity'),
      );
      final defaultStart = server.requests.last.queryParameters['start_date'];
      final defaultEnd = server.requests.last.queryParameters['end_date'];
      expect(defaultStart, isNot(lastMonthStart));

      // Tab 2 chưa từng tải khoảng mặc định nên tự gọi /cashflow với đúng khoảng ngày mặc định
      await tester.tap(find.text('Dòng tiền & Giao dịch'));
      await tester.pumpAndSettle();
      expect(server.requests.last.path, endsWith('/admin/reports/cashflow'));
      expect(server.requests.last.queryParameters['start_date'], defaultStart);
      expect(server.requests.last.queryParameters['end_date'], defaultEnd);

      expect(tester.takeException(), isNull);
    },
  );

  test(
    'computeNonOverlappingXAxisLabels ngăn chồng lấn ngày cuối (29/11 vs 30/11) và mốc đang hover ở mọi kích thước',
    () {
      for (final count in [7, 12, 27, 29, 30, 31]) {
        for (final plotWidth in [240.0, 360.0, 480.0, 560.0, 760.0]) {
          final placed = computeNonOverlappingXAxisLabels(
            count: count,
            plotLeft: 62.0,
            plotWidth: plotWidth,
            measureWidth: (_, _) => 34.0,
            minGap: 12.0,
          );

          expect(placed.first.index, 0);
          expect(placed.last.index, count - 1);
          for (int i = 1; i < placed.length; i++) {
            expect(
              placed[i].left - placed[i - 1].right,
              greaterThanOrEqualTo(11.99),
              reason:
                  'Nhãn ${placed[i - 1].index} và ${placed[i].index} chồng lấn ở count=$count, plotWidth=$plotWidth',
            );
          }

          // Hover vào mốc áp cuối (vd 29/11 khi tổng 30 ngày) -> không chồng lên 30/11
          final hoveredNearEnd = computeNonOverlappingXAxisLabels(
            count: count,
            plotLeft: 62.0,
            plotWidth: plotWidth,
            measureWidth: (_, isHovered) => isHovered ? 37.0 : 34.0,
            hoveredIndex: count - 2,
            minGap: 12.0,
          );
          expect(
            hoveredNearEnd.any((p) => p.index == count - 2 && p.isHovered),
            isTrue,
          );
          for (int i = 1; i < hoveredNearEnd.length; i++) {
            expect(
              hoveredNearEnd[i].left - hoveredNearEnd[i - 1].right,
              greaterThanOrEqualTo(11.99),
            );
          }
        }
      }
    },
  );

  testWidgets(
    'Tab Dòng tiền & Giao dịch hiển thị khối Tổng quan số dư & Thanh khoản hiện tại đồng bộ 4 thẻ không overflow ở 1024/1366/1600px Light & Dark Mode',
    (tester) async {
      final server = _ReportMockServer();

      for (final width in const [1024.0, 1366.0, 1600.0]) {
        for (final isDark in const [false, true]) {
          final api = ReportApiService(
            client: server.buildClient(),
            token: 'test-token',
            cache: AdminReadCache(),
          );
          tester.view.physicalSize = Size(width, 960);
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              theme: isDark ? AppTheme.darkTheme : AppTheme.lightTheme,
              home: Scaffold(
                body: ReportsScreen(
                  key: ValueKey('reports-$width-$isDark'),
                  api: api,
                  download: (_, _) {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Dòng tiền & Giao dịch'));
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('cashflow-liquidity-section')),
            findsOneWidget,
          );
          expect(
            find.text('Tổng quan số dư & Thanh khoản hiện tại'),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('cashflow-liquidity-timestamp')),
            findsOneWidget,
          );
          expect(find.textContaining('Số dư tức thời •'), findsOneWidget);
          expect(
            find.byKey(const Key('liquidity-card-user')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('liquidity-card-merchant')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('liquidity-card-system')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('liquidity-card-total')),
            findsOneWidget,
          );

          // Kiểm tra hiển thị đủ VND và các nhãn phân tách thuần tiếng Việt
          expect(find.text('Ví Người dùng'), findsOneWidget);
          expect(find.text('Ví Merchant'), findsOneWidget);
          expect(find.text('Ví hệ thống'), findsOneWidget);
          expect(find.text('Tổng số dư toàn hệ thống'), findsOneWidget);
          expect(find.text('23.411 tài khoản'), findsNothing);
          expect(find.text('2.607 đối tác'), findsNothing);
          expect(find.text('Số dư ví khách hàng cá nhân'), findsOneWidget);
          expect(find.text('Số dư ví đối tác kinh doanh'), findsOneWidget);
          expect(find.text('Ví phí: 14.469.653.559 ₫'), findsOneWidget);
          expect(find.text('Quỹ trả sau: 100.000.474.000 ₫'), findsOneWidget);
          expect(find.text('26.020 ví toàn hệ thống'), findsNothing);
          expect(
            find.text('Khách & Merchant: 1.365.891.184.131 ₫'),
            findsOneWidget,
          );

          // Không lộ mã ví kỹ thuật nội bộ
          expect(find.textContaining('SYSTEM_FEE_WALLET'), findsNothing);
          expect(find.textContaining('SYSTEM_POSTPAID_WALLET'), findsNothing);

          // Kiểm tra trên màn hình rộng (1366/1600px) 4 thẻ nằm cùng hàng ngang, ở 1024px xuống 2x2
          final userTop = tester
              .getTopLeft(find.byKey(const Key('liquidity-card-user')))
              .dy;
          final totalTop = tester
              .getTopLeft(find.byKey(const Key('liquidity-card-total')))
              .dy;
          if (width >= 1366) {
            expect((userTop - totalTop).abs(), lessThanOrEqualTo(1.0));
          } else {
            expect(totalTop, greaterThan(userTop));
          }

          expect(tester.takeException(), isNull);
        }
      }

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    },
  );
}
