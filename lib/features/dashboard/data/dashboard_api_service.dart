import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/cache/admin_read_cache.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../transaction/data/transaction_api_service.dart';
import '../../transaction/models/transaction_model.dart';
import '../models/dashboard_model.dart';

class DashboardApiException implements Exception {
  final String message;
  final int? statusCode;

  const DashboardApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class DashboardPeriodInfo {
  final String startDate;
  final String endDate;
  final String timezone;
  final String groupBy;

  const DashboardPeriodInfo({
    required this.startDate,
    required this.endDate,
    this.timezone = 'Asia/Ho_Chi_Minh',
    this.groupBy = 'day',
  });

  factory DashboardPeriodInfo.fromJson(
    Map<String, dynamic>? json, {
    String? fallbackStartDate,
    String? fallbackEndDate,
  }) {
    final defaultRange = currentMonthRangeInVietnam();
    return DashboardPeriodInfo(
      startDate: json?['start_date']?.toString() ??
          fallbackStartDate ??
          formatApiDate(defaultRange.start),
      endDate: json?['end_date']?.toString() ??
          fallbackEndDate ??
          formatApiDate(defaultRange.end),
      timezone: json?['timezone']?.toString() ?? 'Asia/Ho_Chi_Minh',
      groupBy: json?['group_by']?.toString() ?? 'day',
    );
  }
}

class DashboardOverviewResult {
  final DashboardPeriodInfo period;
  final List<KpiItemData> kpiCards;
  final PostpaidRevenueData? postpaidRevenue;
  final MerchantFeeRevenueData? merchantFeeRevenue;
  final List<StatusDistributionData> statusDistributions;

  const DashboardOverviewResult({
    required this.period,
    required this.kpiCards,
    this.postpaidRevenue,
    this.merchantFeeRevenue,
    required this.statusDistributions,
  });
}

class DashboardCashflowResult {
  final DashboardPeriodInfo period;
  final List<ChartPointData> points;

  const DashboardCashflowResult({
    required this.period,
    required this.points,
  });
}

class DashboardTransactionVolumeResult {
  final DashboardPeriodInfo period;
  final int totalCount;
  final List<VolumePointData> points;

  const DashboardTransactionVolumeResult({
    required this.period,
    required this.totalCount,
    required this.points,
  });
}

class DashboardApiService {
  static String? defaultToken;
  final dynamic _client;
  final String? token;
  final AdminReadCache _cache;

  DashboardApiService({dynamic client, this.token, AdminReadCache? cache})
      : _client = client ?? http.Client(),
        _cache = cache ?? (client == null ? AdminReadCache.instance : AdminReadCache());

  dynamic get httpClient => _client;
  AdminReadCache get cache => _cache;

  String? get _effectiveToken =>
      token ?? defaultToken ?? TransactionApiService.defaultToken;

  Map<String, String> get _headers =>
      ApiConstants.headersWithAuth(_effectiveToken);

  Map<String, String> _buildDateQueryParams(
    String? startDate,
    String? endDate, {
    String? groupBy,
  }) {
    final queryParams = <String, String>{};
    if (startDate != null && startDate.isNotEmpty) {
      queryParams['start_date'] = startDate;
    }
    if (endDate != null && endDate.isNotEmpty) {
      queryParams['end_date'] = endDate;
    }
    if (groupBy != null && groupBy.trim().isNotEmpty) {
      queryParams['group_by'] = groupBy.trim();
    }
    return queryParams;
  }

  Future<Map<String, dynamic>> _getJson(
    String url, {
    String? startDate,
    String? endDate,
    String? groupBy,
  }) async {
    final queryParams = _buildDateQueryParams(
      startDate,
      endDate,
      groupBy: groupBy,
    );
    final baseUri = Uri.parse(url);
    final uri = baseUri.replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );

    final http.Response response;
    try {
      response = await _client.get(uri, headers: _headers);
    } catch (_) {
      throw const DashboardApiException(
        'Không thể kết nối đến máy chủ quản trị.',
        statusCode: 0,
      );
    }

    final Map<String, dynamic> body;
    try {
      body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw DashboardApiException(
        'Phản hồi từ máy chủ không hợp lệ.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body['data'] as Map<String, dynamic>? ?? {};
    }

    final message =
        body['message'] as String? ?? 'Không thể tải dữ liệu Dashboard.';
    throw DashboardApiException(message, statusCode: response.statusCode);
  }

