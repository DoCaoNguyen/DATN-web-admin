import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/percent_formatter.dart';
import '../../transaction/models/transaction_model.dart';

DateTime? parseDashboardApiDate(dynamic raw) {
  final text = raw?.toString().trim() ?? '';
  if (text.isEmpty) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
  if (match != null) {
    final y = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    final d = int.tryParse(match.group(3)!);
    if (y != null && m != null && d != null) {
      return DateTime(y, m, d);
    }
  }
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return null;
  final local = parsed.toLocal();
  return DateTime(local.year, local.month, local.day);
}

String formatDashboardBucketTooltipTitle({
  required String timeLabel,
  String? bucketKey,
}) {
  final trimmedKey = (bucketKey ?? '').trim();
  final keyMatch =
      RegExp(r'^(\d{4})-Q([1-4])$', caseSensitive: false).firstMatch(trimmedKey);
  if (keyMatch != null) {
    return 'Quý ${keyMatch.group(2)!}/${keyMatch.group(1)!}';
  }
  final labelMatch = RegExp(r'^Q([1-4])/(\d{4})$', caseSensitive: false)
      .firstMatch(timeLabel.trim());
  if (labelMatch != null) {
    return 'Quý ${labelMatch.group(1)!}/${labelMatch.group(2)!}';
  }
  return timeLabel;
}

String formatDashboardAxisLabel({
  required String timeLabel,
  String? bucketKey,
  bool compactQuarter = false,
}) {
  if (!compactQuarter) return timeLabel;
  final keyMatch = RegExp(r'^(\d{4})-Q([1-4])$', caseSensitive: false)
      .firstMatch((bucketKey ?? '').trim());
  if (keyMatch != null) {
    final shortYear = keyMatch.group(1)!.substring(2);
    return 'Q${keyMatch.group(2)!}/$shortYear';
  }
  final labelMatch = RegExp(r'^Q([1-4])/(\d{4})$', caseSensitive: false)
      .firstMatch(timeLabel.trim());
  if (labelMatch != null) {
    final shortYear = labelMatch.group(2)!.substring(2);
    return 'Q${labelMatch.group(1)!}/$shortYear';
  }
  return timeLabel;
}

String? formatDashboardBucketDateSpan(DateTime? startDate, DateTime? endDate) {
  if (startDate == null || endDate == null) return null;
  return '${formatDateOnly(startDate)} – ${formatDateOnly(endDate)}';
}

enum ChartPeriod {
  today('Hôm nay', 'Ngày'),
  week('7 ngày qua', 'Tuần'),
  month('Tháng này', 'Tháng');

  final String label;
  final String shortLabel;
  const ChartPeriod(this.label, [this.shortLabel = '']);
}

class KpiItemData {
  final String title;
  final num value;
  final bool isCurrency;
  final double changePercentage;
  final bool isPositive;
  final String formulaDescription;
  final String? subtext;

  const KpiItemData({
    required this.title,
    required this.value,
    this.isCurrency = true,
    required this.changePercentage,
    required this.isPositive,
    required this.formulaDescription,
    this.subtext,
  });
}

class PostpaidRevenueData {
  final num totalRevenue;
  final num serviceFeeRevenue;
  final num lateFeeRevenue;
  final int feeTxCount;

  const PostpaidRevenueData({
    required this.totalRevenue,
    required this.serviceFeeRevenue,
    required this.lateFeeRevenue,
    required this.feeTxCount,
  });

  factory PostpaidRevenueData.fromJson(Map<String, dynamic> json) {
    final serviceFee = (json['service_fee_revenue'] as num?) ?? 0;
    final lateFee = (json['late_fee_revenue'] as num?) ?? 0;
    final total = (json['total_revenue'] as num?) ?? (serviceFee + lateFee);
    final txCount = (json['fee_tx_count'] as num?)?.toInt() ?? 0;
    return PostpaidRevenueData(
      totalRevenue: total,
      serviceFeeRevenue: serviceFee,
      lateFeeRevenue: lateFee,
      feeTxCount: txCount,
    );
  }
}

class MerchantFeeRevenueData {
  final num totalRevenue;
  final num paymentFeeRevenue;
  final num transferFeeRevenue;
  final int feeTxCount;

  const MerchantFeeRevenueData({
    required this.totalRevenue,
    required this.paymentFeeRevenue,
    required this.transferFeeRevenue,
    required this.feeTxCount,
  });

