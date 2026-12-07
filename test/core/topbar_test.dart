import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_admin/core/theme/app_theme.dart';
import 'package:web_admin/core/widgets/topbar.dart';

void main() {
  Widget buildTestTopbar({ThemeMode themeMode = ThemeMode.light}) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: const Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: Topbar(
            title: 'Cấu hình phí & chiết khấu',
            subtitle: 'Biểu phí chung, xem trước và lịch sử cập nhật',
            adminName: 'Administrator',
            adminEmail: 'admin@ewallet.com',
          ),
        ),
      ),
    );
  }

  testWidgets('Bấm chuông thông báo hiển thị thông điệp Tính năng đang phát triển', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildTestTopbar());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.notifications_none), findsOneWidget);
    expect(find.text('Tính năng đang phát triển'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('topbar_notification_button')));
    await tester.pumpAndSettle();

    expect(find.text('Tính năng đang phát triển'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Bấm lại chuông để đóng popover
    await tester.tap(find.byKey(const ValueKey('topbar_notification_button')));
    await tester.pumpAndSettle();

    expect(find.text('Tính năng đang phát triển'), findsNothing);

    // Mở lại và bấm ra ngoài để đóng popover
    await tester.tap(find.byKey(const ValueKey('topbar_notification_button')));
    await tester.pumpAndSettle();
    expect(find.text('Tính năng đang phát triển'), findsOneWidget);

    await tester.tap(find.text('Cấu hình phí & chiết khấu'));
    await tester.pumpAndSettle();
    expect(find.text('Tính năng đang phát triển'), findsNothing);
  });

  testWidgets('Chuông thông báo hoạt động ổn định trong Dark Mode', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildTestTopbar(themeMode: ThemeMode.dark));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.notifications_none));
    await tester.pumpAndSettle();

    expect(find.text('Tính năng đang phát triển'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
