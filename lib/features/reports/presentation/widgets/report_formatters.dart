// report_formatters.dart: Tiện ích định dạng số tiền VND, số đếm, tỷ lệ thích ứng và tăng trưởng cho 5 Tab Báo cáo.
import 'package:intl/intl.dart' show NumberFormat;
import '../../../../core/utils/percent_formatter.dart';

final NumberFormat _viIntFormat = NumberFormat('#,##0', 'vi_VN');

String formatReportVnd(num value) {
  return '${_viIntFormat.format(value.round())} ₫';
}

String formatReportCompactVnd(num value) {
  final d = value.toDouble();
  final abs = d.abs();
  final sign = d < 0 ? '-' : '';
  String fmt(double v) {
    final s = (v >= 100 || (v - v.roundToDouble()).abs() < 0.05)
        ? v.round().toString()
        : v.toStringAsFixed(1).replaceAll('.', ',');
    return s;
  }

  if (abs >= 1e9) return '$sign${fmt(abs / 1e9)} Tỷ ₫';
  if (abs >= 1e6) return '$sign${fmt(abs / 1e6)} Tr ₫';
  if (abs >= 1e3) return '$sign${fmt(abs / 1e3)}K ₫';
  return '$sign${abs.round()} ₫';
}

String formatReportSignedVnd(num value) {
  final rounded = value.round();
  if (rounded > 0) return '+${_viIntFormat.format(rounded)} ₫';
  if (rounded < 0) return '-${_viIntFormat.format(rounded.abs())} ₫';
  return '0 ₫';
}

String formatReportInt(num? value, {String nullLabel = 'Không khả dụng'}) {
  if (value == null) return nullLabel;
  return _viIntFormat.format(value.round());
}

String formatReportDecimal(
  num? value, {
  int maxDecimals = 2,
  String nullLabel = 'Không khả dụng',
}) {
  if (value == null || !value.isFinite) return nullLabel;
  final d = value.toDouble();
  if ((d - d.roundToDouble()).abs() < 0.005) {
    return _viIntFormat.format(d.round());
  }
  final fixed = d.toStringAsFixed(maxDecimals);
  final trimmed = fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  final parts = trimmed.split('.');
  final intPart = _viIntFormat.format(int.parse(parts[0]));
  return parts.length > 1 ? '$intPart,${parts[1]}' : intPart;
}

String formatReportPercent(
  num? percent, {
  String nullLabel = 'Chưa đủ dữ liệu',
}) {
  return formatAdaptivePercentValue(percent, nullFallback: nullLabel);
}

String formatReportGrowth(
  double? growthPercent, {
  String nullLabel = 'Chưa đủ dữ liệu',
}) {
  if (growthPercent == null || !growthPercent.isFinite) {
    return nullLabel;
  }
  final sign = growthPercent > 0 ? '+' : '';
  return '$sign${growthPercent.toStringAsFixed(1)}%';
}
