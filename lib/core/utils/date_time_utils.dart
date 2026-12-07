String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Parses [raw] into a local [DateTime], returning `null` if [raw] is null,
/// empty, or not a valid ISO-8601 date-time string.
DateTime? tryParseLocalDateTime(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw.toLocal();

  final rawText = raw.toString().trim();
  if (rawText.isEmpty) return null;

  return DateTime.tryParse(rawText)?.toLocal();
}

/// Parses [raw] into a local [DateTime], falling back to current local time
/// (or [nowProvider] if supplied) when parsing fails.
DateTime parseLocalDateTimeOrNow(
  dynamic raw, {
  DateTime Function()? nowProvider,
}) {
  return tryParseLocalDateTime(raw) ??
      (nowProvider?.call() ?? DateTime.now()).toLocal();
}

/// Formats [dt] in local time as `dd/MM/yyyy`.
String formatDateOnly(DateTime dt) {
  final local = dt.toLocal();
  final y = local.year.toString().padLeft(4, '0');
  return '${_twoDigits(local.day)}/${_twoDigits(local.month)}/$y';
}

/// Formats [dt] in local time as `dd/MM/yyyy HH:mm`.
String formatDateTimeShort(DateTime dt) {
  final local = dt.toLocal();
  return '${formatDateOnly(local)} ${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

/// Formats [dt] in local time as `dd/MM/yyyy HH:mm:ss`.
String formatDateTimeFull(DateTime dt) {
  final local = dt.toLocal();
  return '${formatDateTimeShort(local)}:${_twoDigits(local.second)}';
}

/// Formats [dt] in local time as `HH:mm`.
String formatTimeShort(DateTime dt) {
  final local = dt.toLocal();
  return '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

/// Lấy thời điểm hiện tại quy đổi theo múi giờ Việt Nam (`Asia/Ho_Chi_Minh`, UTC+7).
DateTime nowInVietnam([DateTime? now]) {
  final utcNow = (now ?? DateTime.now()).toUtc();
  final vnUtc = utcNow.add(const Duration(hours: 7));
  return DateTime(
    vnUtc.year,
    vnUtc.month,
    vnUtc.day,
    vnUtc.hour,
    vnUtc.minute,
    vnUtc.second,
  );
}

/// Lấy khoảng ngày mặc định từ ngày 01 của tháng hiện tại đến ngày hôm nay theo giờ Việt Nam.
({DateTime start, DateTime end}) currentMonthRangeInVietnam([DateTime? now]) {
  final vn = nowInVietnam(now);
  return (
    start: DateTime(vn.year, vn.month, 1),
    end: DateTime(vn.year, vn.month, vn.day),
  );
}

/// Định dạng ngày sang chuỗi chuẩn tham số API `YYYY-MM-DD`.
String formatApiDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  return '$y-${_twoDigits(dt.month)}-${_twoDigits(dt.day)}';
}

/// So sánh hai mốc [DateTime] có cùng ngày dương lịch (năm-tháng-ngày) hay không.
bool isSameCalendarDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

