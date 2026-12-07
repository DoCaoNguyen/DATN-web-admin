import 'dart:math' as math;

String _trimTrailingZeros(String fixed) {
  if (!fixed.contains('.')) return fixed;
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

String _formatExtremeFallback(double raw, int maxDecimals) {
  final step = 1 / math.pow(10, maxDecimals);
  if (raw < 50) {
    return '<${step.toStringAsFixed(maxDecimals)}%';
  }
  final upper = 100 - step;
  return '>${upper.toStringAsFixed(maxDecimals)}%';
}

int? _findAdaptiveDecimals(
  List<double> ratios, {
  int minDecimals = 2,
  int maxDecimals = 6,
}) {
  final active = ratios.where((r) => r > 0 && r < 100).toList();
  if (active.isEmpty) {
    return minDecimals;
  }

  for (int d = minDecimals; d <= maxDecimals; d++) {
    final allSafe = active.every((r) {
      final parsed = double.parse(r.toStringAsFixed(d));
      return parsed > 0 && parsed < 100;
    });
    if (allSafe) {
      return d;
    }
  }

  return null;
}

/// Định dạng tỷ lệ phần trăm từ tử số / mẫu số bằng độ chính xác thích ứng.
/// Chỉ trả `'100%'` khi `numerator >= denominator > 0` và `'0%'` khi `numerator <= 0` hoặc `denominator <= 0`.
String formatAdaptivePercentFromRatio(
  num numerator,
  num denominator, {
  int minDecimals = 2,
  int maxDecimals = 6,
}) {
  if (!numerator.isFinite ||
      !denominator.isFinite ||
      denominator <= 0 ||
      numerator <= 0) {
    return '0%';
  }
  if (numerator >= denominator) {
    return '100%';
  }

  final raw = (numerator.toDouble() * 100.0) / denominator.toDouble();
  final decimals = _findAdaptiveDecimals(
    [raw],
    minDecimals: minDecimals,
    maxDecimals: maxDecimals,
  );
  if (decimals == null) {
    return _formatExtremeFallback(raw, maxDecimals);
  }
  return '${_trimTrailingZeros(raw.toStringAsFixed(decimals))}%';
}

/// Định dạng đồng bộ tỷ lệ phần trăm cho nhóm số đếm trên cùng mẫu số
/// (ví dụ Thành công / Đang xử lý / Thất bại trên cùng một dòng).
List<String> formatAdaptivePercentGroup(
  List<num> counts,
  num total, {
  int minDecimals = 2,
  int maxDecimals = 6,
}) {
  if (!total.isFinite || total <= 0) {
    return List<String>.filled(counts.length, '0%');
  }

  final totalDouble = total.toDouble();
  final rawList = counts.map((c) {
    if (!c.isFinite || c <= 0) return 0.0;
    if (c >= total) return 100.0;
    return (c.toDouble() * 100.0) / totalDouble;
  }).toList();

  final decimals = _findAdaptiveDecimals(
    rawList,
    minDecimals: minDecimals,
    maxDecimals: maxDecimals,
  );

  return List<String>.generate(counts.length, (i) {
    final c = counts[i];
    if (!c.isFinite || c <= 0) return '0%';
    if (c >= total) return '100%';
    final raw = rawList[i];
    if (decimals == null) {
      return formatAdaptivePercentFromRatio(
        c,
        total,
        minDecimals: minDecimals,
        maxDecimals: maxDecimals,
      );
    }
    return '${_trimTrailingZeros(raw.toStringAsFixed(decimals))}%';
  });
}

/// Định dạng giá trị phần trăm số thực đã tính sẵn từ API mà không làm tròn giả lên 100% hoặc về 0%.
String formatAdaptivePercentValue(
  num? percent, {
  int minDecimals = 2,
  int maxDecimals = 6,
  String nullFallback = 'Chưa đủ dữ liệu',
}) {
  if (percent == null || !percent.isFinite) {
    return nullFallback;
  }
  final val = percent.toDouble();
  if (val <= 0) return '0%';
  if (val >= 100) return '100%';

  final decimals = _findAdaptiveDecimals(
    [val],
    minDecimals: minDecimals,
    maxDecimals: maxDecimals,
  );
  if (decimals == null) {
    return _formatExtremeFallback(val, maxDecimals);
  }
  return '${_trimTrailingZeros(val.toStringAsFixed(decimals))}%';
}
