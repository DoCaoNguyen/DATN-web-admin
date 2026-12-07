import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/theme/app_colors.dart';
import 'package:web_admin/core/utils/date_time_utils.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/transaction/presentation/transaction_list_screen.dart';
import 'package:web_admin/features/transaction/presentation/widgets/tx_data_table.dart';

void main() {
  testWidgets('TransactionListScreen: hiển thị Empty State khi API trả về 0 bản ghi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'status': 'success',
          'code': 200,
          'message': 'Danh sách giao dịch rỗng',
          'data': {
            'items': [],
            'pagination': {
              'page': 1,
              'limit': 20,
              'total': 0,
              'total_pages': 1,
            },
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final apiService = TransactionApiService(client: mockClient, token: 'test_token');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransactionListScreen(
            onOpenDetail: (_) {},
            apiService: apiService,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Không tìm thấy giao dịch nào phù hợp'), findsOneWidget);
    expect(find.text('0 giao dịch'), findsOneWidget);
  });

  testWidgets('TransactionListScreen: hiển thị Error State khi API gặp lỗi mạng/máy chủ', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var callCount = 0;
    final mockClient = MockClient((request) async {
      callCount++;
      if (callCount == 1) {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'code': 500,
            'message': 'Lỗi máy chủ nội bộ',
          }),
          500,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode({
          'status': 'success',
          'code': 200,
          'message': 'Thành công sau thử lại',
          'data': {
            'items': [],
            'pagination': {
              'page': 1,
              'limit': 20,
              'total': 0,
              'total_pages': 1,
            },
          },
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final apiService = TransactionApiService(client: mockClient, token: 'test_token');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransactionListScreen(
            onOpenDetail: (_) {},
            apiService: apiService,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Không thể tải dữ liệu giao dịch'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);

    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();

    expect(callCount, 2);
    expect(find.text('Không tìm thấy giao dịch nào phù hợp'), findsOneWidget);
  });

  testWidgets(
    'TransactionListScreen: cột Thời gian hiển thị dd/MM/yyyy HH:mm theo local time và không tràn layout',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final createdUtc = DateTime.utc(2026, 11, 11, 18, 15, 0);
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'message': 'Danh sách giao dịch',
            'data': {
              'items': [
                {
                  'id': 'TXN-LIST-001',
                  'transaction_type': 'TRANSFER',
                  'status': 'SUCCESS',
                  'amount': 250000,
                  'fee': 0,
                  'description': 'Kiểm thử cột thời gian',
                  'created_at': '2026-11-11T18:15:00Z',
                },
              ],
              'pagination': {
                'page': 1,
                'limit': 20,
                'total': 1,
                'total_pages': 1,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final apiService = TransactionApiService(
        client: mockClient,
        token: 'test_token',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionListScreen(
              onOpenDetail: (_) {},
              apiService: apiService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(formatDateTimeShort(createdUtc.toLocal())),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TransactionListScreen: truyền start_date/end_date mặc định, giữ khi qua trang 2 và reset page=1 khi đổi khoảng ngày',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final defaultRange = currentMonthRangeInVietnam();
      final capturedQueries = <Map<String, String>>[];

      final mockClient = MockClient((request) async {
        capturedQueries.add(request.url.queryParameters);
        final page = int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'items': [
                {
                  'id': 'TXN-PAGE-$page',
                  'transaction_type': 'TOPUP',
                  'status': 'SUCCESS',
                  'amount': 500000,
                  'fee': 0,
                  'description': 'Giao dịch trang $page',
                  'created_at': '2026-11-11T10:00:00Z',
                },
              ],
              'pagination': {
                'page': page,
                'limit': 20,
                'total': 40,
                'total_pages': 2,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final apiService = TransactionApiService(
        client: mockClient,
        token: 'test_token',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionListScreen(
              onOpenDetail: (_) {},
              apiService: apiService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Chip 'Tất cả' không còn số đếm cứng
      expect(find.text('Tất cả'), findsOneWidget);
      expect(find.textContaining('1.482.950'), findsNothing);

      // Lần gọi đầu tiên có start_date và end_date mặc định tháng hiện tại, page=1
      expect(capturedQueries.length, 1);
      expect(capturedQueries.first['page'], '1');
      expect(capturedQueries.first['start_date'], formatApiDate(defaultRange.start));
      expect(capturedQueries.first['end_date'], formatApiDate(defaultRange.end));

      // Chuyển sang trang 2 -> giữ nguyên start_date & end_date
      await tester.tap(find.text('Sau'));
      await tester.pumpAndSettle();

      expect(capturedQueries.length, 2);
      expect(capturedQueries[1]['page'], '2');
      expect(capturedQueries[1]['start_date'], formatApiDate(defaultRange.start));
      expect(capturedQueries[1]['end_date'], formatApiDate(defaultRange.end));

      // Mở Calendar chọn '7 ngày qua' và nhấn 'Áp dụng' -> page reset về 1
      await tester.tap(find.text('${formatDateOnly(defaultRange.start)} – ${formatDateOnly(defaultRange.end)}'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('7 ngày qua'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Áp dụng'));
      await tester.pumpAndSettle();

      expect(capturedQueries.length, 3);
      expect(capturedQueries[2]['page'], '1');
      expect(
        capturedQueries[2]['start_date'],
        formatApiDate(defaultRange.end.subtract(const Duration(days: 6))),
      );
      expect(capturedQueries[2]['end_date'], formatApiDate(defaultRange.end));
    },
  );

  testWidgets(
    'TransactionListScreen: hiển thị bộ lọc initiated_by (Tất cả / Người dùng / Admin can thiệp, không có Hệ thống) + anomaly và Đồng bộ UTC+7 động',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final capturedQueries = <Map<String, String>>[];
      final mockClient = MockClient((request) async {
        capturedQueries.add(request.url.queryParameters);
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'items': [],
              'pagination': {
                'page': 1,
                'limit': 20,
                'total': 0,
                'total_pages': 1,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final apiService = TransactionApiService(
        client: mockClient,
        token: 'test_token',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionListScreen(
              onOpenDetail: (_) {},
              apiService: apiService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Nhãn đồng bộ không còn chuỗi cứng 14:25:39
      expect(find.textContaining('14:25:39'), findsNothing);
      final syncLabelFinder = find.byKey(const ValueKey('tx_last_sync_label'));
      expect(syncLabelFinder, findsOneWidget);
      final syncText = tester.widget<Text>(syncLabelFinder).data ?? '';
      expect(syncText, contains('Đồng bộ:'));
      expect(syncText, contains('UTC+7'));

      // Dropdown initiated_by & anomaly luôn hiển thị ngay cả khi đang ở ALL
      final initiatedFinder = find.byKey(const ValueKey('tx_initiated_by_filter'));
      final anomalyFinder = find.byKey(const ValueKey('tx_anomaly_filter'));
      expect(initiatedFinder, findsOneWidget);
      expect(anomalyFinder, findsOneWidget);

      await tester.tap(initiatedFinder);
      await tester.pumpAndSettle();
      expect(find.text('Nguồn: Hệ thống'), findsNothing);
      expect(find.text('Nguồn: Người dùng'), findsWidgets);
      await tester.tap(find.text('Nguồn: Admin can thiệp').last);
      await tester.pumpAndSettle();

      expect(capturedQueries.last['initiated_by'], 'ADMIN');

      await tester.tap(anomalyFinder);
      await tester.pumpAndSettle();
      expect(find.text('Sai lệch số dư (BALANCE_MISMATCH)'), findsNothing);
      await tester.tap(find.text('Sai lệch số dư').last);
      await tester.pumpAndSettle();

      expect(capturedQueries.last['anomaly'], 'BALANCE_MISMATCH');
      expect(capturedQueries.last['page'], '1');
    },
  );

  testWidgets(
    'TransactionListScreen: cột Loại GD gắn tag Ví trả sau (PURCHASE/REPAY/REFUND), Ví nguồn hiện người mua thật kèm tooltip quỹ và GD FAILED hiển thị số tiền màu xám không dấu +/-',
    (tester) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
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
                  'id': 'TX-PP-PURCHASE',
                  'transaction_type': 'PAYMENT',
                  'status': 'SUCCESS',
                  'amount': 100000,
                  'fee': 0,
                  'merchant_fee': 600,
                  'net_amount': 99400,
                  'funding_source': 'POSTPAID',
                  'postpaid_action': 'PURCHASE',
                  'description': 'Mua hàng QR Ví trả sau',
                  'created_at': '2026-11-16T06:51:00.000Z',
                  'source_user': {
                    'id': '00000000-0000-7000-8000-000000000002',
                    'full_name': 'SYSTEM_POSTPAID_WALLET',
                    'phone': 'SYS_BNPL_1',
                  },
                  'postpaid_buyer': {
                    'id': 'u-dg',
                    'full_name': 'Dương Gian',
                    'phone': '0332330072',
                  },
                  'destination_user': {
                    'id': 'm-2',
                    'full_name': 'Merchant 0002',
                    'phone': '0800000001',
                  },
                },
                {
                  'id': 'TX-PP-REPAY',
                  'transaction_type': 'PAYMENT',
                  'status': 'SUCCESS',
                  'amount': 4000,
                  'fee': 10000,
                  'funding_source': 'POSTPAID',
                  'postpaid_action': 'REPAY_PRINCIPAL',
                  'description': 'Trả nợ Ví trả sau',
                  'created_at': '2026-11-16T13:02:00.000Z',
                  'source_user': {
                    'id': 'u-dg',
                    'full_name': 'Trần Minh Quân',
                    'phone': '0901112233',
                  },
                  'destination_user': {
                    'id': '00000000-0000-7000-8000-000000000002',
                    'full_name': 'SYSTEM_POSTPAID_WALLET',
                    'phone': 'SYS_BNPL_1',
                  },
                },
                {
                  'id': 'TX-PP-REFUND',
                  'transaction_type': 'REFUND',
                  'status': 'SUCCESS',
                  'amount': 12000,
                  'fee': 0,
                  'funding_source': 'POSTPAID',
                  'postpaid_action': 'REFUND',
                  'description': 'Hoàn tiền Ví trả sau',
                  'created_at': '2026-11-16T14:00:00.000Z',
                  'source_user': {
                    'id': 'm-2',
                    'full_name': 'Merchant 0002',
                    'phone': '0800000001',
                  },
                  'destination_user': {
                    'id': 'u-dg',
                    'full_name': 'Dương Gian',
                    'phone': '0332330072',
                  },
                },
                {
                  'id': 'TX-MAIN-PAY',
                  'transaction_type': 'PAYMENT',
                  'status': 'SUCCESS',
                  'amount': 15000,
                  'fee': 0,
                  'merchant_fee': 200,
                  'funding_source': 'MAIN_WALLET',
                  'postpaid_action': null,
                  'postpaid_buyer': null,
                  'description': 'Thanh toán QR Ví chính',
                  'created_at': '2026-11-16T11:23:00.000Z',
                  'source_user': {
                    'id': 'u-main',
                    'full_name': 'Lê Văn Bình',
                    'phone': '0912000999',
                  },
                  'destination_user': {
                    'id': 'm-2',
                    'full_name': 'Merchant 0002',
                    'phone': '0800000001',
                  },
                },
                {
                  'id': 'TX-TOPUP-FAIL',
                  'transaction_type': 'TOPUP',
                  'status': 'FAILED',
                  'amount': 500000,
                  'fee': 0,
                  'funding_source': 'BANK',
                  'description': 'Nạp tiền thất bại',
                  'created_at': '2026-11-16T09:00:00.000Z',
                  'source_user': {
                    'id': 'u-topup',
                    'full_name': 'Phan Văn Thống',
                    'phone': '0855313436',
                  },
                },
                {
                  'id': 'TX-PAY-FAIL',
                  'transaction_type': 'PAYMENT',
                  'status': 'FAILED',
                  'amount': 250000,
                  'fee': 0,
                  'funding_source': 'MAIN_WALLET',
                  'description': 'Thanh toán thất bại',
                  'created_at': '2026-11-16T08:00:00.000Z',
                  'source_user': {
                    'id': 'u-payfail',
                    'full_name': 'Nguyễn Thị Cúc',
                    'phone': '0933445566',
                  },
                  'destination_user': {
                    'id': 'm-2',
                    'full_name': 'Merchant 0002',
                    'phone': '0800000001',
                  },
                },
              ],
              'pagination': {
                'page': 1,
                'limit': 20,
                'total': 6,
                'total_pages': 1,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final apiService = TransactionApiService(
        client: mockClient,
        token: 'test_token',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionListScreen(
              onOpenDetail: (_) {},
              apiService: apiService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tag 'Ví trả sau' chỉ xuất hiện đúng 3 lần (PURCHASE, REPAY, REFUND) — Ví chính không có tag
      expect(find.text('Ví trả sau'), findsNWidgets(3));
      expect(find.text('Trả nợ'), findsOneWidget);
      expect(find.text('Hoàn tiền'), findsOneWidget);
      // 3 dòng PAYMENT trong bảng (PURCHASE, MAIN_PAY, PAY_FAIL) hiển thị 'Thanh toán QR'; chip lọc không còn '(PAYMENT)'
      expect(find.text('Thanh toán QR (PAYMENT)'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(TxDataTable),
          matching: find.text('Thanh toán QR'),
        ),
        findsNWidgets(3),
      );

      // 2. Cột Ví nguồn của PURCHASE hiển thị người mua thật (Dương Gian / 0332330072) kèm tooltip quỹ chi hộ
      expect(find.text('Dương Gian'), findsWidgets);
      expect(find.text('0332330072'), findsWidgets);
      final poolTooltipFinder = find.byWidgetPredicate(
        (w) =>
            w is Tooltip &&
            (w.message ?? '').contains('SYSTEM_POSTPAID_WALLET (SYS_BNPL_1)'),
      );
      expect(poolTooltipFinder, findsOneWidget);

      // 3. TOPUP FAILED và PAYMENT FAILED hiển thị số tiền không có dấu +/- và dùng màu xám trung tính
      final topupFailedTextFinder = find.text('500.000 ₫');
      final payFailedTextFinder = find.text('250.000 ₫');
      expect(topupFailedTextFinder, findsOneWidget);
      expect(payFailedTextFinder, findsOneWidget);
      expect(find.text('+500.000 ₫'), findsNothing);
      expect(find.text('-250.000 ₫'), findsNothing);

      final topupFailedText = tester.widget<Text>(topupFailedTextFinder);
      final payFailedText = tester.widget<Text>(payFailedTextFinder);
      expect(topupFailedText.style?.color, AppColors.textMuted);
      expect(payFailedText.style?.color, AppColors.textMuted);

      // Giao dịch SUCCESS vẫn giữ dấu '-'
      expect(find.text('-100.000 ₫'), findsOneWidget);
      expect(find.text('-15.000 ₫'), findsOneWidget);

      // Không có lỗi overflow hay exception nào
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'TransactionApiService: truyền sort_by/sort_dir, tách cache getTransactions và đồng bộ exportTransactions',
    () async {
      final requestedUris = <Uri>[];
      final mockClient = MockClient((request) async {
        requestedUris.add(request.url);
        if (request.url.path.endsWith('/export')) {
          return http.Response.bytes(
            [1, 2, 3, 4],
            200,
            headers: {
              'content-type':
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              'content-disposition': 'attachment; filename="tx-sorted.xlsx"',
            },
          );
        }
        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'items': [],
              'pagination': {
                'page': 1,
                'limit': 20,
                'total': 0,
                'total_pages': 1,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final apiService = TransactionApiService(
        client: mockClient,
        token: 'test_token',
      );

      await apiService.getTransactions(
        page: 1,
        limit: 20,
        sortBy: 'created_at',
        sortDir: 'desc',
      );
      await apiService.getTransactions(
        page: 1,
        limit: 20,
        sortBy: 'created_at',
        sortDir: 'desc',
      );
      await apiService.getTransactions(
        page: 1,
        limit: 20,
        sortBy: 'id',
        sortDir: 'asc',
      );
      final exportRes = await apiService.exportTransactions(
        status: 'SUCCESS',
        sortBy: 'id',
        sortDir: 'desc',
      );

      expect(requestedUris.length, 3);
      expect(requestedUris[0].queryParameters['sort_by'], 'created_at');
      expect(requestedUris[0].queryParameters['sort_dir'], 'desc');
      expect(requestedUris[1].queryParameters['sort_by'], 'id');
      expect(requestedUris[1].queryParameters['sort_dir'], 'asc');
      expect(requestedUris[2].path, endsWith('/export'));
      expect(requestedUris[2].queryParameters['status'], 'SUCCESS');
      expect(requestedUris[2].queryParameters['sort_by'], 'id');
      expect(requestedUris[2].queryParameters['sort_dir'], 'desc');
      expect(exportRes.fileName, 'tx-sorted.xlsx');
    },
  );

  testWidgets(
    'TransactionListScreen: đồng bộ sắp xếp giữa tiêu đề cột và toolbar, giữ thứ tự khi xuất Excel và reset về created_at DESC khi Đặt lại bộ lọc',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final listQueries = <Map<String, String>>[];
      final exportQueries = <Map<String, String>>[];

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/export')) {
          exportQueries.add(request.url.queryParameters);
          return http.Response.bytes(
            [0x50, 0x4B, 0x03, 0x04],
            200,
            headers: {
              'content-type':
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              'content-disposition': 'attachment; filename="giao-dich.xlsx"',
            },
          );
        }

        listQueries.add(request.url.queryParameters);
        final page =
            int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
        final isEmptyScenario =
            request.url.queryParameters['anomaly'] == 'BALANCE_MISMATCH';

        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'data': {
              'items': isEmptyScenario
                  ? []
                  : [
                      {
                        'id': '10000000000$page',
                        'transaction_type': 'TRANSFER',
                        'status': 'SUCCESS',
                        'amount': 250000,
                        'fee': 0,
                        'description': 'Giao dịch trang $page',
                        'created_at': '2026-11-11T10:00:00Z',
                      },
                    ],
              'pagination': {
                'page': page,
                'limit': 20,
                'total': isEmptyScenario ? 0 : 40,
                'total_pages': isEmptyScenario ? 1 : 2,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final apiService = TransactionApiService(
        client: mockClient,
        token: 'test_token',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionListScreen(
              onOpenDetail: (_) {},
              apiService: apiService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Mặc định: created_at DESC
      expect(listQueries.length, 1);
      expect(listQueries.last['sort_by'], 'created_at');
      expect(listQueries.last['sort_dir'], 'desc');
      expect(find.text('Sắp xếp: Thời gian'), findsOneWidget);
      expect(find.text('Giảm dần'), findsOneWidget);

      // Qua trang 2
      await tester.tap(find.text('Sau'));
      await tester.pumpAndSettle();
      expect(listQueries.last['page'], '2');

      // Nhấp tiêu đề cột MÃ GIAO DỊCH lần 1 -> id ASC + reset page=1 + đồng bộ toolbar
      await tester.tap(find.byKey(const ValueKey('table_sort_header_id')));
      await tester.pumpAndSettle();
      expect(listQueries.last['page'], '1');
      expect(listQueries.last['sort_by'], 'id');
      expect(listQueries.last['sort_dir'], 'asc');
      expect(find.text('Sắp xếp: Mã giao dịch'), findsOneWidget);
      expect(find.text('Tăng dần'), findsOneWidget);

      // Nhấp tiêu đề cột MÃ GIAO DỊCH lần 2 -> đảo sang id DESC + page=1
      await tester.tap(find.byKey(const ValueKey('table_sort_header_id')));
      await tester.pumpAndSettle();
      expect(listQueries.last['page'], '1');
      expect(listQueries.last['sort_by'], 'id');
      expect(listQueries.last['sort_dir'], 'desc');
      expect(find.text('Giảm dần'), findsOneWidget);

      // Xuất Excel -> truyền kèm sort_by=id&sort_dir=desc
      await tester.tap(find.text('Xuất file Excel'));
      await tester.pumpAndSettle();
      expect(exportQueries.length, 1);
      expect(exportQueries.last['sort_by'], 'id');
      expect(exportQueries.last['sort_dir'], 'desc');

      // Đảo chiều qua nút toolbar -> quay lại id ASC (cache hit từ lần tải trước)
      final countBeforeCacheHit = listQueries.length;
      await tester.tap(find.byKey(const ValueKey('tx_sort_dir_toggle')));
      await tester.pumpAndSettle();
      expect(listQueries.length, countBeforeCacheHit);
      expect(find.text('Sắp xếp: Mã giao dịch'), findsOneWidget);
      expect(find.text('Tăng dần'), findsOneWidget);

      // Đổi tiêu chí trên toolbar về Thời gian rồi đảo sang tăng dần -> tạo request mới created_at ASC
      await tester.tap(find.byKey(const ValueKey('tx_sort_by_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sắp xếp: Thời gian').last);
      await tester.pumpAndSettle();
      expect(find.text('Giảm dần'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('tx_sort_dir_toggle')));
      await tester.pumpAndSettle();
      expect(listQueries.last['page'], '1');
      expect(listQueries.last['sort_by'], 'created_at');
      expect(listQueries.last['sort_dir'], 'asc');
      expect(find.text('Tăng dần'), findsOneWidget);

      // Kích hoạt Empty State rồi bấm Đặt lại bộ lọc -> reset về created_at DESC
      await tester.tap(find.byKey(const ValueKey('tx_anomaly_filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sai lệch số dư').last);
      await tester.pumpAndSettle();
      expect(find.text('Đặt lại bộ lọc'), findsOneWidget);

      apiService.cache.invalidatePrefix('transaction:');
      await tester.tap(find.text('Đặt lại bộ lọc'));
      await tester.pumpAndSettle();
      expect(listQueries.last['page'], '1');
      expect(listQueries.last['sort_by'], 'created_at');
      expect(listQueries.last['sort_dir'], 'desc');
      expect(listQueries.last.containsKey('anomaly'), isFalse);
      expect(find.text('Sắp xếp: Thời gian'), findsOneWidget);
      expect(find.text('Giảm dần'), findsOneWidget);

      // Kiểm tra responsive width 1024px không bị overflow
      tester.view.physicalSize = const Size(1024, 900);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}

