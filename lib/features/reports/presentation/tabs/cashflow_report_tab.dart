// cashflow_report_tab.dart: Tab 2 — Báo cáo Dòng tiền & Giao dịch theo thời gian (tách riêng hoàn tiền Merchant).
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../data/report_api_service.dart';
import '../../models/report_models.dart';
import '../widgets/cashflow_liquidity_section.dart';
import '../widgets/report_accounting_table.dart';
import '../widgets/report_action_toolbar.dart';
import '../widgets/report_filter_bar.dart';
import '../widgets/report_formatters.dart';

const List<ReportDropdownOption<String>> _kCashflowTypeOptions = [
  ReportDropdownOption(value: 'ALL', label: 'Tất cả'),
  ReportDropdownOption(value: 'TOPUP', label: 'Nạp tiền'),
  ReportDropdownOption(value: 'WITHDRAW', label: 'Rút tiền'),
  ReportDropdownOption(value: 'PAYMENT', label: 'Thanh toán QR'),
  ReportDropdownOption(value: 'TRANSFER', label: 'Chuyển tiền'),
  ReportDropdownOption(value: 'PAYMENT_REVERSAL', label: 'Hoàn tiền Merchant'),
];

const List<ReportTableColumn> _kCashflowColumns = [
  ReportTableColumn(
    id: 'time',
    label: 'Thời gian',
    width: 90,
    alignment: Alignment.centerLeft,
    isNumeric: false,
    locked: true,
  ),
  ReportTableColumn(id: 'topup', label: 'Nạp tiền', width: 112),
  ReportTableColumn(id: 'withdraw', label: 'Rút tiền', width: 112),
  ReportTableColumn(id: 'net_flow', label: 'Dòng tiền ròng', width: 116),
  ReportTableColumn(id: 'payment', label: 'Thanh toán QR', width: 110),
  ReportTableColumn(id: 'transfer', label: 'Chuyển tiền', width: 108),
  ReportTableColumn(
    id: 'payment_reversal',
    label: 'Hoàn tiền Merchant',
    width: 106,
  ),
  ReportTableColumn(id: 'success_count', label: 'GD thành công', width: 92),
  ReportTableColumn(id: 'failed_count', label: 'GD thất bại', width: 78),
  ReportTableColumn(id: 'success_rate', label: 'Tỷ lệ thành công', width: 90),
];

class CashflowReportTab extends StatefulWidget {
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

  const CashflowReportTab({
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
  State<CashflowReportTab> createState() => _CashflowReportTabState();
}

class _CashflowReportTabState extends State<CashflowReportTab> {
  String _txType = 'ALL';
  bool _pendingDateReload = false;

  bool _loading = true;
  String? _error;
  CashflowReportData? _data;
  int _reqSeq = 0;

  @override
  void initState() {
    super.initState();
    _fetchData(notifyLoading: false);
  }

  @override
  void didUpdateWidget(covariant CashflowReportTab oldWidget) {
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
      final result = await widget.api.getCashflow(
        startDate: formatApiDate(widget.startDate),
        endDate: formatApiDate(widget.endDate),
        groupBy: resolveReportAutoGroupBy(widget.startDate, widget.endDate),
        transactionType: _txType,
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

  void _onTxTypeChanged(String value) {
    if (value == _txType) return;
    setState(() => _txType = value);
    _fetchData();
  }

  void _resetFilters() {
    final range = currentMonthRangeInVietnam();
    final dateWillChange =
        !isSameCalendarDay(widget.startDate, range.start) ||
        !isSameCalendarDay(widget.endDate, range.end);
    setState(() {
      _txType = 'ALL';
    });
    if (dateWillChange) {
      widget.onDateRangeChanged(range.start, range.end);
    } else {
      _fetchData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final rows = data?.rows ?? const <CashflowRow>[];

    final tableRows = rows
        .map(
          (r) => ReportTableRowData(
            id: r.bucketKey,
            cells: {
              'time': r.label,
              'topup': formatReportVnd(r.topup),
              'withdraw': formatReportVnd(r.withdraw),
              'net_flow': formatReportSignedVnd(r.netFlow),
              'payment': formatReportVnd(r.payment),
              'transfer': formatReportVnd(r.transfer),
              'payment_reversal': formatReportVnd(r.paymentReversal),
              'success_count': formatReportInt(r.successCount),
              'failed_count': formatReportInt(r.failedCount),
              'success_rate': formatReportPercent(r.successRate),
            },
          ),
        )
        .toList();

    final totalCells = data == null
        ? const <String, String>{}
        : {
            'time': 'Tổng',
            'topup': formatReportVnd(data.totals.topup),
            'withdraw': formatReportVnd(data.totals.withdraw),
            'net_flow': formatReportSignedVnd(data.totals.netFlow),
            'payment': formatReportVnd(data.totals.payment),
            'transfer': formatReportVnd(data.totals.transfer),
            'payment_reversal': formatReportVnd(data.totals.paymentReversal),
            'success_count': formatReportInt(data.totals.successCount),
            'failed_count': formatReportInt(data.totals.failedCount),
            'success_rate': formatReportPercent(data.totals.successRate),
          };

    final shareCells = data == null
        ? const <String, String>{}
        : {
            'time': 'Tỷ lệ',
            'topup': formatReportPercent(data.shares.topup),
            'withdraw': formatReportPercent(data.shares.withdraw),
            'net_flow': '—',
            'payment': formatReportPercent(data.shares.payment),
            'transfer': formatReportPercent(data.shares.transfer),
            'payment_reversal': formatReportPercent(
              data.shares.paymentReversal,
            ),
            'success_count': '—',
            'failed_count': '—',
            'success_rate': formatReportPercent(data.shares.successRate),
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
              label: 'Loại giao dịch',
              value: _txType,
              options: _kCashflowTypeOptions,
              onChanged: _onTxTypeChanged,
              minWidth: 205,
            ),
          ],
          onReset: _resetFilters,
          isLoading: _loading,
        ),
        const SizedBox(height: AppDimensions.spaceMd),
        CashflowLiquiditySection(
          snapshot: data?.liquiditySnapshot,
          isLoading: _loading && data == null,
        ),
        if (data?.liquiditySnapshot != null || (_loading && data == null))
          const SizedBox(height: AppDimensions.spaceMd),
        ReportActionToolbar(
          onExportExcel: () => widget.onExportExcel(
            startDate: widget.startDate,
            endDate: widget.endDate,
          ),
          isExporting: widget.isExporting,
          leadingExtra: data != null
              ? Text(
                  '${rows.length} mốc • Dòng tiền ròng: ${formatReportSignedVnd(data.totals.netFlow)} • Tỷ lệ thành công: ${formatReportPercent(data.totals.successRate)}',
                  style: AppTypography.bodySmall(
                    color: AppColors.getTextSecondary(context),
                  ),
                )
              : null,
        ),
        const SizedBox(height: AppDimensions.spaceSm + 4),
        ReportAccountingTable(
          columns: _kCashflowColumns,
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
