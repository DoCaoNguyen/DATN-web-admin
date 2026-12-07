import 'package:flutter_test/flutter_test.dart';
import 'package:web_admin/core/utils/date_time_utils.dart';

void main() {
  group('tryParseLocalDateTime & parseLocalDateTimeOrNow', () {
    test('chuyển chuỗi ISO-8601 UTC (Z) sang múi giờ cục bộ', () {
      final parsed = tryParseLocalDateTime('2026-11-12T01:15:09Z');
      final expected = DateTime.utc(2026, 11, 12, 1, 15, 9).toLocal();

      expect(parsed, isNotNull);
      expect(parsed!.isUtc, isFalse);
      expect(parsed, equals(expected));
    });

    test('xử lý chuỗi có khoảng trắng thừa và offset tường minh', () {
      final parsed = tryParseLocalDateTime('  2026-11-12T08:15:09+07:00  ');
      final expected = DateTime.utc(2026, 11, 12, 1, 15, 9).toLocal();

      expect(parsed, isNotNull);
      expect(parsed!.isUtc, isFalse);
      expect(parsed, equals(expected));
    });

    test('trả về null với giá trị null, rỗng hoặc sai định dạng', () {
      expect(tryParseLocalDateTime(null), isNull);
      expect(tryParseLocalDateTime(''), isNull);
      expect(tryParseLocalDateTime('   '), isNull);
      expect(tryParseLocalDateTime('not-a-date'), isNull);
    });

    test('chuyển đối tượng DateTime UTC đầu vào sang local', () {
      final utcInput = DateTime.utc(2026, 11, 12, 1, 15, 9);
      final parsed = tryParseLocalDateTime(utcInput);

      expect(parsed, isNotNull);
      expect(parsed!.isUtc, isFalse);
      expect(parsed, equals(utcInput.toLocal()));
    });

    test('parseLocalDateTimeOrNow dùng fallback local khi đầu vào không hợp lệ', () {
      final fixedUtcFallback = DateTime.utc(2026, 11, 12, 2, 0, 0);
      final parsed = parseLocalDateTimeOrNow(
        'invalid',
        nowProvider: () => fixedUtcFallback,
      );

      expect(parsed.isUtc, isFalse);
      expect(parsed, equals(fixedUtcFallback.toLocal()));
    });
  });

  group('formatDateOnly / formatDateTimeShort / formatDateTimeFull / formatTimeShort', () {
    test('zero-padding đúng chuẩn cho ngày giờ local có 1 chữ số', () {
      final localDt = DateTime(2026, 1, 2, 3, 4, 5);

      expect(formatDateOnly(localDt), '02/01/2026');
      expect(formatDateTimeShort(localDt), '02/01/2026 03:04');
      expect(formatDateTimeFull(localDt), '02/01/2026 03:04:05');
      expect(formatTimeShort(localDt), '03:04');
    });

    test('tự chuyển DateTime.utc sang local trước khi format, không chèn lúc hay GMT+7', () {
      final utcDt = DateTime.utc(2026, 11, 11, 18, 5, 9);
      final local = utcDt.toLocal();
      String two(int n) => n.toString().padLeft(2, '0');
      final d = '${two(local.day)}/${two(local.month)}/${local.year}';
      final hm = '${two(local.hour)}:${two(local.minute)}';
      final hms = '$hm:${two(local.second)}';

      expect(formatDateOnly(utcDt), d);
      expect(formatDateTimeShort(utcDt), '$d $hm');
      expect(formatDateTimeFull(utcDt), '$d $hms');
      expect(formatTimeShort(utcDt), hm);

      expect(formatDateTimeFull(utcDt), isNot(contains('lúc')));
      expect(formatDateTimeFull(utcDt), isNot(contains('GMT')));
    });
  });

  group('nowInVietnam / currentMonthRangeInVietnam / formatApiDate', () {
    test('tính đúng ngày đầu tháng đến hôm nay theo giờ Việt Nam (UTC+7)', () {
      // 2026-11-13T18:30:00Z = 2026-11-14T01:30:00+07:00
      final utcLateNight = DateTime.utc(2026, 11, 13, 18, 30, 0);
      final vnNow = nowInVietnam(utcLateNight);
      expect(vnNow.year, 2026);
      expect(vnNow.month, 11);
      expect(vnNow.day, 14);

      final range = currentMonthRangeInVietnam(utcLateNight);
      expect(formatApiDate(range.start), '2026-11-01');
      expect(formatApiDate(range.end), '2026-11-14');
    });
  });
}