  factory MerchantFeeRevenueData.fromJson(Map<String, dynamic> json) {
    final paymentFee = (json['payment_fee_revenue'] as num?) ?? 0;
    final transferFee = (json['transfer_fee_revenue'] as num?) ?? 0;
    final total = (json['total_revenue'] as num?) ?? (paymentFee + transferFee);
    final txCount = (json['fee_tx_count'] as num?)?.toInt() ?? 0;
    return MerchantFeeRevenueData(
      totalRevenue: total,
      paymentFeeRevenue: paymentFee,
      transferFeeRevenue: transferFee,
      feeTxCount: txCount,
    );
  }
}

class ChartPointData {
  final String timeLabel;
  final num topupAmount;
  final num withdrawAmount;
  final num qrPaymentAmount;
  final num netAmount;
  final bool isCurrent;
  final String? bucketKey;
  final DateTime? startDate;
  final DateTime? endDate;

  const ChartPointData({
    required this.timeLabel,
    required this.topupAmount,
    required this.withdrawAmount,
    required this.qrPaymentAmount,
    required this.netAmount,
    this.isCurrent = false,
    this.bucketKey,
    this.startDate,
    this.endDate,
  });
}

class VolumePointData {
  final String timeLabel;
  final int count;
  final bool isCurrent;
  final String? bucketKey;
  final DateTime? startDate;
  final DateTime? endDate;

  const VolumePointData({
    required this.timeLabel,
    required this.count,
    this.isCurrent = false,
    this.bucketKey,
    this.startDate,
    this.endDate,
  });
}

class StatusDistributionData {
  final String typeKey;
  final TransactionType? type;
  final String title;
  final int totalCount;
  final int successCount;
  final int pendingCount;
  final int failedCount;

  const StatusDistributionData({
    this.type,
    String? typeKey,
    required this.title,
    required this.totalCount,
    required this.successCount,
    required this.pendingCount,
    required this.failedCount,
  }) : typeKey = typeKey ?? '';

  String get effectiveTypeKey =>
      typeKey.isNotEmpty ? typeKey : (type?.toServerString() ?? 'REFUND');

  double get successRate =>
      totalCount == 0 ? 0.0 : (successCount / totalCount) * 100;
  double get pendingRate =>
      totalCount == 0 ? 0.0 : (pendingCount / totalCount) * 100;
  double get failedRate =>
      totalCount == 0 ? 0.0 : (failedCount / totalCount) * 100;

  List<String> get formattedStatusRates => formatAdaptivePercentGroup(
    [successCount, pendingCount, failedCount],
    totalCount,
  );

  String get formattedSuccessRate => formattedStatusRates[0];
  String get formattedPendingRate => formattedStatusRates[1];
  String get formattedFailedRate => formattedStatusRates[2];
}

class DashboardMetrics {
  DashboardMetrics._();

  static List<KpiItemData> computeKpiCards(
    List<TransactionModel> txs, {
    int? totalTransactionsCount,
  }) {
    final totalCount = totalTransactionsCount ?? txs.length;
    num topupAmount = 0;
    num withdrawAmount = 0;
    num paymentAmount = 0;

    for (final tx in txs) {
      if (tx.status == TransactionStatus.success) {
        switch (tx.type) {
          case TransactionType.topup:
            topupAmount += tx.amount;
            break;
          case TransactionType.withdraw:
            withdrawAmount += tx.amount;
            break;
          case TransactionType.payment:
            paymentAmount += tx.amount;
            break;
          case TransactionType.transfer:
            break;
        }
      }
    }

    final netAmount = topupAmount - withdrawAmount;

    return [
      KpiItemData(
        title: 'Số giao dịch trong kỳ',
        value: totalCount,
        isCurrency: false,
        changePercentage: 0.0,
        isPositive: true,
        formulaDescription: 'Tổng lượt',
        subtext: 'trong khoảng ngày đã chọn',
      ),
      KpiItemData(
        title: 'Tổng tiền nạp',
        value: topupAmount,
        isCurrency: true,
        changePercentage: 0.0,
        isPositive: true,
        formulaDescription: 'Nạp tiền thành công',
        subtext: 'dòng tiền vào',
      ),
      KpiItemData(
        title: 'Tổng tiền rút',
        value: withdrawAmount,
        isCurrency: true,
        changePercentage: 0.0,
        isPositive: netAmount >= 0,
        formulaDescription: 'Rút tiền thành công',
        subtext: 'dòng tiền ra',
      ),
      KpiItemData(
        title: 'Dòng tiền ròng',
        value: netAmount,
        isCurrency: true,
        changePercentage: 0.0,
        isPositive: netAmount >= 0,
        formulaDescription: 'Nạp − Rút thực tế',
        subtext: netAmount >= 0 ? 'Thặng dư dòng tiền' : 'Thâm hụt dòng tiền',
      ),
      KpiItemData(
        title: 'Thanh toán QR',
        value: paymentAmount,
        isCurrency: true,
        changePercentage: 0.0,
        isPositive: true,
        formulaDescription: 'Thanh toán QR thành công',
      ),
    ];
  }

