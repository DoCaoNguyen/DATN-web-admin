import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../transaction/data/transaction_api_service.dart';
import '../data/dashboard_api_service.dart';
import '../models/dashboard_model.dart';
import 'widgets/kpi_card_grid.dart';
import 'widgets/tx_stats_chart.dart';
import 'widgets/tx_status_distribution_card.dart';
import 'widgets/tx_volume_chart_card.dart';
import '../../../core/widgets/app_date_range_picker.dart';
import '../../reports/data/report_api_service.dart';
import '../../reports/presentation/fee_revenue_card.dart';

class DashboardScreen extends StatefulWidget {
  final TransactionApiService? transactionApiService;
  final DashboardApiService? dashboardApiService;
  final ReportApiService? reportApiService;
  final bool isActive;

  const DashboardScreen({
    super.key,
    this.transactionApiService,
    this.dashboardApiService,
    this.reportApiService,
    this.isActive = true,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final DashboardApiService _dashboardApiService;
  late DateTime _appliedStartDate;
  late DateTime _appliedEndDate;
  String? _appliedGroupByOverride;
  String _cashflowGroupBy = 'day';
  String _volumeGroupBy = 'day';
  ({DateTime start, DateTime end, String returnLabel})? _quarterReturnContext;
  int _requestId = 0;

  bool _isLoading = true;
  String? _errorMessage;
  List<KpiItemData> _kpiCards = [];
  PostpaidRevenueData? _postpaidRevenue;
  MerchantFeeRevenueData? _merchantFeeRevenue;
  List<ChartPointData> _cashflowPoints = [];
  List<VolumePointData> _volumePoints = [];
  int _totalVolumeCount = 0;
  List<StatusDistributionData> _statusDistributions = [];
  DateTime _lastSyncTime = DateTime.now();
  Timer? _autoSyncTimer;

  @override
  void initState() {
    super.initState();
    final defaultRange = currentMonthRangeInVietnam();
    _appliedStartDate = defaultRange.start;
    _appliedEndDate = defaultRange.end;

    _dashboardApiService = widget.dashboardApiService ??
        DashboardApiService(
          client: widget.transactionApiService?.httpClient,
          token: widget.transactionApiService?.token,
          cache: widget.transactionApiService?.cache,
        );

    _loadDashboardData();

    if (widget.isActive) {
      _startAutoSyncTimer();
    }
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        _startAutoSyncTimer();
      } else {
        _stopAutoSyncTimer();
      }
    }
  }

