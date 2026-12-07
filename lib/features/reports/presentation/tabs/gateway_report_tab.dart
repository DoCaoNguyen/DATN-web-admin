// gateway_report_tab.dart: Tab 4 — Báo cáo Cổng thanh toán theo chuỗi thời gian (không có lọc loại giao dịch).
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
import '../widgets/report_merchant_picker.dart';

const List<ReportTableColumn> _kGatewayColumns = [
  ReportTableColumn(
    id: 'time',
    label: 'Thời gian',
    width: 96,
    alignment: Alignment.centerLeft,
    isNumeric: false,
    locked: true,
  ),
  ReportTableColumn(id: 'total', label: 'Tổng yêu cầu', width: 92),
  ReportTableColumn(id: 'success', label: 'Thành công', width: 94),
  ReportTableColumn(
    id: 'pending',
    label: 'Đang chờ',
    width: 86,
    tooltip:
        'Không đưa vào mẫu số tỷ lệ thành công vì chưa có kết quả cuối cùng',
  ),
  ReportTableColumn(id: 'expired', label: 'Hết hạn', width: 82),
  ReportTableColumn(id: 'failed', label: 'Thất bại', width: 82),
  ReportTableColumn(id: 'cancelled', label: 'Đã hủy', width: 82),
  ReportTableColumn(
    id: 'resolved',
    label: 'Đã kết thúc',
    width: 102,
    tooltip: 'Thành công + Hết hạn + Thất bại + Đã hủy (loại trừ Đang chờ)',
  ),
  ReportTableColumn(id: 'success_rate', label: 'Tỷ lệ thành công', width: 112),
];

class GatewayReportTab extends StatefulWidget {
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

  const GatewayReportTab({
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
  State<GatewayReportTab> createState() => _GatewayReportTabState();
}

class _GatewayReportTabState extends State<GatewayReportTab> {
  MerchantOption? _selectedMerchant;
  bool _pendingDateReload = false;

  bool _loading = true;
  String? _error;
  GatewayReportData? _data;
  int _reqSeq = 0;

  @override
  void initState() {
    super.initState();
    _fetchData(notifyLoading: false);
  }

  @override
  void didUpdateWidget(covariant GatewayReportTab oldWidget) {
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
      final result = await widget.api.getGateway(
        startDate: formatApiDate(widget.startDate),
        endDate: formatApiDate(widget.endDate),
        groupBy: resolveReportAutoGroupBy(widget.startDate, widget.endDate),
        merchantId: _selectedMerchant?.id,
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

  void _onMerchantChanged(MerchantOption? picked) {
    if (picked?.id == _selectedMerchant?.id) return;
    setState(() => _selectedMerchant = picked);
    _fetchData();
  }

  void _resetFilters() {
    final range = currentMonthRangeInVietnam();
    final dateWillChange =
        !isSameCalendarDay(widget.startDate, range.start) ||
        !isSameCalendarDay(widget.endDate, range.end);
    setState(() {
      _selectedMerchant = null;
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
    final rows = data?.rows ?? const <GatewayRow>[];

    final tableRows = rows
        .map(
          (r) => ReportTableRowData(
            id: r.bucketKey,
            cells: {
              'time': r.label,
              'total': formatReportInt(r.total),
              'success': formatReportInt(r.success),
              'pending': formatReportInt(r.pending),
              'expired': formatReportInt(r.expired),
              'failed': formatReportInt(r.failed),
              'cancelled': formatReportInt(r.cancelled),
              'resolved': formatReportInt(r.resolved),
              'success_rate': formatReportPercent(r.successRate),
            },
          ),
        )
        .toList();

    final totalCells = data == null
        ? const <String, String>{}
        : {
            'time': 'Tổng',
            'total': formatReportInt(data.totals.total),
            'success': formatReportInt(data.totals.success),
            'pending': formatReportInt(data.totals.pending),
            'expired': formatReportInt(data.totals.expired),
            'failed': formatReportInt(data.totals.failed),
            'cancelled': formatReportInt(data.totals.cancelled),
            'resolved': formatReportInt(data.totals.resolved),
            'success_rate': formatReportPercent(data.totals.successRate),
          };

    final shareCells = data == null
        ? const <String, String>{}
        : {
            'time': 'Tỷ lệ',
            'total': formatReportPercent(data.shares.total),
            'success': formatReportPercent(data.shares.success),
            'pending': formatReportPercent(data.shares.pending),
            'expired': formatReportPercent(data.shares.expired),
            'failed': formatReportPercent(data.shares.failed),
            'cancelled': formatReportPercent(data.shares.cancelled),
            'resolved': formatReportPercent(data.shares.resolved),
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
            ReportMerchantPicker(
              selectedMerchant: _selectedMerchant,
              onSearch: (q) => widget.api.searchMerchantOptions(
                startDate: formatApiDate(widget.startDate),
                endDate: formatApiDate(widget.endDate),
                search: q,
              ),
              onChanged: _onMerchantChanged,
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
                  '${formatReportInt(data.totals.total)} yêu cầu • Đã kết thúc: ${formatReportInt(data.totals.resolved)} • Tỷ lệ thành công: ${formatReportPercent(data.totals.successRate)}',
                  style: AppTypography.bodySmall(
                    color: AppColors.getTextSecondary(context),
                  ),
                )
              : null,
        ),
        const SizedBox(height: AppDimensions.spaceSm + 4),
        ReportAccountingTable(
          columns: _kGatewayColumns,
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