  static List<KpiItemData> buildKpiCardsFromTotals({
    required int totalTransactions,
    required num totalTopup,
    required num totalWithdraw,
    required num netCashflow,
    required num totalQrPayment,
    int qrSuccessCount = 0,
  }) {
    return [
      KpiItemData(
        title: 'Số giao dịch trong kỳ',
        value: totalTransactions,
        isCurrency: false,
        changePercentage: 0.0,
        isPositive: true,
        formulaDescription: 'Tổng lượt',
        subtext: 'trong khoảng ngày đã chọn',
      ),
      KpiItemData(
        title: 'Tổng tiền nạp',
        value: totalTopup,
        isCurrency: true,
        changePercentage: 0.0,
        isPositive: true,
        formulaDescription: 'Nạp tiền thành công',
        subtext: 'dòng tiền vào',
      ),
      KpiItemData(
        title: 'Tổng tiền rút',
        value: totalWithdraw,
        isCurrency: true,
        changePercentage: 0.0,
        isPositive: netCashflow >= 0,
        formulaDescription: 'Rút tiền thành công',
        subtext: 'dòng tiền ra',
      ),
      KpiItemData(
        title: 'Dòng tiền ròng',
        value: netCashflow,
        isCurrency: true,
        changePercentage: 0.0,
        isPositive: netCashflow >= 0,
        formulaDescription: 'Nạp − Rút thực tế',
        subtext: netCashflow >= 0 ? 'Thặng dư dòng tiền' : 'Thâm hụt dòng tiền',
      ),
      KpiItemData(
        title: 'Thanh toán QR',
        value: totalQrPayment,
        isCurrency: true,
        changePercentage: 0.0,
        isPositive: true,
        formulaDescription: 'Thanh toán QR thành công',
      ),
    ];
  }

  static List<ChartPointData> computeStatsChartPoints(
    List<TransactionModel> txs,
    ChartPeriod period,
  ) {
    switch (period) {
      case ChartPeriod.today:
        return _buildTodayStats(txs);
      case ChartPeriod.week:
        return _buildWeekStats(txs);
      case ChartPeriod.month:
        return _buildMonthStats(txs);
    }
  }

  static List<VolumePointData> computeVolumePoints(
    List<TransactionModel> txs,
    ChartPeriod period,
  ) {
    switch (period) {
      case ChartPeriod.today:
        return _buildTodayVolume(txs);
      case ChartPeriod.week:
        return _buildWeekVolume(txs);
      case ChartPeriod.month:
        return _buildMonthVolume(txs);
    }
  }

  static List<StatusDistributionData> computeStatusDistribution(
    List<TransactionModel> txs,
  ) {
    final Map<String, Map<TransactionStatus, int>> counts = {
      'TOPUP': {
        TransactionStatus.success: 0,
        TransactionStatus.pending: 0,
        TransactionStatus.failed: 0,
      },
      'WITHDRAW': {
        TransactionStatus.success: 0,
        TransactionStatus.pending: 0,
        TransactionStatus.failed: 0,
      },
      'TRANSFER': {
        TransactionStatus.success: 0,
        TransactionStatus.pending: 0,
        TransactionStatus.failed: 0,
      },
      'PAYMENT': {
        TransactionStatus.success: 0,
        TransactionStatus.pending: 0,
        TransactionStatus.failed: 0,
      },
      'REFUND': {
        TransactionStatus.success: 0,
        TransactionStatus.pending: 0,
        TransactionStatus.failed: 0,
      },
    };

    for (final tx in txs) {
      final key = (tx.isRefundTransaction ||
              tx.rawTransactionType.toUpperCase() == 'REFUND')
          ? 'REFUND'
          : tx.type.toServerString();
      counts[key]?[tx.status] = (counts[key]?[tx.status] ?? 0) + 1;
    }

    const configs = [
      (key: 'TOPUP', type: TransactionType.topup, title: '1. Nạp tiền'),
      (key: 'WITHDRAW', type: TransactionType.withdraw, title: '2. Rút tiền'),
      (key: 'TRANSFER', type: TransactionType.transfer, title: '3. Chuyển tiền'),
      (key: 'PAYMENT', type: TransactionType.payment, title: '4. Thanh toán QR'),
      (key: 'REFUND', type: null, title: '5. Hoàn tiền'),
    ];

    return configs.map((c) {
      final sMap = counts[c.key]!;
      final sCount = sMap[TransactionStatus.success] ?? 0;
      final pCount = sMap[TransactionStatus.pending] ?? 0;
      final fCount = sMap[TransactionStatus.failed] ?? 0;
      final total = sCount + pCount + fCount;

      return StatusDistributionData(
        typeKey: c.key,
        type: c.type,
        title: c.title,
        totalCount: total,
        successCount: sCount,
        pendingCount: pCount,
        failedCount: fCount,
      );
    }).toList();
  }

