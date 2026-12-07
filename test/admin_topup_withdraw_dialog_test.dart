import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';
import 'package:web_admin/features/user/models/user_model.dart';
import 'package:web_admin/features/user/presentation/widgets/admin_topup_withdraw_dialog.dart';
import 'package:web_admin/features/user/presentation/widgets/user_detail_drawer.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  UserModel buildTestUser({
    String id = '0196ed40-0000-7000-8000-00000000000a',
    String name = 'Nguyễn Văn A',
    String phone = '0912345678',
    UserStatus status = UserStatus.active,
    num balance = 12500000,
    String bankName = 'Vietcombank',
    String bankAccount = '0332330072',
    List<UserLinkedBankModel>? linkedBanks,
  }) {
    return UserModel(
      id: id,
      name: name,
      phone: phone,
      email: 'usera@ewallet.vn',
      kycStatus: KycStatus.verified,
      status: status,
      balance: balance,
      bankName: bankName,
      bankAccount: bankAccount,
      linkedBanks: linkedBanks ??
          [
            UserLinkedBankModel(
              id: '0196ed40-0000-7000-8000-00000000000c',
              bankName: bankName,
              accountNumber: bankAccount,
              isDefault: true,
              status: 'ACTIVE',
            ),
          ],
      dailyLimit: 50000000,
      dailyUsed: 500000,
      monthlyLimit: 200000000,
      monthlyUsed: 1000000,
      createdAt: DateTime(2026, 1, 15, 8, 30),
      auditLogs: const [],
    );
  }

  testWidgets(
    'AdminTopupWithdrawDialog ở chế độ Nạp tiền hiển thị đầy đủ các trường, chọn nhanh chip mệnh giá và kiểm tra validation khi thiếu thông tin',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final user = buildTestUser(balance: 12500000);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => AdminTopupWithdrawDialog.showTopup(
                  context,
                  user: user,
                ),
                child: const Text('Mở Nạp Tiền'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở Nạp Tiền'));
      await tester.pumpAndSettle();

      // Kiểm tra các thành phần hiển thị ở chế độ Nạp tiền
      expect(find.text('Khởi Tạo Lệnh Nạp Tiền Vào Ví'), findsOneWidget);
      expect(find.text('Can thiệp Quản trị'), findsOneWidget);
      expect(find.text('VÍ THỤ HƯỞNG (CỘNG TIỀN)'), findsOneWidget);
      expect(find.text('Vietcombank **** 0072 (Mặc định)'), findsOneWidget);
      expect(find.text('Xác Nhận Nạp Tiền'), findsOneWidget);

      // Nhấp vào chip mệnh giá +500.000đ
      await tester.tap(find.text('+500.000đ'));
      await tester.pumpAndSettle();
      expect(find.text('500.000'), findsOneWidget);

      // Mở rộng ô nhập lý do khác
      await tester.tap(find.text('Hỗ trợ khách hàng nạp tiền theo yêu cầu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lý do nghiệp vụ khác...').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Nhập chi tiết lý do nghiệp vụ khác *'),
        findsOneWidget,
      );

      // Nhấn nút Xác Nhận Nạp Tiền khi chưa nhập lý do chi tiết -> báo lỗi validation
      await tester.tap(find.text('Xác Nhận Nạp Tiền'));
      await tester.pumpAndSettle();

      expect(
        find.text('Lý do thực hiện giao dịch bắt buộc và phải có tối thiểu 5 ký tự.'),
        findsOneWidget,
      );
      expect(find.text('Khởi Tạo Lệnh Nạp Tiền Vào Ví'), findsOneWidget);
      expect(user.balance, equals(12500000));
    },
  );

  testWidgets(
    'AdminTopupWithdrawDialog thực hiện Nạp tiền thành công và trả về AdminBankOpResult',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final user = buildTestUser(balance: 1000000);
      AdminBankOpResult? returnedResult;

      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, contains('/operations/topup'));
        expect(request.headers['Idempotency-Key'], isNotEmpty);

        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Nạp tiền giả lập thành công',
            'replayed': false,
            'data': {
              'transaction_id': 'TX-TOPUP-001',
              'operation_type': 'TOPUP',
              'status': 'SUCCESS',
              'amount': 500000,
              'fee': 0,
              'description': 'Admin hỗ trợ nạp tiền (REQ-2026-001)',
              'reason': 'Hỗ trợ khách hàng nạp tiền theo yêu cầu',
              'authorization_reference': 'REQ-2026-001',
              'user_id': user.id,
              'user_name': user.name,
              'user_phone': user.phone,
              'balance_before': 1000000,
              'balance_after': 1500000,
              'linked_bank_account_id': '0196ed40-0000-7000-8000-00000000000c',
              'bank_name': 'Vietcombank',
              'bank_account': '0332330072',
              'created_at': '2026-11-01T15:00:00Z',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final apiService = UserApiService(client: mockClient, token: 'mock_token');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  returnedResult = await AdminTopupWithdrawDialog.showTopup(
                    context,
                    user: user,
                    apiService: apiService,
                  );
                },
                child: const Text('Mở Nạp Tiền'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở Nạp Tiền'));
      await tester.pumpAndSettle();

      // Chọn số tiền 500.000đ
      await tester.tap(find.text('+500.000đ'));
      await tester.pumpAndSettle();

      // Nhập mật khẩu Admin
      await tester.enterText(
        find.widgetWithText(TextField, 'Nhập mật khẩu đăng nhập Admin để xác thực...'),
        'Admin@123',
      );
      await tester.pumpAndSettle();

      // Nhấn Xác Nhận Nạp Tiền
      await tester.tap(find.text('Xác Nhận Nạp Tiền'));
      await tester.pumpAndSettle();

      // Dialog đã đóng và trả về kết quả
      expect(find.text('Khởi Tạo Lệnh Nạp Tiền Vào Ví'), findsNothing);
      expect(returnedResult, isNotNull);
      expect(returnedResult!.transactionId, 'TX-TOPUP-001');
      expect(returnedResult!.balanceAfter, 1500000);
      expect(returnedResult!.isTopup, true);
    },
  );

  testWidgets(
    'AdminTopupWithdrawDialog ở chế độ Rút tiền hiển thị đúng nhãn và đóng khi nhấn Hủy Bỏ mà không đổi số dư',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final user = buildTestUser(balance: 8000000);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => AdminTopupWithdrawDialog.showWithdraw(
                  context,
                  user: user,
                ),
                child: const Text('Mở Rút Tiền'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở Rút Tiền'));
      await tester.pumpAndSettle();

      expect(find.text('Khởi Tạo Lệnh Rút Tiền Về Ngân Hàng'), findsOneWidget);
      expect(find.text('VÍ NGUỒN (TRỪ TIỀN)'), findsOneWidget);
      expect(find.text('Xác Nhận Rút Tiền'), findsOneWidget);

      // Nhấp vào chip mệnh giá -200.000đ
      await tester.tap(find.text('-200.000đ'));
      await tester.pumpAndSettle();
      expect(find.text('200.000'), findsOneWidget);

      // Nhấn Hủy Bỏ để đóng hộp thoại
      await tester.tap(find.text('Hủy Bỏ'));
      await tester.pumpAndSettle();

      expect(find.text('Khởi Tạo Lệnh Rút Tiền Về Ngân Hàng'), findsNothing);
      expect(user.balance, equals(8000000));
    },
  );

  testWidgets(
    'AdminTopupWithdrawDialog xử lý lỗi timeout gián đoạn mạng, giữ nguyên key và hiển thị nút Thử Lại Yêu Cầu',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final user = buildTestUser(balance: 5000000);

      final mockClient = MockClient((request) async {
        throw http.ClientException('Connection timeout');
      });
      final apiService = UserApiService(client: mockClient, token: 'mock_token');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => AdminTopupWithdrawDialog.showWithdraw(
                  context,
                  user: user,
                  apiService: apiService,
                ),
                child: const Text('Mở Rút Tiền'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở Rút Tiền'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('-200.000đ'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Nhập mật khẩu đăng nhập Admin để xác thực...'),
        'Admin@123',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xác Nhận Rút Tiền'));
      await tester.pumpAndSettle();

      // Kiểm tra hiển thị thông báo chưa rõ kết quả và nút Thử Lại Yêu Cầu
      expect(find.text('Thử Lại Yêu Cầu'), findsOneWidget);
      expect(
        find.textContaining('Hệ thống đang giữ nguyên mã chống trùng lặp'),
        findsOneWidget,
      );
      expect(find.text('Khởi Tạo Lệnh Rút Tiền Về Ngân Hàng'), findsOneWidget);
    },
  );

  testWidgets(
    'AdminTopupWithdrawDialog xử lý lỗi sai mật khẩu Admin (401), hiển thị thông báo lỗi và xóa ô mật khẩu',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final user = buildTestUser(balance: 5000000);

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'code': 401,
            'error_code': 'INVALID_ADMIN_PASSWORD',
            'message':
                'Mật khẩu xác nhận của Quản trị viên không chính xác. Bạn còn 4 lần thử',
          }),
          401,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final apiService = UserApiService(client: mockClient, token: 'mock_token');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => AdminTopupWithdrawDialog.showTopup(
                  context,
                  user: user,
                  apiService: apiService,
                ),
                child: const Text('Mở Nạp Tiền'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở Nạp Tiền'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('+500.000đ'));
      final passwordField = find.widgetWithText(
        TextField,
        'Nhập mật khẩu đăng nhập Admin để xác thực...',
      );
      await tester.enterText(passwordField, 'WrongPassword');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xác Nhận Nạp Tiền'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Mật khẩu xác nhận của Quản trị viên không chính xác. Bạn còn 4 lần thử',
        ),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(passwordField).controller?.text, isEmpty);
      expect(find.text('Khởi Tạo Lệnh Nạp Tiền Vào Ví'), findsOneWidget);
    },
  );

  testWidgets(
    'UserDetailDrawer hiển thị 2 nút Lệnh Nạp tiền và Lệnh Rút tiền, truyền kết quả qua onBankOpSuccess',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final activeUser = buildTestUser(status: UserStatus.active);
      AdminBankOpResult? receivedBankOpResult;

      final mockClient = MockClient((request) async {
        if (request.url.path.contains('/operations/topup')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'message': 'Nạp tiền giả lập thành công',
              'replayed': false,
              'data': {
                'transaction_id': 'TX-DRAWER-001',
                'operation_type': 'TOPUP',
                'status': 'SUCCESS',
                'amount': 500000,
                'fee': 0,
                'description': 'Admin hỗ trợ nạp tiền',
                'reason': 'Hỗ trợ khách hàng nạp tiền theo yêu cầu',
                'authorization_reference': 'REQ-2026-001',
                'user_id': activeUser.id,
                'user_name': activeUser.name,
                'user_phone': activeUser.phone,
                'balance_before': 12500000,
                'balance_after': 13000000,
                'linked_bank_account_id': '0196ed40-0000-7000-8000-00000000000c',
                'bank_name': 'Vietcombank',
                'bank_account': '0332330072',
                'created_at': '2026-11-01T15:30:00Z',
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
              'items': [],
              'pagination': {
                'total_items': 0,
                'total_pages': 1,
                'current_page': 1,
                'limit': 5,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final apiService = UserApiService(client: mockClient, token: 'token');

      // 1. Kiểm tra với tài khoản ACTIVE
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserDetailDrawer(
              user: activeUser,
              apiService: apiService,
              onClose: () {},
              onDeactivateTap: () {},
              onBankOpSuccess: (result) {
                receivedBankOpResult = result;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lệnh Nạp tiền'), findsOneWidget);
      expect(find.text('Lệnh Rút tiền'), findsOneWidget);

      // Nhấn Lệnh Nạp tiền -> mở hộp thoại Nạp tiền
      await tester.tap(find.text('Lệnh Nạp tiền'));
      await tester.pumpAndSettle();
      expect(find.text('Khởi Tạo Lệnh Nạp Tiền Vào Ví'), findsOneWidget);

      await tester.tap(find.text('+500.000đ'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Nhập mật khẩu đăng nhập Admin để xác thực...'),
        'Admin@123',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Xác Nhận Nạp Tiền'));
      await tester.pumpAndSettle();

      expect(receivedBankOpResult, isNotNull);
      expect(receivedBankOpResult!.transactionId, 'TX-DRAWER-001');
      expect(receivedBankOpResult!.balanceAfter, 13000000);

      // 2. Kiểm tra với tài khoản SUSPENDED (bị khóa) -> Vô hiệu hóa cả 2 nút
      final suspendedUser = buildTestUser(status: UserStatus.suspended);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UserDetailDrawer(
              user: suspendedUser,
              apiService: apiService,
              onClose: () {},
              onDeactivateTap: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lệnh Nạp tiền'));
      await tester.pumpAndSettle();
      expect(find.text('Khởi Tạo Lệnh Nạp Tiền Vào Ví'), findsNothing);

      await tester.tap(find.text('Lệnh Rút tiền'));
      await tester.pumpAndSettle();
      expect(find.text('Khởi Tạo Lệnh Rút Tiền Về Ngân Hàng'), findsNothing);
    },
  );
}
