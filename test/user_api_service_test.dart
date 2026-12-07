import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';
import 'package:web_admin/features/user/models/user_model.dart';
import 'package:web_admin/features/user/models/user_transaction_model.dart';

void main() {
  group('UserApiService - Kịch bản kiểm thử API Quản lý Người dùng Admin', () {
    const testToken = 'mock_admin_access_token_jwt';

    test('TC-01: Lấy thống kê số lượng người dùng thành công (200 OK)', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v2/admin/user/stats');
        expect(request.headers['Authorization'], 'Bearer $testToken');

        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'message': 'Thống kê người dùng',
            'data': {
              'total_users': 15,
              'active_users': 13,
              'suspended_users': 2,
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);
      final stats = await service.getStats();

      expect(stats.totalUsers, 15);
      expect(stats.activeUsers, 13);
      expect(stats.suspendedUsers, 2);
    });

    test('TC-02: Lấy danh sách người dùng phân trang và tìm kiếm (200 OK)', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v2/admin/user');
        expect(request.url.queryParameters['page'], '1');
        expect(request.url.queryParameters['limit'], '10');
        expect(request.url.queryParameters['search'], 'Dương Gian');
        expect(request.url.queryParameters['status'], 'ACTIVE');
        expect(request.headers['Authorization'], 'Bearer $testToken');

        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'message': 'Danh sách người dùng',
            'data': {
              'items': [
                {
                  'id': '019f4b7a-1ef3-736c-ba4e-077b9ce03b59',
                  'full_name': 'Dương Gian',
                  'phone': '0901234567',
                  'email': 'duonggian@gmail.com',
                  'balance': 2500000,
                  'status': 'ACTIVE',
                  'kyc_status': 'APPROVED',
                  'bank_name': 'Vietcombank',
                  'bank_account': '9876543210',
                  'created_at': '2026-03-01T10:00:00Z',
                }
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

      final service = UserApiService(client: mockClient, token: testToken);
      final result = await service.getUsers(
        page: 1,
        limit: 10,
        search: 'Dương Gian',
        status: 'ACTIVE',
      );

      expect(result.totalItems, 1);
      expect(result.totalPages, 1);
      expect(result.currentPage, 1);
      expect(result.limit, 10);
      expect(result.items.length, 1);

      final user = result.items.first;
      expect(user.id, '019f4b7a-1ef3-736c-ba4e-077b9ce03b59');
      expect(user.name, 'Dương Gian');
      expect(user.phone, '0901234567');
      expect(user.email, 'duonggian@gmail.com');
      expect(user.balance, 2500000);
      expect(user.status, UserStatus.active);
      expect(user.kycStatus, KycStatus.verified);
      expect(user.bankName, 'Vietcombank');
      expect(user.bankAccount, '9876543210');
      expect(user.createdAt.isUtc, isFalse);
      expect(user.createdAt, DateTime.utc(2026, 3, 1, 10, 0).toLocal());
    });

    test('TC-03: Lấy chi tiết toàn diện 1 người dùng thành công (200 OK)', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v2/admin/user/019f4b7a-1ef3-736c-ba4e-077b9ce03b59');
        expect(request.headers['Authorization'], 'Bearer $testToken');

        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'message': 'Chi tiết người dùng',
            'data': {
              'id': '019f4b7a-1ef3-736c-ba4e-077b9ce03b59',
              'name': 'Dương Gian',
              'phone': '0901234567',
              'email': 'duonggian@gmail.com',
              'balance': 2500000,
              'status': 'ACTIVE',
              'kyc_status': 'APPROVED',
              'kyc': {
                'cccd_number': '001201012345',
                'dob': '2001-01-01',
                'gender': 'Nam',
                'address': 'Hà Nội',
                'status': 'APPROVED',
              },
              'linked_banks': [
                {
                  'bank_name': 'Vietcombank',
                  'account_number': '9876543210',
                  'is_default': true,
                }
              ],
              'audit_logs': [
                {
                  'timestamp': '2026-03-01T10:00:00Z',
                  'action': 'Đăng nhập thành công',
                  'device': 'iPhone 15 Pro',
                  'ip_address': '192.168.1.10',
                }
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);
      final user = await service.getUserDetail('019f4b7a-1ef3-736c-ba4e-077b9ce03b59');

      expect(user.id, '019f4b7a-1ef3-736c-ba4e-077b9ce03b59');
      expect(user.name, 'Dương Gian');
      expect(user.kycStatus, KycStatus.verified);
      expect(user.kycDetail?.cccdNumber, '001201012345');
      expect(user.kycDetail?.gender, 'Nam');
      expect(user.kycDetail?.address, 'Hà Nội');
      expect(user.bankName, 'Vietcombank');
      expect(user.auditLogs.length, 1);
      expect(user.auditLogs.first.action, 'Đăng nhập thành công');
      expect(user.auditLogs.first.device, 'iPhone 15 Pro');
      expect(user.auditLogs.first.timestamp.isUtc, isFalse);
      expect(
        user.auditLogs.first.timestamp,
        DateTime.utc(2026, 3, 1, 10, 0).toLocal(),
      );
    });

    test('TC-04: Cập nhật trạng thái người dùng (PATCH BLOCKED) thành công', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/v2/admin/user/019f4b7a-1ef3-736c-ba4e-077b9ce03b59/status');
        expect(request.headers['Authorization'], 'Bearer $testToken');

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['status'], 'BLOCKED');
        expect(body['reason'], 'Phát hiện hành vi gian lận');

        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'message': 'Cập nhật trạng thái người dùng thành công',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);
      await expectLater(
        service.updateUserStatus(
          id: '019f4b7a-1ef3-736c-ba4e-077b9ce03b59',
          status: 'BLOCKED',
          reason: 'Phát hiện hành vi gian lận',
        ),
        completes,
      );
    });

    test('TC-05: Lỗi 404 khi người dùng không tồn tại', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'code': 404,
            'message': 'Người dùng không tồn tại trong hệ thống',
          }),
          404,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);
      expect(
        () => service.getUserDetail('invalid-uuid'),
        throwsA(
          isA<UserApiException>().having(
            (e) => e.message,
            'message',
            contains('Người dùng không tồn tại'),
          ),
        ),
      );
    });

    test('TC-06: Lỗi khi mất kết nối máy chủ', () async {
      final mockClient = MockClient((request) async {
        throw Exception('Connection refused');
      });

      final service = UserApiService(client: mockClient, token: testToken);
      expect(
        () => service.getStats(),
        throwsA(
          isA<UserApiException>().having(
            (e) => e.message,
            'message',
            contains('Không thể kết nối đến máy chủ quản trị'),
          ),
        ),
      );
    });

    test('TC-07: Cập nhật thông tin người dùng (PATCH profile) thành công (200 OK)', () async {
      const userId = '019f4b7a-1ef3-736c-ba4e-077b9ce03b59';
      final mockClient = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/v2/admin/user/$userId/profile');
        expect(request.headers['Authorization'], 'Bearer $testToken');

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['full_name'], 'Trần Văn Cường');
        expect(body['phone'], '0987654321');
        expect(body['email'], 'cuong.tran@gmail.com');
        expect(body['reason'], 'Cập nhật theo yêu cầu hỗ trợ qua tổng đài');

        return http.Response(
          jsonEncode({
            'status': 'success',
            'code': 200,
            'message': 'Cập nhật thông tin người dùng thành công',
            'data': {
              'id': userId,
              'full_name': 'Trần Văn Cường',
              'phone': '0987654321',
              'email': 'cuong.tran@gmail.com',
              'balance': 2500000,
              'status': 'ACTIVE',
              'kyc_status': 'APPROVED',
              'bank_name': 'Vietcombank',
              'bank_account': '9876543210',
              'created_at': '2026-03-01T10:00:00Z',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);
      final updatedUser = await service.updateUserProfile(
        id: userId,
        fullName: 'Trần Văn Cường',
        phone: '0987654321',
        email: 'cuong.tran@gmail.com',
        reason: 'Cập nhật theo yêu cầu hỗ trợ qua tổng đài',
      );

      expect(updatedUser.id, userId);
      expect(updatedUser.name, 'Trần Văn Cường');
      expect(updatedUser.phone, '0987654321');
      expect(updatedUser.email, 'cuong.tran@gmail.com');
      expect(updatedUser.status, UserStatus.active);
    });

    test('TC-08: Lỗi 409 Conflict khi SĐT hoặc Email đã được sử dụng', () async {
      const userId = '019f4b7a-1ef3-736c-ba4e-077b9ce03b59';
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'code': 409,
            'message': 'Số điện thoại đã được đăng ký bởi tài khoản khác',
          }),
          409,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);
      expect(
        () => service.updateUserProfile(
          id: userId,
          phone: '0912345678',
          reason: 'Cập nhật SĐT',
        ),
        throwsA(
          isA<UserApiException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.message, 'message', contains('Số điện thoại đã được đăng ký')),
        ),
      );
    });

    test('TC-09: Lỗi 400 Bad Request khi thiếu lý do hoặc định dạng không hợp lệ', () async {
      const userId = '019f4b7a-1ef3-736c-ba4e-077b9ce03b59';
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'code': 400,
            'message': 'Vui lòng nhập lý do chỉnh sửa',
          }),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);
      expect(
        () => service.updateUserProfile(
          id: userId,
          fullName: 'Nguyễn Văn A',
          reason: '',
        ),
        throwsA(
          isA<UserApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.message, 'message', contains('Vui lòng nhập lý do chỉnh sửa')),
        ),
      );
    });

    test('TC-10: Thực hiện chuyển tiền P2P Admin thành công (200 OK) kèm Idempotency-Key', () async {
      const sourceId = '0196ed40-0000-7000-8000-00000000000a';
      const destId = '0196ed40-0000-7000-8000-00000000000b';
      const idemKey = '550e8400-e29b-41d4-a716-446655440000';

      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v2/admin/user/$sourceId/operations/p2p');
        expect(request.headers['Authorization'], 'Bearer $testToken');
        expect(request.headers['Idempotency-Key'], idemKey);

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['destination_user_id'], destId);
        expect(body['amount'], 500000);
        expect(body['reason'], 'Hỗ trợ xử lý khiếu nại khách hàng');
        expect(body['authorization_reference'], 'TICKET-2026-00125');
        expect(body['admin_password'], 'AdminSecret@123');

        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Thực hiện chuyển tiền P2P thành công',
            'replayed': false,
            'data': {
              'transaction_id': '100501',
              'status': 'SUCCESS',
              'amount': 500000,
              'fee': 0,
              'description': 'Admin hỗ trợ chuyển tiền (TICKET-2026-00125)',
              'reason': 'Hỗ trợ xử lý khiếu nại khách hàng',
              'authorization_reference': 'TICKET-2026-00125',
              'source_user_id': sourceId,
              'source_user_name': 'Nguyễn Văn A',
              'source_balance_before': 2000000,
              'source_balance_after': 1500000,
              'destination_user_id': destId,
              'destination_user_name': 'Trần Thị B',
              'destination_phone_masked': '*********321',
              'created_at': '2026-10-31T13:00:00Z',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);
      final result = await service.executeAdminP2P(
        sourceUserId: sourceId,
        destinationUserId: destId,
        amount: 500000,
        reason: 'Hỗ trợ xử lý khiếu nại khách hàng',
        authorizationReference: 'TICKET-2026-00125',
        adminPassword: 'AdminSecret@123',
        idempotencyKey: idemKey,
      );

      expect(result.transactionId, '100501');
      expect(result.amount, 500000);
      expect(result.fee, 0);
      expect(result.sourceBalanceBefore, 2000000);
      expect(result.sourceBalanceAfter, 1500000);
      expect(result.destinationUserId, destId);
      expect(result.destinationUserName, 'Trần Thị B');
      expect(result.replayed, false);
      expect(result.createdAt.isUtc, isFalse);
      expect(result.createdAt, DateTime.utc(2026, 10, 31, 13, 0).toLocal());
    });

    test('TC-11: Thực hiện Nạp tiền Quản trị viên thành công (200 OK) kèm Idempotency-Key', () async {
      const userId = '0196ed40-0000-7000-8000-00000000000a';
      const bankId = '0196ed40-0000-7000-8000-00000000000c';
      const idemKey = '550e8400-e29b-41d4-a716-446655440001';

      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v2/admin/user/$userId/operations/topup');
        expect(request.headers['Authorization'], 'Bearer $testToken');
        expect(request.headers['Idempotency-Key'], idemKey);

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['linked_bank_account_id'], bankId);
        expect(body['amount'], 500000);
        expect(body['reason'], 'Hỗ trợ khách hàng nạp tiền theo yêu cầu');
        expect(body['authorization_reference'], 'TICKET-2026-00125');
        expect(body['admin_password'], 'AdminSecret@123');

        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Nạp tiền giả lập thành công',
            'replayed': false,
            'data': {
              'transaction_id': '100502',
              'operation_type': 'TOPUP',
              'status': 'SUCCESS',
              'amount': 500000,
              'fee': 0,
              'description': 'Admin hỗ trợ nạp tiền (TICKET-2026-00125)',
              'reason': 'Hỗ trợ khách hàng nạp tiền theo yêu cầu',
              'authorization_reference': 'TICKET-2026-00125',
              'user_id': userId,
              'user_name': 'Nguyễn Văn A',
              'user_phone': '0912345678',
              'balance_before': 1000000,
              'balance_after': 1500000,
              'linked_bank_account_id': bankId,
              'bank_name': 'Vietcombank',
              'bank_account': '0332330072',
              'created_at': '2026-11-01T14:00:00Z',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);
      final result = await service.executeAdminTopup(
        userId: userId,
        linkedBankAccountId: bankId,
        amount: 500000,
        reason: 'Hỗ trợ khách hàng nạp tiền theo yêu cầu',
        authorizationReference: 'TICKET-2026-00125',
        adminPassword: 'AdminSecret@123',
        idempotencyKey: idemKey,
      );

      expect(result.transactionId, '100502');
      expect(result.isTopup, true);
      expect(result.amount, 500000);
      expect(result.balanceBefore, 1000000);
      expect(result.balanceAfter, 1500000);
      expect(result.bankName, 'Vietcombank');
      expect(result.replayed, false);
      expect(result.createdAt.isUtc, isFalse);
      expect(result.createdAt, DateTime.utc(2026, 11, 1, 14, 0).toLocal());
    });

    test('TC-12: Thực hiện Rút tiền Quản trị viên thành công với phản hồi replayed: true', () async {
      const userId = '0196ed40-0000-7000-8000-00000000000a';
      const bankId = '0196ed40-0000-7000-8000-00000000000c';
      const idemKey = '550e8400-e29b-41d4-a716-446655440002';

      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v2/admin/user/$userId/operations/withdraw');
        expect(request.headers['Idempotency-Key'], idemKey);

        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Rút tiền giả lập thành công (replayed)',
            'replayed': true,
            'data': {
              'transaction_id': '100503',
              'operation_type': 'WITHDRAW',
              'status': 'SUCCESS',
              'amount': 200000,
              'fee': 0,
              'description': 'Admin hỗ trợ rút tiền (TICKET-2026-00125)',
              'reason': 'Hỗ trợ khách hàng rút tiền theo yêu cầu',
              'authorization_reference': 'TICKET-2026-00125',
              'user_id': userId,
              'user_name': 'Nguyễn Văn A',
              'user_phone': '0912345678',
              'balance_before': 1500000,
              'balance_after': 1300000,
              'linked_bank_account_id': bankId,
              'bank_name': 'Vietcombank',
              'bank_account': '0332330072',
              'created_at': '2026-11-01T14:05:00Z',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);
      final result = await service.executeAdminWithdraw(
        userId: userId,
        linkedBankAccountId: bankId,
        amount: 200000,
        reason: 'Hỗ trợ khách hàng rút tiền theo yêu cầu',
        authorizationReference: 'TICKET-2026-00125',
        adminPassword: 'AdminSecret@123',
        idempotencyKey: idemKey,
      );

      expect(result.transactionId, '100503');
      expect(result.isTopup, false);
      expect(result.amount, 200000);
      expect(result.balanceBefore, 1500000);
      expect(result.balanceAfter, 1300000);
      expect(result.replayed, true);
      expect(result.createdAt.isUtc, isFalse);
      expect(result.createdAt, DateTime.utc(2026, 11, 1, 14, 5).toLocal());
    });

    test('TC-13: Thực hiện Rút tiền thất bại khi số dư không đủ (HTTP 422)', () async {
      const userId = '0196ed40-0000-7000-8000-00000000000a';
      const bankId = '0196ed40-0000-7000-8000-00000000000c';
      const idemKey = '550e8400-e29b-41d4-a716-446655440003';

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'message': 'Số dư ví người dùng không đủ để thực hiện rút tiền',
          }),
          422,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);
      expect(
        () => service.executeAdminWithdraw(
          userId: userId,
          linkedBankAccountId: bankId,
          amount: 50000000,
          reason: 'Rút số tiền lớn hơn số dư',
          authorizationReference: 'TICKET-2026-00125',
          adminPassword: 'AdminSecret@123',
          idempotencyKey: idemKey,
        ),
        throwsA(
          isA<UserApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.message, 'message', contains('không đủ để thực hiện rút tiền')),
        ),
      );
    });

    test('TC-14: Xử lý lỗi gián đoạn mạng / timeout ném UserApiException với statusCode = 0', () async {
      const userId = '0196ed40-0000-7000-8000-00000000000a';
      const bankId = '0196ed40-0000-7000-8000-00000000000c';
      const idemKey = '550e8400-e29b-41d4-a716-446655440004';

      final mockClient = MockClient((request) async {
        throw http.ClientException('Connection timeout');
      });

      final service = UserApiService(client: mockClient, token: testToken);
      expect(
        () => service.executeAdminTopup(
          userId: userId,
          linkedBankAccountId: bankId,
          amount: 500000,
          reason: 'Kiểm thử lỗi timeout',
          authorizationReference: 'TICKET-2026-00125',
          adminPassword: 'AdminSecret@123',
          idempotencyKey: idemKey,
        ),
        throwsA(
          isA<UserApiException>()
              .having((e) => e.statusCode, 'statusCode', 0)
              .having((e) => e.message, 'message', contains('Kết quả giao dịch chưa được xác định')),
        ),
      );
    });

    test('TC-15: Chuyển đổi UTC/offset sang local cho UserKycDetail và UserTransactionModel', () {
      final kyc = UserKycDetail.fromJson({
        'cccd_number': '001201012345',
        'dob': '2001-01-01',
        'gender': 'Nam',
        'address': 'Hà Nội',
        'status': 'APPROVED',
        'verified_at': '2026-03-01T10:00:00Z',
      });
      expect(kyc.verifiedAt, isNotNull);
      expect(kyc.verifiedAt!.isUtc, isFalse);
      expect(kyc.verifiedAt, DateTime.utc(2026, 3, 1, 10, 0).toLocal());

      final emptyKyc = UserKycDetail.fromJson({
        'cccd_number': '001201012345',
        'status': 'PENDING',
      });
      expect(emptyKyc.verifiedAt, isNull);

      final userTx = UserTransactionModel.fromJson({
        'id': 'UTX-001',
        'type': 'TRANSFER',
        'direction': 'IN',
        'amount': 100000,
        'status': 'SUCCESS',
        'payment_method': 'WALLET',
        'created_at': '2026-11-11T18:15:00Z',
        'updated_at': '2026-11-11T18:16:00+02:00',
      });
      expect(userTx.createdAt.isUtc, isFalse);
      expect(userTx.createdAt, DateTime.utc(2026, 11, 11, 18, 15).toLocal());
      expect(userTx.updatedAt, isNotNull);
      expect(userTx.updatedAt!.isUtc, isFalse);
      expect(userTx.updatedAt, DateTime.utc(2026, 11, 11, 16, 16).toLocal());
    });

    test('TC-16: AdminReadCache hit/forceRefresh và invalidatePrefix khi updateUserStatus, updateUserProfile, executeAdminTopup/Withdraw', () async {
      var statsCalls = 0;
      var usersCalls = 0;
      final client = MockClient((request) async {
        if (request.method == 'PATCH' && request.url.path.endsWith('/status')) {
          return http.Response(
            jsonEncode({'status': 'success', 'data': {}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'PATCH' && request.url.path.endsWith('/profile')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'id': '0196ed40-0000-7000-8000-00000000000a',
                'full_name': 'Updated Name',
                'phone': '0901234567',
                'email': 'u@test.vn',
                'balance': 100000,
                'status': 'ACTIVE',
                'created_at': '2026-03-01T10:00:00Z',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'transaction_id': 'TX-OP-1',
                'operation_type': request.url.path.endsWith('/withdraw') ? 'WITHDRAW' : 'TOPUP',
                'amount': 50000,
                'balance_before': 100000,
                'balance_after': 150000,
                'linked_bank_account_id': 'B1',
                'bank_name': 'VCB',
                'bank_account': '1234',
                'created_at': '2026-11-14T10:00:00Z',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/v2/admin/user/stats') {
          statsCalls++;
          return http.Response(
            jsonEncode({'status': 'success', 'data': {'total_users': 10, 'active_users': 9, 'suspended_users': 1}}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        usersCalls++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [],
              'pagination': {'total_items': 0, 'total_pages': 1, 'current_page': 1, 'limit': 10},
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final cache = AdminReadCache();
      final service = UserApiService(client: client, token: testToken, cache: cache);

      await service.getStats();
      await service.getStats();
      await service.getUsers(page: 1, limit: 10);
      await service.getUsers(page: 1, limit: 10);
      expect(statsCalls, 1);
      expect(usersCalls, 1);

      await service.getStats(forceRefresh: true);
      expect(statsCalls, 2);

      await service.updateUserStatus(
        id: '0196ed40-0000-7000-8000-00000000000a',
        status: 'BLOCKED',
        reason: 'Kiem tra',
      );
      await service.getUsers(page: 1, limit: 10);
      expect(usersCalls, 2);

      await service.updateUserProfile(
        id: '0196ed40-0000-7000-8000-00000000000a',
        fullName: 'Updated Name',
        reason: 'Sua ten',
      );
      await service.getStats();
      expect(statsCalls, 3);

      await service.executeAdminTopup(
        userId: '0196ed40-0000-7000-8000-00000000000a',
        linkedBankAccountId: 'B1',
        amount: 50000,
        reason: 'Nap test',
        adminPassword: 'pass',
        idempotencyKey: '550e8400-e29b-41d4-a716-446655440071',
      );
      await service.getUsers(page: 1, limit: 10);
      expect(usersCalls, 3);

      await service.executeAdminWithdraw(
        userId: '0196ed40-0000-7000-8000-00000000000a',
        linkedBankAccountId: 'B1',
        amount: 50000,
        reason: 'Rut test',
        adminPassword: 'pass',
        idempotencyKey: '550e8400-e29b-41d4-a716-446655440072',
      );
      await service.getUsers(page: 1, limit: 10);
      expect(usersCalls, 4);
    });

    test('createUser gửi đúng payload allowlist, xử lý 201 + email_sent=false và invalidates cache', () async {
      var statsCalls = 0;
      Map<String, dynamic>? capturedBody;

      final mockClient = MockClient((request) async {
        if (request.method == 'GET' && request.url.path == '/api/v2/admin/user/stats') {
          statsCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {'total_users': 10, 'active_users': 10, 'suspended_users': 0},
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'POST' && request.url.path == '/api/v2/admin/user') {
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          expect(request.headers['Authorization'], 'Bearer $testToken');
          return http.Response(
            jsonEncode({
              'status': 'success',
              'code': 201,
              'message': 'Tạo tài khoản người dùng mới thành công',
              'data': {
                'id': '019f4b7a-1ef3-736c-ba4e-077b9ce09999',
                'full_name': 'Nguyễn Văn Mới',
                'phone': '0912345678',
                'email': 'moi@example.vn',
                'role': 'USER',
                'status': 'ACTIVE',
                'balance': 0,
                'must_change_password': true,
                'email_sent': false,
                'email_error': 'Simulated SMTP timeout',
                'created_at': '2026-11-15T10:00:00Z',
              },
            }),
            201,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{}', 404);
      });

      final service = UserApiService(
        client: mockClient,
        token: testToken,
        cache: AdminReadCache(),
      );

      await service.getStats();
      expect(statsCalls, 1);

      final result = await service.createUser(
        fullName: '  Nguyễn Văn Mới  ',
        phone: ' 0912345678 ',
        email: ' moi@example.vn ',
        reason: ' Tạo tài khoản mới theo yêu cầu hỗ trợ ',
      );

      expect(capturedBody, {
        'full_name': 'Nguyễn Văn Mới',
        'phone': '0912345678',
        'email': 'moi@example.vn',
        'reason': 'Tạo tài khoản mới theo yêu cầu hỗ trợ',
      });
      expect(capturedBody!.containsKey('admin_password'), isFalse);
      expect(result.id, '019f4b7a-1ef3-736c-ba4e-077b9ce09999');
      expect(result.fullName, 'Nguyễn Văn Mới');
      expect(result.phone, '0912345678');
      expect(result.email, 'moi@example.vn');
      expect(result.emailSent, isFalse);
      expect(result.emailError, 'Simulated SMTP timeout');

      await service.getStats();
      expect(statsCalls, 2);
    });

    test('createUser ném UserApiException rõ ràng khi 400 hoặc 409', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'message': 'Số điện thoại đã được đăng ký bởi tài khoản khác',
          }),
          409,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = UserApiService(client: mockClient, token: testToken);

      await expectLater(
        service.createUser(
          fullName: 'Nguyễn Văn Trùng',
          phone: '0912345678',
          email: 'trung@example.vn',
          reason: 'Kiểm thử xung đột số điện thoại',
        ),
        throwsA(
          isA<UserApiException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having(
                (e) => e.message,
                'message',
                'Số điện thoại đã được đăng ký bởi tài khoản khác',
              ),
        ),
      );
    });

    test('getUserHistory, UserKycDetail & fetchUserKycImage (200 và 404)', () async {
      final samplePng = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
      final mockClient = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer $testToken');
        if (request.url.path == '/api/v2/admin/user/u-1/history') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'items': [
                  {
                    'id': 'h-1',
                    'action': 'USER_BLOCKED',
                    'role_in_operation': 'SOURCE',
                    'reason': 'Vi phạm điều khoản sử dụng ví',
                    'old_values': {'status': 'ACTIVE'},
                    'new_values': {'status': 'BLOCKED'},
                    'admin': {
                      'id': 'adm-1',
                      'name': 'Admin A',
                      'email': 'adm@mio.vn',
                    },
                    'created_at': '2026-11-18T08:00:00Z',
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
        if (request.url.path == '/api/v2/admin/user/u-1/kyc/front') {
          expect(request.headers['Accept'], 'image/*, */*');
          return http.Response.bytes(samplePng, 200);
        }
        if (request.url.path == '/api/v2/admin/user/u-1/kyc/face') {
          return http.Response('Not found', 404);
        }
        return http.Response('Unexpected', 404);
      });

      final service = UserApiService(
        client: mockClient,
        token: testToken,
        cache: AdminReadCache(),
      );

      final kyc = UserKycDetail.fromJson({
        'cccd_number': '079095001122',
        'front_image_url': '/api/v2/admin/user/u-1/kyc/front',
        'back_image_url': '/api/v2/admin/user/u-1/kyc/back',
        'face_image_url': '/api/v2/admin/user/u-1/kyc/face',
        'face_match_score': 94.5,
        'status': 'APPROVED',
      });
      expect(kyc.hasAnyImage, isTrue);
      expect(kyc.faceMatchScore, 94.5);

      final history = await service.getUserHistory(userId: 'u-1');
      expect(history.totalItems, 1);
      expect(history.items.first.action, 'USER_BLOCKED');
      expect(history.items.first.adminName, 'Admin A');
      expect(history.items.first.createdAt.isUtc, isFalse);

      final bytes = await service.fetchUserKycImage(
        userId: 'u-1',
        side: 'front',
        rawUrl: kyc.frontImageUrl,
      );
      expect(bytes, samplePng);

      final missing = await service.fetchUserKycImage(
        userId: 'u-1',
        side: 'face',
        rawUrl: kyc.faceImageUrl,
      );
      expect(missing, isNull);
    });

    test('getUsers truyền sort_by/sort_dir và tách riêng cache giữa desc và asc', () async {
      final recordedQueries = <Map<String, String>>[];
      final mockClient = MockClient((request) async {
        recordedQueries.add(Map<String, String>.from(request.url.queryParameters));
        final sortDir = request.url.queryParameters['sort_dir'] ?? 'desc';
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                {
                  'id': sortDir == 'asc' ? 'u-old' : 'u-new',
                  'name': sortDir == 'asc' ? 'Người dùng cũ' : 'Người dùng mới',
                  'phone': '0901234567',
                  'email': 'u@example.com',
                  'balance': 0,
                  'status': 'ACTIVE',
                  'kyc_status': 'APPROVED',
                  'created_at': sortDir == 'asc'
                      ? '2024-01-01T00:00:00Z'
                      : '2026-11-01T00:00:00Z',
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

      final service = UserApiService(
        client: mockClient,
        token: testToken,
        cache: AdminReadCache(),
      );

      final descRes = await service.getUsers(
        page: 1,
        limit: 10,
        sortBy: 'created_at',
        sortDir: 'desc',
      );
      final ascRes = await service.getUsers(
        page: 1,
        limit: 10,
        sortBy: 'created_at',
        sortDir: 'asc',
      );
      final ascCached = await service.getUsers(
        page: 1,
        limit: 10,
        sortBy: 'created_at',
        sortDir: 'asc',
      );

      expect(descRes.items.first.id, 'u-new');
      expect(ascRes.items.first.id, 'u-old');
      expect(ascCached.items.first.id, 'u-old');
      expect(recordedQueries.length, 2);
      expect(recordedQueries[0]['sort_by'], 'created_at');
      expect(recordedQueries[0]['sort_dir'], 'desc');
      expect(recordedQueries[1]['sort_by'], 'created_at');
      expect(recordedQueries[1]['sort_dir'], 'asc');
    });
  });
}
