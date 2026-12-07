import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';
import 'package:web_admin/features/user/models/user_model.dart';
import 'package:web_admin/features/user/presentation/widgets/create_user_dialog.dart';

void main() {
  testWidgets(
    'CreateUserDialog validates fields, prevents duplicate submit while loading, and preserves form data on HTTP 409',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var callCount = 0;
      Completer<UserCreateResult>? pendingCompleter;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CreateUserDialog(
              onCreate: ({
                required String fullName,
                required String phone,
                required String email,
                required String reason,
              }) {
                callCount++;
                return pendingCompleter!.future;
              },
            ),
          ),
        ),
      );

      // Không chứa các trường cấm
      expect(find.text('Mật khẩu *'), findsNothing);
      expect(find.text('Mật khẩu Admin *'), findsNothing);
      expect(find.text('Số dư *'), findsNothing);
      expect(find.byType(TextFormField), findsNWidgets(4));

      // Submit rỗng kích hoạt validate và không gọi API
      await tester.tap(find.byKey(const Key('create_user_submit_button')));
      await tester.pump();
      expect(callCount, 0);
      expect(find.text('Họ và tên cần từ 2 đến 50 ký tự.'), findsOneWidget);
      expect(
        find.text(
          'Số điện thoại phải gồm 10 số và bắt đầu bằng 03, 05, 07, 08 hoặc 09.',
        ),
        findsOneWidget,
      );
      expect(find.text('Địa chỉ email không đúng định dạng.'), findsOneWidget);
      expect(
        find.text('Lý do tạo tài khoản cần từ 5 đến 500 ký tự.'),
        findsOneWidget,
      );

      // Điền thông tin hợp lệ
      await tester.enterText(
        find.byKey(const Key('create_user_full_name')),
        'Trần Thị Minh Tâm',
      );
      await tester.enterText(
        find.byKey(const Key('create_user_phone')),
        '0988776655',
      );
      await tester.enterText(
        find.byKey(const Key('create_user_email')),
        'minhtam@example.vn',
      );
      await tester.enterText(
        find.byKey(const Key('create_user_reason')),
        'Khởi tạo tài khoản người dùng mới qua Admin',
      );

      // Submit giữ trạng thái loading và chặn nhấn đúp
      pendingCompleter = Completer<UserCreateResult>();
      await tester.tap(find.byKey(const Key('create_user_submit_button')));
      await tester.pump();

      expect(callCount, 1);
      expect(find.text('Đang tạo...'), findsOneWidget);

      await tester.tap(find.byKey(const Key('create_user_submit_button')));
      await tester.pump();
      expect(callCount, 1);

      // Giả lập lỗi 409 Conflict từ API
      pendingCompleter.completeError(
        const UserApiException(
          'Số điện thoại đã được đăng ký bởi tài khoản khác',
          statusCode: 409,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('create_user_error_box')), findsOneWidget);
      expect(
        find.text('Số điện thoại đã được đăng ký bởi tài khoản khác'),
        findsOneWidget,
      );
      expect(find.text('Trần Thị Minh Tâm'), findsOneWidget);
      expect(find.text('0988776655'), findsOneWidget);
      expect(find.text('minhtam@example.vn'), findsOneWidget);
    },
  );

  testWidgets(
    'CreateUserDialog pops UserCreateResult when onCreate resolves successfully',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      UserCreateResult? dialogOutcome;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  dialogOutcome = await CreateUserDialog.show(
                    context,
                    onCreate: ({
                      required String fullName,
                      required String phone,
                      required String email,
                      required String reason,
                    }) async => UserCreateResult(
                      user: UserModel(
                        id: 'U-NEW-1',
                        name: fullName,
                        phone: phone,
                        email: email,
                        kycStatus: KycStatus.unverified,
                        status: UserStatus.active,
                        balance: 0,
                        bankName: 'Chưa liên kết',
                        bankAccount: '',
                        dailyLimit: 50000000,
                        dailyUsed: 0,
                        monthlyLimit: 200000000,
                        monthlyUsed: 0,
                        createdAt: DateTime(2026, 11, 15),
                        auditLogs: const [],
                      ),
                      emailSent: true,
                    ),
                  );
                },
                child: const Text('Mở Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở Dialog'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('create_user_full_name')),
        'Lê Văn An',
      );
      await tester.enterText(
        find.byKey(const Key('create_user_phone')),
        '0912345679',
      );
      await tester.enterText(
        find.byKey(const Key('create_user_email')),
        'levanan@example.vn',
      );
      await tester.enterText(
        find.byKey(const Key('create_user_reason')),
        'Tạo mới theo yêu cầu của khách hàng',
      );

      await tester.tap(find.byKey(const Key('create_user_submit_button')));
      await tester.pumpAndSettle();

      expect(dialogOutcome, isNotNull);
      expect(dialogOutcome!.id, 'U-NEW-1');
      expect(dialogOutcome!.fullName, 'Lê Văn An');
      expect(dialogOutcome!.emailSent, isTrue);
    },
  );
}
