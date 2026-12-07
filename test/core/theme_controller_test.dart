import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_admin/core/theme/app_colors.dart';
import 'package:web_admin/core/theme/app_theme.dart';
import 'package:web_admin/core/theme/app_theme_controller.dart';
import 'package:web_admin/core/widgets/app_empty_state.dart';
import 'package:web_admin/core/widgets/app_search_input.dart';
import 'package:web_admin/features/merchant/presentation/widgets/merchant_ui.dart';
import 'package:web_admin/features/transaction/models/transaction_model.dart';
import 'package:web_admin/features/transaction/presentation/transaction_detail_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppThemeController Unit Tests', () {
    test('Khởi tạo mặc định là ThemeMode.light khi chưa có cấu hình', () {
      final controller = AppThemeController();
      expect(controller.value, ThemeMode.light);
      expect(controller.isDarkMode, isFalse);
    });

    test('Chuyển đổi toggleTheme từ light sang dark và lưu vào SharedPreferences', () async {
      final controller = AppThemeController();
      await controller.toggleTheme();

      expect(controller.value, ThemeMode.dark);
      expect(controller.isDarkMode, isTrue);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AppThemeController.themePreferenceKey), 'dark');
    });

    test('Chuyển đổi toggleTheme từ dark sang light và lưu vào SharedPreferences', () async {
      final controller = AppThemeController(initialMode: ThemeMode.dark);
      await controller.toggleTheme();

      expect(controller.value, ThemeMode.light);
      expect(controller.isDarkMode, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AppThemeController.themePreferenceKey), 'light');
    });

    test('loadSavedThemeMode khôi phục chính xác trạng thái từ SharedPreferences', () async {
      // Khi rỗng -> mặc định light
      final defaultMode = await AppThemeController.loadSavedThemeMode();
      expect(defaultMode, ThemeMode.light);

      // Khi lưu 'dark' -> load ra dark
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppThemeController.themePreferenceKey, 'dark');

      final loadedMode = await AppThemeController.loadSavedThemeMode();
      expect(loadedMode, ThemeMode.dark);
    });
  });

  group('Dark Mode Widget Synchronization Tests', () {
    testWidgets(
      'Core widgets, MerchantPanel/merchantText và TransactionDetailScreen đồng bộ màu nền & chữ trong Dark Mode',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final sampleTx = TransactionModel(
          id: 'TXN-DARK-001',
          type: TransactionType.transfer,
          status: TransactionStatus.success,
          amount: 250000,
          fee: 0,
          senderName: 'Nguyễn Văn A',
          senderPhone: '0901112233',
          receiverName: 'Trần Thị B',
          receiverPhone: '0904445566',
          paymentMethod: 'Ví điện tử',
          description: 'Chuyển tiền kiểm thử Dark Mode',
          createdAt: DateTime(2026, 11, 19, 10, 30),
          isBalanceConsistent: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    AppSearchInput(onChanged: (_) {}),
                    const AppEmptyState(title: 'Trạng thái rỗng Dark Mode'),
                    MerchantPanel(
                      color: merchantTint,
                      child: merchantText('Tiêu đề Merchant Dark Mode'),
                    ),
                    TransactionDetailScreen(
                      transaction: sampleTx,
                      onBack: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Trạng thái rỗng Dark Mode'), findsOneWidget);
        expect(find.text('Tiêu đề Merchant Dark Mode'), findsOneWidget);
        expect(find.text('TXN-DARK-001'), findsWidgets);

        // Xác minh merchantText tự động chuyển từ merchantInk (#152238) sang darkTextPrimary (#F8FAFC)
        final merchantTextWidget = tester.widget<Text>(
          find.text('Tiêu đề Merchant Dark Mode'),
        );
        expect(merchantTextWidget.style?.color, AppColors.darkTextPrimary);
      },
    );
  });
}
