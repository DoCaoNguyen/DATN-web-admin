import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/features/dashboard/data/dashboard_api_service.dart';
import 'package:web_admin/features/fees/data/fee_api_service.dart';
import 'package:web_admin/features/merchant/data/merchant_api_service.dart';
import 'package:web_admin/features/reports/data/report_api_service.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';

void main() {
  group('API Services AdminReadCache Integration', () {
    test('DashboardApiService hỗ trợ cache hit và forceRefresh trên 3 endpoints', () async {
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        if (request.url.path.endsWith('/overview')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
                'kpis': {
                  'total_transactions': calls * 10,
                  'total_topup': 1000,
                  'total_withdraw': 500,
                  'net_cashflow': 500,
                  'total_qr_payment': 200,
                },
                'status_distribution': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/cashflow')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
                'buckets': [
                  {'label': '01/11', 'topup': calls * 100, 'withdraw': 0, 'qr_payment': 0, 'net_flow': calls * 100},
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
              'total_count': calls,
              'buckets': [
                {'label': '01/11', 'count': calls},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final cache = AdminReadCache();
      final service = DashboardApiService(client: client, token: 't', cache: cache);

      final ov1 = await service.getOverview(startDate: '2026-11-01', endDate: '2026-11-14');
      await service.getCashflow(startDate: '2026-11-01', endDate: '2026-11-14');
      await service.getTransactionVolume(startDate: '2026-11-01', endDate: '2026-11-14');
      expect(calls, 3);

      // Lần gọi lặp lại -> cache hit, không tăng HTTP calls
      final ov2 = await service.getOverview(startDate: '2026-11-01', endDate: '2026-11-14');
      await service.getCashflow(startDate: '2026-11-01', endDate: '2026-11-14');
      await service.getTransactionVolume(startDate: '2026-11-01', endDate: '2026-11-14');
      expect(calls, 3);
      expect(ov2.kpiCards.first.value, ov1.kpiCards.first.value);

      // forceRefresh: true -> gọi lại HTTP
      await service.getOverview(startDate: '2026-11-01', endDate: '2026-11-14', forceRefresh: true);
      expect(calls, 4);
    });

    test('TransactionApiService cache GET và invalidatePrefix(transaction:) khi openDispute/appendDisputeEvent', () async {
      var listCalls = 0;
      var detailCalls = 0;
      final client = MockClient((request) async {
        if (request.method == 'POST') {
          return http.Response(
            jsonEncode({'status': 'success', 'data': {'id': 'DISP-1'}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/transactions') {
          listCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'items': [],
                'pagination': {'total_items': 0, 'total_pages': 1, 'current_page': 1, 'limit': 20},
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        detailCalls++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'id': 'TX-1',
              'type': 'PAYMENT',
              'status': 'SUCCESS',
              'amount': 50000,
              'fee': 0,
              'created_at': '2026-11-14T10:00:00Z',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final cache = AdminReadCache();
      final txService = TransactionApiService(client: client, token: 't', cache: cache);

      await txService.getTransactions(page: 1, limit: 20);
      await txService.getTransactions(page: 1, limit: 20);
      await txService.getTransactionDetail('TX-1');
      await txService.getTransactionDetail('TX-1');
      expect(listCalls, 1);
      expect(detailCalls, 1);

      await txService.openDispute(
        transactionId: 'TX-1',
        disputeType: 'CUSTOMER_COMPLAINT',
        reason: 'Kiem tra khieu nai',
      );
      await txService.getTransactions(page: 1, limit: 20);
      await txService.getTransactionDetail('TX-1');
      expect(listCalls, 2);
      expect(detailCalls, 2);

      await txService.appendDisputeEvent(
        transactionId: 'TX-1',
        disputeId: 'DISP-1',
        action: 'NOTE',
        reason: 'Bo sung chung tu',
      );
      await txService.getTransactionDetail('TX-1');
      expect(detailCalls, 3);
    });

    test('executeAdminP2P trên UserApiService xóa cache user:, transaction: và dashboard:', () async {
      var userStatsCalls = 0;
      var txListCalls = 0;
      var dashCalls = 0;
      final client = MockClient((request) async {
        if (request.url.path.contains('/operations/p2p')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'transaction_id': 'TX-P2P-1',
                'amount': 100000,
                'source_user_id': 'U1',
                'destination_user_id': 'U2',
                'source_balance_before': 500000,
                'source_balance_after': 400000,
                'created_at': '2026-11-14T10:00:00Z',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/user/stats') {
          userStatsCalls++;
          return http.Response(
            jsonEncode({'status': 'success', 'data': {'total_users': 10, 'active_users': 9, 'suspended_users': 1}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/transactions') {
          txListCalls++;
          return http.Response(
            jsonEncode({'status': 'success', 'data': {'items': [], 'pagination': {'total_items': 0, 'total_pages': 1, 'current_page': 1, 'limit': 20}}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        dashCalls++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
              'kpis': {'total_transactions': 1, 'total_topup': 0, 'total_withdraw': 0, 'net_cashflow': 0, 'total_qr_payment': 0},
              'status_distribution': [],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final sharedCache = AdminReadCache();
      final userSvc = UserApiService(client: client, token: 't', cache: sharedCache);
      final txSvc = TransactionApiService(client: client, token: 't', cache: sharedCache);
      final dashSvc = DashboardApiService(client: client, token: 't', cache: sharedCache);

      await userSvc.getStats();
      await txSvc.getTransactions();
      await dashSvc.getOverview(startDate: '2026-11-01', endDate: '2026-11-14');
      expect(userStatsCalls, 1);
      expect(txListCalls, 1);
      expect(dashCalls, 1);

      await userSvc.executeAdminP2P(
        sourceUserId: 'U1',
        destinationUserId: 'U2',
        amount: 100000,
        reason: 'Dieu chinh P2P',
        adminPassword: 'pass',
        idempotencyKey: '550e8400-e29b-41d4-a716-446655440099',
      );

      await userSvc.getStats();
      await txSvc.getTransactions();
      await dashSvc.getOverview(startDate: '2026-11-01', endDate: '2026-11-14');
      expect(userStatsCalls, 2);
      expect(txListCalls, 2);
      expect(dashCalls, 2);
    });

    test('ReportApiService hỗ trợ cache hit, phân biệt filter key, forceRefresh và exportExecutiveReport', () async {
      var feeCalls = 0;
      var cashflowCalls = 0;
      var exportCalls = 0;
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/admin/reports/export')) {
          exportCalls++;
          return http.Response.bytes(
            [80, 75, 3, 4],
            200,
            headers: {
              'content-type':
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              'content-disposition':
                  'attachment; filename="Bao_cao_quan_tri_vi_dien_tu_20261101_20261116.xlsx"',
            },
          );
        }
        if (path.endsWith('/admin/reports/cashflow')) {
          cashflowCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': '2026-11-01',
                  'end_date': '2026-11-16',
                  'group_by': 'day',
                },
                'filters': {
                  'transaction_type':
                      request.url.queryParameters['transaction_type'] ?? 'ALL',
                },
                'summary': {
                  'totals': {'topup': cashflowCalls * 100000, 'withdraw': 0, 'net_flow': cashflowCalls * 100000},
                  'averages': {},
                  'shares': {},
                },
                'chart': {'buckets': [], 'series': []},
                'rows': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        feeCalls++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'period': {
                'start_date': '2026-11-01',
                'end_date': '2026-11-16',
                'group_by': 'day',
              },
              'filters': {
                'fee_group': request.url.queryParameters['fee_group'] ?? 'ALL',
              },
              'summary': {
                'totals': {'total_fee': feeCalls * 1000},
                'averages': {},
                'shares': {},
              },
              'chart': {'buckets': [], 'series': []},
              'rows': [],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final cache = AdminReadCache();
      final reportSvc = ReportApiService(client: client, token: 't', cache: cache);

      final first = await reportSvc.getFeeRevenue(
        startDate: '2026-11-01',
        endDate: '2026-11-16',
        feeGroup: 'ALL',
      );
      final hit = await reportSvc.getFeeRevenue(
        startDate: '2026-11-01',
        endDate: '2026-11-16',
        feeGroup: 'ALL',
      );
      expect(feeCalls, 1);
      expect(hit.totals.totalFee, first.totals.totalFee);

      final postpaid = await reportSvc.getFeeRevenue(
        startDate: '2026-11-01',
        endDate: '2026-11-16',
        feeGroup: 'POSTPAID',
      );
      expect(feeCalls, 2);
      expect(postpaid.totals.totalFee, 2000);

      final forced = await reportSvc.getFeeRevenue(
        startDate: '2026-11-01',
        endDate: '2026-11-16',
        feeGroup: 'ALL',
        forceRefresh: true,
      );
      expect(feeCalls, 3);
      expect(forced.totals.totalFee, 3000);

      final cash = await reportSvc.getCashflow(
        startDate: '2026-11-01',
        endDate: '2026-11-16',
        transactionType: 'TOPUP',
      );
      expect(cashflowCalls, 1);
      expect(cash.totals.topup, 100000);

      final exported = await reportSvc.exportExecutiveReport(
        startDate: '2026-11-01',
        endDate: '2026-11-16',
      );
      expect(exportCalls, 1);
      expect(
        exported.fileName,
        'Bao_cao_quan_tri_vi_dien_tu_20261101_20261116.xlsx',
      );
      expect(exported.bytes, [80, 75, 3, 4]);
    });

    test('FeeApiService lưu cache read/history và update() hủy cả fee: lẫn report:', () async {
      var feeReadCalls = 0;
      var feeHistoryCalls = 0;
      var previewCalls = 0;
      var reportCalls = 0;
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/fee-config/default/preview')) {
          previewCalls++;
          return http.Response(
            jsonEncode({'status': 'success', 'data': {'simulation': []}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/fee-config/history')) {
          feeHistoryCalls++;
          return http.Response(
            jsonEncode({'status': 'success', 'data': {'items': []}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/fee-config/default')) {
          if (request.method == 'PUT') {
            return http.Response(
              jsonEncode({'status': 'success', 'data': {'updated': true}}),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          feeReadCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'config': {'rate_bps': 150, 'tiers': []},
                'version': feeReadCalls,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        reportCalls++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'period': {'start_date': '2026-11-01', 'end_date': '2026-11-16', 'group_by': 'day'},
              'filters': {'fee_group': 'ALL'},
              'summary': {'totals': {'total_fee': reportCalls * 500}, 'averages': {}, 'shares': {}},
              'chart': {'buckets': [], 'series': []},
              'rows': [],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final sharedCache = AdminReadCache();
      final feeSvc = FeeApiService(client: client, token: 't', cache: sharedCache);
      final reportSvc = ReportApiService(client: client, token: 't', cache: sharedCache);

      await feeSvc.read();
      await feeSvc.read();
      await feeSvc.history(0);
      await feeSvc.history(0);
      await reportSvc.getFeeRevenue(startDate: '2026-11-01', endDate: '2026-11-16');
      await reportSvc.getFeeRevenue(startDate: '2026-11-01', endDate: '2026-11-16');
      expect(feeReadCalls, 1);
      expect(feeHistoryCalls, 1);
      expect(reportCalls, 1);

      await feeSvc.preview({'rate_bps': 150});
      await feeSvc.preview({'rate_bps': 150});
      expect(previewCalls, 2);

      await feeSvc.update({'rate_bps': 200}, 'Dieu chinh bieu phi');

      await feeSvc.read();
      await feeSvc.history(0);
      await reportSvc.getFeeRevenue(startDate: '2026-11-01', endDate: '2026-11-16');
      expect(feeReadCalls, 2);
      expect(feeHistoryCalls, 2);
      expect(reportCalls, 2);
    });

    test('Thao tác ghi trên UserApiService và MerchantApiService hủy cache report:', () async {
      var reportCalls = 0;
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/admin/user/U-1/status')) {
          return http.Response(
            jsonEncode({'status': 'success', 'data': {'id': 'U-1', 'status': 'BLOCKED'}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/admin/merchants/M-1/status')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'merchant': {
                  'id': 'M-1',
                  'status': 'BLOCKED',
                  'updated_at': '2026-11-16T10:00:00Z',
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        reportCalls++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'period': {'start_date': '2026-11-01', 'end_date': '2026-11-16', 'group_by': 'day'},
              'filters': {'role': 'ALL'},
              'meta': {'logins_available': true},
              'summary': {
                'totals': {'total_logins': reportCalls * 100, 'unique_users': reportCalls * 10},
                'averages': {},
                'shares': {},
                'previous_totals': {},
                'growth_percent': {},
              },
              'chart': {'buckets': [], 'series': []},
              'rows': [],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final sharedCache = AdminReadCache();
      final userSvc = UserApiService(client: client, token: 't', cache: sharedCache);
      final merchantSvc = MerchantApiService(client: client, token: 't', cache: sharedCache);
      final reportSvc = ReportApiService(client: client, token: 't', cache: sharedCache);

      await reportSvc.getGrowthActivity(startDate: '2026-11-01', endDate: '2026-11-16');
      await reportSvc.getGrowthActivity(startDate: '2026-11-01', endDate: '2026-11-16');
      expect(reportCalls, 1);

      await userSvc.updateUserStatus(id: 'U-1', status: 'BLOCKED', reason: 'Vi pham');
      await reportSvc.getGrowthActivity(startDate: '2026-11-01', endDate: '2026-11-16');
      expect(reportCalls, 2);

      await merchantSvc.updateMerchantStatus(
        id: 'M-1',
        status: 'BLOCKED',
        expectedStatus: 'ACTIVE',
        reason: 'Tam khoa kiem tra',
      );
      await reportSvc.getGrowthActivity(startDate: '2026-11-01', endDate: '2026-11-16');
      expect(reportCalls, 3);
    });
  });
}
