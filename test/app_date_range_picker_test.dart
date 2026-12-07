import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/utils/date_time_utils.dart';
import 'package:web_admin/core/widgets/app_date_range_picker.dart';
import 'package:web_admin/features/dashboard/presentation/dashboard_screen.dart';
import 'package:web_admin/features/transaction/data/transaction_api_service.dart';

String _fmt(DateTime d) {
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '$dd/$mm/${d.year}';
}

void main() {
  group('AppDateRangePicker Popover & Interaction Tests', () {
    testWidgets(
      'Mặc định hiển thị từ ngày 01 tháng hiện tại đến hôm nay theo giờ Việt Nam và mở popover 2 cột',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final defaultRange = currentMonthRangeInVietnam();

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: AppDateRangePicker(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('${_fmt(defaultRange.start)} – ${_fmt(defaultRange.end)}'),
          findsOneWidget,
        );

        // Tap mở popover -> không crash/treo
        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('CHỌN NHANH'), findsOneWidget);
        expect(find.text('Hôm nay'), findsOneWidget);
        expect(find.text('7 ngày qua'), findsOneWidget);
        expect(find.text('30 ngày qua'), findsOneWidget);
        expect(find.text('Tháng này'), findsOneWidget);
        expect(find.text('Tháng trước'), findsOneWidget);
        expect(find.text('Năm nay'), findsOneWidget);
        expect(find.text('Toàn thời gian'), findsOneWidget);
        expect(
          find.text('Tháng ${defaultRange.start.month}, ${defaultRange.start.year}'),
          findsOneWidget,
        );
        expect(find.text('Hủy'), findsOneWidget);
        expect(find.text('Áp dụng'), findsOneWidget);

        // Đóng popover bằng tap ra ngoài barrier
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.text('CHỌN NHANH'), findsNothing);
      },
    );

    testWidgets(
      'Chuyển tháng, chọn ngày thủ công không gọi API cho đến khi nhấn Áp dụng; nhấn Hủy giữ nguyên khoảng cũ; Tháng này về 01/MM -> hôm nay',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        DateTime? selectedStart;
        DateTime? selectedEnd;
        int callbackCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: AppDateRangePicker(
                  initialStartDate: DateTime(2026, 1, 1),
                  initialEndDate: DateTime(2026, 1, 20),
                  onDateRangeSelected: (start, end) {
                    callbackCount++;
                    selectedStart = start;
                    selectedEnd = end;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Mở popover -> chọn ngày thủ công 05/01 - 15/01 -> bấm Hủy -> không gọi callback, giữ nguyên 01/01 - 20/01
        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();

        await tester.tap(find.text('5').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('15').first);
        await tester.pumpAndSettle();
        expect(find.textContaining('05/01/2026 – 15/01/2026'), findsOneWidget);
        expect(callbackCount, 0);

        await tester.tap(find.text('Hủy'));
        await tester.pumpAndSettle();
        expect(callbackCount, 0);
        expect(find.text('01/01/2026 – 20/01/2026'), findsOneWidget);

        // 2. Mở lại -> chọn ngày ngược (15 trước rồi 5 sau) -> tự hoán đổi thành 05/01 - 15/01 -> chọn preset Tháng này -> Áp dụng
        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();

        await tester.tap(find.text('15').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('5').first);
        await tester.pumpAndSettle();
        expect(find.textContaining('05/01/2026 – 15/01/2026'), findsOneWidget);

        await tester.tap(find.text('Tháng này'));
        await tester.pumpAndSettle();
        expect(callbackCount, 0);

        await tester.tap(find.text('Áp dụng'));
        await tester.pumpAndSettle();

        final expectedRange = currentMonthRangeInVietnam();
        expect(callbackCount, 1);
        expect(selectedStart, expectedRange.start);
        expect(selectedEnd, expectedRange.end);
        expect(
          find.text('${_fmt(expectedRange.start)} – ${_fmt(expectedRange.end)}'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Popover co giãn thích ứng trên màn hình hẹp và ngắn (không overflow)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(420, 620);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final defaultRange = currentMonthRangeInVietnam();

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(child: AppDateRangePicker()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('CHỌN NHANH'), findsOneWidget);
        expect(
          find.text('Tháng ${defaultRange.start.month}, ${defaultRange.start.year}'),
          findsOneWidget,
        );
        expect(find.text('Áp dụng'), findsOneWidget);
      },
    );

    testWidgets(
      'Tích hợp thực tế trên DashboardScreen: mở và áp dụng lọc ngày không bị treo UI',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        int apiCalls = 0;
        final mockClient = MockClient((request) async {
          apiCalls++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'code': 200,
              'data': {
                'items': [],
                'pagination': {
                  'total_items': 0,
                  'total_pages': 1,
                  'current_page': 1,
                  'limit': 100,
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });

        final txService = TransactionApiService(
          client: mockClient,
          token: 'test_token',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DashboardScreen(transactionApiService: txService),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final initialCalls = apiCalls;
        expect(find.byType(AppDateRangePicker), findsOneWidget);

        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('CHỌN NHANH'), findsOneWidget);

        await tester.tap(find.text('7 ngày qua'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Áp dụng'));
        await tester.pumpAndSettle();

        expect(find.text('CHỌN NHANH'), findsNothing);
        expect(apiCalls, greaterThan(initialCalls));

        // Mở lại popover -> xác minh mục "7 ngày qua" vẫn đang được giữ chọn (nền xanh 0xFF0052CC, chữ trắng) chứ không nhảy về "Tháng này"
        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();

        final selected7DaysText = tester.widget<Text>(find.text('7 ngày qua'));
        final thisMonthText = tester.widget<Text>(find.text('Tháng này'));
        expect(selected7DaysText.style?.color, Colors.white);
        expect(thisMonthText.style?.color, isNot(Colors.white));
      },
    );

    testWidgets(
      'Nhấn preset Toàn thời gian chọn mốc 01/01/2022 đến hôm nay theo giờ Việt Nam',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        DateTime? selectedStart;
        DateTime? selectedEnd;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: AppDateRangePicker(
                  onDateRangeSelected: (start, end) {
                    selectedStart = start;
                    selectedEnd = end;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Toàn thời gian'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Áp dụng'));
        await tester.pumpAndSettle();

        final todayVn = nowInVietnam();
        final expectedEnd = DateTime(todayVn.year, todayVn.month, todayVn.day);
        expect(selectedStart, DateTime(2022, 1, 1));
        expect(selectedEnd, expectedEnd);
        expect(
          find.text('01/01/2022 – ${_fmt(expectedEnd)}'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Mở chế độ Tháng từ cả tiêu đề lịch lẫn dòng Khoảng thời gian đã chọn, chuyển lên Năm, lật trang năm < / > và quay lại chế độ Ngày',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // 06/12/2026 10:00 giờ Việt Nam (03:00 UTC)
        DateTime fixedNow() => DateTime.utc(2026, 12, 6, 3, 0);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: AppDateRangePicker(nowProvider: fixedNow),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();

        // 1. Nhấn tiêu đề lịch trái ("Tháng 12, 2026") -> mở chế độ Tháng của 2026
        expect(find.text('Tháng 12, 2026'), findsOneWidget);
        expect(find.text('Tháng 1, 2027'), findsOneWidget);
        await tester.tap(find.text('Tháng 12, 2026'));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('month_picker_year_header')), findsOneWidget);
        expect(find.text('2026'), findsOneWidget);

        // 2. Nhấn lại dòng Khoảng thời gian đã chọn -> quay về chế độ Ngày
        await tester.tap(find.byKey(const ValueKey('selected_range_drill_trigger')));
        await tester.pumpAndSettle();
        expect(find.text('Tháng 12, 2026'), findsOneWidget);

        // 3. Nhấn tiêu đề lịch phải ("Tháng 1, 2027") khi đang ở tháng 12/2026 -> tự chặn trần về 2026
        await tester.tap(find.text('Tháng 1, 2027'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('month_picker_year_header')), findsOneWidget);
        expect(find.text('2026'), findsOneWidget);

        // 4. Quay về Ngày rồi mở lại bằng dòng Khoảng thời gian đã chọn
        await tester.tap(find.byKey(const ValueKey('selected_range_drill_trigger')));
        await tester.pumpAndSettle();
        expect(find.text('Tháng 12, 2026'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('selected_range_drill_trigger')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('month_picker_year_header')), findsOneWidget);

        // 5. Nhấn tiêu đề năm "2026" -> lên chế độ Năm (2020 – 2031) và lật trang < / >
        await tester.tap(find.byKey(const ValueKey('month_picker_year_header')));
        await tester.pumpAndSettle();
        expect(find.text('2020 – 2031'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('year_picker_prev_page')));
        await tester.pumpAndSettle();
        expect(find.text('2008 – 2019'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('year_picker_next_page')));
        await tester.pumpAndSettle();
        expect(find.text('2020 – 2031'), findsOneWidget);

        // 6. Nhấn preset nhanh bên CHỌN NHANH từ chế độ Năm -> tự quay về chế độ Ngày
        await tester.tap(find.text('7 ngày qua'));
        await tester.pumpAndSettle();
        expect(find.text('2020 – 2031'), findsNothing);
        expect(find.text('Tháng 11, 2026'), findsOneWidget);
        expect(find.text('Tháng 12, 2026'), findsOneWidget);
      },
    );

    testWidgets(
      'Lưới 12 Tháng và 12 Năm khóa tháng/năm tương lai (mốc 15/06/2026), khóa nút > và không overflow ở Dark Mode & màn hình hẹp 420x620',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(420, 620);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // 15/06/2026 10:00 giờ Việt Nam (03:00 UTC)
        DateTime midYearNow() => DateTime.utc(2026, 6, 15, 3, 0);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: Center(
                child: AppDateRangePicker(nowProvider: midYearNow),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Mở lưới 12 Tháng của năm 2026
        await tester.tap(find.text('Tháng 6, 2026'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (int m = 1; m <= 12; m++) {
          expect(find.text('Tháng $m'), findsOneWidget);
          final ink = tester.widget<InkWell>(
            find.byKey(ValueKey('month_cell_2026_$m')),
          );
          if (m <= 6) {
            expect(ink.onTap, isNotNull, reason: 'Tháng $m <= 6 phải chọn được');
          } else {
            expect(ink.onTap, isNull, reason: 'Tháng $m > 6 phải bị khóa');
          }
        }

        // Nút > ở năm hiện tại 2026 bị khóa, nút < hoạt động
        final nextYearBtn = tester.widget<IconButton>(
          find.byKey(const ValueKey('month_picker_next_year')),
        );
        final prevYearBtn = tester.widget<IconButton>(
          find.byKey(const ValueKey('month_picker_prev_year')),
        );
        expect(nextYearBtn.onPressed, isNull);
        expect(prevYearBtn.onPressed, isNotNull);

        // Nhấn vào tháng tương lai (Tháng 7) không đổi khoảng tạm và vẫn ở lưới Tháng
        await tester.tap(find.byKey(const ValueKey('month_cell_2026_7')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('month_picker_year_header')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('selected_range_drill_trigger')),
            matching: find.text('01/06/2026 – 15/06/2026'),
          ),
          findsOneWidget,
        );

        // Lên lưới 12 Năm (2020 – 2031) trên màn hình hẹp 420x620 + Dark Mode
        await tester.tap(find.byKey(const ValueKey('month_picker_year_header')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('2020 – 2031'), findsOneWidget);

        for (int y = 2020; y <= 2031; y++) {
          expect(find.text('$y'), findsOneWidget);
          final ink = tester.widget<InkWell>(
            find.byKey(ValueKey('year_cell_$y')),
          );
          if (y <= 2026) {
            expect(ink.onTap, isNotNull, reason: 'Năm $y <= 2026 phải chọn được');
          } else {
            expect(ink.onTap, isNull, reason: 'Năm $y > 2026 phải bị khóa');
          }
        }

        // Nút > ở trang 2020 – 2031 bị khóa vì trang kế 2032 – 2043 hoàn toàn thuộc tương lai
        final nextPageBtn = tester.widget<IconButton>(
          find.byKey(const ValueKey('year_picker_next_page')),
        );
        final prevPageBtn = tester.widget<IconButton>(
          find.byKey(const ValueKey('year_picker_prev_page')),
        );
        expect(nextPageBtn.onPressed, isNull);
        expect(prevPageBtn.onPressed, isNotNull);

        // Nhấn vào năm tương lai (2027) không đổi khoảng tạm và vẫn ở lưới Năm
        await tester.tap(find.byKey(const ValueKey('year_cell_2027')));
        await tester.pumpAndSettle();
        expect(find.text('2020 – 2031'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('selected_range_drill_trigger')),
            matching: find.text('01/06/2026 – 15/06/2026'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Chọn Năm quá khứ (2022), Năm hiện tại (cắt hôm nay & khớp Năm nay), Tháng 2 năm nhuận (2024), Tháng hiện tại (khớp Tháng này), chỉ gọi callback khi Áp dụng và giữ nguyên khi Hủy',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // 06/12/2026 10:00 giờ Việt Nam (03:00 UTC)
        DateTime fixedNow() => DateTime.utc(2026, 12, 6, 3, 0);

        DateTime? selectedStart;
        DateTime? selectedEnd;
        int callbackCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: AppDateRangePicker(
                  nowProvider: fixedNow,
                  onDateRangeSelected: (start, end) {
                    callbackCount++;
                    selectedStart = start;
                    selectedEnd = end;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Chọn năm quá khứ 2022 -> tự set 01/01/2022 – 31/12/2022, bỏ highlight Tháng này, xuống lưới Tháng 2022, chưa gọi callback -> nhấn Áp dụng
        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('selected_range_drill_trigger')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('month_picker_year_header')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('year_cell_2022')));
        await tester.pumpAndSettle();

        expect(callbackCount, 0);
        expect(find.byKey(const ValueKey('month_picker_year_header')), findsOneWidget);
        expect(find.text('2022'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('selected_range_drill_trigger')),
            matching: find.text('01/01/2022 – 31/12/2022'),
          ),
          findsOneWidget,
        );
        expect(tester.widget<Text>(find.text('Tháng này')).style?.color, isNot(Colors.white));

        await tester.tap(find.text('Áp dụng'));
        await tester.pumpAndSettle();

        expect(callbackCount, 1);
        expect(selectedStart, DateTime(2022, 1, 1));
        expect(selectedEnd, DateTime(2022, 12, 31));
        expect(find.text('01/01/2022 – 31/12/2022'), findsOneWidget);

        // 2. Mở lại Popover -> mặc định ở chế độ Ngày đồng bộ T1/2022 & T12/2022
        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();
        expect(find.text('Tháng 1, 2022'), findsOneWidget);
        expect(find.text('Tháng 12, 2022'), findsOneWidget);

        // Chọn năm hiện tại 2026 -> tự cắt hôm nay 01/01/2026 – 06/12/2026 & highlight Năm nay -> nhấn Hủy giữ nguyên 2022
        await tester.tap(find.text('Tháng 1, 2022'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('month_picker_year_header')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('year_cell_2026')));
        await tester.pumpAndSettle();

        expect(callbackCount, 1);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('selected_range_drill_trigger')),
            matching: find.text('01/01/2026 – 06/12/2026'),
          ),
          findsOneWidget,
        );
        expect(tester.widget<Text>(find.text('Năm nay')).style?.color, Colors.white);

        await tester.tap(find.text('Hủy'));
        await tester.pumpAndSettle();
        expect(callbackCount, 1);
        expect(find.text('01/01/2022 – 31/12/2022'), findsOneWidget);

        // 3. Chọn tháng 2 năm nhuận 2024 -> 01/02/2024 – 29/02/2024 và quay về chế độ Ngày -> Áp dụng
        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('selected_range_drill_trigger')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('month_picker_year_header')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('year_cell_2024')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('month_cell_2024_2')));
        await tester.pumpAndSettle();

        expect(find.text('Tháng 2, 2024'), findsOneWidget);
        expect(find.text('Tháng 3, 2024'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('selected_range_drill_trigger')),
            matching: find.text('01/02/2024 – 29/02/2024'),
          ),
          findsOneWidget,
        );
        expect(callbackCount, 1);

        await tester.tap(find.text('Áp dụng'));
        await tester.pumpAndSettle();
        expect(callbackCount, 2);
        expect(selectedStart, DateTime(2024, 2, 1));
        expect(selectedEnd, DateTime(2024, 2, 29));
        expect(find.text('01/02/2024 – 29/02/2024'), findsOneWidget);

        // 4. Chọn tháng hiện tại (Tháng 12, 2026) -> 01/12/2026 – 06/12/2026 & đồng bộ preset Tháng này -> Áp dụng
        await tester.tap(find.byType(AppDateRangePicker));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('selected_range_drill_trigger')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('month_picker_year_header')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('year_cell_2026')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('month_cell_2026_12')));
        await tester.pumpAndSettle();

        expect(find.text('Tháng 12, 2026'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('selected_range_drill_trigger')),
            matching: find.text('01/12/2026 – 06/12/2026'),
          ),
          findsOneWidget,
        );
        expect(tester.widget<Text>(find.text('Tháng này')).style?.color, Colors.white);

        await tester.tap(find.text('Áp dụng'));
        await tester.pumpAndSettle();
        expect(callbackCount, 3);
        expect(selectedStart, DateTime(2026, 12, 1));
        expect(selectedEnd, DateTime(2026, 12, 6));
        expect(find.text('01/12/2026 – 06/12/2026'), findsOneWidget);
      },
    );
  });
}
