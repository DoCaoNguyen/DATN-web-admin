import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/network/api_constants.dart';
import 'package:web_admin/core/network/authenticated_http_client.dart';
import 'package:web_admin/features/auth/data/auth_api_service.dart';
import 'package:web_admin/features/auth/data/auth_storage_service.dart';
import 'package:web_admin/features/auth/models/admin_session_model.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/transaction/models/transaction_model.dart';
import 'package:web_admin/features/transaction/presentation/transaction_detail_screen.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  test(
    'TransactionApiService.downloadReceiptPdf dùng AuthenticatedHttpClient (silent refresh 401 + Accept application/pdf)',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = AuthStorageService(prefs: prefs);
      await storage.saveSession(
        const AdminSessionModel(
          accessToken: 'expired-token',
          refreshToken: 'refresh-tok',
          adminInfo: AdminInfo(
            userId: '1',
            email: 'admin@ewallet.vn',
            role: 'ADMIN',
          ),
        ),
      );

      int pdfCalls = 0;
      final capturedRequests = <http.Request>[];
      final refreshPath = Uri.parse(ApiConstants.adminRefreshToken).path;
      final mockInnerClient = MockClient((request) async {
        if (request.url.path == refreshPath) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'token': {
                  'access_token': 'fresh-token',
                  'refresh_token': 'refresh-tok-2',
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/receipt.pdf')) {
          pdfCalls++;
          capturedRequests.add(request);
          if (pdfCalls == 1) {
            return http.Response('Unauthorized', 401);
          }
          return http.Response.bytes(
            '%PDF-1.4\n%receipt'.codeUnits,
            200,
            headers: {
              'content-type': 'application/pdf',
              'content-disposition':
                  'attachment; filename="bien-nhan-TX-PDF-1.pdf"',
            },
          );
        }
        return http.Response('Not Found', 404);
      });

      final authClient = AuthenticatedHttpClient(
        innerClient: mockInnerClient,
        storageService: storage,
        authApiService: AuthApiService(client: mockInnerClient),
        onSessionExpired: () async {},
      );

      final api = TransactionApiService(
        client: authClient,
        cache: AdminReadCache(),
      );

      final result = await api.downloadReceiptPdf('TX-PDF-1');
      expect(pdfCalls, 2);
      expect(capturedRequests[0].headers['ngrok-skip-browser-warning'], 'true');
      expect(
        capturedRequests[0].headers['Accept'] ??
            capturedRequests[0].headers['accept'],
        'application/pdf',
      );
      expect(
        capturedRequests[1].headers['Authorization'] ??
            capturedRequests[1].headers['authorization'],
        'Bearer fresh-token',
      );
      expect(result.fileName, 'bien-nhan-TX-PDF-1.pdf');
      expect(String.fromCharCodes(result.bytes.take(5)), '%PDF-');
    },
  );

  testWidgets(
    'TransactionDetailScreen mở Preview Biên nhận và nhấn Save as PDF tải file PDF',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int downloadCalls = 0;
      List<int>? downloadedBytes;
      String? downloadedName;

      final api = TransactionApiService(
        cache: AdminReadCache(),
        token: 'adm-token',
        client: MockClient((request) async {
          if (request.url.path.endsWith('/api/v2/admin/transactions/TX-PAY-1/receipt.pdf')) {
            downloadCalls++;
            if (downloadCalls == 1) {
              return http.Response(
                jsonEncode({'status': 'error', 'message': 'Lỗi tạo PDF tạm thời'}),
                500,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }
            return http.Response.bytes(
              '%PDF-1.4\n%valid-receipt'.codeUnits,
              200,
              headers: {
                'content-type': 'application/pdf',
                'content-disposition': 'attachment; filename="bien-nhan-TX-PAY-1.pdf"',
              },
            );
          }
          return http.Response('Not Found', 404);
        }),
      );

      final tx = TransactionModel.fromJson({
        'id': 'TX-PAY-1',
        'transaction_type': 'PAYMENT',
        'status': 'SUCCESS',
        'amount': 250000,
        'fee': 0,
        'merchant_fee': 2500,
        'net_amount': 247500,
        'description': 'Thanh toán đơn hàng tại Phúc Long',
        'created_at': '2026-11-19T10:15:00.000Z',
        'sender': {
          'id': 'u-1',
          'full_name': 'Lê Thị Hoa',
          'phone': '0912345678',
          'balance_before': 500000,
          'balance_after': 250000,
        },
        'receiver': {
          'id': 'm-1',
          'full_name': 'Phúc Long Coffee',
          'phone': '0987654321',
          'balance_before': 1000000,
          'balance_after': 1247500,
        },
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionDetailScreen(
              transaction: tx,
              apiService: api,
              onBack: () {},
              onDownloadReceipt: (bytes, fileName) {
                downloadedBytes = bytes;
                downloadedName = fileName;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('tx_print_receipt_pdf_button')));
      await tester.pumpAndSettle();

      // Dialog xem trước hiển thị thông tin giao dịch
      expect(
        find.byKey(const ValueKey('tx_receipt_preview_dialog')),
        findsOneWidget,
      );
      expect(find.text('BIÊN NHẬN XÁC NHẬN GIAO DỊCH'), findsOneWidget);
      expect(find.text('Save as PDF'), findsOneWidget);

      // Lần 1 gặp lỗi -> hiển thị lỗi ngay trên dialog để thử lại
      await tester.tap(find.byKey(const ValueKey('save_receipt_pdf_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Lỗi tạo PDF tạm thời'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('tx_receipt_preview_dialog')),
        findsOneWidget,
      );

      // Lần 2 thành công -> gọi download & đóng dialog
      await tester.tap(find.byKey(const ValueKey('save_receipt_pdf_button')));
      await tester.pumpAndSettle();
      expect(downloadCalls, 2);
      expect(downloadedName, 'bien-nhan-TX-PAY-1.pdf');
      expect(downloadedBytes, isNotNull);
      expect(String.fromCharCodes(downloadedBytes!.take(5)), '%PDF-');
      expect(
        find.byKey(const ValueKey('tx_receipt_preview_dialog')),
        findsNothing,
      );
      expect(
        find.textContaining('Đã tải xuống biên nhận PDF (bien-nhan-TX-PAY-1.pdf)'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'TransactionReceiptPreviewDialog đồng bộ hiển thị chủ Ví trả sau và Ví hạch toán nguồn cho giao dịch PURCHASE',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = TransactionApiService(
        cache: AdminReadCache(),
        token: 'adm-token',
        client: MockClient((_) async => http.Response('Not Found', 404)),
      );

      final postpaidTx = TransactionModel.fromJson({
        'id': '100025893255',
        'transaction_type': 'PAYMENT',
        'status': 'SUCCESS',
        'amount': 100000,
        'fee': 0,
        'merchant_fee': 600,
        'net_amount': 99400,
        'funding_source': 'POSTPAID',
        'postpaid_action': 'PURCHASE',
        'description': 'Thanh toán QR bằng Ví trả sau',
        'created_at': '2026-11-16T06:51:00.000Z',
        'payer': {
          'id': '00000000-0000-7000-8000-000000000002',
          'full_name': 'SYSTEM_POSTPAID_WALLET',
          'phone': 'SYS_BNPL_1',
          'balance_before': 99999868000,
          'balance_after': 99999768000,
        },
        'merchant': {
          'id': 'merchant-2',
          'full_name': 'Merchant 0002',
          'phone': '0800000001',
        },
        'postpaid_refund': {
          'is_postpaid_payment': true,
          'buyer_user_id': 'buyer-duong-gian',
          'buyer_name': 'Dương Gian',
          'buyer_phone': '0332330072',
          'original_amount': 100000,
          'refunded_amount': 0,
          'remaining_refundable': 100000,
        },
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionDetailScreen(
              transaction: postpaidTx,
              apiService: api,
              onBack: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('tx_print_receipt_pdf_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('tx_receipt_preview_dialog')),
        findsOneWidget,
      );
      expect(find.text('Thanh toán QR Merchant (Ví trả sau)'), findsOneWidget);
      expect(find.text('Dương Gian (0332330072) — Ví trả sau'), findsOneWidget);
      expect(find.text('Ví hạch toán nguồn'), findsOneWidget);
      expect(find.text('SYSTEM_POSTPAID_WALLET (SYS_BNPL_1)'), findsOneWidget);
    },
  );

  testWidgets(
    'TransactionReceiptPreviewDialog đồng bộ hiển thị khách hàng hoàn giảm nợ và Ví hạch toán đích cho REFUND DEBT_RESTORATION',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = TransactionApiService(
        cache: AdminReadCache(),
        token: 'adm-token',
        client: MockClient((_) async => http.Response('Not Found', 404)),
      );

      final refundDebtTx = TransactionModel.fromJson({
        'id': '100025894001',
        'transaction_type': 'REFUND',
        'status': 'SUCCESS',
        'amount': 100000,
        'fee': 0,
        'merchant_fee': 0,
        'net_amount': 100000,
        'funding_source': 'POSTPAID',
        'postpaid_action': 'REFUND',
        'postpaid_leg': 'DEBT_RESTORATION',
        'description': 'Hoàn tiền thanh toán QR Ví trả sau',
        'created_at': '2026-11-16T12:00:00.000Z',
        'sender': {
          'id': 'merchant-2',
          'full_name': 'Merchant 0002',
          'phone': '0800000001',
        },
        'receiver': {
          'id': '00000000-0000-7000-8000-000000000002',
          'full_name': 'SYSTEM_POSTPAID_WALLET',
          'phone': 'SYS_BNPL_1',
        },
        'postpaid_buyer': {
          'id': 'buyer-duong-gian',
          'full_name': 'Dương Gian',
          'phone': '0332330072',
        },
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TransactionDetailScreen(
              transaction: refundDebtTx,
              apiService: api,
              onBack: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('tx_print_receipt_pdf_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('tx_receipt_preview_dialog')),
        findsOneWidget,
      );
      expect(
        find.text('Hoàn tiền thanh toán Merchant (Ví trả sau)'),
        findsOneWidget,
      );
      expect(find.text('Merchant 0002 (0800000001)'), findsOneWidget);
      expect(
        find.text('Dương Gian (0332330072) — Hoàn giảm nợ Ví trả sau'),
        findsOneWidget,
      );
      expect(find.text('Ví hạch toán đích'), findsOneWidget);
      expect(find.text('SYSTEM_POSTPAID_WALLET (SYS_BNPL_1)'), findsOneWidget);
    },
  );
}
