import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/utils/date_time_utils.dart';
import 'package:web_admin/features/merchant/data/merchant_api_service.dart';
import 'package:web_admin/features/merchant/models/merchant_model.dart';

void main() {
  group('MerchantApiService - Kịch bản kiểm thử API Quản lý Đối tác Merchant Admin', () {
    const testToken = 'mock_admin_access_token_jwt';
    const testMerchantId = '019f4b7a-1ef3-736c-ba4e-077b9ce03b59';

    test('TC-01: Lấy danh sách Merchant kèm KPI, tìm kiếm, lọc và phân trang (200 OK)', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v2/admin/merchants');
        expect(request.url.queryParameters['page'], '1');
        expect(request.url.queryParameters['limit'], '10');
        expect(request.url.queryParameters['search'], 'DigiMart');
        expect(request.url.queryParameters['tab'], 'LINKED');
        expect(request.url.queryParameters['approval_status'], 'APPROVED');
        expect(request.url.queryParameters['status'], 'ACTIVE');
        expect(request.url.queryParameters['api_status'], 'LINKED');
        expect(request.url.queryParameters['period'], 'THIS_MONTH');
        expect(request.headers['Authorization'], 'Bearer $testToken');

        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'message': 'Lấy danh sách đối tác merchant thành công',
            'data': {
              'stats': {
                'total_merchants': 4,
                'linked_merchants': 3,
                'pending_merchants': 1,
                'unconfigured_merchants': 1,
                'suspended_merchants': 0,
              },
              'items': [
                {
                  'id': testMerchantId,
                  'merchant_code': 'MER-7B9CE',
                  'store_name': 'Công ty CP Bán lẻ DigiMart',
                  'owner_name': 'NGUYEN MINH QUAN',
                  'initials': 'CC',
                  'tax_code': '0108923415',
                  'phone': '0901234888',
                  'email': 'contact@digimart.vn',
                  'address': '125 Nguyễn Huệ, Quận 1, TP. Hồ Chí Minh',
                  'balance': 15200000,
                  'approval_status': 'APPROVED',
                  'operational_status': 'ACTIVE',
                  'api_status': 'LINKED',
                  'raw_user_status': 'ACTIVE',
                  'has_api_key': true,
                  'has_secret_key': true,
                  'has_callback_url': true,
                  'call_back_url': 'https://api.digimart.vn/webhooks/ewallet/v2/payment-result',
                  'created_at': '2026-03-14T10:00:00Z',
                  'updated_at': '2026-03-15T14:22:00Z',
                },
              ],
              'pagination': {
                'total_items': 1,
                'total_pages': 1,
                'current_page': 1,
                'limit': 10,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = MerchantApiService(client: mockClient, token: testToken);
      final result = await service.getMerchants(
        page: 1,
        limit: 10,
        search: 'DigiMart',
        tab: 'LINKED',
        approvalStatus: 'APPROVED',
        status: 'ACTIVE',
        apiStatus: 'LINKED',
        period: 'THIS_MONTH',
      );

      expect(result.stats.totalMerchants, 4);
      expect(result.stats.linkedMerchants, 3);
      expect(result.stats.pendingMerchants, 1);
      expect(result.stats.unconfiguredMerchants, 1);
      expect(result.stats.suspendedMerchants, 0);
      expect(result.stats.linkedPercentage, 75.0);

      expect(result.totalItems, 1);
      expect(result.totalPages, 1);
      expect(result.currentPage, 1);
      expect(result.limit, 10);
      expect(result.items.length, 1);

      final item = result.items.first;
      expect(item.id, testMerchantId);
      expect(item.merchantCode, 'MER-7B9CE');
      expect(item.storeName, 'Công ty CP Bán lẻ DigiMart');
      expect(item.ownerName, 'NGUYEN MINH QUAN');
      expect(item.taxCode, '0108923415');
      expect(item.phone, '0901234888');
      expect(item.email, 'contact@digimart.vn');
      expect(item.balance, 15200000);
      expect(item.approvalStatus, 'APPROVED');
      expect(item.approvalLabel, 'Đã xác thực eKYC');
      expect(item.operationalStatus, 'ACTIVE');
      expect(item.operationalLabel, 'Đang hoạt động');
      expect(item.apiStatus, 'LINKED');
      expect(item.apiStatusLabel, 'Đã liên kết (v2.0)');
      expect(item.subtitleText, 'MST: 0108923415');
      expect(item.createdAt.isUtc, isFalse);
      expect(item.createdAt, DateTime.utc(2026, 3, 14, 10, 0).toLocal());
      expect(item.updatedAt, isNotNull);
      expect(item.updatedAt!.isUtc, isFalse);
      expect(item.updatedAt, DateTime.utc(2026, 3, 15, 14, 22).toLocal());
      expect(
        item.formattedCreatedDate,
        formatDateOnly(DateTime.utc(2026, 3, 14, 10, 0).toLocal()),
      );
    });

    test('TC-02: Lấy thông tin chi tiết 1 đối tác Merchant thành công (200 OK)', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v2/admin/merchants/$testMerchantId');
        expect(request.headers['Authorization'], 'Bearer $testToken');

        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'message': 'Lấy thông tin chi tiết đối tác merchant thành công',
            'data': {
              'id': testMerchantId,
              'merchant_code': 'MER-7B9CE',
              'store_name': 'Công ty Cổ phần Bán lẻ DigiMart',
              'initials': 'CC',
              'tax_code': '0108923415',
              'business_type': 'Bán lẻ & Siêu thị tiện lợi (Omnichannel)',
              'phone': '0901234888',
              'email': 'contact@digimart.vn',
              'address': '125 Nguyễn Huệ, Phường Bến Nghé, Quận 1, TP. Hồ Chí Minh',
              'balance': 15200000,
              'approval_status': 'APPROVED',
              'operational_status': 'ACTIVE',
              'api_status': 'LINKED',
              'raw_user_status': 'ACTIVE',
              'totp_enabled': true,
              'created_at': '2026-03-14T10:00:00Z',
              'updated_at': '2026-03-15T14:22:18Z',
              'owner': {
                'user_id': testMerchantId,
                'user_code': 'USR-7B9CE',
                'full_name': 'Nguyễn Minh Quân',
                'phone': '0901234888',
                'email': 'quan.nguyen@digimart.vn',
                'status': 'ACTIVE',
                'kyc_verified': true,
                'dob': '1990-05-12',
                'gender': 'Nam',
                'address': 'Quận 1, TP. Hồ Chí Minh',
                'linked_banks': [
                  {
                    'id': '019f4b7a-1ef3-736c-ba4e-077b9ce03b99',
                    'bank_name': 'Vietcombank',
                    'bank_code': 'VCB',
                    'logo_url': null,
                    'account_number': '0071001293845',
                    'account_holder_name': 'NGUYEN MINH QUAN',
                    'is_default': true,
                    'status': 'ACTIVE',
                    'created_at': '2026-03-14T11:00:00Z',
                  },
                ],
              },
              'review_decision': {
                'approval_status': 'APPROVED',
                'operational_status': 'ACTIVE',
                'reviewed_by': {
                  'id': '019f4b7a-1ef3-736c-ba4e-000000000001',
                  'full_name': 'Trần Hoàng Admin',
                  'email': 'admin@epay.vn',
                  'role': 'ADMIN',
                },
                'reviewed_at': '2026-03-15T14:22:18Z',
                'action': 'APPROVE_MERCHANT',
                'reason': 'Đã đối chiếu GPKD và xác thực tài khoản ngân hàng thụ hưởng.',
              },
              'integration': {
                'api_status': 'LINKED',
                'has_api_key': true,
                'has_secret_key': true,
                'api_key': 'pk_live_digimart_98a2f4c10e7b',
                'api_key_masked': 'pk_live_d••••0e7b',
                'call_back_url': 'https://api.digimart.vn/webhooks/ewallet/v2/payment-result',
                'webhook_configured': true,
                'total_requests': 120,
                'success_requests': 119,
                'success_rate': 99.17,
                'last_api_call_at': '2026-10-18T10:42:09Z',
                'last_payment_reference': 'ORD-20261018-9921',
                'last_transaction_id': 'TXN-001',
                'last_webhook_status': 200,
              },
              'metrics': {
                'current_month_volume': 1245800000,
                'previous_month_volume': 1054000000,
                'mom_growth_percent': 18.2,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = MerchantApiService(client: mockClient, token: testToken);
      final detail = await service.getMerchantDetail(testMerchantId);

      expect(detail.id, testMerchantId);
      expect(detail.merchantCode, 'MER-7B9CE');
      expect(detail.storeName, 'Công ty Cổ phần Bán lẻ DigiMart');
      expect(detail.approvalBadgeText, 'ĐÃ XÁC THỰC EKYC');
      expect(detail.operationalBadgeText, 'ĐANG HOẠT ĐỘNG');
      expect(detail.totpEnabled, isTrue);

      expect(detail.owner.fullName, 'Nguyễn Minh Quân');
      expect(detail.owner.initials, 'NQ');
      expect(detail.owner.kycVerified, isTrue);
      expect(detail.owner.linkedBanks.length, 1);
      expect(detail.owner.linkedBanks.first.bankName, 'Vietcombank');

      expect(detail.reviewDecision.reviewedBy?.fullName, 'Trần Hoàng Admin');
      expect(detail.reviewDecision.reviewedBy?.initials, 'TA');
      expect(detail.reviewDecision.reason, contains('GPKD'));

      expect(detail.integration.apiKey, 'pk_live_digimart_98a2f4c10e7b');
      expect(detail.integration.apiKeyMasked, 'pk_live_d••••0e7b');
      expect(detail.integration.webhookConfigured, isTrue);
      expect(detail.integration.successRate, 99.17);

      expect(detail.metrics.currentMonthVolume, 1245800000);
      expect(detail.metrics.momGrowthPercent, 18.2);
      expect(formatVndCurrency(detail.metrics.currentMonthVolume), '1.245.800.000 ₫');
      expect(detail.createdAt.isUtc, isFalse);
      expect(detail.createdAt, DateTime.utc(2026, 3, 14, 10, 0).toLocal());
      expect(detail.updatedAt, isNotNull);
      expect(detail.updatedAt!.isUtc, isFalse);
      expect(detail.updatedAt, DateTime.utc(2026, 3, 15, 14, 22, 18).toLocal());
      expect(detail.owner.linkedBanks.first.createdAt, isNotNull);
      expect(detail.owner.linkedBanks.first.createdAt!.isUtc, isFalse);
      expect(
        detail.owner.linkedBanks.first.createdAt,
        DateTime.utc(2026, 3, 14, 11, 0).toLocal(),
      );
      expect(detail.reviewDecision.reviewedAt, isNotNull);
      expect(detail.reviewDecision.reviewedAt!.isUtc, isFalse);
      expect(
        detail.reviewDecision.reviewedAt,
        DateTime.utc(2026, 3, 15, 14, 22, 18).toLocal(),
      );
      expect(detail.integration.lastApiCallAt, isNotNull);
      expect(detail.integration.lastApiCallAt!.isUtc, isFalse);
      expect(
        detail.integration.lastApiCallAt,
        DateTime.utc(2026, 10, 18, 10, 42, 9).toLocal(),
      );
    });

    test('TC-03: Ném MerchantApiException (404) khi Merchant không tồn tại', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'code': 404,
            'message': 'Đối tác merchant không tồn tại trong hệ thống',
          }),
          404,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = MerchantApiService(client: mockClient, token: testToken);
      expect(
        () => service.getMerchantDetail(testMerchantId),
        throwsA(
          isA<MerchantApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having(
                (e) => e.message,
                'message',
                contains('Đối tác merchant không tồn tại'),
              ),
        ),
      );
    });

    test('TC-04: Ném MerchantApiException (statusCode = 0) khi mất kết nối mạng', () async {
      final mockClient = MockClient((request) async {
        throw Exception('Connection refused');
      });

      final service = MerchantApiService(client: mockClient, token: testToken);
      expect(
        () => service.getMerchants(),
        throwsA(
          isA<MerchantApiException>()
              .having((e) => e.statusCode, 'statusCode', 0)
              .having(
                (e) => e.message,
                'message',
                contains('Không thể kết nối đến máy chủ quản trị'),
              ),
        ),
      );
    });

    test('TC-05: AdminReadCache hit/forceRefresh và invalidatePrefix khi updateMerchantStatus, updateMerchantProfile, mutateCredentials', () async {
      var listCalls = 0;
      var credCalls = 0;
      final client = MockClient((request) async {
        if (request.method == 'PATCH' && request.url.path.endsWith('/status')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'merchant': {
                  'id': testMerchantId,
                  'status': 'BLOCKED',
                  'updated_at': '2026-11-14T10:00:00Z',
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'PATCH' && request.url.path.endsWith('/profile')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'merchant': {
                  'id': testMerchantId,
                  'full_name': 'DigiMart Updated',
                  'phone': '0901234888',
                  'email': 'contact@digimart.vn',
                  'call_back_url': 'https://api.digimart.vn/cb',
                  'updated_at': '2026-11-14T10:05:00Z',
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.contains('/credentials/')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'merchant_id': testMerchantId,
                'api_key_masked': 'mk_live_••••123',
                'state': 'ACTIVE',
                'revision': '2',
                'cancelled_payments': 0,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/credentials')) {
          credCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'merchant_id': testMerchantId,
                'api_key_masked': 'mk_live_••••123',
                'state': 'ACTIVE',
                'revision': '1',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        listCalls++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'stats': {
                'total_merchants': 1,
                'linked_merchants': 1,
                'pending_merchants': 0,
                'unconfigured_merchants': 0,
                'suspended_merchants': 0,
              },
              'items': [],
              'pagination': {'total_items': 0, 'total_pages': 1, 'current_page': 1, 'limit': 10},
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final cache = AdminReadCache();
      final service = MerchantApiService(client: client, token: testToken, cache: cache);

      await service.getMerchants(page: 1, limit: 10);
      await service.getMerchants(page: 1, limit: 10);
      await service.getCredentials(testMerchantId);
      await service.getCredentials(testMerchantId);
      expect(listCalls, 1);
      expect(credCalls, 1);

      await service.getMerchants(page: 1, limit: 10, forceRefresh: true);
      expect(listCalls, 2);

      await service.updateMerchantStatus(
        id: testMerchantId,
        status: 'BLOCKED',
        expectedStatus: 'ACTIVE',
        reason: 'Tam khoa',
      );
      await service.getMerchants(page: 1, limit: 10);
      expect(listCalls, 3);

      await service.updateMerchantProfile(
        id: testMerchantId,
        profile: {'full_name': 'DigiMart Updated'},
        reason: 'Cap nhat ho so',
      );
      await service.getMerchants(page: 1, limit: 10);
      expect(listCalls, 4);

      await service.mutateCredentials(
        testMerchantId,
        'rotate',
        revision: '1',
        reason: 'Xoay khoa',
      );
      await service.getCredentials(testMerchantId);
      expect(credCalls, 2);
    });

    test('TC-NEW-01: getMerchants hỗ trợ start_date & end_date và exportMerchants tải Excel hoặc báo lỗi 422/404', () async {
      late Uri capturedExportUri;
      final client = MockClient((request) async {
        if (request.url.path == '/api/v2/admin/merchants/export') {
          capturedExportUri = request.url;
          if (request.url.queryParameters['tab'] == 'EMPTY') {
            return http.Response(
              jsonEncode({'status': 'error', 'message': 'Không có dữ liệu phù hợp để xuất Excel'}),
              404,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response.bytes(
            [80, 75, 3, 4],
            200,
            headers: {
              'content-type':
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              'content-disposition':
                  'attachment; filename="danh-sach-merchant-20261120.xlsx"',
            },
          );
        }
        expect(request.url.queryParameters['start_date'], '2026-11-01');
        expect(request.url.queryParameters['end_date'], '2026-11-15');
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'stats': {'total_merchants': 0},
              'items': [],
              'pagination': {'total_items': 0, 'total_pages': 1, 'current_page': 1, 'limit': 10},
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = MerchantApiService(client: client, token: testToken);
      await service.getMerchants(
        startDate: '2026-11-01',
        endDate: '2026-11-15',
      );

      final excel = await service.exportMerchants(
        search: 'Digi',
        tab: 'LINKED',
        startDate: '2026-11-01',
        endDate: '2026-11-15',
      );
      expect(capturedExportUri.path, '/api/v2/admin/merchants/export');
      expect(capturedExportUri.queryParameters['start_date'], '2026-11-01');
      expect(capturedExportUri.queryParameters['end_date'], '2026-11-15');
      expect(excel.fileName, 'danh-sach-merchant-20261120.xlsx');
      expect(excel.bytes, [80, 75, 3, 4]);

      expect(
        () => service.exportMerchants(tab: 'EMPTY'),
        throwsA(isA<MerchantApiException>()),
      );
    });

    test('TC-NEW-02: getMerchantFeeConfig, fetchMerchantKycImage và getMerchantHistory parse đúng dữ liệu', () async {
      final client = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer $testToken');
        if (request.url.path.endsWith('/fee-config')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'plan_setting': {
                  'fee_plan': 'PER_TRANSACTION',
                  'monthly_plan_enabled': false,
                  'monthly_status': 'INACTIVE',
                  'overdue_amount': 0,
                },
                'effective_config': {
                  'pricing_mode': 'TIERED_BPS',
                  'tiers': [
                    {'from_amount': 0, 'rate_bps': 100},
                  ],
                },
                'withdraw_quota': {
                  'month_key': '2026-11',
                  'quota_per_month': 3,
                  'already_withdrawn': 1,
                  'remaining_free_quota': 2,
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('/kyc/front')) {
          return http.Response.bytes([137, 80, 78, 71], 200);
        }
        if (request.url.path.endsWith('/kyc/back')) {
          return http.Response('Not Found', 404);
        }
        if (request.url.path == '/api/v2/admin/user/$testMerchantId/history') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'items': [
                  {
                    'id': 'hist-1',
                    'action': 'MERCHANT_CREATED',
                    'reason': 'Khởi tạo đối tác mới',
                    'created_at': '2026-11-10T08:00:00Z',
                    'admin': {'full_name': 'Admin Root', 'email': 'root@ewallet.vn'},
                  },
                ],
                'pagination': {
                  'total_items': 1,
                  'total_pages': 1,
                  'current_page': 1,
                  'limit': 10,
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final service = MerchantApiService(client: client, token: testToken);
      final fee = await service.getMerchantFeeConfig(testMerchantId);
      expect(fee, isNotNull);
      expect(fee!.feePlan, 'PER_TRANSACTION');
      expect(fee.withdrawQuota.remainingFreeQuota, 2);

      final frontBytes = await service.fetchMerchantKycImage(
        merchantId: testMerchantId,
        side: 'front',
      );
      expect(frontBytes, [137, 80, 78, 71]);

      final backBytes = await service.fetchMerchantKycImage(
        merchantId: testMerchantId,
        side: 'back',
      );
      expect(backBytes, isNull);

      final history = await service.getMerchantHistory(merchantId: testMerchantId);
      expect(history.items.length, 1);
      expect(history.items.first.actionLabel, 'Tạo đối tác Merchant');
    });

    test('TC-NEW-03: getMerchants & exportMerchants truyền sort_by/sort_dir và tách AdminReadCache theo thứ tự sắp xếp', () async {
      final requestedUris = <Uri>[];
      final client = MockClient((request) async {
        requestedUris.add(request.url);
        if (request.url.path == '/api/v2/admin/merchants/export') {
          return http.Response.bytes(
            [80, 75, 3, 4],
            200,
            headers: {
              'content-type':
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              'content-disposition': 'attachment; filename="merchants-sorted.xlsx"',
            },
          );
        }
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'stats': {'total_merchants': 2},
              'items': [],
              'pagination': {'total_items': 2, 'total_pages': 1, 'current_page': 1, 'limit': 10},
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = MerchantApiService(
        client: client,
        token: testToken,
        cache: AdminReadCache(),
      );

      await service.getMerchants(page: 1, limit: 10, sortBy: 'created_at', sortDir: 'desc');
      await service.getMerchants(page: 1, limit: 10, sortBy: 'created_at', sortDir: 'desc');
      await service.getMerchants(page: 1, limit: 10, sortBy: 'merchant_code', sortDir: 'asc');
      final exported = await service.exportMerchants(
        tab: 'LINKED',
        sortBy: 'merchant_code',
        sortDir: 'asc',
      );

      expect(requestedUris.length, 3);
      expect(requestedUris[0].queryParameters['sort_by'], 'created_at');
      expect(requestedUris[0].queryParameters['sort_dir'], 'desc');
      expect(requestedUris[1].queryParameters['sort_by'], 'merchant_code');
      expect(requestedUris[1].queryParameters['sort_dir'], 'asc');
      expect(requestedUris[2].path, '/api/v2/admin/merchants/export');
      expect(requestedUris[2].queryParameters['tab'], 'LINKED');
      expect(requestedUris[2].queryParameters['sort_by'], 'merchant_code');
      expect(requestedUris[2].queryParameters['sort_dir'], 'asc');
      expect(exported.fileName, 'merchants-sorted.xlsx');
    });
  });
}