  void _startAutoSyncTimer() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && widget.isActive && !_isLoading) {
        _loadDashboardData(isSilent: true, forceRefresh: true);
      }
    });
  }

  void _stopAutoSyncTimer() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
  }

  @override
  void dispose() {
    _stopAutoSyncTimer();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _resolveQuarterReturnLabel(DateTime start, DateTime end) {
    final todayVn = nowInVietnam();
    final isAllTime = _isSameDay(start, DateTime(2022, 1, 1)) &&
        _isSameDay(end, DateTime(todayVn.year, todayVn.month, todayVn.day));
    return isAllTime ? 'Quay lại Toàn thời gian' : 'Quay lại xem theo quý';
  }

  void _onQuarterSelected(DateTime? start, DateTime? end) {
    if (start == null || end == null) return;
    final cleanStart = DateTime(start.year, start.month, start.day);
    final cleanEnd = DateTime(end.year, end.month, end.day);
    final previousStart = _appliedStartDate;
    final previousEnd = _appliedEndDate;

    setState(() {
      _quarterReturnContext = (
        start: previousStart,
        end: previousEnd,
        returnLabel: _resolveQuarterReturnLabel(previousStart, previousEnd),
      );
      _appliedStartDate = cleanStart;
      _appliedEndDate = cleanEnd;
      _appliedGroupByOverride = 'month';
    });
    _loadDashboardData();
  }

  void _onReturnToQuarterlyView() {
    final ctx = _quarterReturnContext;
    if (ctx == null) return;
    setState(() {
      _appliedStartDate = ctx.start;
      _appliedEndDate = ctx.end;
      _appliedGroupByOverride = null;
      _quarterReturnContext = null;
    });
    _loadDashboardData();
  }

  Future<void> _loadDashboardData({
    bool isSilent = false,
    bool forceRefresh = false,
  }) async {
    final requestId = ++_requestId;

    setState(() {
      if (!isSilent) {
        _isLoading = true;
        _errorMessage = null;
      }
    });

    final startStr = formatApiDate(_appliedStartDate);
    final endStr = formatApiDate(_appliedEndDate);
    final groupByOverride = _appliedGroupByOverride;

    try {
      final results = await Future.wait<dynamic>([
        _dashboardApiService.getOverview(
          startDate: startStr,
          endDate: endStr,
          forceRefresh: forceRefresh,
        ),
        _dashboardApiService.getCashflow(
          startDate: startStr,
          endDate: endStr,
          groupBy: groupByOverride,
          forceRefresh: forceRefresh,
        ),
        _dashboardApiService.getTransactionVolume(
          startDate: startStr,
          endDate: endStr,
          groupBy: groupByOverride,
          forceRefresh: forceRefresh,
        ),
      ]);

      if (!mounted || requestId != _requestId) return;

      final overview = results[0] as DashboardOverviewResult;
      final cashflow = results[1] as DashboardCashflowResult;
      final volume = results[2] as DashboardTransactionVolumeResult;

      setState(() {
        _kpiCards = overview.kpiCards;
        _postpaidRevenue = overview.postpaidRevenue;
        _merchantFeeRevenue = overview.merchantFeeRevenue;
        _statusDistributions = overview.statusDistributions;
        _cashflowPoints = cashflow.points;
        _cashflowGroupBy = cashflow.period.groupBy;
        _volumePoints = volume.points;
        _volumeGroupBy = volume.period.groupBy;
        _totalVolumeCount = volume.totalCount;
        _isLoading = false;
        _errorMessage = null;
        _lastSyncTime = DateTime.now();
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      if (!isSilent) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
          if (_kpiCards.isEmpty) {
            _kpiCards = DashboardMetrics.computeKpiCards([]);
          }
        });
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final displayCards = _kpiCards.length == 5 ? _kpiCards : DashboardMetrics.computeKpiCards([]);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Breadcrumb & Header Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Breadcrumb
                    Row(
                      children: [
                        Text(
                          'Trang chủ',
                          style: AppTypography.labelSmall(color: const Color(0xFF64748B)).copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right, size: 14, color: Color(0xFF94A3B8)),
                        const SizedBox(width: 4),
                        Text(
                          'Tổng quan Dashboard',
                          style: AppTypography.labelSmall(
                            color: AppColors.getTextPrimary(context),
                          ).copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Title + Live Badge
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        Text(
                          'Tổng quan Hệ thống Ví điện tử',
                          style: AppTypography.headlineMedium(
                            color: AppColors.getTextPrimary(context),
                          ).copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFF1E3A8A).withValues(alpha: 0.4)
                                : const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFF1E40AF)
                                  : const Color(0xFFBFDBFE),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF2563EB),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Dữ liệu thời gian thực • Cập nhật lúc ${formatTimeShort(_lastSyncTime)}',
                                style: AppTypography.labelSmall(
                                  color: Theme.of(context).brightness == Brightness.dark
                                      ? const Color(0xFF93C5FD)
                                      : const Color(0xFF1D4ED8),
                                ).copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Header Actions: Date Range Picker & Sync
              const SizedBox(width: 16),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppDateRangePicker(
                    initialStartDate: _appliedStartDate,
                    initialEndDate: _appliedEndDate,
                    onDateRangeSelected: (start, end) {
                      setState(() {
                        _appliedStartDate = DateTime(start.year, start.month, start.day);
                        _appliedEndDate = DateTime(end.year, end.month, end.day);
                        _appliedGroupByOverride = null;
                        _quarterReturnContext = null;
                      });
                      _loadDashboardData();
                    },
                  ),
                ],
              ),
            ],
          ),

          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFF87171)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Không thể đồng bộ dữ liệu Dashboard: $_errorMessage',
                      style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _loadDashboardData(forceRefresh: true),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),

          // 2. SECTION A: KPI OVERVIEW CARDS (4 + 3 LAYOUT)
          KpiCardGrid(
            cards: displayCards,
            postpaidRevenue: _postpaidRevenue,
            isPostpaidLoading: _isLoading && _postpaidRevenue == null,
            hasPostpaidError: _errorMessage != null && _postpaidRevenue == null,
            trailingRow2Cards: [
              FeeRevenueCard(
                data: _merchantFeeRevenue,
                isLoading: _isLoading && _merchantFeeRevenue == null,
                hasError: _errorMessage != null && _merchantFeeRevenue == null,
              ),
            ],
          ),

          const SizedBox(height: 20),

          // 3. SECTION B: MAIN FINANCIAL TRANSACTION CHART
          TxStatsChart(
            points: _cashflowPoints,
            startDate: _appliedStartDate,
            endDate: _appliedEndDate,
            isQuarterMode: _cashflowGroupBy == 'quarter',
            onQuarterSelected: (point) =>
                _onQuarterSelected(point.startDate, point.endDate),
            quarterReturnLabel: _quarterReturnContext?.returnLabel,
            onReturnToQuarterly: _quarterReturnContext != null
                ? _onReturnToQuarterlyView
                : null,
          ),

          const SizedBox(height: 20),

          // 4. SECTION C: TWO ANALYTICS CARDS SIDE BY SIDE (50% / 50% GRID)
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 1050) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TxVolumeChartCard(
                        points: _volumePoints,
                        totalCount: _totalVolumeCount,
                        isQuarterMode: _volumeGroupBy == 'quarter',
                        onQuarterSelected: (point) =>
                            _onQuarterSelected(point.startDate, point.endDate),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: TxStatusDistributionCard(
                        distributions: _statusDistributions,
                      ),
                    ),
                  ],
                );
              } else {
                return Column(
                  children: [
                    TxVolumeChartCard(
                      points: _volumePoints,
                      totalCount: _totalVolumeCount,
                      isQuarterMode: _volumeGroupBy == 'quarter',
                      onQuarterSelected: (point) =>
                          _onQuarterSelected(point.startDate, point.endDate),
                    ),
                    const SizedBox(height: 20),
                    TxStatusDistributionCard(
                      distributions: _statusDistributions,
                    ),
                  ],
                );
              }
            },
          ),

          const SizedBox(height: 28),
        ],
      ),
    );
  }
}
