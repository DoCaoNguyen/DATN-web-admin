import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_admin/app.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/theme/app_colors.dart';
import 'package:web_admin/core/theme/app_theme.dart';
import 'package:web_admin/core/theme/app_theme_controller.dart';
import 'package:web_admin/core/widgets/app_empty_state.dart';
import 'package:web_admin/core/widgets/app_search_input.dart';
import 'package:web_admin/core/widgets/app_shell.dart';
import 'package:web_admin/features/auth/data/auth_api_service.dart';
import 'package:web_admin/features/auth/data/auth_storage_service.dart';
import 'package:web_admin/features/auth/models/admin_session_model.dart';
import 'package:web_admin/features/auth/presentation/login_screen.dart';
import 'package:web_admin/features/merchant/presentation/widgets/merchant_ui.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';
import 'package:web_admin/features/transaction/models/transaction_model.dart';
import 'package:web_admin/features/transaction/presentation/transaction_detail_screen.dart';
import 'package:web_admin/features/user/data/user_api_service.dart';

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

    MockClient buildAdminThemeLifecycleMockClient() {
      return MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/api/v2/admin/auth/logout')) {
          return http.Response(
            jsonEncode({'status': 'success', 'message': 'Đăng xuất thành công'}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/v2/admin/auth/login')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'token': {
                  'access_token': 'access-token-relogin',
                  'refresh_token': 'refresh-token-relogin',
                },
                'admin_info': {
                  'user_id': 'ADM-1',
                  'email': 'admin@ewallet.com',
                  'full_name': 'Quản trị viên A',
                  'role': 'ADMIN',
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.endsWith('/api/v2/admin/reports/overview')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'code': 200,
              'data': {
                'overview': {'revenue': 6000},
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (path.contains('/api/v2/admin/dashboard/')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'code': 200,
              'data': {
                'period': {
                  'start_date': '2026-11-01',
                  'end_date': '2026-11-14',
                  'timezone': 'Asia/Ho_Chi_Minh',
                  'group_by': 'day',
                },
                'kpis': {
                  'total_transactions': 1,
                  'total_topup': 2500000,
                  'total_withdraw': 0,
                  'net_cashflow': 2500000,
                  'total_qr_payment': 0,
                },
                'status_distribution': [],
                'total_count': 1,
                'buckets': [
                  {
                    'bucket_key': '2026-11-01',
                    'label': '01/11',
                    'topup': 2500000,
                    'withdraw': 0,
                    'qr_payment': 0,
                    'net_flow': 2500000,
                    'count': 1,
                  },
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(
          jsonEncode({'status': 'success', 'data': {}}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
    }

    testWidgets(
      'WebAdminApp đang ở Dark Mode bấm Đăng xuất chuyển về LoginScreen ở Light Mode, giữ SharedPreferences dark và khôi phục Dark Mode khi đăng nhập lại',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        SharedPreferences.setMockInitialValues({
          AppThemeController.themePreferenceKey: 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        final storage = AuthStorageService(prefs: prefs);
        const initialSession = AdminSessionModel(
          accessToken: 'access-token-1',
          refreshToken: 'refresh-token-1',
          adminInfo: AdminInfo(
            userId: 'ADM-1',
            email: 'admin@ewallet.com',
            fullName: 'Quản trị viên A',
            role: 'ADMIN',
          ),
        );
        await storage.saveSession(initialSession);

        final mockClient = buildAdminThemeLifecycleMockClient();
        final readCache = AdminReadCache();
        final themeController = AppThemeController(
          initialMode: ThemeMode.dark,
          prefs: prefs,
        );
        addTearDown(themeController.dispose);

        await tester.pumpWidget(
          WebAdminApp(
            initialAuthenticated: true,
            initialSession: initialSession,
            authStorageService: storage,
            authApiService: AuthApiService(client: mockClient),
            userApiService: UserApiService(
              client: mockClient,
              token: initialSession.accessToken,
              cache: readCache,
            ),
            transactionApiService: TransactionApiService(
              client: mockClient,
              token: initialSession.accessToken,
              cache: readCache,
            ),
            readCache: readCache,
            themeController: themeController,
          ),
        );
        await tester.pumpAndSettle();

        // 1. Đang ở AdminShell với Dark Mode
        expect(find.byType(AdminShell), findsOneWidget);
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark,
        );
        expect(
          Theme.of(tester.element(find.byType(AdminShell))).brightness,
          Brightness.dark,
        );

        // 2. Bấm Đăng xuất -> LoginScreen phải hiển thị ở Light Mode nhưng SharedPreferences vẫn giữ 'dark'
        await tester.tap(find.byIcon(Icons.logout));
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.light,
        );
        expect(
          Theme.of(tester.element(find.byType(LoginScreen))).brightness,
          Brightness.light,
        );
        expect(
          prefs.getString(AppThemeController.themePreferenceKey),
          'dark',
        );

        final textFields =
            tester.widgetList<TextField>(find.byType(TextField)).toList();
        expect(textFields, hasLength(2));
        expect(textFields.first.style?.color, AppColors.textPrimary);
        expect(textFields.last.style?.color, AppColors.textPrimary);

        // 3. Đăng nhập lại thành công -> AdminShell tự khôi phục Dark Mode
        await tester.enterText(find.byType(TextField).first, 'admin@ewallet.com');
        await tester.enterText(find.byType(TextField).last, 'Admin@123456');
        await tester.tap(find.text('Đăng nhập'));
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();

        expect(find.byType(AdminShell), findsOneWidget);
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark,
        );
        expect(
          Theme.of(tester.element(find.byType(AdminShell))).brightness,
          Brightness.dark,
        );
      },
    );

    testWidgets(
      'WebAdminApp khởi động chưa đăng nhập khi SharedPreferences đang lưu dark vẫn mở LoginScreen ở Light Mode',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        SharedPreferences.setMockInitialValues({
          AppThemeController.themePreferenceKey: 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        final storage = AuthStorageService(prefs: prefs);
        final mockClient = buildAdminThemeLifecycleMockClient();

        await tester.pumpWidget(
          WebAdminApp(
            initialThemeMode: ThemeMode.dark,
            authStorageService: storage,
            authApiService: AuthApiService(client: mockClient),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.light,
        );
        expect(
          Theme.of(tester.element(find.byType(LoginScreen))).brightness,
          Brightness.light,
        );
        expect(
          prefs.getString(AppThemeController.themePreferenceKey),
          'dark',
        );
      },
    );
  });
}