  // --- Private Stats Helpers ---

  static bool _isSameLocalDay(DateTime dt, DateTime reference) {
    final local = dt.toLocal();
    return local.year == reference.year &&
        local.month == reference.month &&
        local.day == reference.day;
  }

  static bool _isSameLocalMonth(DateTime dt, DateTime reference) {
    final local = dt.toLocal();
    return local.year == reference.year && local.month == reference.month;
  }

  static List<ChartPointData> _buildTodayStats(List<TransactionModel> txs) {
    final now = DateTime.now();
    final todayTxs = txs.where(
      (t) =>
          _isSameLocalDay(t.createdAt, now) &&
          t.status == TransactionStatus.success,
    );

    final buckets = <String, Map<String, num>>{
      '00:00 - 06:00': {'topup': 0, 'withdraw': 0, 'payment': 0},
      '06:00 - 12:00': {'topup': 0, 'withdraw': 0, 'payment': 0},
      '12:00 - 18:00': {'topup': 0, 'withdraw': 0, 'payment': 0},
      '18:00 - 24:00': {'topup': 0, 'withdraw': 0, 'payment': 0},
    };

    for (final tx in todayTxs) {
      final hour = tx.createdAt.toLocal().hour;
      final key = hour < 6
          ? '00:00 - 06:00'
          : hour < 12
          ? '06:00 - 12:00'
          : hour < 18
          ? '12:00 - 18:00'
          : '18:00 - 24:00';
      _addToAmountBucket(buckets[key]!, tx);
    }

    final entries = buckets.entries.toList();
    return List.generate(entries.length, (i) {
      final e = entries[i];
      final t = e.value['topup']!;
      final w = e.value['withdraw']!;
      final p = e.value['payment']!;
      return ChartPointData(
        timeLabel: e.key,
        topupAmount: t,
        withdrawAmount: w,
        qrPaymentAmount: p,
        netAmount: t - w,
        isCurrent: i == entries.length - 1,
      );
    });
  }

  static List<ChartPointData> _buildWeekStats(List<TransactionModel> txs) {
    final labels = ['Th 2', 'Th 3', 'Th 4', 'Th 5', 'Th 6', 'Th 7', 'CN'];
    final buckets = List.generate(
      7,
      (_) => {'topup': 0.0, 'withdraw': 0.0, 'payment': 0.0},
    );

    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final normalizedWeekStart = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day,
    );

    for (final tx in txs.where((t) => t.status == TransactionStatus.success)) {
      final localCreatedAt = tx.createdAt.toLocal();
      if (localCreatedAt.isAfter(normalizedWeekStart) ||
          localCreatedAt.isAtSameMomentAs(normalizedWeekStart)) {
        final dayIndex = (localCreatedAt.weekday - 1).clamp(0, 6);
        _addToAmountBucket(buckets[dayIndex], tx);
      }
    }

