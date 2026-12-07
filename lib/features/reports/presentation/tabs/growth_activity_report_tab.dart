// growth_activity_report_tab.dart: Tab 5 — Báo cáo Tăng trưởng & Hoạt động kèm đăng nhập Mobile App và so sánh kỳ liền trước.
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../data/report_api_service.dart';
import '../../models/report_models.dart';
import '../widgets/report_accounting_table.dart';
import '../widgets/report_action_toolbar.dart';
import '../widgets/report_chart_card.dart';
import '../widgets/report_combo_chart.dart';
import '../widgets/report_filter_bar.dart';
import '../widgets/report_formatters.dart';

const List<ReportDropdownOption<String>> _kRoleOptions = [
  ReportDropdownOption(value: 'ALL', label: 'Tất cả vai trò'),
  ReportDropdownOption(value: 'USER', label: 'Người dùng cá nhân'),
  ReportDropdownOption(value: 'MERCHANT', label: 'Đối tác Merchant'),
];

const List<ReportTableColumn> _kGrowthColumns = [
  ReportTableColumn(
    id: 'time',
    label: 'Thời gian',
    width: 96,
    alignment: Alignment.centerLeft,
    isNumeric: false,
    locked: true,
  ),
  ReportTableColumn(id: 'new_users', label: 'Người dùng mới', width: 108),
  ReportTableColumn(id: 'new_merchants', label: 'Merchant mới', width: 104),
  ReportTableColumn(id: 'total_new_accounts', label: 'Tổng TK mới', width: 104),
  ReportTableColumn(
    id: 'total_logins',
    label: 'Lượt đăng nhập App',
    width: 112,
  ),
  ReportTableColumn(
    id: 'unique_users',
    label: 'Người dùng duy nhất',
    width: 116,
    tooltip:
        'Dòng Tổng là số người dùng duy nhất toàn kỳ từ MongoDB, không cộng dồn theo ngày',
  ),
  ReportTableColumn(id: 'tx_success_count', label: 'GD thành công', width: 108),
  ReportTableColumn(
    id: 'tx_success_gross',
    label: 'Giá trị GD thành công',
    width: 134,
  ),
];

class GrowthActivityReportTab extends StatefulWidget {
  final ReportApiService api;
  final DateTime startDate;
  final DateTime endDate;
  final void Function(DateTime start, DateTime end) onDateRangeChanged;
  final bool isActive;
  final Future<void> Function({
    required DateTime startDate,
    required DateTime endDate,
  })
  onExportExcel;
  final bool isExporting;

  const GrowthActivityReportTab({
    super.key,
    required this.api,
    required this.startDate,
    required this.endDate,
    required this.onDateRangeChanged,
    this.isActive = true,
    required this.onExportExcel,
    required this.isExporting,
  });

  @override
  State<GrowthActivityReportTab> createState() =>
      _GrowthActivityReportTabState();
}

class _GrowthActivityReportTabState extends State<GrowthActivityReportTab> {
  String _role = 'ALL';
  bool _pendingDateReload = false;

  bool _loading = true;
  String? _error;
  GrowthActivityReportData? _data;
  int _reqSeq = 0;

  @override
  void initState() {
    super.initState();
    _fetchData(notifyLoading: false);
  }

  @override
  void didUpdateWidget(covariant GrowthActivityReportTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final dateChanged =
        !isSameCalendarDay(oldWidget.startDate, widget.startDate) ||
        !isSameCalendarDay(oldWidget.endDate, widget.endDate);
    if (dateChanged) {
      if (widget.isActive) {
        _pendingDateReload = false;
        _fetchData(notifyLoading: false);
      } else {
        _reqSeq++;
        _pendingDateReload = true;
      }
    } else if (!oldWidget.isActive && widget.isActive && _pendingDateReload) {
      _pendingDateReload = false;
      _fetchData(notifyLoading: false);
    }
  }

