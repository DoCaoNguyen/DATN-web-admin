// fee_revenue_report_tab.dart: Tab 1 — Báo cáo Doanh thu phí theo 6 nguồn thực thu từ sổ cái.
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../data/report_api_service.dart';
import '../../models/report_models.dart';
import '../widgets/report_accounting_table.dart';
import '../widgets/report_action_toolbar.dart';
import '../widgets/report_filter_bar.dart';
import '../widgets/report_formatters.dart';

const List<ReportDropdownOption<String>> _kFeeGroupOptions = [
  ReportDropdownOption(value: 'ALL', label: 'Tất cả nguồn phí'),
  ReportDropdownOption(value: 'MERCHANT', label: 'Phí Merchant QR'),
  ReportDropdownOption(
    value: 'USER_WITHDRAW',
    label: 'Phí Người dùng & Rút tiền',
  ),
  ReportDropdownOption(value: 'POSTPAID', label: 'Phí Ví trả sau'),
];

const List<ReportTableColumn> _kFeeRevenueColumns = [
  ReportTableColumn(
    id: 'time',
    label: 'Thời gian',
    width: 98,
    alignment: Alignment.centerLeft,
    isNumeric: false,
    locked: true,
  ),
  ReportTableColumn(
    id: 'qr_fee_payment',
    label: 'Phí QR Thanh toán',
    width: 118,
  ),
  ReportTableColumn(
    id: 'qr_fee_transfer',
    label: 'Phí QR Chuyển tiền',
    width: 110,
  ),
  ReportTableColumn(id: 'user_fee', label: 'Phí Người dùng', width: 92),
  ReportTableColumn(id: 'withdraw_fee', label: 'Phí Rút tiền', width: 92),
  ReportTableColumn(
    id: 'postpaid_service_fee',
    label: 'Phí DV Ví trả sau',
    width: 104,
  ),
  ReportTableColumn(
    id: 'postpaid_late_fee',
    label: 'Phí Trễ hạn VTS',
    width: 104,
  ),
  ReportTableColumn(id: 'total_fee', label: 'Tổng phí thực thu', width: 126),
  ReportTableColumn(id: 'entry_count', label: 'Số lượt thu phí', width: 94),
];

class FeeRevenueReportTab extends StatefulWidget {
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

  const FeeRevenueReportTab({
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
  State<FeeRevenueReportTab> createState() => _FeeRevenueReportTabState();
}

class _FeeRevenueReportTabState extends State<FeeRevenueReportTab> {
  String _feeGroup = 'ALL';
  bool _pendingDateReload = false;

  bool _loading = true;
  String? _error;
  FeeRevenueReportData? _data;
  int _reqSeq = 0;

  @override
  void initState() {
    super.initState();
    _fetchData(notifyLoading: false);
  }

  @override
  void didUpdateWidget(covariant FeeRevenueReportTab oldWidget) {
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
      final result = await widget.api.getFeeRevenue(
        startDate: formatApiDate(widget.startDate),
        endDate: formatApiDate(widget.endDate),
        groupBy: resolveReportAutoGroupBy(widget.startDate, widget.endDate),
        feeGroup: _feeGroup,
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

  void _onFeeGroupChanged(String value) {
    if (value == _feeGroup) return;
    setState(() => _feeGroup = value);
    _fetchData();
  }

  void _resetFilters() {
    final range = currentMonthRangeInVietnam();
    final dateWillChange =
        !isSameCalendarDay(widget.startDate, range.start) ||
        !isSameCalendarDay(widget.endDate, range.end);
    setState(() {
      _feeGroup = 'ALL';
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
    final rows = data?.rows ?? const <FeeRevenueRow>[];

    final tableRows = rows
        .map(
          (r) => ReportTableRowData(
            id: r.bucketKey,
            cells: {
              'time': r.label,
              'qr_fee_payment': formatReportVnd(r.qrFeePayment),
              'qr_fee_transfer': formatReportVnd(r.qrFeeTransfer),
              'user_fee': formatReportVnd(r.userFee),
              'withdraw_fee': formatReportVnd(r.withdrawFee),
              'postpaid_service_fee': formatReportVnd(r.postpaidServiceFee),
              'postpaid_late_fee': formatReportVnd(r.postpaidLateFee),
              'total_fee': formatReportVnd(r.totalFee),
              'entry_count': formatReportInt(r.entryCount),
            },
          ),
        )
        .toList();

    final totalCells = data == null
        ? const <String, String>{}
        : {
            'time': 'Tổng',
            'qr_fee_payment': formatReportVnd(data.totals.qrFeePayment),
            'qr_fee_transfer': formatReportVnd(data.totals.qrFeeTransfer),
            'user_fee': formatReportVnd(data.totals.userFee),
            'withdraw_fee': formatReportVnd(data.totals.withdrawFee),
            'postpaid_service_fee': formatReportVnd(
              data.totals.postpaidServiceFee,
            ),
            'postpaid_late_fee': formatReportVnd(data.totals.postpaidLateFee),
            'total_fee': formatReportVnd(data.totals.totalFee),
            'entry_count': formatReportInt(data.totals.entryCount),
          };

    final shareCells = data == null
        ? const <String, String>{}
        : {
            'time': 'Tỷ lệ',
            'qr_fee_payment': formatReportPercent(data.shares.qrFeePayment),
            'qr_fee_transfer': formatReportPercent(data.shares.qrFeeTransfer),
            'user_fee': formatReportPercent(data.shares.userFee),
            'withdraw_fee': formatReportPercent(data.shares.withdrawFee),
            'postpaid_service_fee': formatReportPercent(
              data.shares.postpaidServiceFee,
            ),
            'postpaid_late_fee': formatReportPercent(
              data.shares.postpaidLateFee,
            ),
            'total_fee': formatReportPercent(data.shares.totalFee),
            'entry_count': '—',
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
              label: 'Nhóm phí',
              value: _feeGroup,
              options: _kFeeGroupOptions,
              onChanged: _onFeeGroupChanged,
              minWidth: 215,
            ),
          ],
          onReset: _resetFilters,
          isLoading: _loading,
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
                  '${rows.length} mốc thời gian • Tổng thực thu: ${formatReportVnd(data.totals.totalFee)}',
                  style: AppTypography.bodySmall(
                    color: AppColors.getTextSecondary(context),
                  ),
                )
              : null,
        ),
        const SizedBox(height: AppDimensions.spaceSm + 4),
        ReportAccountingTable(
          columns: _kFeeRevenueColumns,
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