    final currentDayIndex = (now.weekday - 1).clamp(0, 6);
    return List.generate(7, (i) {
      final b = buckets[i];
      final t = b['topup']!;
      final w = b['withdraw']!;
      final p = b['payment']!;
      return ChartPointData(
        timeLabel: labels[i],
        topupAmount: t,
        withdrawAmount: w,
        qrPaymentAmount: p,
        netAmount: t - w,
        isCurrent: i == currentDayIndex,
      );
    });
  }

  static List<ChartPointData> _buildMonthStats(List<TransactionModel> txs) {
    final labels = ['Tuần 1', 'Tuần 2', 'Tuần 3', 'Tuần 4'];
    final buckets = List.generate(
      4,
      (_) => {'topup': 0.0, 'withdraw': 0.0, 'payment': 0.0},
    );

    final now = DateTime.now();
    final monthTxs = txs.where(
      (t) =>
          _isSameLocalMonth(t.createdAt, now) &&
          t.status == TransactionStatus.success,
    );

    for (final tx in monthTxs) {
      final weekIndex = ((tx.createdAt.toLocal().day - 1) ~/ 7).clamp(0, 3);
      _addToAmountBucket(buckets[weekIndex], tx);
    }

    final currentWeekIndex = ((now.day - 1) ~/ 7).clamp(0, 3);
    return List.generate(4, (i) {
      final b = buckets[i];
      final t = b['topup']!;
      final w = b['withdraw']!;
      final p = b['payment']!;
      return ChartPointData(
        timeLabel: labels[i],
        topupAmount: t,
        withdrawAmount: w,
        qrPaymentAmount: p,
        netAmount: t - w,
        isCurrent: i == currentWeekIndex,
      );
    });
  }

  static void _addToAmountBucket(Map<String, num> b, TransactionModel tx) {
    switch (tx.type) {
      case TransactionType.topup:
        b['topup'] = (b['topup'] ?? 0) + tx.amount;
        break;
      case TransactionType.withdraw:
        b['withdraw'] = (b['withdraw'] ?? 0) + tx.amount;
        break;
      case TransactionType.payment:
        b['payment'] = (b['payment'] ?? 0) + tx.amount;
        break;
      case TransactionType.transfer:
        break;
    }
  }

  // --- Private Volume Helpers ---

  static List<VolumePointData> _buildTodayVolume(List<TransactionModel> txs) {
    final now = DateTime.now();
    final todayTxs = txs.where((t) => _isSameLocalDay(t.createdAt, now));

    final buckets = <String, int>{
      '00:00': 0,
      '04:00': 0,
      '08:00': 0,
      '12:00': 0,
      '16:00': 0,
      '20:00': 0,
    };

    for (final tx in todayTxs) {
      final hour = tx.createdAt.toLocal().hour;
      final key = hour < 4
          ? '00:00'
          : hour < 8
          ? '04:00'
          : hour < 12
          ? '08:00'
          : hour < 16
          ? '12:00'
          : hour < 20
          ? '16:00'
          : '20:00';
      buckets[key] = (buckets[key] ?? 0) + 1;
    }

    final entries = buckets.entries.toList();
    return List.generate(entries.length, (i) {
      return VolumePointData(
        timeLabel: entries[i].key,
        count: entries[i].value,
        isCurrent: i == entries.length - 1,
      );
    });
  }

  static List<VolumePointData> _buildWeekVolume(List<TransactionModel> txs) {
    final labels = ['Th 2', 'Th 3', 'Th 4', 'Th 5', 'Th 6', 'Th 7', 'CN'];
    final counts = List.generate(7, (_) => 0);

    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final normalizedWeekStart = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day,
    );

    for (final tx in txs) {
      final localCreatedAt = tx.createdAt.toLocal();
      if (localCreatedAt.isAfter(normalizedWeekStart) ||
          localCreatedAt.isAtSameMomentAs(normalizedWeekStart)) {
        final dayIndex = (localCreatedAt.weekday - 1).clamp(0, 6);
        counts[dayIndex]++;
      }
    }

    final currentDayIndex = (now.weekday - 1).clamp(0, 6);
    return List.generate(7, (i) {
      return VolumePointData(
        timeLabel: labels[i],
        count: counts[i],
        isCurrent: i == currentDayIndex,
      );
    });
  }

  static List<VolumePointData> _buildMonthVolume(List<TransactionModel> txs) {
    final labels = List.generate(12, (i) => 'T${i + 1}');
    final counts = List.generate(12, (_) => 0);

    final now = DateTime.now();
    for (final tx in txs) {
      final localCreatedAt = tx.createdAt.toLocal();
      if (localCreatedAt.year == now.year) {
        final monthIndex = (localCreatedAt.month - 1).clamp(0, 11);
        counts[monthIndex]++;
      }
    }

    final currentMonthIndex = (now.month - 1).clamp(0, 11);
    return List.generate(12, (i) {
      return VolumePointData(
        timeLabel: labels[i],
        count: counts[i],
        isCurrent: i == currentMonthIndex,
      );
    });
  }
}
