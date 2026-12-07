// report_models.dart: Bộ model Dart bất biến chuẩn hóa cho 5 Tab Báo cáo & Thống kê Admin.

int _asInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.round();
  return int.tryParse(v.toString()) ?? double.tryParse(v.toString())?.round() ?? 0;
}

int? _asNullableInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.round();
  return int.tryParse(v.toString()) ?? double.tryParse(v.toString())?.round();
}

double _asDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

double? _asNullableDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

Map<String, dynamic> _asMap(dynamic v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return Map<String, dynamic>.from(v);
  return const {};
}

List<Map<String, dynamic>> _asMapList(dynamic v) {
  if (v is! List) return const [];
  return v.map(_asMap).toList();
}

class ReportPeriod {
  final String startDate;
  final String endDate;
  final String timezone;
  final String? groupBy;

  const ReportPeriod({
    required this.startDate,
    required this.endDate,
    this.timezone = 'Asia/Ho_Chi_Minh',
    this.groupBy,
  });

  factory ReportPeriod.fromJson(Map<String, dynamic> json) => ReportPeriod(
        startDate: json['start_date']?.toString() ?? '',
        endDate: json['end_date']?.toString() ?? '',
        timezone: json['timezone']?.toString() ?? 'Asia/Ho_Chi_Minh',
        groupBy: json['group_by']?.toString(),
      );
}

class ReportChartBucket {
  final String key;
  final String label;
  final String? startDate;
  final String? endDate;
  final String? merchantCode;
  final double? revenueShare;
  final int? gross;
  final int? txCount;

  const ReportChartBucket({
    required this.key,
    required this.label,
    this.startDate,
    this.endDate,
    this.merchantCode,
    this.revenueShare,
    this.gross,
    this.txCount,
  });

  factory ReportChartBucket.fromJson(Map<String, dynamic> json) =>
      ReportChartBucket(
        key: json['key']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        startDate: json['start_date']?.toString(),
        endDate: json['end_date']?.toString(),
        merchantCode: json['merchant_code']?.toString(),
        revenueShare: _asNullableDouble(json['revenue_share']),
        gross: _asNullableInt(json['gross']),
        txCount: _asNullableInt(json['tx_count']),
      );
}

class ReportChartSeries {
  final String key;
  final String label;
  final String type; // 'bar' | 'line'
  final String? stack;
  final String axis; // 'left' | 'right'
  final String? unit;
  final List<double?> values;

  const ReportChartSeries({
    required this.key,
    required this.label,
    required this.type,
    this.stack,
    this.axis = 'left',
    this.unit,
    required this.values,
  });

  bool get isBar => type == 'bar';
  bool get isLine => type == 'line';
  bool get isRightAxis => axis == 'right';

  factory ReportChartSeries.fromJson(Map<String, dynamic> json) {
    final rawValues = json['values'];
    final parsedValues = rawValues is List
        ? rawValues.map(_asNullableDouble).toList()
        : const <double?>[];
    return ReportChartSeries(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      type: json['type']?.toString() ?? 'bar',
      stack: json['stack']?.toString(),
      axis: json['axis']?.toString() ?? 'left',
      unit: json['unit']?.toString(),
      values: parsedValues,
    );
  }
}

class ReportChartData {
  final List<ReportChartBucket> buckets;
  final List<ReportChartSeries> series;

  const ReportChartData({
    required this.buckets,
    required this.series,
  });

  factory ReportChartData.fromJson(Map<String, dynamic> json) => ReportChartData(
        buckets: _asMapList(json['buckets'])
            .map(ReportChartBucket.fromJson)
            .toList(),
        series: _asMapList(json['series'])
            .map(ReportChartSeries.fromJson)
            .toList(),
      );
}

