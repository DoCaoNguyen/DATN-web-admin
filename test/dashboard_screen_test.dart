import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/theme/app_colors.dart';
import 'package:web_admin/features/dashboard/data/dashboard_api_service.dart';
import 'package:web_admin/features/dashboard/models/dashboard_model.dart';
import 'package:web_admin/features/dashboard/presentation/dashboard_screen.dart';
import 'package:web_admin/features/dashboard/presentation/widgets/kpi_card_grid.dart';
import 'package:web_admin/features/dashboard/presentation/widgets/kpi_card_shell.dart';
import 'package:web_admin/features/dashboard/presentation/widgets/postpaid_revenue_kpi_card.dart';
import 'package:web_admin/features/dashboard/presentation/widgets/tx_stats_chart.dart';
import 'package:web_admin/features/dashboard/presentation/widgets/tx_status_distribution_card.dart';
import 'package:web_admin/features/dashboard/presentation/widgets/tx_volume_chart_card.dart';
import 'package:web_admin/features/reports/data/report_api_service.dart';
import 'package:web_admin/features/reports/presentation/fee_revenue_card.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/transaction/models/transaction_model.dart';

void main() {
  testWidgets(
    'DashboardScreen hiển thị đầy đủ 3 Section (A, B, C) với dữ liệu thực tế',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'items': [
                {
                  'id': 'TXN-TOPUP-01',
                  'type': 'TOPUP',
                  'status': 'SUCCESS',
                  'amount': 50000000,
                  'fee': 0,
                  'created_at': DateTime.now().toIso8601String(),
                },
                {
                  'id': 'TXN-WITHDRAW-01',
                  'type': 'WITHDRAW',
                  'status': 'SUCCESS',
                  'amount': 20000000,
                  'fee': 0,
                  'created_at': DateTime.now().toIso8601String(),
                },
                {
                  'id': 'TXN-PAYMENT-01',
                  'type': 'PAYMENT',
                  'status': 'SUCCESS',
                  'amount': 15000000,
                  'fee': 0,
                  'created_at': DateTime.now().toIso8601String(),
                },
                {
                  'id': 'TXN-TRANSFER-01',
                  'type': 'TRANSFER',
                  'status': 'SUCCESS',
                  'amount': 10000000,
                  'fee': 0,
                  'created_at': DateTime.now().toIso8601String(),
                },
              ],
              'pagination': {
                'total_items': 4,
                'total_pages': 1,
                'current_page': 1,
                'limit': 100,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final txService = TransactionApiService(
        client: mockClient,
        token: 'test_token',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardScreen(transactionApiService: txService),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Header & Breadcrumb
      expect(find.text('Trang chủ'), findsOneWidget);
      expect(find.text('Tổng quan Dashboard'), findsOneWidget);
      expect(find.text('Tổng quan Hệ thống Ví điện tử'), findsOneWidget);
      expect(
        find.textContaining(
          RegExp(r'^Dữ liệu thời gian thực • Cập nhật lúc \d{2}:\d{2}$'),
        ),
        findsOneWidget,
      );

      // 2. Section A: 5 KPI Cards (nhãn pill thuần tiếng Việt, không hiện tag kỹ thuật)
      expect(find.byType(KpiCardGrid), findsOneWidget);
      expect(find.text('Số giao dịch trong kỳ'), findsOneWidget);
      expect(find.text('Tổng tiền nạp'), findsOneWidget);
      expect(find.text('Tổng tiền rút'), findsOneWidget);
      expect(find.text('Dòng tiền ròng'), findsWidgets);
      expect(find.text('Thanh toán QR'), findsWidgets);
      expect(find.text('Tổng lượt'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(KpiCardGrid),
          matching: find.text('Nạp tiền'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(KpiCardGrid),
          matching: find.text('Rút tiền'),
        ),
        findsOneWidget,
      );
      expect(find.text('COUNT(id)'), findsNothing);
      expect(find.text('TOPUP'), findsNothing);
      expect(find.text('WITHDRAW'), findsNothing);

      // 3. Section B: TxStatsChart
      expect(find.byType(TxStatsChart), findsOneWidget);
      expect(find.text('Thống kê dòng tiền & giao dịch'), findsOneWidget);

      // 4. Section C: Two Analytics Cards
      expect(find.byType(TxVolumeChartCard), findsOneWidget);
      expect(find.text('Số lượng giao dịch theo thời gian'), findsOneWidget);

      expect(find.byType(TxStatusDistributionCard), findsOneWidget);
      expect(find.text('Trạng thái giao dịch theo loại'), findsOneWidget);
    },
  );

  testWidgets(
    'DashboardScreen chỉ gọi 3 API Dashboard và đọc merchant_fee_revenue trực tiếp từ /dashboard/overview',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final requestedPaths = <String>[];
      final requestedQueries = <Map<String, String>>[];

      final mockClient = MockClient((request) async {
        requestedPaths.add(request.url.path);
        requestedQueries.add(request.url.queryParameters);

        if (request.url.path.endsWith('/dashboard/overview')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': '2026-11-01',
                  'end_date': '2026-11-14',
                  'timezone': 'Asia/Ho_Chi_Minh',
                  'group_by': 'day',
                },
                'kpis': {
                  'total_transactions': 25,
                  'total_topup': 50000000,
                  'total_withdraw': 20000000,
                  'net_cashflow': 30000000,
                  'total_qr_payment': 15000000,
                },
                'merchant_fee_revenue': {
                  'total_revenue': 6000,
                  'payment_fee_revenue': 4000,
                  'transfer_fee_revenue': 2000,
                  'fee_tx_count': 2,
                },
                'status_distribution': [
                  {
                    'type': 'TOPUP',
                    'total_count': 10,
                    'completed_count': 9,
                    'pending_count': 1,
                    'failed_count': 0,
                  },
                  {
                    'type': 'WITHDRAW',
                    'total_count': 5,
                    'completed_count': 5,
                    'pending_count': 0,
                    'failed_count': 0,
                  },
                  {
                    'type': 'TRANSFER',
                    'total_count': 4,
                    'completed_count': 4,
                    'pending_count': 0,
                    'failed_count': 0,
                  },
                  {
                    'type': 'PAYMENT',
                    'total_count': 6,
                    'completed_count': 6,
                    'pending_count': 0,
                    'failed_count': 0,
                  },
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (request.url.path.endsWith('/dashboard/cashflow')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': '2026-11-01',
                  'end_date': '2026-11-14',
                  'timezone': 'Asia/Ho_Chi_Minh',
                  'group_by': 'day',
                },
                'buckets': [
                  {
                    'bucket_key': '2026-11-01',
                    'label': '01/11',
                    'topup': 20000000,
                    'withdraw': 5000000,
                    'qr_payment': 3000000,
                    'net_flow': 15000000,
                  },
                  {
                    'bucket_key': '2026-11-02',
                    'label': '02/11',
                    'topup': 0,
                    'withdraw': 0,
                    'qr_payment': 0,
                    'net_flow': 0,
                  },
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
              'period': {
                'start_date': '2026-11-01',
                'end_date': '2026-11-14',
                'timezone': 'Asia/Ho_Chi_Minh',
                'group_by': 'day',
              },
              'total_count': 25,
              'buckets': [
                {'bucket_key': '2026-11-01', 'label': '01/11', 'count': 15},
                {'bucket_key': '2026-11-02', 'label': '02/11', 'count': 0},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final txService = TransactionApiService(
        client: mockClient,
        token: 'test_token',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardScreen(transactionApiService: txService),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(requestedPaths.length, 3);
      expect(requestedPaths.every((p) => p.contains('/dashboard/')), isTrue);
      expect(requestedPaths.any((p) => p.contains('/reports/')), isFalse);
      expect(find.text('6.000 ₫'), findsOneWidget);
      for (final q in requestedQueries) {
        expect(q['start_date'], isNotEmpty);
        expect(q['end_date'], isNotEmpty);
      }

      expect(find.text('Số giao dịch trong kỳ'), findsOneWidget);
      expect(find.text('01/11'), findsWidgets);
      expect(find.text('02/11'), findsWidgets);
    },
  );

  testWidgets(
    'DashboardScreen hiển thị trạng thái rỗng chuẩn mực khi chưa có giao dịch',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'items': [],
              'pagination': {
                'total_items': 0,
                'total_pages': 0,
                'current_page': 1,
                'limit': 100,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final txService = TransactionApiService(
        client: mockClient,
        token: 'test_token',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardScreen(transactionApiService: txService),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // KPI values should show 0
      expect(find.text('0'), findsWidgets);
      expect(find.text('0 ₫'), findsWidgets);

      // Empty state messages in charts
      expect(find.text('Chưa có dữ liệu giao dịch trong kỳ'), findsOneWidget);
      expect(find.text('Chưa có giao dịch phát sinh trong kỳ'), findsOneWidget);
    },
  );

  testWidgets(
    'DashboardScreen hiển thị thông báo lỗi và nút Thử lại khi API thất bại',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'message': 'Mất kết nối máy chủ'}),
          500,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final txService = TransactionApiService(
        client: mockClient,
        token: 'test_token',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardScreen(transactionApiService: txService),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Không thể đồng bộ dữ liệu Dashboard'),
        findsOneWidget,
      );
      expect(find.text('Thử lại'), findsOneWidget);
    },
  );

  test(
    'DashboardMetrics gom nhóm biểu đồ theo local time dù TransactionModel mang cờ isUtc',
    () {
      final now = DateTime.now();
      final earlyTodayUtc = DateTime.fromMillisecondsSinceEpoch(
        DateTime(now.year, now.month, now.day, 0, 30).millisecondsSinceEpoch,
        isUtc: true,
      );
      final lateTodayUtc = DateTime.fromMillisecondsSinceEpoch(
        DateTime(now.year, now.month, now.day, 23, 30).millisecondsSinceEpoch,
        isUtc: true,
      );
      final yesterdayUtc = DateTime.fromMillisecondsSinceEpoch(
        DateTime(now.year, now.month, now.day, 23, 30)
            .subtract(const Duration(days: 1))
            .millisecondsSinceEpoch,
        isUtc: true,
      );
      final prevYearUtc = DateTime.utc(now.year - 1, 6, 15, 12, 0);

      TransactionModel buildTx(String id, DateTime createdAt, num amount) =>
          TransactionModel(
            id: id,
            type: TransactionType.topup,
            status: TransactionStatus.success,
            amount: amount,
            fee: 0,
            senderName: 'Ngân hàng',
            senderPhone: '',
            receiverName: 'Ví',
            receiverPhone: '0900000000',
            paymentMethod: 'Nạp tiền',
            description: '',
            createdAt: createdAt,
          );

      final txs = [
        buildTx('TX-EARLY', earlyTodayUtc, 300000),
        buildTx('TX-LATE', lateTodayUtc, 200000),
        buildTx('TX-YESTERDAY', yesterdayUtc, 999000),
        buildTx('TX-PREV-YEAR', prevYearUtc, 888000),
      ];

      final todayStats = DashboardMetrics.computeStatsChartPoints(
        txs,
        ChartPeriod.today,
      );
      expect(
        todayStats.fold<num>(0, (sum, p) => sum + p.topupAmount),
        500000,
      );

      final todayVolume = DashboardMetrics.computeVolumePoints(
        txs,
        ChartPeriod.today,
      );
      expect(
        todayVolume.fold<int>(0, (sum, p) => sum + p.count),
        2,
      );

      final todayOnlyTxs = [
        buildTx('TX-EARLY', earlyTodayUtc, 300000),
        buildTx('TX-LATE', lateTodayUtc, 200000),
      ];

      final weekStats = DashboardMetrics.computeStatsChartPoints(
        todayOnlyTxs,
        ChartPeriod.week,
      );
      expect(
        weekStats.fold<num>(0, (sum, p) => sum + p.topupAmount),
        500000,
      );

      final monthStats = DashboardMetrics.computeStatsChartPoints(
        todayOnlyTxs,
        ChartPeriod.month,
      );
      expect(
        monthStats.fold<num>(0, (sum, p) => sum + p.topupAmount),
        500000,
      );

      final yearVolume = DashboardMetrics.computeVolumePoints(
        [...todayOnlyTxs, buildTx('TX-PREV-YEAR', prevYearUtc, 888000)],
        ChartPeriod.month,
      );
      expect(
        yearVolume.fold<int>(0, (sum, p) => sum + p.count),
        2,
      );
    },
  );

  testWidgets(
    'DashboardScreen tạm dừng auto-sync 30s khi isActive = false, bật lại khi quay về và bỏ qua cache khi đồng bộ nền',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var overviewCalls = 0;
      var cashflowCalls = 0;
      var volumeCalls = 0;

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/dashboard/overview')) {
          overviewCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': '2026-11-01',
                  'end_date': '2026-11-14',
                  'group_by': 'day',
                },
                'kpis': {
                  'total_transactions': overviewCalls * 10,
                  'total_topup': 1000000,
                  'total_withdraw': 200000,
                  'net_cashflow': 800000,
                  'total_qr_payment': 100000,
                },
                'status_distribution': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/dashboard/cashflow')) {
          cashflowCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': '2026-11-01',
                  'end_date': '2026-11-14',
                  'group_by': 'day',
                },
                'buckets': [
                  {
                    'bucket_key': '2026-11-01',
                    'label': '01/11',
                    'topup': 1000000,
                    'withdraw': 200000,
                    'qr_payment': 100000,
                    'net_flow': 800000,
                  },
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        volumeCalls++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'period': {
                'start_date': '2026-11-01',
                'end_date': '2026-11-14',
                'group_by': 'day',
              },
              'total_count': volumeCalls * 10,
              'buckets': [
                {'bucket_key': '2026-11-01', 'label': '01/11', 'count': 10},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final cache = AdminReadCache();
      final dashService = DashboardApiService(
        client: mockClient,
        token: 'test_token',
        cache: cache,
      );

      final isActiveNotifier = ValueNotifier<bool>(true);
      addTearDown(isActiveNotifier.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: isActiveNotifier,
              builder: (_, active, _) => DashboardScreen(
                dashboardApiService: dashService,
                isActive: active,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(overviewCalls, 1);
      expect(cashflowCalls, 1);
      expect(volumeCalls, 1);
      expect(cache.debugEntryCount, 3);

      // 30s auto-sync trong lúc cache TTL tường thực chưa hết -> vẫn phải gọi HTTP (forceRefresh: true)
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(overviewCalls, 2);
      expect(cashflowCalls, 2);
      expect(volumeCalls, 2);

      // Rời tab Dashboard -> pause timer 30s
      isActiveNotifier.value = false;
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 65));
      await tester.pumpAndSettle();
      expect(overviewCalls, 2);
      expect(cashflowCalls, 2);
      expect(volumeCalls, 2);

      // Quay lại tab Dashboard -> không burst ngay, sau 30s lại sync tiếp
      isActiveNotifier.value = true;
      await tester.pumpAndSettle();
      expect(overviewCalls, 2);
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(overviewCalls, 3);
      expect(cashflowCalls, 3);
      expect(volumeCalls, 3);
    },
  );

  testWidgets(
    'DashboardScreen nút Thử lại dùng forceRefresh: true bỏ qua cache của 2 endpoint đã thành công trước đó',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var overviewCalls = 0;
      var cashflowCalls = 0;
      var volumeCalls = 0;
      var failCashflow = true;

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/dashboard/overview')) {
          overviewCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
                'kpis': {
                  'total_transactions': 5,
                  'total_topup': 1000,
                  'total_withdraw': 0,
                  'net_cashflow': 1000,
                  'total_qr_payment': 0,
                },
                'status_distribution': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/dashboard/cashflow')) {
          cashflowCalls++;
          if (failCashflow) {
            return http.Response(
              jsonEncode({'status': 'error', 'message': 'Lỗi tạm thời'}),
              500,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
                'buckets': [
                  {'bucket_key': '2026-11-01', 'label': '01/11', 'topup': 1000, 'withdraw': 0, 'qr_payment': 0, 'net_flow': 1000},
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        volumeCalls++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
              'total_count': 5,
              'buckets': [
                {'bucket_key': '2026-11-01', 'label': '01/11', 'count': 5},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final dashService = DashboardApiService(
        client: mockClient,
        token: 'test_token',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardScreen(
              dashboardApiService: dashService,
              isActive: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(overviewCalls, 1);
      expect(cashflowCalls, 1);
      expect(volumeCalls, 1);
      expect(find.text('Thử lại'), findsOneWidget);

      failCashflow = false;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();

      expect(find.text('Thử lại'), findsNothing);
      expect(overviewCalls, 2);
      expect(cashflowCalls, 2);
      expect(volumeCalls, 2);
    },
  );

  testWidgets(
    'DashboardScreen cập nhật merchant_fee_revenue qua /dashboard/overview khi auto-sync 30s và không gọi /reports/*',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var overviewCalls = 0;
      var reportCalls = 0;
      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/reports/')) {
          reportCalls++;
          return http.Response(jsonEncode({'message': 'Not Found'}), 404);
        }
        if (request.url.path.endsWith('/dashboard/overview')) {
          overviewCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
                'kpis': {
                  'total_transactions': 1,
                  'total_topup': 0,
                  'total_withdraw': 0,
                  'net_cashflow': 0,
                  'total_qr_payment': 0,
                },
                'merchant_fee_revenue': {
                  'total_revenue': overviewCalls * 5000,
                  'payment_fee_revenue': overviewCalls * 5000,
                  'transfer_fee_revenue': 0,
                  'fee_tx_count': overviewCalls,
                },
                'status_distribution': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/dashboard/cashflow')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
                'buckets': [],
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
              'total_count': 0,
              'buckets': [],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final cache = AdminReadCache();
      final dashService = DashboardApiService(
        client: mockClient,
        token: 'test_token',
        cache: cache,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardScreen(
              dashboardApiService: dashService,
              isActive: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(overviewCalls, 1);
      expect(reportCalls, 0);
      expect(find.text('5.000 ₫'), findsOneWidget);

      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();

      expect(overviewCalls, 2);
      expect(reportCalls, 0);
      expect(find.text('10.000 ₫'), findsOneWidget);
    },
  );

  testWidgets(
    'DashboardScreen hiển thị bố cục KPI 4 + 3 gồm thẻ Doanh thu Ví trả sau thực tế và Doanh thu phí Merchant',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final requestedPaths = <String>[];
      final mockClient = MockClient((request) async {
        requestedPaths.add(request.url.path);
        if (request.url.path.endsWith('/dashboard/overview')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': '2026-01-01',
                  'end_date': '2026-12-31',
                  'group_by': 'day',
                },
                'kpis': {
                  'total_transactions': 1482950,
                  'total_topup': 48650000000,
                  'total_withdraw': 31280000000,
                  'net_cashflow': 17370000000,
                  'total_qr_payment': 14920000000,
                },
                'postpaid_revenue': {
                  'total_revenue': 1250000,
                  'service_fee_revenue': 800000,
                  'late_fee_revenue': 450000,
                  'fee_tx_count': 42,
                },
                'merchant_fee_revenue': {
                  'total_revenue': 4020000,
                  'payment_fee_revenue': 4000000,
                  'transfer_fee_revenue': 20000,
                  'fee_tx_count': 120,
                },
                'status_distribution': [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/dashboard/cashflow')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': '2026-01-01',
                  'end_date': '2026-12-31',
                  'group_by': 'day',
                },
                'buckets': [],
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
              'period': {
                'start_date': '2026-01-01',
                'end_date': '2026-12-31',
                'group_by': 'day',
              },
              'total_count': 1482950,
              'buckets': [],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final cache = AdminReadCache();
      final txService = TransactionApiService(
        client: mockClient,
        token: 'test_token',
        cache: cache,
      );

      for (final viewport in const [
        Size(1440, 1200),
        Size(1366, 900),
        Size(1024, 900),
      ]) {
        tester.view.physicalSize = viewport;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DashboardScreen(
                transactionApiService: txService,
                isActive: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PostpaidRevenueKpiCard), findsOneWidget);
        expect(find.byType(FeeRevenueCard), findsOneWidget);
        expect(find.text('Doanh thu Ví trả sau'), findsOneWidget);
        expect(find.text('1.250.000 ₫'), findsOneWidget);
        expect(find.text('Thực thu'), findsOneWidget);
        expect(find.textContaining('lượt)'), findsNothing);
        expect(find.textContaining('DV:'), findsNothing);
        expect(find.textContaining('Trễ hạn:'), findsNothing);
        expect(find.text('Chờ tích hợp'), findsNothing);
        expect(find.text('Chưa gắn nguồn dữ liệu'), findsNothing);
        expect(find.text('Doanh thu phí Merchant'), findsOneWidget);
        expect(find.text('4.020.000 ₫'), findsOneWidget);
        expect(find.text('Khấu trừ tự động'), findsOneWidget);
        expect(find.textContaining('QR:'), findsNothing);
        expect(find.textContaining('Chuyển tiền:'), findsNothing);
      }

      // Ở 1440x1200, xác minh hàng 1 có 4 thẻ và hàng 2 có 3 thẻ thẳng hàng
      tester.view.physicalSize = const Size(1440, 1200);
      await tester.pumpAndSettle();

      final row1Y0 = tester.getTopLeft(find.text('Số giao dịch trong kỳ')).dy;
      final row1Y1 = tester.getTopLeft(find.text('Tổng tiền nạp')).dy;
      final row1Y2 = tester.getTopLeft(find.text('Tổng tiền rút')).dy;
      final row1Y3 =
          tester.getTopLeft(find.text('Dòng tiền ròng').first).dy;
      expect(row1Y0, closeTo(row1Y1, 1.0));
      expect(row1Y1, closeTo(row1Y2, 1.0));
      expect(row1Y2, closeTo(row1Y3, 1.0));

      final row2Qr = tester.getTopLeft(find.text('Thanh toán QR').first);
      final row2Postpaid = tester.getTopLeft(find.text('Doanh thu Ví trả sau'));
      final row2Merchant = tester.getTopLeft(find.text('Doanh thu phí Merchant'));
      expect(row2Qr.dy, greaterThan(row1Y0 + 100));
      expect(row2Qr.dy, closeTo(row2Postpaid.dy, 1.0));
      expect(row2Postpaid.dy, closeTo(row2Merchant.dy, 1.0));
      expect(row2Qr.dx, lessThan(row2Postpaid.dx));
      expect(row2Postpaid.dx, lessThan(row2Merchant.dx));

      // Không phát sinh API call nào sang phân hệ Báo cáo hay API riêng cho thẻ Ví trả sau
      expect(
        requestedPaths.every((p) => p.contains('/dashboard/')),
        isTrue,
      );
      expect(requestedPaths.any((p) => p.contains('/reports/')), isFalse);
    },
  );

  testWidgets(
    'PostpaidRevenueKpiCard hiển thị 0 ₫ khi kỳ trống, giữ số cũ khi auto-sync 30s và không ẩn lỗi thành 0 ₫',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var phase = 0;
      Completer<http.Response>? delayedSync;

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/reports/overview')) {
          return http.Response(
            jsonEncode({'data': {'overview': {'revenue': 0}}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/dashboard/overview')) {
          if (phase == 0) {
            return http.Response(
              jsonEncode({'message': 'Lỗi máy chủ'}),
              500,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (phase == 1) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
                  'kpis': {
                    'total_transactions': 0,
                    'total_topup': 0,
                    'total_withdraw': 0,
                    'net_cashflow': 0,
                    'total_qr_payment': 0,
                  },
                  'postpaid_revenue': {
                    'total_revenue': 0,
                    'service_fee_revenue': 0,
                    'late_fee_revenue': 0,
                    'fee_tx_count': 0,
                  },
                  'status_distribution': [],
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          if (phase == 2) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
                  'kpis': {
                    'total_transactions': 3,
                    'total_topup': 0,
                    'total_withdraw': 0,
                    'net_cashflow': 0,
                    'total_qr_payment': 0,
                  },
                  'postpaid_revenue': {
                    'total_revenue': 50000,
                    'service_fee_revenue': 40000,
                    'late_fee_revenue': 10000,
                    'fee_tx_count': 2,
                  },
                  'status_distribution': [],
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return delayedSync!.future;
        }
        if (request.url.path.endsWith('/dashboard/cashflow')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
                'buckets': [],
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
              'total_count': 0,
              'buckets': [],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final cache = AdminReadCache();
      final dashService = DashboardApiService(
        client: mockClient,
        token: 'test_token',
        cache: cache,
      );
      final reportService = ReportApiService(
        client: mockClient,
        token: 'test_token',
        cache: cache,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardScreen(
              dashboardApiService: dashService,
              reportApiService: reportService,
              isActive: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Lỗi tải lần đầu: không ẩn lỗi thành 0 ₫
      expect(find.byKey(const ValueKey('postpaid-wallet-revenue-error')), findsOneWidget);
      expect(find.byKey(const ValueKey('merchant-fee-revenue-error')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PostpaidRevenueKpiCard),
          matching: find.text('Lỗi tải dữ liệu'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(FeeRevenueCard),
          matching: find.text('Lỗi tải dữ liệu'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('postpaid-wallet-revenue-value')), findsNothing);
      expect(find.byKey(const ValueKey('merchant-fee-revenue')), findsNothing);

      // 2. Thử lại thành công với kỳ trống -> hiển thị 0 ₫ và chỉ giữ pill Thực thu
      phase = 1;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('postpaid-wallet-revenue-value')), findsOneWidget);
      expect(find.text('Thực thu'), findsOneWidget);
      expect(find.text('Thực thu ví phí'), findsNothing);
      expect(find.textContaining('DV:'), findsNothing);
      expect(find.textContaining('Trễ hạn:'), findsNothing);

      // 3. Auto-sync 30s cập nhật số liệu dương 50.000 ₫ (không hiển thị số lượt thu)
      phase = 2;
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(find.text('50.000 ₫'), findsOneWidget);
      expect(find.text('Thực thu'), findsOneWidget);
      expect(find.textContaining('Thực thu ('), findsNothing);

      // 4. Chu kỳ auto-sync kế tiếp đang chờ phản hồi -> giữ nguyên 50.000 ₫, không nhấp nháy
      phase = 3;
      delayedSync = Completer<http.Response>();
      await tester.pump(const Duration(seconds: 30));
      await tester.pump();
      expect(find.text('50.000 ₫'), findsOneWidget);

      delayedSync.complete(
        http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'period': {'start_date': '2026-11-01', 'end_date': '2026-11-14', 'group_by': 'day'},
              'kpis': {
                'total_transactions': 4,
                'total_topup': 0,
                'total_withdraw': 0,
                'net_cashflow': 0,
                'total_qr_payment': 0,
              },
              'postpaid_revenue': {
                'total_revenue': 75000,
                'service_fee_revenue': 60000,
                'late_fee_revenue': 15000,
                'fee_tx_count': 3,
              },
              'status_distribution': [],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('75.000 ₫'), findsOneWidget);
      expect(find.text('Thực thu'), findsOneWidget);
      expect(find.textContaining('DV:'), findsNothing);
      expect(find.textContaining('Trễ hạn:'), findsNothing);
    },
  );

  testWidgets(
    'KpiCardGrid hiển thị ổn định không tràn viền ở các breakpoint responsive và Dark Mode',
    (WidgetTester tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1.0;

      final cards = DashboardMetrics.buildKpiCardsFromTotals(
        totalTransactions: 1482950,
        totalTopup: 48650000000,
        totalWithdraw: 31280000000,
        netCashflow: 17370000000,
        totalQrPayment: 14920000000,
        qrSuccessCount: 428110,
      );
      const postpaidData = PostpaidRevenueData(
        totalRevenue: 1250000,
        serviceFeeRevenue: 800000,
        lateFeeRevenue: 450000,
        feeTxCount: 15,
      );
      const merchantFeeData = MerchantFeeRevenueData(
        totalRevenue: 108530248,
        paymentFeeRevenue: 108528248,
        transferFeeRevenue: 2000,
        feeTxCount: 31491,
      );

      for (final viewport in const [
        Size(1280, 900),
        Size(768, 900),
        Size(720, 900),
        Size(420, 900),
      ]) {
        tester.view.physicalSize = viewport;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: KpiCardGrid(
                  cards: cards,
                  postpaidRevenue: postpaidData,
                  trailingRow2Cards: const [
                    FeeRevenueCard(data: merchantFeeData),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PostpaidRevenueKpiCard), findsOneWidget);
        expect(find.byType(FeeRevenueCard), findsOneWidget);
        expect(find.text('Tổng lượt'), findsOneWidget);
        expect(find.text('Nạp tiền'), findsOneWidget);
        expect(find.text('Rút tiền'), findsOneWidget);
        expect(find.text('Thanh toán QR thành công'), findsOneWidget);
        expect(find.textContaining('lượt quét QR'), findsNothing);
        expect(find.text('COUNT(id)'), findsNothing);
        expect(find.text('TOPUP'), findsNothing);
        expect(find.text('WITHDRAW'), findsNothing);
        expect(find.text('Doanh thu Ví trả sau'), findsOneWidget);
        expect(find.text('1.250.000 ₫'), findsOneWidget);
        expect(find.text('Thực thu'), findsOneWidget);
        expect(find.text('Doanh thu phí Merchant'), findsOneWidget);
        expect(find.text('108.530.248 ₫'), findsOneWidget);
        expect(find.text('Khấu trừ tự động'), findsOneWidget);
        expect(find.textContaining('DV:'), findsNothing);
        expect(find.textContaining('Trễ hạn:'), findsNothing);
        expect(find.textContaining('QR:'), findsNothing);
        expect(find.textContaining('Chuyển tiền:'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );

  test(
    'StatusDistributionData định dạng tỷ lệ thích ứng, gom nhóm REFUND và computeStatusBarSegmentWidths bảo đảm tối thiểu 4px',
    () {
      const topup = StatusDistributionData(
        typeKey: 'TOPUP',
        type: TransactionType.topup,
        title: '1. Nạp tiền',
        totalCount: 91689,
        successCount: 91683,
        pendingCount: 2,
        failedCount: 4,
      );
      expect(topup.formattedStatusRates, ['99.993%', '0.002%', '0.004%']);
      expect(topup.formattedSuccessRate, '99.993%');
      expect(topup.formattedPendingRate, '0.002%');
      expect(topup.formattedFailedRate, '0.004%');

      const withdraw = StatusDistributionData(
        typeKey: 'WITHDRAW',
        type: TransactionType.withdraw,
        title: '2. Rút tiền',
        totalCount: 91678,
        successCount: 91676,
        pendingCount: 1,
        failedCount: 1,
      );
      expect(withdraw.formattedStatusRates, ['99.998%', '0.001%', '0.001%']);

      const allSuccess = StatusDistributionData(
        typeKey: 'REFUND',
        title: '5. Hoàn tiền',
        totalCount: 7,
        successCount: 7,
        pendingCount: 0,
        failedCount: 0,
      );
      expect(allSuccess.formattedStatusRates, ['100%', '0%', '0%']);

      const empty = StatusDistributionData(
        typeKey: 'PAYMENT',
        type: TransactionType.payment,
        title: '4. Thanh toán QR',
        totalCount: 0,
        successCount: 0,
        pendingCount: 0,
        failedCount: 0,
      );
      expect(empty.formattedStatusRates, ['0%', '0%', '0%']);

      final widths = computeStatusBarSegmentWidths(400.0, [91683, 2, 4]);
      expect(widths[0], closeTo(392.0, 0.01));
      expect(widths[1], greaterThanOrEqualTo(4.0));
      expect(widths[2], greaterThanOrEqualTo(4.0));
      expect(widths[0] + widths[1] + widths[2], closeTo(400.0, 0.01));

      final refundTx = TransactionModel(
        id: 'TX-REFUND-1',
        type: TransactionType.transfer,
        rawTransactionType: 'REFUND',
        status: TransactionStatus.success,
        amount: 100000,
        fee: 0,
        senderName: 'Merchant',
        senderPhone: '0900000001',
        receiverName: 'User',
        receiverPhone: '0900000002',
        paymentMethod: 'Hoàn tiền',
        description: '',
        createdAt: DateTime.now(),
      );
      final computed = DashboardMetrics.computeStatusDistribution([refundTx]);
      expect(computed.length, 5);
      expect(computed.last.effectiveTypeKey, 'REFUND');
      expect(computed.last.title, '5. Hoàn tiền');
      expect(computed.last.totalCount, 1);
      expect(computed.last.successCount, 1);
    },
  );

  testWidgets(
    'TxStatusDistributionCard và DashboardScreen hiển thị đủ 5 loại, chỉ số đếm trực tiếp, thanh tối thiểu 4px, tooltip gộp và không overflow',
    (WidgetTester tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1.0;

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/reports/overview')) {
          return http.Response(
            jsonEncode({'data': {'overview': {'revenue': 0}}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/dashboard/overview')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': '2026-11-01',
                  'end_date': '2026-11-29',
                  'group_by': 'day',
                },
                'kpis': {
                  'total_transactions': 260732,
                  'total_topup': 50000000,
                  'total_withdraw': 20000000,
                  'net_cashflow': 30000000,
                  'total_qr_payment': 15000000,
                },
                'status_distribution': [
                  {
                    'type': 'TOPUP',
                    'total_count': 91689,
                    'completed_count': 91683,
                    'pending_count': 2,
                    'failed_count': 4,
                  },
                  {
                    'type': 'WITHDRAW',
                    'total_count': 91678,
                    'completed_count': 91676,
                    'pending_count': 1,
                    'failed_count': 1,
                  },
                  {
                    'type': 'TRANSFER',
                    'total_count': 45868,
                    'completed_count': 45865,
                    'pending_count': 1,
                    'failed_count': 2,
                  },
                  {
                    'type': 'PAYMENT',
                    'total_count': 31490,
                    'completed_count': 31489,
                    'pending_count': 0,
                    'failed_count': 1,
                  },
                  {
                    'type': 'REFUND',
                    'total_count': 7,
                    'completed_count': 7,
                    'pending_count': 0,
                    'failed_count': 0,
                  },
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/dashboard/cashflow')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': '2026-11-01',
                  'end_date': '2026-11-29',
                  'group_by': 'day',
                },
                'buckets': [
                  {
                    'bucket_key': '2026-11-01',
                    'label': '01/11',
                    'topup': 50000000,
                    'withdraw': 20000000,
                    'qr_payment': 15000000,
                    'net_flow': 30000000,
                  },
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
              'period': {
                'start_date': '2026-11-01',
                'end_date': '2026-11-29',
                'group_by': 'day',
              },
              'total_count': 260732,
              'buckets': [
                {'bucket_key': '2026-11-01', 'label': '01/11', 'count': 260732},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final dashService = DashboardApiService(
        client: mockClient,
        token: 'test_token',
        cache: AdminReadCache(),
      );
      final reportService = ReportApiService(
        client: mockClient,
        token: 'test_token',
        cache: AdminReadCache(),
      );

      for (final theme in [ThemeData.light(), ThemeData.dark()]) {
        for (final viewport in const [
          Size(1440, 1200),
          Size(1024, 900),
        ]) {
          tester.view.physicalSize = viewport;
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: DashboardScreen(
                  dashboardApiService: dashService,
                  reportApiService: reportService,
                  isActive: false,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.textContaining('5. Hoàn tiền'), findsOneWidget);
          expect(
            find.textContaining(
              'lượt giao dịch (Bao gồm Nạp, Rút, Chuyển tiền, Thanh toán, Hoàn tiền)',
            ),
            findsOneWidget,
          );
          expect(find.text('100.0% Thành công'), findsNothing);
          expect(find.text('99.993% Thành công'), findsNWidgets(2));
          expect(find.text('99.998% Thành công'), findsOneWidget);
          expect(find.text('99.997% Thành công'), findsOneWidget);
          expect(find.text('100% Thành công'), findsOneWidget);

          expect(find.text('Thành công: 91.683'), findsOneWidget);
          expect(find.text('Đang xử lý: 2'), findsOneWidget);
          expect(find.text('Thất bại: 4'), findsOneWidget);
          expect(find.text('Thành công: 7'), findsOneWidget);

          final pendingBarSize = tester.getSize(
            find.byKey(const ValueKey('status-bar-TOPUP-pending')),
          );
          final failedBarSize = tester.getSize(
            find.byKey(const ValueKey('status-bar-TOPUP-failed')),
          );
          expect(pendingBarSize.width, greaterThanOrEqualTo(4.0));
          expect(failedBarSize.width, greaterThanOrEqualTo(4.0));

          final tooltip = tester.widget<Tooltip>(
            find.byKey(const ValueKey('status-bar-tooltip-TOPUP')),
          );
          expect(
            tooltip.message,
            'Thành công: 91.683 (99.993%)\n'
            'Đang xử lý: 2 (0.002%)\n'
            'Thất bại: 4 (0.004%)',
          );
        }

        // Kiểm tra riêng TxStatusDistributionCard ở màn hình hẹp 420x900 (Light/Dark) không overflow
        tester.view.physicalSize = const Size(420, 900);
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: TxStatusDistributionCard(
                  distributions: const [
                    StatusDistributionData(
                      typeKey: 'TOPUP',
                      type: TransactionType.topup,
                      title: '1. Nạp tiền',
                      totalCount: 91689,
                      successCount: 91683,
                      pendingCount: 2,
                      failedCount: 4,
                    ),
                    StatusDistributionData(
                      typeKey: 'WITHDRAW',
                      type: TransactionType.withdraw,
                      title: '2. Rút tiền',
                      totalCount: 91678,
                      successCount: 91676,
                      pendingCount: 1,
                      failedCount: 1,
                    ),
                    StatusDistributionData(
                      typeKey: 'TRANSFER',
                      type: TransactionType.transfer,
                      title: '3. Chuyển tiền',
                      totalCount: 45868,
                      successCount: 45865,
                      pendingCount: 1,
                      failedCount: 2,
                    ),
                    StatusDistributionData(
                      typeKey: 'PAYMENT',
                      type: TransactionType.payment,
                      title: '4. Thanh toán QR',
                      totalCount: 31490,
                      successCount: 31489,
                      pendingCount: 0,
                      failedCount: 1,
                    ),
                    StatusDistributionData(
                      typeKey: 'REFUND',
                      title: '5. Hoàn tiền',
                      totalCount: 7,
                      successCount: 7,
                      pendingCount: 0,
                      failedCount: 0,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Thành công: 91.683'), findsOneWidget);
        expect(find.text('Đang xử lý: 2'), findsOneWidget);
        expect(find.text('Thất bại: 4'), findsOneWidget);
      }

      // Kịch bản kỳ trống 0 GD
      tester.view.physicalSize = const Size(1440, 1200);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TxStatusDistributionCard(
              distributions: DashboardMetrics.computeStatusDistribution(const []),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('0% Thành công'), findsNWidgets(5));
      expect(find.textContaining('(0 GD)'), findsNWidgets(5));
      expect(find.text('Thành công: 0'), findsNWidgets(5));
      expect(find.text('Đang xử lý: 0'), findsNWidgets(5));
      expect(find.text('Thất bại: 0'), findsNWidgets(5));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Quy ước màu M1, cỡ chữ số đồng nhất KpiValueText và chân thẻ tối giản cho cả 7 thẻ KPI (thặng dư, thâm hụt, kỳ trống, Light/Dark Mode)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final surplusCards = DashboardMetrics.buildKpiCardsFromTotals(
        totalTransactions: 260732,
        totalTopup: 48159850000,
        totalWithdraw: 14728920249,
        netCashflow: 33430929751,
        totalQrPayment: 10934210000,
        qrSuccessCount: 31489,
      );
      const postpaidData = PostpaidRevenueData(
        totalRevenue: 215330,
        serviceFeeRevenue: 60000,
        lateFeeRevenue: 155330,
        feeTxCount: 23,
      );
      const merchantFeeData = MerchantFeeRevenueData(
        totalRevenue: 108530248,
        paymentFeeRevenue: 108528248,
        transferFeeRevenue: 2000,
        feeTxCount: 31491,
      );

      for (final isDark in const [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: isDark ? ThemeData.dark() : ThemeData.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: KpiCardGrid(
                  cards: surplusCards,
                  postpaidRevenue: postpaidData,
                  trailingRow2Cards: const [
                    FeeRevenueCard(data: merchantFeeData),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final expectedPrimary =
            isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
        final values = tester
            .widgetList<KpiValueText>(find.byType(KpiValueText))
            .toList();
        expect(values.length, 7);
        for (final v in values) {
          expect(v.color, expectedPrimary);
        }

        expect(find.text('260.732'), findsOneWidget);
        expect(find.text('48.159.850.000 ₫'), findsOneWidget);
        expect(find.text('14.728.920.249 ₫'), findsOneWidget);
        expect(find.text('+33.430.929.751 ₫'), findsOneWidget);
        expect(find.text('10.934.210.000 ₫'), findsOneWidget);
        expect(find.text('215.330 ₫'), findsOneWidget);
        expect(find.text('108.530.248 ₫'), findsOneWidget);

        // Chân 3 thẻ Hàng 2 tối giản chỉ còn đúng 1 pill mỗi thẻ
        expect(find.text('Thanh toán QR thành công'), findsOneWidget);
        expect(find.text('Thực thu'), findsOneWidget);
        expect(find.text('Khấu trừ tự động'), findsOneWidget);
        expect(find.textContaining('lượt quét QR'), findsNothing);
        expect(find.textContaining('Thực thu ('), findsNothing);
        expect(find.textContaining('DV:'), findsNothing);
        expect(find.textContaining('Trễ hạn:'), findsNothing);
        expect(find.textContaining('QR:'), findsNothing);
        expect(find.textContaining('Chuyển tiền:'), findsNothing);
      }

      // Thâm hụt dòng tiền ròng (< 0) và kỳ phí bằng 0: chỉ thẻ Dòng tiền ròng chuyển đỏ, 2 thẻ doanh thu 0 ₫ vẫn tối giản
      final deficitCards = DashboardMetrics.buildKpiCardsFromTotals(
        totalTransactions: 100,
        totalTopup: 10000000,
        totalWithdraw: 15000000,
        netCashflow: -5000000,
        totalQrPayment: 0,
        qrSuccessCount: 0,
      );
      const zeroPostpaid = PostpaidRevenueData(
        totalRevenue: 0,
        serviceFeeRevenue: 0,
        lateFeeRevenue: 0,
        feeTxCount: 0,
      );
      const zeroMerchantFee = MerchantFeeRevenueData(
        totalRevenue: 0,
        paymentFeeRevenue: 0,
        transferFeeRevenue: 0,
        feeTxCount: 0,
      );

      for (final isDark in const [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: isDark ? ThemeData.dark() : ThemeData.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: KpiCardGrid(
                  cards: deficitCards,
                  postpaidRevenue: zeroPostpaid,
                  trailingRow2Cards: const [
                    FeeRevenueCard(data: zeroMerchantFee),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final expectedPrimary =
            isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
        final expectedDanger =
            isDark ? const Color(0xFFF87171) : AppColors.dangerText;
        final values = tester
            .widgetList<KpiValueText>(find.byType(KpiValueText))
            .toList();
        expect(values.length, 7);
        for (int i = 0; i < values.length; i++) {
          expect(values[i].color, i == 3 ? expectedDanger : expectedPrimary);
        }
        expect(values[3].text, '-5.000.000');
        expect(find.text('-5.000.000 ₫'), findsOneWidget);
        expect(find.text('Thâm hụt'), findsOneWidget);
        expect(find.text('Thanh toán QR thành công'), findsOneWidget);
        expect(find.text('Thực thu'), findsOneWidget);
        expect(find.text('Khấu trừ tự động'), findsOneWidget);
        expect(
          find.textContaining('Phí đã khấu trừ từ thanh toán'),
          findsNothing,
        );
      }
    },
  );

  testWidgets(
    'TxStatsChart hiện tooltip khi rê chuột trên toàn bộ vùng cột (kể cả khoảng trống phía trên cột nhỏ) và ẩn khi rời khỏi biểu đồ',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 30 ngày: ngày 01/11..10/11 có dữ liệu lớn, ngày 11/11..30/11 có dữ liệu bằng 0 (cột 4px)
      final points = List<ChartPointData>.generate(30, (idx) {
        final day = (idx + 1).toString().padLeft(2, '0');
        final hasFlow = idx < 10;
        return ChartPointData(
          timeLabel: '$day/11',
          topupAmount: hasFlow ? 5000000 : 0,
          withdrawAmount: hasFlow ? 1200000 : 0,
          qrPaymentAmount: hasFlow ? 800000 : 0,
          netAmount: hasFlow ? 3800000 : 0,
          isCurrent: idx == 29,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: TxStatsChart(points: points),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final hoverLayer = find.byKey(const ValueKey('tx-stats-chart-hover-layer'));
      expect(hoverLayer, findsOneWidget);
      expect(find.byKey(const ValueKey('tx-stats-chart-tooltip')), findsNothing);

      final rect = tester.getRect(hoverLayer);
      final stepWidth = rect.width / 30;

      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(gesture.removePointer);
      await gesture.addPointer(location: Offset.zero);
      await tester.pump();

      // Rê chuột vào vùng trống phía trên cột ngày 01/11 (top + 20px)
      await gesture.moveTo(Offset(rect.left + stepWidth * 0.5, rect.top + 20));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tx-stats-chart-tooltip')), findsOneWidget);
      expect(find.text('Chi tiết 01/11'), findsOneWidget);
      expect(find.text('5.000.000 ₫'), findsOneWidget);
      expect(find.text('+3.800.000 ₫'), findsOneWidget);

      // Rê ngang sang ngày 20/11 (cột chỉ cao 4px, rê ở khoảng trống phía trên)
      await gesture.moveTo(Offset(rect.left + stepWidth * 19.5, rect.top + 20));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tx-stats-chart-tooltip')), findsOneWidget);
      expect(find.text('Chi tiết 20/11'), findsOneWidget);

      // Rê sang ngày cuối 30/11 (tooltip tự lật sang bên trái, không tràn khung)
      await gesture.moveTo(Offset(rect.left + stepWidth * 29.5, rect.top + 20));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tx-stats-chart-tooltip')), findsOneWidget);
      expect(find.text('Chi tiết 30/11'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Rời chuột ra ngoài biểu đồ -> ẩn tooltip
      await gesture.moveTo(Offset(rect.left - 10, rect.top - 10));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tx-stats-chart-tooltip')), findsNothing);
    },
  );

  test(
    'DashboardApiService: truyền group_by, tách AdminReadCache theo group_by và map bucket_key/start_date/end_date',
    () async {
      final requestedUris = <Uri>[];
      final mockClient = MockClient((request) async {
        requestedUris.add(request.url);
        final groupBy = request.url.queryParameters['group_by'] ?? 'week';
        if (request.url.path.endsWith('/cashflow')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': '2025-04-01',
                  'end_date': '2025-06-30',
                  'timezone': 'Asia/Ho_Chi_Minh',
                  'group_by': groupBy,
                },
                'buckets': [
                  {
                    'bucket_key': groupBy == 'month' ? '2025-04' : '2025-Q2',
                    'label': groupBy == 'month' ? 'T4/2025' : 'Q2/2025',
                    'start_date': '2025-04-01',
                    'end_date':
                        groupBy == 'month' ? '2025-04-30' : '2025-06-30',
                    'topup': 1000000,
                    'withdraw': 400000,
                    'qr_payment': 200000,
                    'net_flow': 600000,
                  },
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
              'period': {
                'start_date': '2025-04-01',
                'end_date': '2025-06-30',
                'timezone': 'Asia/Ho_Chi_Minh',
                'group_by': groupBy,
              },
              'total_count': 42,
              'buckets': [
                {
                  'bucket_key': groupBy == 'month' ? '2025-04' : '2025-Q2',
                  'label': groupBy == 'month' ? 'T4/2025' : 'Q2/2025',
                  'start_date': '2025-04-01',
                  'end_date': groupBy == 'month' ? '2025-04-30' : '2025-06-30',
                  'count': 42,
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = DashboardApiService(
        client: mockClient,
        token: 'test_token',
        cache: AdminReadCache(),
      );

      final cfDefault = await service.getCashflow(
        startDate: '2025-04-01',
        endDate: '2025-06-30',
      );
      await service.getCashflow(
        startDate: '2025-04-01',
        endDate: '2025-06-30',
      ); // cache hit
      final cfMonth = await service.getCashflow(
        startDate: '2025-04-01',
        endDate: '2025-06-30',
        groupBy: 'month',
      );
      final volDefault = await service.getTransactionVolume(
        startDate: '2025-04-01',
        endDate: '2025-06-30',
      );
      final volMonth = await service.getTransactionVolume(
        startDate: '2025-04-01',
        endDate: '2025-06-30',
        groupBy: 'month',
      );

      expect(requestedUris.length, 4);
      expect(requestedUris[0].queryParameters.containsKey('group_by'), isFalse);
      expect(requestedUris[1].queryParameters['group_by'], 'month');
      expect(requestedUris[2].queryParameters.containsKey('group_by'), isFalse);
      expect(requestedUris[3].queryParameters['group_by'], 'month');

      expect(cfDefault.points.first.bucketKey, '2025-Q2');
      expect(cfDefault.points.first.startDate, DateTime(2025, 4, 1));
      expect(cfDefault.points.first.endDate, DateTime(2025, 6, 30));
      expect(cfMonth.points.first.bucketKey, '2025-04');
      expect(cfMonth.points.first.endDate, DateTime(2025, 4, 30));
      expect(volDefault.points.first.bucketKey, '2025-Q2');
      expect(volMonth.points.first.bucketKey, '2025-04');
      expect(volMonth.points.first.startDate, DateTime(2025, 4, 1));
      expect(volMonth.points.first.endDate, DateTime(2025, 4, 30));
    },
  );

  testWidgets(
    'DashboardScreen: Toàn thời gian hiển thị theo quý, rê chuột xem chi tiết và bấm quý trên cả 2 biểu đồ để drill-down 3 tháng đồng bộ toàn Dashboard, giữ auto-sync 30s và quay lại 1 chạm',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final overviewQueries = <Map<String, String>>[];
      final cashflowQueries = <Map<String, String>>[];
      final volumeQueries = <Map<String, String>>[];

      List<Map<String, dynamic>> buildQuarterBuckets(String endDateStr) {
        final endDt = DateTime.parse(endDateStr);
        final endQuarter = ((endDt.month - 1) ~/ 3) + 1;
        final buckets = <Map<String, dynamic>>[];
        for (int y = 2022; y <= endDt.year; y++) {
          final maxQ = y == endDt.year ? endQuarter : 4;
          for (int q = 1; q <= maxQ; q++) {
            final startM = (q - 1) * 3 + 1;
            final endM = q * 3;
            final qStart = '$y-${startM.toString().padLeft(2, '0')}-01';
            final lastDay = DateTime(y, endM + 1, 0).day;
            final rawQEnd =
                '$y-${endM.toString().padLeft(2, '0')}-${lastDay.toString().padLeft(2, '0')}';
            final qEnd =
                rawQEnd.compareTo(endDateStr) > 0 ? endDateStr : rawQEnd;
            final isQ2_2025 = y == 2025 && q == 2;
            buckets.add({
              'bucket_key': '$y-Q$q',
              'label': 'Q$q/$y',
              'start_date': qStart,
              'end_date': qEnd,
              'topup': isQ2_2025 ? 12000000 : 3000000,
              'withdraw': isQ2_2025 ? 4000000 : 1000000,
              'qr_payment': isQ2_2025 ? 2500000 : 500000,
              'net_flow': isQ2_2025 ? 8000000 : 2000000,
              'count': isQ2_2025 ? 1245800 : 250000,
            });
          }
        }
        return buckets;
      }

      List<Map<String, dynamic>> buildMonthBuckets(
        String startDateStr,
        String endDateStr,
      ) {
        final startDt = DateTime.parse(startDateStr);
        final endDt = DateTime.parse(endDateStr);
        final buckets = <Map<String, dynamic>>[];
        int y = startDt.year;
        int m = startDt.month;
        while (y < endDt.year || (y == endDt.year && m <= endDt.month)) {
          final mm = m.toString().padLeft(2, '0');
          final lastDay = DateTime(y, m + 1, 0).day;
          final firstDayStr = '$y-$mm-01';
          final lastDayStr = '$y-$mm-${lastDay.toString().padLeft(2, '0')}';
          buckets.add({
            'bucket_key': '$y-$mm',
            'label': 'T$m/$y',
            'start_date': firstDayStr.compareTo(startDateStr) < 0
                ? startDateStr
                : firstDayStr,
            'end_date': lastDayStr.compareTo(endDateStr) > 0
                ? endDateStr
                : lastDayStr,
            'topup': 4000000,
            'withdraw': 1000000,
            'qr_payment': 800000,
            'net_flow': 3000000,
            'count': 415000,
          });
          m++;
          if (m > 12) {
            m = 1;
            y++;
          }
        }
        return buckets;
      }

      final mockClient = MockClient((request) async {
        final qp = request.url.queryParameters;
        final start = qp['start_date'] ?? '2026-12-01';
        final end = qp['end_date'] ?? '2026-12-07';
        final reqGroupBy = qp['group_by'];
        final totalDays =
            DateTime.parse(end).difference(DateTime.parse(start)).inDays + 1;
        final effectiveGroupBy =
            reqGroupBy ?? (totalDays > 366 ? 'quarter' : 'day');

        if (request.url.path.endsWith('/overview')) {
          overviewQueries.add(qp);
          final isQ2 = start == '2025-04-01' && end == '2025-06-30';
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': start,
                  'end_date': end,
                  'timezone': 'Asia/Ho_Chi_Minh',
                  'group_by': effectiveGroupBy,
                },
                'kpis': {
                  'total_transactions': isQ2 ? 1245800 : 5000000,
                  'total_topup': isQ2 ? 12000000 : 80000000,
                  'total_withdraw': isQ2 ? 4000000 : 20000000,
                  'net_cashflow': isQ2 ? 8000000 : 60000000,
                  'total_qr_payment': isQ2 ? 2500000 : 15000000,
                },
                'postpaid_revenue': {
                  'total_revenue': 0,
                  'service_fee_revenue': 0,
                  'late_fee_revenue': 0,
                  'fee_tx_count': 0,
                },
                'merchant_fee_revenue': {
                  'total_revenue': 0,
                  'payment_fee_revenue': 0,
                  'transfer_fee_revenue': 0,
                  'fee_tx_count': 0,
                },
                'status_distribution': const [],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        final buckets = effectiveGroupBy == 'quarter'
            ? buildQuarterBuckets(end)
            : (effectiveGroupBy == 'month'
                  ? buildMonthBuckets(start, end)
                  : [
                      {
                        'bucket_key': start,
                        'label': '01/12',
                        'start_date': start,
                        'end_date': start,
                        'topup': 1000000,
                        'withdraw': 200000,
                        'qr_payment': 100000,
                        'net_flow': 800000,
                        'count': 50,
                      },
                    ]);

        if (request.url.path.endsWith('/cashflow')) {
          cashflowQueries.add(qp);
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'period': {
                  'start_date': start,
                  'end_date': end,
                  'timezone': 'Asia/Ho_Chi_Minh',
                  'group_by': effectiveGroupBy,
                },
                'buckets': buckets,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        volumeQueries.add(qp);
        final totalCount = buckets.fold<int>(
          0,
          (sum, b) => sum + (b['count'] as int),
        );
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'period': {
                'start_date': start,
                'end_date': end,
                'timezone': 'Asia/Ho_Chi_Minh',
                'group_by': effectiveGroupBy,
              },
              'total_count': totalCount,
              'buckets': buckets,
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final apiService = DashboardApiService(
        client: mockClient,
        token: 'test_token',
        cache: AdminReadCache(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardScreen(dashboardApiService: apiService),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Mở AppDateRangePicker chọn Toàn thời gian -> Áp dụng
      await tester.tap(find.byIcon(Icons.calendar_today_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toàn thời gian'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(cashflowQueries.last['start_date'], '2022-01-01');
      expect(find.text('Q2/25'), findsNWidgets(2));
      expect(
        find.byKey(const ValueKey('btn-dashboard-return-quarterly')),
        findsNothing,
      );

      // 2. Rê chuột vào Q2/2025 (index 13 trong 20 quý) trên Biểu đồ 1 -> xem tooltip chi tiết & gợi ý bấm
      final statsLayer = find.byKey(const ValueKey('tx-stats-chart-hover-layer'));
      final statsRect = tester.getRect(statsLayer);
      final quarterCount = buildQuarterBuckets(
        cashflowQueries.last['end_date']!,
      ).length;
      final q2CenterX = statsRect.left + (statsRect.width / quarterCount) * 13.5;
      final q2Offset = Offset(q2CenterX, statsRect.top + 80);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await tester.pump();

      await mouse.moveTo(q2Offset);
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết Quý 2/2025'), findsOneWidget);
      expect(find.text('01/04/2025 – 30/06/2025'), findsOneWidget);
      expect(find.text('12.000.000 ₫'), findsOneWidget);
      expect(find.text('Bấm để xem chi tiết 3 tháng'), findsOneWidget);

      // 3. Bấm vào Q2/2025 trên Biểu đồ 1 -> cập nhật toàn bộ Dashboard + 3 tháng + nút Quay lại Toàn thời gian
      await tester.tapAt(q2Offset);
      await tester.pumpAndSettle();

      expect(overviewQueries.last['start_date'], '2025-04-01');
      expect(overviewQueries.last['end_date'], '2025-06-30');
      expect(cashflowQueries.last['start_date'], '2025-04-01');
      expect(cashflowQueries.last['end_date'], '2025-06-30');
      expect(cashflowQueries.last['group_by'], 'month');
      expect(volumeQueries.last['start_date'], '2025-04-01');
      expect(volumeQueries.last['end_date'], '2025-06-30');
      expect(volumeQueries.last['group_by'], 'month');

      // Cập nhật cả AppDateRangePicker và Khoảng thời gian đã chọn
      expect(find.text('01/04/2025 – 30/06/2025'), findsOneWidget);
      expect(
        find.textContaining('01/04/2025 – 30/06/2025', findRichText: true),
        findsWidgets,
      );
      expect(find.text('T4/2025'), findsNWidgets(2));
      expect(find.text('T5/2025'), findsNWidgets(2));
      expect(find.text('T6/2025'), findsNWidgets(2));
      expect(find.text('Quay lại Toàn thời gian'), findsOneWidget);

      // 4. Chu kỳ auto-sync 30 giây vẫn giữ nguyên khoảng Q2/2025 và group_by=month
      final cfCountBeforeSync = cashflowQueries.length;
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(cashflowQueries.length, greaterThan(cfCountBeforeSync));
      expect(cashflowQueries.last['start_date'], '2025-04-01');
      expect(cashflowQueries.last['end_date'], '2025-06-30');
      expect(cashflowQueries.last['group_by'], 'month');
      expect(volumeQueries.last['group_by'], 'month');

      // 5. Bấm Quay lại Toàn thời gian -> khôi phục chế độ quý & xóa group_by override
      apiService.cache.invalidatePrefix('dashboard:');
      await tester.tap(
        find.byKey(const ValueKey('btn-dashboard-return-quarterly')),
      );
      await tester.pumpAndSettle();
      expect(cashflowQueries.last['start_date'], '2022-01-01');
      expect(cashflowQueries.last.containsKey('group_by'), isFalse);
      expect(find.text('Q2/25'), findsNWidgets(2));
      expect(
        find.byKey(const ValueKey('btn-dashboard-return-quarterly')),
        findsNothing,
      );

      // 6. Rê chuột và bấm vào Q2/2025 trên Biểu đồ 2 (Số lượng giao dịch) -> tooltip nổi có phân cách hàng nghìn & drill-down tương tự
      final volLayer = find.byKey(const ValueKey('tx-volume-chart-hover-layer'));
      await tester.ensureVisible(volLayer);
      await tester.pumpAndSettle();
      final volRect = tester.getRect(volLayer);
      final volQ2Offset = Offset(
        volRect.left + (volRect.width / quarterCount) * 13.5,
        volRect.top + 60,
      );

      await mouse.moveTo(volQ2Offset);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tx-volume-chart-tooltip')), findsOneWidget);
      expect(find.text('Chi tiết Quý 2/2025'), findsOneWidget);
      expect(find.text('1.245.800 lượt'), findsOneWidget);
      expect(find.text('Bấm để xem chi tiết 3 tháng'), findsOneWidget);

      await tester.tapAt(volQ2Offset);
      await tester.pumpAndSettle();
      expect(cashflowQueries.last['start_date'], '2025-04-01');
      expect(cashflowQueries.last['end_date'], '2025-06-30');
      expect(cashflowQueries.last['group_by'], 'month');
      expect(find.text('Quay lại Toàn thời gian'), findsOneWidget);

      // 7. Chủ động chọn khoảng ngày mới trên AppDateRangePicker -> xóa trạng thái drill-down & không gửi group_by=month
      await tester.ensureVisible(find.byIcon(Icons.calendar_today_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.calendar_today_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('7 ngày qua'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(cashflowQueries.last.containsKey('group_by'), isFalse);
      expect(
        find.byKey(const ValueKey('btn-dashboard-return-quarterly')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TxStatsChart & TxVolumeChartCard hiển thị 20 quý, nút quay lại và trường hợp 1 tháng duy nhất không overflow ở 1024/1366/1600px Light & Dark Mode',
    (WidgetTester tester) async {
      final twentyQuartersFlow = List<ChartPointData>.generate(20, (i) {
        final year = 2022 + (i ~/ 4);
        final q = (i % 4) + 1;
        return ChartPointData(
          timeLabel: 'Q$q/$year',
          bucketKey: '$year-Q$q',
          startDate: DateTime(year, (q - 1) * 3 + 1, 1),
          endDate: DateTime(year, q * 3 + 1, 0),
          topupAmount: 5000000,
          withdrawAmount: 2000000,
          qrPaymentAmount: 1000000,
          netAmount: 3000000,
          isCurrent: i == 19,
        );
      });
      final twentyQuartersVol = List<VolumePointData>.generate(20, (i) {
        final year = 2022 + (i ~/ 4);
        final q = (i % 4) + 1;
        return VolumePointData(
          timeLabel: 'Q$q/$year',
          bucketKey: '$year-Q$q',
          startDate: DateTime(year, (q - 1) * 3 + 1, 1),
          endDate: DateTime(year, q * 3 + 1, 0),
          count: 150000 + i * 10000,
          isCurrent: i == 19,
        );
      });

      for (final width in const [1024.0, 1366.0, 1600.0]) {
        for (final isDark in const [false, true]) {
          tester.view.physicalSize = Size(width, 1000);
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              theme: isDark ? ThemeData.dark() : ThemeData.light(),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      TxStatsChart(
                        points: twentyQuartersFlow,
                        startDate: DateTime(2022, 1, 1),
                        endDate: DateTime(2026, 12, 7),
                        isQuarterMode: true,
                        onQuarterSelected: (_) {},
                        quarterReturnLabel: 'Quay lại Toàn thời gian',
                        onReturnToQuarterly: () {},
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: width >= 1050 ? (width - 60) / 2 : width - 40,
                        child: TxVolumeChartCard(
                          points: twentyQuartersVol,
                          totalCount: 4900000,
                          isQuarterMode: true,
                          onQuarterSelected: (_) {},
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Quý mới bắt đầu chỉ có 1 tháng duy nhất
                      TxStatsChart(
                        points: [twentyQuartersFlow.last],
                        startDate: DateTime(2026, 10, 1),
                        endDate: DateTime(2026, 10, 7),
                      ),
                      const SizedBox(height: 16),
                      TxVolumeChartCard(
                        points: [twentyQuartersVol.last],
                        totalCount: 340000,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow/exception at width=$width isDark=$isDark',
          );
        }
      }
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    },
  );
}
