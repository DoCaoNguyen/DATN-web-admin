import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_admin/features/user/models/user_model.dart';
import 'package:web_admin/features/user/presentation/widgets/deactivate_dialog.dart';

void main() {
  final activeUser = UserModel(
    id: 'USR-001',
    name: 'Nguyễn Văn An',
    phone: '0912345678',
    email: 'nguyenvanan@gmail.com',
    kycStatus: KycStatus.verified,
    status: UserStatus.active,
    balance: 15000000,
    bankName: 'Vietcombank',
    bankAccount: '1012345678',
    dailyLimit: 50000000,
    dailyUsed: 5000000,
    monthlyLimit: 200000000,
    monthlyUsed: 25000000,
    createdAt: DateTime(2024, 1, 15),
    auditLogs: [],
  );

  final suspendedUser = UserModel(
    id: 'USR-002',
    name: 'Trần Mạc',
    phone: '0855313437',
    email: 'tranmac@gmail.com',
    kycStatus: KycStatus.verified,
    status: UserStatus.suspended,
    balance: 5421000,
    bankName: 'MB Bank',
    bankAccount: '9988776655',
    dailyLimit: 50000000,
    dailyUsed: 0,
    monthlyLimit: 200000000,
    monthlyUsed: 0,
    createdAt: DateTime(2024, 1, 20),
    auditLogs: [],
  );

  Widget buildTestWidget({
    required UserModel user,
    required void Function(String reason) onDeactivate,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              DeactivateUserDialog.show(
                context,
                user: user,
                onDeactivate: onDeactivate,
              );
            },
            child: const Text('Mở Dialog'),
          ),
        ),
      ),
    );
  }

  testWidgets('Khóa tài khoản: Yêu cầu bắt buộc nhập lý do trước khi kích hoạt nút bấm', (tester) async {
    String? submittedReason;

    await tester.pumpWidget(
      buildTestWidget(
        user: activeUser,
        onDeactivate: (reason) {
          submittedReason = reason;
        },
      ),
    );

    // Mở dialog
    await tester.tap(find.text('Mở Dialog'));
    await tester.pumpAndSettle();

    expect(find.text('Vô hiệu hóa tài khoản người dùng'), findsOneWidget);
    expect(
      find.text('Nhập lý do phong tỏa / vô hiệu hóa tài khoản (bắt buộc)...'),
      findsOneWidget,
    );

    // Tìm nút "Vô hiệu hóa tài khoản"
    final confirmBtnFinder = find.widgetWithText(ElevatedButton, 'Vô hiệu hóa tài khoản');
    expect(confirmBtnFinder, findsOneWidget);

    // Thử bấm khi chưa nhập lý do -> nút đang disabled, không được gọi callback
    await tester.tap(confirmBtnFinder);
    await tester.pumpAndSettle();
    expect(submittedReason, isNull);

    // Nhập lý do
    await tester.enterText(
      find.byType(TextField),
      'Phát hiện dấu hiệu gian lận thẻ tín dụng',
    );
    await tester.pumpAndSettle();

    // Bấm xác nhận
    await tester.tap(confirmBtnFinder);
    await tester.pumpAndSettle();

    expect(submittedReason, 'Phát hiện dấu hiệu gian lận thẻ tín dụng');
  });

  testWidgets('Mở khóa tài khoản: Yêu cầu bắt buộc nhập lý do (Phương án A) và truyền đúng lý do vào callback', (tester) async {
    String? submittedReason;

    await tester.pumpWidget(
      buildTestWidget(
        user: suspendedUser,
        onDeactivate: (reason) {
          submittedReason = reason;
        },
      ),
    );

    // Mở dialog
    await tester.tap(find.text('Mở Dialog'));
    await tester.pumpAndSettle();

    expect(find.text('Mở khóa tài khoản người dùng'), findsOneWidget);
    expect(
      find.text('Nhập lý do mở khóa tài khoản (bắt buộc)...'),
      findsOneWidget,
    );

    // Nút "Mở khóa tài khoản"
    final confirmBtnFinder = find.widgetWithText(ElevatedButton, 'Mở khóa tài khoản');
    expect(confirmBtnFinder, findsOneWidget);

    // Ban đầu chưa nhập lý do -> nút disabled, không bấm gửi lý do rỗng
    await tester.tap(confirmBtnFinder);
    await tester.pumpAndSettle();
    expect(submittedReason, isNull);

    // Nhập lý do mở khóa
    await tester.enterText(
      find.byType(TextField),
      'Khách hàng đã cung cấp CCCD và xác minh danh tính hợp lệ tại quầy',
    );
    await tester.pumpAndSettle();

    // Bấm xác nhận mở khóa
    await tester.tap(confirmBtnFinder);
    await tester.pumpAndSettle();

    expect(
      submittedReason,
      'Khách hàng đã cung cấp CCCD và xác minh danh tính hợp lệ tại quầy',
    );
  });
}