  /// GET /api/v2/admin/dashboard/overview
  Future<DashboardOverviewResult> getOverview({
    String? startDate,
    String? endDate,
    bool forceRefresh = false,
  }) {
    final key = AdminReadCache.buildKey('dashboard:overview', {
      'start_date': startDate,
      'end_date': endDate,
    });
    return _cache.getOrFetch<DashboardOverviewResult>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _getJson(
          ApiConstants.dashboardOverview,
          startDate: startDate,
          endDate: endDate,
        );

        final period = DashboardPeriodInfo.fromJson(
          data['period'] as Map<String, dynamic>?,
          fallbackStartDate: startDate,
          fallbackEndDate: endDate,
        );

        if (data['kpis'] is Map<String, dynamic>) {
          final kpis = data['kpis'] as Map<String, dynamic>;
          final rawStatuses = data['status_distribution'] as List<dynamic>? ?? [];
          final statusDistributions = _parseStatusDistributions(rawStatuses);

          int qrSuccessCount = 0;
          for (final d in statusDistributions) {
            if (d.type == TransactionType.payment) {
              qrSuccessCount = d.successCount;
              break;
            }
          }

          final totalTransactions =
              (kpis['total_transactions'] as num?)?.toInt() ?? 0;
          final totalTopup = (kpis['total_topup'] as num?) ?? 0;
          final totalWithdraw = (kpis['total_withdraw'] as num?) ?? 0;
          final netCashflow =
              (kpis['net_cashflow'] as num?) ?? (totalTopup - totalWithdraw);
          final totalQrPayment = (kpis['total_qr_payment'] as num?) ?? 0;

          final kpiCards = DashboardMetrics.buildKpiCardsFromTotals(
            totalTransactions: totalTransactions,
            totalTopup: totalTopup,
            totalWithdraw: totalWithdraw,
            netCashflow: netCashflow,
            totalQrPayment: totalQrPayment,
            qrSuccessCount: qrSuccessCount,
          );
          final rawPostpaid = data['postpaid_revenue'];
          final postpaidRevenue = rawPostpaid is Map<String, dynamic>
              ? PostpaidRevenueData.fromJson(rawPostpaid)
              : rawPostpaid is Map
                  ? PostpaidRevenueData.fromJson(
                      Map<String, dynamic>.from(rawPostpaid),
                    )
                  : null;
          final rawMerchantFee = data['merchant_fee_revenue'];
          final merchantFeeRevenue = rawMerchantFee is Map<String, dynamic>
              ? MerchantFeeRevenueData.fromJson(rawMerchantFee)
              : rawMerchantFee is Map
                  ? MerchantFeeRevenueData.fromJson(
                      Map<String, dynamic>.from(rawMerchantFee),
                    )
                  : null;

          return DashboardOverviewResult(
            period: period,
            kpiCards: kpiCards,
            postpaidRevenue: postpaidRevenue,
            merchantFeeRevenue: merchantFeeRevenue,
            statusDistributions: statusDistributions,
          );
        }

        // Fallback cho mock client trả về định dạng danh sách giao dịch
        final rawItems = data['items'] as List<dynamic>? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map(TransactionModel.fromJson)
            .toList();
        final pagination = PaginationModel.fromJson(
          data['pagination'] as Map<String, dynamic>?,
        );

        return DashboardOverviewResult(
          period: period,
          kpiCards: DashboardMetrics.computeKpiCards(
            items,
            totalTransactionsCount: pagination.total,
          ),
          statusDistributions: DashboardMetrics.computeStatusDistribution(items),
        );
      },
    );
  }

  /// GET /api/v2/admin/dashboard/cashflow
  Future<DashboardCashflowResult> getCashflow({
    String? startDate,
    String? endDate,
    String? groupBy,
    bool forceRefresh = false,
  }) {
    final normalizedGroupBy =
        (groupBy != null && groupBy.trim().isNotEmpty) ? groupBy.trim() : null;
    final key = AdminReadCache.buildKey('dashboard:cashflow', {
      'start_date': startDate,
      'end_date': endDate,
      'group_by': ?normalizedGroupBy,
    });
    return _cache.getOrFetch<DashboardCashflowResult>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _getJson(
          ApiConstants.dashboardCashflow,
          startDate: startDate,
          endDate: endDate,
          groupBy: normalizedGroupBy,
        );

        final period = DashboardPeriodInfo.fromJson(
          data['period'] as Map<String, dynamic>?,
          fallbackStartDate: startDate,
          fallbackEndDate: endDate,
        );

        if (data['buckets'] is List) {
          final rawBuckets =
              (data['buckets'] as List).whereType<Map<String, dynamic>>().toList();
          final points = List<ChartPointData>.generate(rawBuckets.length, (i) {
            final b = rawBuckets[i];
            final topup = (b['topup'] as num?) ?? 0;
            final withdraw = (b['withdraw'] as num?) ?? 0;
            final qrPayment = (b['qr_payment'] as num?) ?? 0;
            final netFlow = (b['net_flow'] as num?) ?? (topup - withdraw);
            return ChartPointData(
              timeLabel: b['label']?.toString() ?? '',
              topupAmount: topup,
              withdrawAmount: withdraw,
              qrPaymentAmount: qrPayment,
              netAmount: netFlow,
              isCurrent: i == rawBuckets.length - 1,
              bucketKey: b['bucket_key']?.toString(),
              startDate: parseDashboardApiDate(b['start_date']),
              endDate: parseDashboardApiDate(b['end_date']),
            );
          });

          return DashboardCashflowResult(
            period: period,
            points: points,
          );
        }

        final rawItems = data['items'] as List<dynamic>? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map(TransactionModel.fromJson)
            .toList();

        return DashboardCashflowResult(
          period: period,
          points: DashboardMetrics.computeStatsChartPoints(items, ChartPeriod.month),
        );
      },
    );
  }

  /// GET /api/v2/admin/dashboard/transaction-volume
  Future<DashboardTransactionVolumeResult> getTransactionVolume({
    String? startDate,
    String? endDate,
    String? groupBy,
    bool forceRefresh = false,
  }) {
    final normalizedGroupBy =
        (groupBy != null && groupBy.trim().isNotEmpty) ? groupBy.trim() : null;
    final key = AdminReadCache.buildKey('dashboard:volume', {
      'start_date': startDate,
      'end_date': endDate,
      'group_by': ?normalizedGroupBy,
    });
    return _cache.getOrFetch<DashboardTransactionVolumeResult>(
      key: key,
      forceRefresh: forceRefresh,
      fetcher: () async {
        final data = await _getJson(
          ApiConstants.dashboardTransactionVolume,
          startDate: startDate,
          endDate: endDate,
          groupBy: normalizedGroupBy,
        );

        final period = DashboardPeriodInfo.fromJson(
          data['period'] as Map<String, dynamic>?,
          fallbackStartDate: startDate,
          fallbackEndDate: endDate,
        );

        if (data['buckets'] is List) {
          final rawBuckets =
              (data['buckets'] as List).whereType<Map<String, dynamic>>().toList();
          final points = List<VolumePointData>.generate(rawBuckets.length, (i) {
            final b = rawBuckets[i];
            final count = (b['count'] as num?)?.toInt() ?? 0;
            return VolumePointData(
              timeLabel: b['label']?.toString() ?? '',
              count: count,
              isCurrent: i == rawBuckets.length - 1,
              bucketKey: b['bucket_key']?.toString(),
              startDate: parseDashboardApiDate(b['start_date']),
              endDate: parseDashboardApiDate(b['end_date']),
            );
          });
          final totalCount = (data['total_count'] as num?)?.toInt() ??
              points.fold<int>(0, (sum, p) => sum + p.count);

          return DashboardTransactionVolumeResult(
            period: period,
            totalCount: totalCount,
            points: points,
          );
        }

        final rawItems = data['items'] as List<dynamic>? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map(TransactionModel.fromJson)
            .toList();
        final points =
            DashboardMetrics.computeVolumePoints(items, ChartPeriod.month);
        final totalCount = points.fold<int>(0, (sum, p) => sum + p.count);

        return DashboardTransactionVolumeResult(
          period: period,
          totalCount: totalCount,
          points: points,
        );
      },
    );
  }

  List<StatusDistributionData> _parseStatusDistributions(
    List<dynamic> rawStatuses,
  ) {
    final byType = <String, Map<String, dynamic>>{};
    for (final item in rawStatuses.whereType<Map<String, dynamic>>()) {
      final typeStr = (item['type']?.toString() ?? '').toUpperCase();
      if (typeStr.isNotEmpty) {
        byType[typeStr] = item;
      }
    }

    const configs = [
      (
        key: 'TOPUP',
        type: TransactionType.topup,
        title: '1. Nạp tiền',
      ),
      (
        key: 'WITHDRAW',
        type: TransactionType.withdraw,
        title: '2. Rút tiền',
      ),
      (
        key: 'TRANSFER',
        type: TransactionType.transfer,
        title: '3. Chuyển tiền',
      ),
      (
        key: 'PAYMENT',
        type: TransactionType.payment,
        title: '4. Thanh toán QR',
      ),
      (
        key: 'REFUND',
        type: null,
        title: '5. Hoàn tiền',
      ),
    ];

    return configs.map((cfg) {
      final row = byType[cfg.key];
      final successCount = (row?['completed_count'] as num?)?.toInt() ??
          (row?['success_count'] as num?)?.toInt() ??
          0;
      final pendingCount = (row?['pending_count'] as num?)?.toInt() ?? 0;
      final failedCount = (row?['failed_count'] as num?)?.toInt() ?? 0;
      final totalCount = (row?['total_count'] as num?)?.toInt() ??
          (successCount + pendingCount + failedCount);

      return StatusDistributionData(
        typeKey: cfg.key,
        type: cfg.type,
        title: cfg.title,
        totalCount: totalCount,
        successCount: successCount,
        pendingCount: pendingCount,
        failedCount: failedCount,
      );
    }).toList();
  }
}