  Future<void> _fetchData({
    bool forceRefresh = false,
    bool notifyLoading = true,
  }) async {
    final seq = ++_reqSeq;
    if (notifyLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      _loading = true;
      _error = null;
    }

    try {
      final result = await widget.api.getGrowthActivity(
        startDate: formatApiDate(widget.startDate),
        endDate: formatApiDate(widget.endDate),
        groupBy: resolveReportAutoGroupBy(widget.startDate, widget.endDate),
        role: _role,
        forceRefresh: forceRefresh,
      );
      if (!mounted || seq != _reqSeq) return;
      setState(() {
        _data = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _reqSeq) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _onRoleChanged(String value) {
    if (value == _role) return;
    setState(() => _role = value);
    _fetchData();
  }

  void _resetFilters() {
    final range = currentMonthRangeInVietnam();
    final dateWillChange =
        !isSameCalendarDay(widget.startDate, range.start) ||
        !isSameCalendarDay(widget.endDate, range.end);
    setState(() {
      _role = 'ALL';
    });
    if (dateWillChange) {
      widget.onDateRangeChanged(range.start, range.end);
    } else {
      _fetchData();
    }
  }

  Widget _buildComparisonStrip(
    BuildContext context,
    GrowthActivityReportData data,
  ) {
    final isDark = AppColors.isDark(context);
    final prevLabel = data.previousPeriod != null
        ? 'So với kỳ trước (${data.previousPeriod!.startDate} – ${data.previousPeriod!.endDate})'
        : 'So với kỳ liền trước';

    Widget buildChip({
      required String title,
      required String currentValue,
      required String previousValue,
      required double? growthPercent,
      bool unavailable = false,
    }) {
      final isPositive = (growthPercent ?? 0) > 0;
      final isNegative = (growthPercent ?? 0) < 0;
      final badgeBg = unavailable
          ? AppColors.getWarningBg(context)
          : isPositive
          ? AppColors.getSuccessBg(context)
          : isNegative
          ? AppColors.getDangerBg(context)
          : AppColors.getSurfaceMuted(context);
      final badgeText = unavailable
          ? AppColors.getWarningText(context)
          : isPositive
          ? AppColors.getSuccessText(context)
          : isNegative
          ? AppColors.getDangerText(context)
          : AppColors.getTextSecondary(context);

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.getSurface(context),
          borderRadius: AppDimensions.borderRadiusMd,
          border: Border.all(color: AppColors.getBorder(context)),
          boxShadow: isDark ? null : AppDimensions.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: AppTypography.labelSmall(
                color: AppColors.getTextSecondary(context),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  currentValue,
                  style: unavailable
                      ? AppTypography.bodyMedium(
                          color: AppColors.getTextSecondary(context),
                        ).copyWith(fontStyle: FontStyle.italic)
                      : AppTypography.monoCode(
                          color: AppColors.getTextPrimary(context),
                          fontSize: 15,
                        ).copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: AppDimensions.borderRadiusFull,
                  ),
                  child: Text(
                    unavailable
                        ? 'Không khả dụng'
                        : formatReportGrowth(growthPercent),
                    style: AppTypography.labelSmall(
                      color: badgeText,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (!unavailable) ...[
              const SizedBox(height: 2),
              Text(
                'Kỳ trước: $previousValue',
                style: AppTypography.labelSmall(
                  color: AppColors.getTextMuted(context),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            prevLabel,
            style: AppTypography.labelMedium(
              color: AppColors.getTextSecondary(context),
            ),
          ),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            buildChip(
              title: 'Tài khoản đăng ký mới',
              currentValue: formatReportInt(data.totals.totalNewAccounts),
              previousValue: formatReportInt(
                data.previousTotals.totalNewAccounts,
              ),
              growthPercent: data.growthPercent.totalNewAccounts,
            ),
            buildChip(
              title: 'Giao dịch thành công',
              currentValue: formatReportInt(data.totals.txSuccessCount),
              previousValue: formatReportInt(
                data.previousTotals.txSuccessCount,
              ),
              growthPercent: data.growthPercent.txSuccessCount,
            ),
            buildChip(
              title: 'Giá trị GD thành công',
              currentValue: formatReportVnd(data.totals.txSuccessGross),
              previousValue: formatReportVnd(
                data.previousTotals.txSuccessGross,
              ),
              growthPercent: data.growthPercent.txSuccessGross,
            ),
            buildChip(
              title: 'Người dùng đăng nhập duy nhất (toàn kỳ)',
              currentValue: data.loginsAvailable
                  ? formatReportInt(data.totals.uniqueUsers)
                  : 'Không khả dụng',
              previousValue: data.loginsAvailable
                  ? formatReportInt(data.previousTotals.uniqueUsers)
                  : 'Không khả dụng',
              growthPercent: data.growthPercent.uniqueUsers,
              unavailable: !data.loginsAvailable,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMongoOfflineNotice(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.getWarningBg(context),
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.getWarningBorder(context)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.getWarningText(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Nguồn dữ liệu đăng nhập Mobile App (MongoDB) hiện không khả dụng. Các cột đăng nhập hiển thị "Không khả dụng"; dữ liệu tài khoản và giao dịch từ PostgreSQL vẫn đầy đủ.',
              style: AppTypography.bodySmall(
                color: AppColors.getWarningText(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  ReportChartData? _buildNewAccountsChart(GrowthActivityReportData? data) {
    if (data == null) return null;
    final barSeries = data.chart.series
        .where((s) => s.key == 'new_users' || s.key == 'new_merchants')
        .toList();
    return ReportChartData(buckets: data.chart.buckets, series: barSeries);
  }

  ReportChartData? _buildActivityChart(GrowthActivityReportData? data) {
    if (data == null) return null;
    final series = <ReportChartSeries>[
      ReportChartSeries(
        key: 'tx_success_count',
        label: 'Giao dịch thành công',
        type: 'line',
        axis: 'left',
        unit: 'GD',
        values: data.rows.map((r) => r.txSuccessCount.toDouble()).toList(),
      ),
    ];

    if (data.loginsAvailable) {
      final apiDau = data.chart.series
          .where((s) => s.key == 'unique_users')
          .firstOrNull;
      final dauValues = apiDau != null
          ? apiDau.values
          : data.rows.map((r) => r.uniqueUsers?.toDouble()).toList();
      series.add(
        ReportChartSeries(
          key: 'unique_users',
          label: 'Người dùng đăng nhập (DAU)',
          type: 'line',
          axis: 'right',
          unit: 'DAU',
          values: dauValues,
        ),
      );
    }

    return ReportChartData(buckets: data.chart.buckets, series: series);
  }

  Widget _buildDauUnavailableChip(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.getWarningBg(context),
        borderRadius: AppDimensions.borderRadiusFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 13,
            color: AppColors.getWarningText(context),
          ),
          const SizedBox(width: 5),
          Text(
            'DAU tạm không khả dụng',
            style: AppTypography.labelSmall(
              color: AppColors.getWarningText(context),
            ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final rows = data?.rows ?? const <GrowthActivityRow>[];
    final loginsAvailable = data?.loginsAvailable ?? true;

    final tableRows = rows
        .map(
          (r) => ReportTableRowData(
            id: r.bucketKey,
            cells: {
              'time': r.label,
              'new_users': formatReportInt(r.newUsers),
              'new_merchants': formatReportInt(r.newMerchants),
              'total_new_accounts': formatReportInt(r.totalNewAccounts),
              'total_logins': loginsAvailable
                  ? formatReportInt(r.totalLogins)
                  : 'Không khả dụng',
              'unique_users': loginsAvailable
                  ? formatReportInt(r.uniqueUsers)
                  : 'Không khả dụng',
              'tx_success_count': formatReportInt(r.txSuccessCount),
              'tx_success_gross': formatReportVnd(r.txSuccessGross),
            },
          ),
        )
        .toList();

    final totalCells = data == null
        ? const <String, String>{}
        : {
            'time': 'Tổng',
            'new_users': formatReportInt(data.totals.newUsers),
            'new_merchants': formatReportInt(data.totals.newMerchants),
            'total_new_accounts': formatReportInt(data.totals.totalNewAccounts),
            'total_logins': loginsAvailable
                ? formatReportInt(data.totals.totalLogins)
                : 'Không khả dụng',
            'unique_users': loginsAvailable
                ? formatReportInt(data.totals.uniqueUsers)
                : 'Không khả dụng',
            'tx_success_count': formatReportInt(data.totals.txSuccessCount),
            'tx_success_gross': formatReportVnd(data.totals.txSuccessGross),
          };

    final shareCells = data == null
        ? const <String, String>{}
        : {
            'time': 'Tỷ lệ',
            'new_users': formatReportPercent(data.shares.newUsers),
            'new_merchants': formatReportPercent(data.shares.newMerchants),
            'total_new_accounts': formatReportPercent(
              data.shares.totalNewAccounts,
            ),
            'total_logins': '—',
            'unique_users': 'Toàn kỳ',
            'tx_success_count': '—',
            'tx_success_gross': '—',
          };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReportFilterBar(
          startDate: widget.startDate,
          endDate: widget.endDate,
          onDateRangeChanged: widget.onDateRangeChanged,
          extraFilters: [
            ReportFilterDropdown<String>(
              label: 'Vai trò tài khoản',
              value: _role,
              options: _kRoleOptions,
              onChanged: _onRoleChanged,
              minWidth: 205,
            ),
          ],
          onReset: _resetFilters,
          isLoading: _loading,
        ),
        if (!_loading && data != null) ...[
          const SizedBox(height: AppDimensions.spaceMd),
          _buildComparisonStrip(context, data),
          if (!data.loginsAvailable) ...[
            const SizedBox(height: AppDimensions.spaceSm + 4),
            _buildMongoOfflineNotice(context),
          ],
        ],
        const SizedBox(height: AppDimensions.spaceMd),
        ReportChartSplitRow(
          leftFlex: 50,
          rightFlex: 50,
          left: ReportComboChart(
            title: 'Tăng trưởng tài khoản mới',
            subtitle:
                'Kỳ áp dụng: ${formatDateOnly(widget.startDate)} – ${formatDateOnly(widget.endDate)} • Phân tách Người dùng cá nhân và Merchant',
            data: _buildNewAccountsChart(data),
            seriesColors: const {
              'new_users': Color(0xFF2563EB),
              'new_merchants': Color(0xFF10B981),
            },
            leftAxisUnit: 'TK',
            stackedBars: true,
            height: 295,
            isLoading: _loading,
            errorMessage: _error,
          ),
          right: ReportComboChart(
            title: 'Hoạt động giao dịch & Đăng nhập App',
            subtitle: data != null && !data.loginsAvailable
                ? 'Chỉ hiển thị Giao dịch thành công (MongoDB tạm không khả dụng)'
                : 'Đối chiếu Giao dịch thành công (GD) và Người dùng đăng nhập',
            data: _buildActivityChart(data),
            seriesColors: const {
              'tx_success_count': Color(0xFF7C3AED),
              'unique_users': Color(0xFF06B6D4),
            },
            leftAxisUnit: 'GD',
            rightAxisUnit: 'DAU',
            stackedBars: false,
            height: 295,
            headerTrailing: data != null && !data.loginsAvailable
                ? _buildDauUnavailableChip(context)
                : null,
            isLoading: _loading,
            errorMessage: _error,
          ),
        ),
        const SizedBox(height: AppDimensions.spaceMd),
        ReportActionToolbar(
          onExportExcel: () => widget.onExportExcel(
            startDate: widget.startDate,
            endDate: widget.endDate,
          ),
          isExporting: widget.isExporting,
          leadingExtra: data != null
              ? Text(
                  '${rows.length} mốc • Tổng TK mới: ${formatReportInt(data.totals.totalNewAccounts)} • GD thành công: ${formatReportInt(data.totals.txSuccessCount)}',
                  style: AppTypography.bodySmall(
                    color: AppColors.getTextSecondary(context),
                  ),
                )
              : null,
        ),
        const SizedBox(height: AppDimensions.spaceSm + 4),
        ReportAccountingTable(
          columns: _kGrowthColumns,
          rows: tableRows,
          totalRowCells: totalCells,
          shareRowCells: shareCells,
          isLoading: _loading,
          errorMessage: _error,
          onRetry: () => _fetchData(forceRefresh: true),
          onResetFilters: _resetFilters,
        ),
      ],
    );
  }
}
