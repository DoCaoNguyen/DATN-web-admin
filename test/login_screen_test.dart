import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_admin/core/theme/app_colors.dart';
import 'package:web_admin/core/theme/app_theme.dart';
import 'package:web_admin/features/auth/presentation/login_screen.dart';

void main() {
  group('LoginScreen Widget Tests', () {
    testWidgets('Giao diện hiển thị trường Email quản trị và Mật khẩu ở trạng thái rỗng', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LoginScreen(onLoginSuccess: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('E-Wallet Admin'), findsOneWidget);
      expect(find.text('Đăng nhập quản trị'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains('Email quản trị')),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains('Mật khẩu')),
        findsWidgets,
      );
      expect(find.text('email@ewallet.com'), findsOneWidget); // placeholder
      expect(find.text('Nhập mật khẩu'), findsOneWidget); // placeholder
      expect(find.text('Đăng nhập'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains('Môi trường: Phát triển cục bộ')),
        findsOneWidget,
      );
    });

    testWidgets('Hiển thị nhãn môi trường Thử nghiệm khi truyền nhãn môi trường tương ứng', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LoginScreen(
            onLoginSuccess: (_) {},
            environmentLabel: 'Thử nghiệm',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains('Môi trường: Thử nghiệm')),
        findsOneWidget,
      );
    });

    testWidgets('TC-07: Chặn gửi request và hiển thị lỗi inline khi để trống dữ liệu', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LoginScreen(onLoginSuccess: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Đăng nhập khi form rỗng
      await tester.tap(find.text('Đăng nhập'));
      await tester.pumpAndSettle();

      expect(find.text('Vui lòng nhập email quản trị'), findsOneWidget);
      expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
      expect(
        find.text('Không thể bỏ trống thông tin: Vui lòng điền đầy đủ email và mật khẩu quản trị.'),
        findsOneWidget,
      );
    });

    testWidgets('TC-06: Chặn gửi request và hiển thị lỗi khi email sai định dạng', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LoginScreen(onLoginSuccess: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      // Nhập email sai định dạng
      final emailField = find.byType(TextField).first;
      await tester.enterText(emailField, 'email_sai_dinh_dang');

      // Nhập mật khẩu
      final passwordField = find.byType(TextField).last;
      await tester.enterText(passwordField, '123456');

      // Tap Đăng nhập
      await tester.tap(find.text('Đăng nhập'));
      await tester.pumpAndSettle();

      expect(find.text('Định dạng email không hợp lệ'), findsWidgets);
    });

    testWidgets(
      'LoginScreen giữ nguyên Light Mode và màu chữ tối trên nền sáng ngay cả khi mount dưới AppTheme.darkTheme',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: LoginScreen(onLoginSuccess: (_) {}),
          ),
        );
        await tester.pumpAndSettle();

        final scaffoldFinder = find.descendant(
          of: find.byType(LoginScreen),
          matching: find.byType(Scaffold),
        );
        final scaffoldContext = tester.element(scaffoldFinder);
        expect(Theme.of(scaffoldContext).brightness, Brightness.light);

        final scaffold = tester.widget<Scaffold>(scaffoldFinder);
        expect(scaffold.backgroundColor, AppColors.background);

        final brandText = tester.widget<Text>(find.text('E-Wallet Admin'));
        expect(brandText.style?.color, AppColors.textPrimary);

        final titleText = tester.widget<Text>(find.text('Đăng nhập quản trị'));
        expect(titleText.style?.color, AppColors.textPrimary);

        final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
        expect(textFields, hasLength(2));
        for (final field in textFields) {
          expect(field.style?.color, AppColors.textPrimary);
          expect(field.decoration?.fillColor, Colors.white);
        }
      },
    );
  });
}
