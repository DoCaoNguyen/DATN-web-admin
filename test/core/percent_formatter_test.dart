import 'package:flutter_test/flutter_test.dart';
import 'package:web_admin/core/utils/percent_formatter.dart';

void main() {
  group('percent_formatter', () {
    test('trả đúng 0% và 100% cho các trường hợp biên tuyệt đối', () {
      expect(formatAdaptivePercentFromRatio(0, 0), '0%');
      expect(formatAdaptivePercentFromRatio(0, 100), '0%');
      expect(formatAdaptivePercentFromRatio(-1, 100), '0%');
      expect(formatAdaptivePercentFromRatio(100, 100), '100%');
      expect(formatAdaptivePercentFromRatio(120, 100), '100%');

      expect(formatAdaptivePercentGroup([0, 0, 0], 0), ['0%', '0%', '0%']);
      expect(formatAdaptivePercentGroup([50, 0, 0], 50), ['100%', '0%', '0%']);
    });

    test('tăng độ chính xác tự động để không làm tròn giả lên 100% hoặc về 0%', () {
      expect(formatAdaptivePercentFromRatio(36456, 36463), '99.98%');
      expect(formatAdaptivePercentFromRatio(9999, 10000), '99.99%');
      expect(formatAdaptivePercentFromRatio(10000, 100000000), '0.01%');
      expect(formatAdaptivePercentFromRatio(999000000, 1000000000), '99.9%');

      expect(
        formatAdaptivePercentGroup([91683, 2, 4], 91689),
        ['99.993%', '0.002%', '0.004%'],
      );
      expect(
        formatAdaptivePercentGroup([91676, 1, 1], 91678),
        ['99.998%', '0.001%', '0.001%'],
      );
      expect(
        formatAdaptivePercentGroup([9, 1, 0], 10),
        ['90%', '10%', '0%'],
      );
    });

    test('fallback ngưỡng >99.999999% / <0.000001% khi vượt 6 chữ số thập phân', () {
      expect(
        formatAdaptivePercentFromRatio(999999999, 1000000000),
        '>99.999999%',
      );
      expect(
        formatAdaptivePercentFromRatio(1, 1000000000),
        '<0.000001%',
      );
    });

    test('formatAdaptivePercentValue xử lý null, số nguyên, số thập phân và giá trị sát biên', () {
      expect(formatAdaptivePercentValue(null), 'Chưa đủ dữ liệu');
      expect(formatAdaptivePercentValue(0), '0%');
      expect(formatAdaptivePercentValue(100), '100%');
      expect(formatAdaptivePercentValue(99.17), '99.17%');
      expect(formatAdaptivePercentValue(99.98080245), '99.98%');
      expect(formatAdaptivePercentValue(99.998), '99.998%');
      expect(formatAdaptivePercentValue(0.001), '0.001%');
      expect(formatAdaptivePercentValue(99.9999999), '>99.999999%');
      expect(formatAdaptivePercentValue(0.0000001), '<0.000001%');
    });
  });
}