class ReportPagination {
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  const ReportPagination({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  factory ReportPagination.fromJson(Map<String, dynamic> json) =>
      ReportPagination(
        page: _asInt(json['page'] ?? 1),
        limit: _asInt(json['limit'] ?? 20),
        total: _asInt(json['total']),
        totalPages: _asInt(json['total_pages'] ?? 1),
      );
}

class MerchantOption {
  final String id;
  final String code;
  final String name;
  final String phone;

  const MerchantOption({
    required this.id,
    required this.code,
    required this.name,
    this.phone = '',
  });

  String get displayLabel => code.isNotEmpty ? '$name ($code)' : name;
}

// =============================================================================
// TAB 1: DOANH THU PHÍ (6 NGUỒN PHÍ THỰC THU)
// =============================================================================

class FeeRevenueRow {
  final String bucketKey;
  final String label;
  final String startDate;
  final String endDate;
  final int qrFeePayment;
  final int qrFeeTransfer;
  final int userFee;
  final int withdrawFee;
  final int postpaidServiceFee;
  final int postpaidLateFee;
  final int totalFee;
  final int entryCount;

  const FeeRevenueRow({
    required this.bucketKey,
    required this.label,
    required this.startDate,
    required this.endDate,
    required this.qrFeePayment,
    required this.qrFeeTransfer,
    required this.userFee,
    required this.withdrawFee,
    required this.postpaidServiceFee,
    required this.postpaidLateFee,
    required this.totalFee,
    required this.entryCount,
  });

  factory FeeRevenueRow.fromJson(Map<String, dynamic> json) => FeeRevenueRow(
        bucketKey: json['bucket_key']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        startDate: json['start_date']?.toString() ?? '',
        endDate: json['end_date']?.toString() ?? '',
        qrFeePayment: _asInt(json['qr_fee_payment']),
        qrFeeTransfer: _asInt(json['qr_fee_transfer']),
        userFee: _asInt(json['user_fee']),
        withdrawFee: _asInt(json['withdraw_fee']),
        postpaidServiceFee: _asInt(json['postpaid_service_fee']),
        postpaidLateFee: _asInt(json['postpaid_late_fee']),
        totalFee: _asInt(json['total_fee']),
        entryCount: _asInt(json['entry_count']),
      );
}

class FeeRevenueTotals {
  final int qrFeePayment;
  final int qrFeeTransfer;
  final int userFee;
  final int withdrawFee;
  final int postpaidServiceFee;
  final int postpaidLateFee;
  final int totalFee;
  final int entryCount;

  const FeeRevenueTotals({
    required this.qrFeePayment,
    required this.qrFeeTransfer,
    required this.userFee,
    required this.withdrawFee,
    required this.postpaidServiceFee,
    required this.postpaidLateFee,
    required this.totalFee,
    required this.entryCount,
  });

  factory FeeRevenueTotals.fromJson(Map<String, dynamic> json) =>
      FeeRevenueTotals(
        qrFeePayment: _asInt(json['qr_fee_payment']),
        qrFeeTransfer: _asInt(json['qr_fee_transfer']),
        userFee: _asInt(json['user_fee']),
        withdrawFee: _asInt(json['withdraw_fee']),
        postpaidServiceFee: _asInt(json['postpaid_service_fee']),
        postpaidLateFee: _asInt(json['postpaid_late_fee']),
        totalFee: _asInt(json['total_fee']),
        entryCount: _asInt(json['entry_count']),
      );
}

class FeeRevenueAverages {
  final int qrFeePayment;
  final int qrFeeTransfer;
  final int userFee;
  final int withdrawFee;
  final int postpaidServiceFee;
  final int postpaidLateFee;
  final int totalFee;
  final double entryCount;

  const FeeRevenueAverages({
    required this.qrFeePayment,
    required this.qrFeeTransfer,
    required this.userFee,
    required this.withdrawFee,
    required this.postpaidServiceFee,
    required this.postpaidLateFee,
    required this.totalFee,
    required this.entryCount,
  });

  factory FeeRevenueAverages.fromJson(Map<String, dynamic> json) =>
      FeeRevenueAverages(
        qrFeePayment: _asInt(json['qr_fee_payment']),
        qrFeeTransfer: _asInt(json['qr_fee_transfer']),
        userFee: _asInt(json['user_fee']),
        withdrawFee: _asInt(json['withdraw_fee']),
        postpaidServiceFee: _asInt(json['postpaid_service_fee']),
        postpaidLateFee: _asInt(json['postpaid_late_fee']),
        totalFee: _asInt(json['total_fee']),
        entryCount: _asDouble(json['entry_count']),
      );
}

class FeeRevenueShares {
  final double qrFeePayment;
  final double qrFeeTransfer;
  final double userFee;
  final double withdrawFee;
  final double postpaidServiceFee;
  final double postpaidLateFee;
  final double totalFee;

  const FeeRevenueShares({
    required this.qrFeePayment,
    required this.qrFeeTransfer,
    required this.userFee,
    required this.withdrawFee,
    required this.postpaidServiceFee,
    required this.postpaidLateFee,
    required this.totalFee,
  });

  factory FeeRevenueShares.fromJson(Map<String, dynamic> json) =>
      FeeRevenueShares(
        qrFeePayment: _asDouble(json['qr_fee_payment']),
        qrFeeTransfer: _asDouble(json['qr_fee_transfer']),
        userFee: _asDouble(json['user_fee']),
        withdrawFee: _asDouble(json['withdraw_fee']),
        postpaidServiceFee: _asDouble(json['postpaid_service_fee']),
        postpaidLateFee: _asDouble(json['postpaid_late_fee']),
        totalFee: _asDouble(json['total_fee']),
      );
}

class FeeRevenueReportData {
  final ReportPeriod period;
  final String feeGroup;
  final FeeRevenueTotals totals;
  final FeeRevenueAverages averages;
  final FeeRevenueShares shares;
  final ReportChartData chart;
  final List<FeeRevenueRow> rows;

  const FeeRevenueReportData({
    required this.period,
    required this.feeGroup,
    required this.totals,
    required this.averages,
    required this.shares,
    required this.chart,
    required this.rows,
  });

  factory FeeRevenueReportData.fromJson(Map<String, dynamic> json) {
    final summary = _asMap(json['summary']);
    final filters = _asMap(json['filters']);
    final rawChart = ReportChartData.fromJson(_asMap(json['chart']));
    final filteredChart = ReportChartData(
      buckets: rawChart.buckets,
      series: rawChart.series
          .where((s) => s.key != 'monthly_plan' && s.key != 'monthly_plan_fee')
          .toList(),
    );
    return FeeRevenueReportData(
      period: ReportPeriod.fromJson(_asMap(json['period'])),
      feeGroup: filters['fee_group']?.toString() ?? 'ALL',
      totals: FeeRevenueTotals.fromJson(_asMap(summary['totals'])),
      averages: FeeRevenueAverages.fromJson(_asMap(summary['averages'])),
      shares: FeeRevenueShares.fromJson(_asMap(summary['shares'])),
      chart: filteredChart,
      rows: _asMapList(json['rows']).map(FeeRevenueRow.fromJson).toList(),
    );
  }
}

// =============================================================================
// TAB 2: DÒNG TIỀN & GIAO DỊCH
// =============================================================================

class CashflowRow {
  final String bucketKey;
  final String label;
  final String startDate;
  final String endDate;
  final int topup;
  final int withdraw;
  final int netFlow;
  final int payment;
  final int transfer;
  final int paymentReversal;
  final int totalVolume;
  final int totalCount;
  final int successCount;
  final int pendingCount;
  final int failedCount;
  final double? successRate;

  const CashflowRow({
    required this.bucketKey,
    required this.label,
    required this.startDate,
    required this.endDate,
    required this.topup,
    required this.withdraw,
    required this.netFlow,
    required this.payment,
    required this.transfer,
    required this.paymentReversal,
    required this.totalVolume,
    required this.totalCount,
    required this.successCount,
    required this.pendingCount,
    required this.failedCount,
    required this.successRate,
  });

  factory CashflowRow.fromJson(Map<String, dynamic> json) => CashflowRow(
        bucketKey: json['bucket_key']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        startDate: json['start_date']?.toString() ?? '',
        endDate: json['end_date']?.toString() ?? '',
        topup: _asInt(json['topup']),
        withdraw: _asInt(json['withdraw']),
        netFlow: _asInt(json['net_flow']),
        payment: _asInt(json['payment']),
        transfer: _asInt(json['transfer']),
        paymentReversal: _asInt(json['payment_reversal']),
        totalVolume: _asInt(json['total_volume']),
        totalCount: _asInt(json['total_count']),
        successCount: _asInt(json['success_count']),
        pendingCount: _asInt(json['pending_count']),
        failedCount: _asInt(json['failed_count']),
        successRate: _asNullableDouble(json['success_rate']),
      );
}

class CashflowTotals {
  final int topup;
  final int withdraw;
  final int netFlow;
  final int payment;
  final int transfer;
  final int paymentReversal;
  final int totalVolume;
  final int totalCount;
  final int successCount;
  final int pendingCount;
  final int failedCount;
  final double? successRate;

  const CashflowTotals({
    required this.topup,
    required this.withdraw,
    required this.netFlow,
    required this.payment,
    required this.transfer,
    required this.paymentReversal,
    required this.totalVolume,
    required this.totalCount,
    required this.successCount,
    required this.pendingCount,
    required this.failedCount,
    required this.successRate,
  });

  factory CashflowTotals.fromJson(Map<String, dynamic> json) => CashflowTotals(
        topup: _asInt(json['topup']),
        withdraw: _asInt(json['withdraw']),
        netFlow: _asInt(json['net_flow']),
        payment: _asInt(json['payment']),
        transfer: _asInt(json['transfer']),
        paymentReversal: _asInt(json['payment_reversal']),
        totalVolume: _asInt(json['total_volume']),
        totalCount: _asInt(json['total_count']),
        successCount: _asInt(json['success_count']),
        pendingCount: _asInt(json['pending_count']),
        failedCount: _asInt(json['failed_count']),
        successRate: _asNullableDouble(json['success_rate']),
      );
}

class CashflowAverages {
  final int topup;
  final int withdraw;
  final int netFlow;
  final int payment;
  final int transfer;
  final int paymentReversal;
  final int totalVolume;
  final double totalCount;
  final double successCount;
  final double pendingCount;
  final double failedCount;
  final double? successRate;

  const CashflowAverages({
    required this.topup,
    required this.withdraw,
    required this.netFlow,
    required this.payment,
    required this.transfer,
    required this.paymentReversal,
    required this.totalVolume,
    required this.totalCount,
    required this.successCount,
    required this.pendingCount,
    required this.failedCount,
    required this.successRate,
  });

  factory CashflowAverages.fromJson(Map<String, dynamic> json) =>
      CashflowAverages(
        topup: _asInt(json['topup']),
        withdraw: _asInt(json['withdraw']),
        netFlow: _asInt(json['net_flow']),
        payment: _asInt(json['payment']),
        transfer: _asInt(json['transfer']),
        paymentReversal: _asInt(json['payment_reversal']),
        totalVolume: _asInt(json['total_volume']),
        totalCount: _asDouble(json['total_count']),
        successCount: _asDouble(json['success_count']),
        pendingCount: _asDouble(json['pending_count']),
        failedCount: _asDouble(json['failed_count']),
        successRate: _asNullableDouble(json['success_rate']),
      );
}

class CashflowShares {
  final double topup;
  final double withdraw;
  final double payment;
  final double transfer;
  final double paymentReversal;
  final double totalVolume;
  final double? successRate;

  const CashflowShares({
    required this.topup,
    required this.withdraw,
    required this.payment,
    required this.transfer,
    required this.paymentReversal,
    required this.totalVolume,
    required this.successRate,
  });

  factory CashflowShares.fromJson(Map<String, dynamic> json) => CashflowShares(
        topup: _asDouble(json['topup']),
        withdraw: _asDouble(json['withdraw']),
        payment: _asDouble(json['payment']),
        transfer: _asDouble(json['transfer']),
        paymentReversal: _asDouble(json['payment_reversal']),
        totalVolume: _asDouble(json['total_volume']),
        successRate: _asNullableDouble(json['success_rate']),
      );
}

class SystemLiquiditySnapshot {
  final String? snapshotAt;
  final int userWalletCount;
  final int userBalance;
  final int merchantWalletCount;
  final int merchantBalance;
  final int customerWalletCount;
  final int customerFloatBalance;
  final int systemFeeWalletCount;
  final int systemFeeBalance;
  final int systemPostpaidWalletCount;
  final int systemPostpaidBalance;
  final int systemOtherWalletCount;
  final int systemOtherBalance;
  final int systemWalletCount;
  final int systemTotalBalance;
  final int otherBalance;
  final int totalWalletCount;
  final int totalSystemBalance;

  const SystemLiquiditySnapshot({
    this.snapshotAt,
    required this.userWalletCount,
    required this.userBalance,
    required this.merchantWalletCount,
    required this.merchantBalance,
    required this.customerWalletCount,
    required this.customerFloatBalance,
    required this.systemFeeWalletCount,
    required this.systemFeeBalance,
    required this.systemPostpaidWalletCount,
    required this.systemPostpaidBalance,
    required this.systemOtherWalletCount,
    required this.systemOtherBalance,
    required this.systemWalletCount,
    required this.systemTotalBalance,
    required this.otherBalance,
    required this.totalWalletCount,
    required this.totalSystemBalance,
  });

  factory SystemLiquiditySnapshot.fromJson(Map<String, dynamic> json) {
    final userCount = _asInt(json['user_wallet_count']);
    final userBal = _asInt(json['user_balance']);
    final merchantCount = _asInt(json['merchant_wallet_count']);
    final merchantBal = _asInt(json['merchant_balance']);
    final customerCount = json['customer_wallet_count'] != null
        ? _asInt(json['customer_wallet_count'])
        : userCount + merchantCount;
    final customerBal = json['customer_float_balance'] != null
        ? _asInt(json['customer_float_balance'])
        : userBal + merchantBal;

    final feeCount = _asInt(json['system_fee_wallet_count']);
    final feeBal = _asInt(json['system_fee_balance']);
    final postpaidCount = _asInt(json['system_postpaid_wallet_count']);
    final postpaidBal = _asInt(json['system_postpaid_balance']);
    final sysOtherCount = _asInt(json['system_other_wallet_count']);
    final sysOtherBal = _asInt(json['system_other_balance']);
    final sysCount = json['system_wallet_count'] != null
        ? _asInt(json['system_wallet_count'])
        : feeCount + postpaidCount + sysOtherCount;
    final sysBal = json['system_total_balance'] != null
        ? _asInt(json['system_total_balance'])
        : feeBal + postpaidBal + sysOtherBal;
    final extraOtherBal = _asInt(json['other_balance']);
    final totalCount = json['total_wallet_count'] != null
        ? _asInt(json['total_wallet_count'])
        : customerCount + sysCount;
    final totalBal = json['total_system_balance'] != null
        ? _asInt(json['total_system_balance'])
        : customerBal + sysBal + extraOtherBal;

    return SystemLiquiditySnapshot(
      snapshotAt: json['snapshot_at']?.toString(),
      userWalletCount: userCount,
      userBalance: userBal,
      merchantWalletCount: merchantCount,
      merchantBalance: merchantBal,
      customerWalletCount: customerCount,
      customerFloatBalance: customerBal,
      systemFeeWalletCount: feeCount,
      systemFeeBalance: feeBal,
      systemPostpaidWalletCount: postpaidCount,
      systemPostpaidBalance: postpaidBal,
      systemOtherWalletCount: sysOtherCount,
      systemOtherBalance: sysOtherBal,
      systemWalletCount: sysCount,
      systemTotalBalance: sysBal,
      otherBalance: extraOtherBal,
      totalWalletCount: totalCount,
      totalSystemBalance: totalBal,
    );
  }
}

class CashflowReportData {
  final ReportPeriod period;
  final String transactionType;
  final CashflowTotals totals;
  final CashflowAverages averages;
  final CashflowShares shares;
  final ReportChartData chart;
  final List<CashflowRow> rows;
  final SystemLiquiditySnapshot? liquiditySnapshot;

  const CashflowReportData({
    required this.period,
    required this.transactionType,
    required this.totals,
    required this.averages,
    required this.shares,
    required this.chart,
    required this.rows,
    this.liquiditySnapshot,
  });

  factory CashflowReportData.fromJson(Map<String, dynamic> json) {
    final summary = _asMap(json['summary']);
    final filters = _asMap(json['filters']);
    final rawLiquidity = json['liquidity_snapshot'];
    return CashflowReportData(
      period: ReportPeriod.fromJson(_asMap(json['period'])),
      transactionType: filters['transaction_type']?.toString() ?? 'ALL',
      totals: CashflowTotals.fromJson(_asMap(summary['totals'])),
      averages: CashflowAverages.fromJson(_asMap(summary['averages'])),
      shares: CashflowShares.fromJson(_asMap(summary['shares'])),
      chart: ReportChartData.fromJson(_asMap(json['chart'])),
      rows: _asMapList(json['rows']).map(CashflowRow.fromJson).toList(),
      liquiditySnapshot: rawLiquidity is Map
          ? SystemLiquiditySnapshot.fromJson(
              Map<String, dynamic>.from(rawLiquidity),
            )
          : null,
    );
  }
}

// =============================================================================
// TAB 3: ĐỐI TÁC MERCHANT
// =============================================================================

class MerchantReportRow {
  final String merchantId;
  final String merchantCode;
  final String merchantName;
  final String phone;
  final int paymentFee;
  final int transferFee;
  final int totalFee;
  final int gross;
  final int txCount;
  final double effectiveFeeRate;
  final double revenueShare;

  const MerchantReportRow({
    required this.merchantId,
    required this.merchantCode,
    required this.merchantName,
    required this.phone,
    required this.paymentFee,
    required this.transferFee,
    required this.totalFee,
    required this.gross,
    required this.txCount,
    required this.effectiveFeeRate,
    required this.revenueShare,
  });

  MerchantOption toOption() => MerchantOption(
        id: merchantId,
        code: merchantCode,
        name: merchantName,
        phone: phone,
      );

  factory MerchantReportRow.fromJson(Map<String, dynamic> json) =>
      MerchantReportRow(
        merchantId: json['merchant_id']?.toString() ?? '',
        merchantCode: json['merchant_code']?.toString() ?? '',
        merchantName: json['merchant_name']?.toString() ?? 'Chưa cập nhật',
        phone: json['phone']?.toString() ?? '',
        paymentFee: _asInt(json['payment_fee']),
        transferFee: _asInt(json['transfer_fee']),
        totalFee: _asInt(json['total_fee']),
        gross: _asInt(json['gross']),
        txCount: _asInt(json['tx_count']),
        effectiveFeeRate: _asDouble(json['effective_fee_rate']),
        revenueShare: _asDouble(json['revenue_share']),
      );
}

class MerchantReportTotals {
  final int merchantCount;
  final int paymentFee;
  final int transferFee;
  final int totalFee;
  final int gross;
  final int txCount;
  final double effectiveFeeRate;
  final double revenueShare;

  const MerchantReportTotals({
    required this.merchantCount,
    required this.paymentFee,
    required this.transferFee,
    required this.totalFee,
    required this.gross,
    required this.txCount,
    required this.effectiveFeeRate,
    required this.revenueShare,
  });

  factory MerchantReportTotals.fromJson(Map<String, dynamic> json) =>
      MerchantReportTotals(
        merchantCount: _asInt(json['merchant_count']),
        paymentFee: _asInt(json['payment_fee']),
        transferFee: _asInt(json['transfer_fee']),
        totalFee: _asInt(json['total_fee']),
        gross: _asInt(json['gross']),
        txCount: _asInt(json['tx_count']),
        effectiveFeeRate: _asDouble(json['effective_fee_rate']),
        revenueShare: _asDouble(json['revenue_share']),
      );
}

class MerchantReportAverages {
  final int paymentFee;
  final int transferFee;
  final int totalFee;
  final int gross;
  final double txCount;
  final double effectiveFeeRate;
  final double revenueShare;

  const MerchantReportAverages({
    required this.paymentFee,
    required this.transferFee,
    required this.totalFee,
    required this.gross,
    required this.txCount,
    required this.effectiveFeeRate,
    required this.revenueShare,
  });

  factory MerchantReportAverages.fromJson(Map<String, dynamic> json) =>
      MerchantReportAverages(
        paymentFee: _asInt(json['payment_fee']),
        transferFee: _asInt(json['transfer_fee']),
        totalFee: _asInt(json['total_fee']),
        gross: _asInt(json['gross']),
        txCount: _asDouble(json['tx_count']),
        effectiveFeeRate: _asDouble(json['effective_fee_rate']),
        revenueShare: _asDouble(json['revenue_share']),
      );
}

class MerchantReportShares {
  final double paymentFee;
  final double transferFee;
  final double totalFee;
  final double effectiveFeeRate;
  final double revenueShare;

  const MerchantReportShares({
    required this.paymentFee,
    required this.transferFee,
    required this.totalFee,
    required this.effectiveFeeRate,
    required this.revenueShare,
  });

  factory MerchantReportShares.fromJson(Map<String, dynamic> json) =>
      MerchantReportShares(
        paymentFee: _asDouble(json['payment_fee']),
        transferFee: _asDouble(json['transfer_fee']),
        totalFee: _asDouble(json['total_fee']),
        effectiveFeeRate: _asDouble(json['effective_fee_rate']),
        revenueShare: _asDouble(json['revenue_share']),
      );
}

class MerchantReportData {
  final ReportPeriod period;
  final String transactionType;
  final String? merchantId;
  final String? search;
  final String sortBy;
  final MerchantReportTotals totals;
  final MerchantReportAverages averages;
  final MerchantReportShares shares;
  final ReportChartData chart;
  final List<MerchantReportRow> rows;
  final ReportPagination pagination;

  const MerchantReportData({
    required this.period,
    required this.transactionType,
    this.merchantId,
    this.search,
    required this.sortBy,
    required this.totals,
    required this.averages,
    required this.shares,
    required this.chart,
    required this.rows,
    required this.pagination,
  });

  factory MerchantReportData.fromJson(Map<String, dynamic> json) {
    final summary = _asMap(json['summary']);
    final filters = _asMap(json['filters']);
    return MerchantReportData(
      period: ReportPeriod.fromJson(_asMap(json['period'])),
      transactionType: filters['transaction_type']?.toString() ?? 'ALL',
      merchantId: filters['merchant_id']?.toString(),
      search: filters['search']?.toString(),
      sortBy: filters['sort_by']?.toString() ?? 'revenue',
      totals: MerchantReportTotals.fromJson(_asMap(summary['totals'])),
      averages: MerchantReportAverages.fromJson(_asMap(summary['averages'])),
      shares: MerchantReportShares.fromJson(_asMap(summary['shares'])),
      chart: ReportChartData.fromJson(_asMap(json['chart'])),
      rows: _asMapList(json['rows']).map(MerchantReportRow.fromJson).toList(),
      pagination: ReportPagination.fromJson(_asMap(json['pagination'])),
    );
  }
}

// =============================================================================
// TAB 4: CỔNG THANH TOÁN
// =============================================================================

class GatewayRow {
  final String bucketKey;
  final String label;
  final String startDate;
  final String endDate;
  final int total;
  final int success;
  final int pending;
  final int expired;
  final int failed;
  final int cancelled;
  final int resolved;
  final double? successRate;

  const GatewayRow({
    required this.bucketKey,
    required this.label,
    required this.startDate,
    required this.endDate,
    required this.total,
    required this.success,
    required this.pending,
    required this.expired,
    required this.failed,
    required this.cancelled,
    required this.resolved,
    required this.successRate,
  });

  factory GatewayRow.fromJson(Map<String, dynamic> json) => GatewayRow(
        bucketKey: json['bucket_key']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        startDate: json['start_date']?.toString() ?? '',
        endDate: json['end_date']?.toString() ?? '',
        total: _asInt(json['total']),
        success: _asInt(json['success']),
        pending: _asInt(json['pending']),
        expired: _asInt(json['expired']),
        failed: _asInt(json['failed']),
        cancelled: _asInt(json['cancelled']),
        resolved: _asInt(json['resolved']),
        successRate: _asNullableDouble(json['success_rate']),
      );
}

class GatewayTotals {
  final int total;
  final int success;
  final int pending;
  final int expired;
  final int failed;
  final int cancelled;
  final int resolved;
  final double? successRate;

  const GatewayTotals({
    required this.total,
    required this.success,
    required this.pending,
    required this.expired,
    required this.failed,
    required this.cancelled,
    required this.resolved,
    required this.successRate,
  });

  factory GatewayTotals.fromJson(Map<String, dynamic> json) => GatewayTotals(
        total: _asInt(json['total']),
        success: _asInt(json['success']),
        pending: _asInt(json['pending']),
        expired: _asInt(json['expired']),
        failed: _asInt(json['failed']),
        cancelled: _asInt(json['cancelled']),
        resolved: _asInt(json['resolved']),
        successRate: _asNullableDouble(json['success_rate']),
      );
}

class GatewayAverages {
  final double total;
  final double success;
  final double pending;
  final double expired;
  final double failed;
  final double cancelled;
  final double resolved;
  final double? successRate;

  const GatewayAverages({
    required this.total,
    required this.success,
    required this.pending,
    required this.expired,
    required this.failed,
    required this.cancelled,
    required this.resolved,
    required this.successRate,
  });

  factory GatewayAverages.fromJson(Map<String, dynamic> json) => GatewayAverages(
        total: _asDouble(json['total']),
        success: _asDouble(json['success']),
        pending: _asDouble(json['pending']),
        expired: _asDouble(json['expired']),
        failed: _asDouble(json['failed']),
        cancelled: _asDouble(json['cancelled']),
        resolved: _asDouble(json['resolved']),
        successRate: _asNullableDouble(json['success_rate']),
      );
}

class GatewayShares {
  final double total;
  final double success;
  final double pending;
  final double expired;
  final double failed;
  final double cancelled;
  final double resolved;
  final double? successRate;

  const GatewayShares({
    required this.total,
    required this.success,
    required this.pending,
    required this.expired,
    required this.failed,
    required this.cancelled,
    required this.resolved,
    required this.successRate,
  });

  factory GatewayShares.fromJson(Map<String, dynamic> json) => GatewayShares(
        total: _asDouble(json['total']),
        success: _asDouble(json['success']),
        pending: _asDouble(json['pending']),
        expired: _asDouble(json['expired']),
        failed: _asDouble(json['failed']),
        cancelled: _asDouble(json['cancelled']),
        resolved: _asDouble(json['resolved']),
        successRate: _asNullableDouble(json['success_rate']),
      );
}

class GatewayReportData {
  final ReportPeriod period;
  final String? merchantId;
  final GatewayTotals totals;
  final GatewayAverages averages;
  final GatewayShares shares;
  final ReportChartData chart;
  final List<GatewayRow> rows;

  const GatewayReportData({
    required this.period,
    this.merchantId,
    required this.totals,
    required this.averages,
    required this.shares,
    required this.chart,
    required this.rows,
  });

  factory GatewayReportData.fromJson(Map<String, dynamic> json) {
    final summary = _asMap(json['summary']);
    final filters = _asMap(json['filters']);
    return GatewayReportData(
      period: ReportPeriod.fromJson(_asMap(json['period'])),
      merchantId: filters['merchant_id']?.toString(),
      totals: GatewayTotals.fromJson(_asMap(summary['totals'])),
      averages: GatewayAverages.fromJson(_asMap(summary['averages'])),
      shares: GatewayShares.fromJson(_asMap(summary['shares'])),
      chart: ReportChartData.fromJson(_asMap(json['chart'])),
      rows: _asMapList(json['rows']).map(GatewayRow.fromJson).toList(),
    );
  }
}

// =============================================================================
// TAB 5: TĂNG TRƯỞNG & HOẠT ĐỘNG
// =============================================================================

class GrowthActivityRow {
  final String bucketKey;
  final String label;
  final String startDate;
  final String endDate;
  final int newUsers;
  final int newMerchants;
  final int totalNewAccounts;
  final int? totalLogins;
  final int? uniqueUsers;
  final int txSuccessCount;
  final int txSuccessGross;

  const GrowthActivityRow({
    required this.bucketKey,
    required this.label,
    required this.startDate,
    required this.endDate,
    required this.newUsers,
    required this.newMerchants,
    required this.totalNewAccounts,
    required this.totalLogins,
    required this.uniqueUsers,
    required this.txSuccessCount,
    required this.txSuccessGross,
  });

  factory GrowthActivityRow.fromJson(Map<String, dynamic> json) =>
      GrowthActivityRow(
        bucketKey: json['bucket_key']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        startDate: json['start_date']?.toString() ?? '',
        endDate: json['end_date']?.toString() ?? '',
        newUsers: _asInt(json['new_users']),
        newMerchants: _asInt(json['new_merchants']),
        totalNewAccounts: _asInt(json['total_new_accounts']),
        totalLogins: _asNullableInt(json['total_logins']),
        uniqueUsers: _asNullableInt(json['unique_users']),
        txSuccessCount: _asInt(json['tx_success_count']),
        txSuccessGross: _asInt(json['tx_success_gross']),
      );
}

class GrowthActivityTotals {
  final int newUsers;
  final int newMerchants;
  final int totalNewAccounts;
  final int? totalLogins;
  final int? uniqueUsers;
  final int txSuccessCount;
  final int txSuccessGross;

  const GrowthActivityTotals({
    required this.newUsers,
    required this.newMerchants,
    required this.totalNewAccounts,
    required this.totalLogins,
    required this.uniqueUsers,
    required this.txSuccessCount,
    required this.txSuccessGross,
  });

  factory GrowthActivityTotals.fromJson(Map<String, dynamic> json) =>
      GrowthActivityTotals(
        newUsers: _asInt(json['new_users']),
        newMerchants: _asInt(json['new_merchants']),
        totalNewAccounts: _asInt(json['total_new_accounts']),
        totalLogins: _asNullableInt(json['total_logins']),
        uniqueUsers: _asNullableInt(json['unique_users']),
        txSuccessCount: _asInt(json['tx_success_count']),
        txSuccessGross: _asInt(json['tx_success_gross']),
      );
}

class GrowthActivityAverages {
  final double newUsers;
  final double newMerchants;
  final double totalNewAccounts;
  final double? totalLogins;
  final double? uniqueUsers;
  final double txSuccessCount;
  final int txSuccessGross;

  const GrowthActivityAverages({
    required this.newUsers,
    required this.newMerchants,
    required this.totalNewAccounts,
    required this.totalLogins,
    required this.uniqueUsers,
    required this.txSuccessCount,
    required this.txSuccessGross,
  });

  factory GrowthActivityAverages.fromJson(Map<String, dynamic> json) =>
      GrowthActivityAverages(
        newUsers: _asDouble(json['new_users']),
        newMerchants: _asDouble(json['new_merchants']),
        totalNewAccounts: _asDouble(json['total_new_accounts']),
        totalLogins: _asNullableDouble(json['total_logins']),
        uniqueUsers: _asNullableDouble(json['unique_users']),
        txSuccessCount: _asDouble(json['tx_success_count']),
        txSuccessGross: _asInt(json['tx_success_gross']),
      );
}

class GrowthActivityShares {
  final double newUsers;
  final double newMerchants;
  final double totalNewAccounts;

  const GrowthActivityShares({
    required this.newUsers,
    required this.newMerchants,
    required this.totalNewAccounts,
  });

  factory GrowthActivityShares.fromJson(Map<String, dynamic> json) =>
      GrowthActivityShares(
        newUsers: _asDouble(json['new_users']),
        newMerchants: _asDouble(json['new_merchants']),
        totalNewAccounts: _asDouble(json['total_new_accounts']),
      );
}

class GrowthPercentMap {
  final double? newUsers;
  final double? newMerchants;
  final double? totalNewAccounts;
  final double? totalLogins;
  final double? uniqueUsers;
  final double? txSuccessCount;
  final double? txSuccessGross;

  const GrowthPercentMap({
    this.newUsers,
    this.newMerchants,
    this.totalNewAccounts,
    this.totalLogins,
    this.uniqueUsers,
    this.txSuccessCount,
    this.txSuccessGross,
  });

  factory GrowthPercentMap.fromJson(Map<String, dynamic> json) =>
      GrowthPercentMap(
        newUsers: _asNullableDouble(json['new_users']),
        newMerchants: _asNullableDouble(json['new_merchants']),
        totalNewAccounts: _asNullableDouble(json['total_new_accounts']),
        totalLogins: _asNullableDouble(json['total_logins']),
        uniqueUsers: _asNullableDouble(json['unique_users']),
        txSuccessCount: _asNullableDouble(json['tx_success_count']),
        txSuccessGross: _asNullableDouble(json['tx_success_gross']),
      );
}

class GrowthActivityReportData {
  final ReportPeriod period;
  final ReportPeriod? previousPeriod;
  final String role;
  final bool loginsAvailable;
  final GrowthActivityTotals totals;
  final GrowthActivityAverages averages;
  final GrowthActivityShares shares;
  final GrowthActivityTotals previousTotals;
  final GrowthPercentMap growthPercent;
  final ReportChartData chart;
  final List<GrowthActivityRow> rows;

  const GrowthActivityReportData({
    required this.period,
    this.previousPeriod,
    required this.role,
    required this.loginsAvailable,
    required this.totals,
    required this.averages,
    required this.shares,
    required this.previousTotals,
    required this.growthPercent,
    required this.chart,
    required this.rows,
  });

  factory GrowthActivityReportData.fromJson(Map<String, dynamic> json) {
    final summary = _asMap(json['summary']);
    final filters = _asMap(json['filters']);
    final meta = _asMap(json['meta']);
    final prevPeriodMap = _asMap(meta['previous_period']);
    return GrowthActivityReportData(
      period: ReportPeriod.fromJson(_asMap(json['period'])),
      previousPeriod: prevPeriodMap.isNotEmpty
          ? ReportPeriod.fromJson(prevPeriodMap)
          : null,
      role: filters['role']?.toString() ?? 'ALL',
      loginsAvailable: meta['logins_available'] == true,
      totals: GrowthActivityTotals.fromJson(_asMap(summary['totals'])),
      averages: GrowthActivityAverages.fromJson(_asMap(summary['averages'])),
      shares: GrowthActivityShares.fromJson(_asMap(summary['shares'])),
      previousTotals: GrowthActivityTotals.fromJson(
        _asMap(summary['previous_totals']),
      ),
      growthPercent: GrowthPercentMap.fromJson(
        _asMap(summary['growth_percent']),
      ),
      chart: ReportChartData.fromJson(_asMap(json['chart'])),
      rows: _asMapList(json['rows']).map(GrowthActivityRow.fromJson).toList(),
    );
  }
}

class ReportExportFile {
  final List<int> bytes;
  final String fileName;

  const ReportExportFile({
    required this.bytes,
    required this.fileName,
  });
}
