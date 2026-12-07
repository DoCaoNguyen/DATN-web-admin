// merchant_report_tab.dart: Tab 3 — Báo cáo Đối tác Merchant (bảng phân trang, tổng toàn bộ tập lọc).
import 'dart:async';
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

const List<ReportDropdownOption<String>> _kMerchantTxTypeOptions = [
  ReportDropdownOption(value: 'ALL', label: 'Tất cả nghiệp vụ Merchant'),
  ReportDropdownOption(value: 'PAYMENT', label: 'Thanh toán QR'),
  ReportDropdownOption(value: 'TRANSFER', label: 'Chuyển tiền vào Merchant'),
];

const List<ReportDropdownOption<String>> _kMerchantSortOptions = [
  ReportDropdownOption(value: 'revenue', label: 'Phí thực thu cao nhất'),
  ReportDropdownOption(value: 'gross', label: 'Doanh số GD cao nhất'),
  ReportDropdownOption(value: 'transactions', label: 'Số giao dịch nhiều nhất'),
];

const List<ReportTableColumn> _kMerchantColumns = [
  ReportTableColumn(
    id: 'merchant_name',
    label: 'Đối tác Merchant',
    width: 172,
    alignment: Alignment.centerLeft,
    isNumeric: false,
    locked: true,
  ),
  ReportTableColumn(
    id: 'merchant_code',
    label: 'Mã Merchant',
    width: 102,
    alignment: Alignment.centerLeft,
    isNumeric: false,
  ),
  ReportTableColumn(id: 'payment_fee', label: 'Phí Thanh toán QR', width: 116),
  ReportTableColumn(id: 'transfer_fee', label: 'Phí Chuyển tiền', width: 106),
  ReportTableColumn(id: 'total_fee', label: 'Tổng phí thực thu', width: 118),
  ReportTableColumn(id: 'gross', label: 'Doanh số GD (GMV)', width: 120),
  ReportTableColumn(id: 'tx_count', label: 'Số giao dịch', width: 74),
  ReportTableColumn(
    id: 'effective_fee_rate',
    label: 'Tỷ suất phí hiệu dụng',
    width: 88,
  ),
  ReportTableColumn(id: 'revenue_share', label: 'Tỷ trọng phí', width: 88),
];

class MerchantReportTab extends StatefulWidget {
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

  const MerchantReportTab({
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
  State<MerchantReportTab> createState() => _MerchantReportTabState();
}

class _MerchantReportTabState extends State<MerchantReportTab> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  String _txType = 'ALL';
  String _sortBy = 'revenue';
  MerchantOption? _selectedMerchant;
  String? _search;
  int _page = 1;
  bool _pendingDateReload = false;

  bool _loading = true;
  String? _error;
  MerchantReportData? _data;
  int _reqSeq = 0;

  @override
  void initState() {
    super.initState();
    _fetchData(notifyLoading: false);
  }

  @override
  void didUpdateWidget(covariant MerchantReportTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final dateChanged =
        !isSameCalendarDay(oldWidget.startDate, widget.startDate) ||
        !isSameCalendarDay(oldWidget.endDate, widget.endDate);
    if (dateChanged) {
      _page = 1;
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

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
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
      final result = await widget.api.getMerchants(
        startDate: formatApiDate(widget.startDate),
        endDate: formatApiDate(widget.endDate),
        transactionType: _txType,
        merchantId: _selectedMerchant?.id,
        search: _search,
        sortBy: _sortBy,
        page: _page,
        limit: 20,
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
    setState(() {
      _txType = value;
      _page = 1;
    });
    _fetchData();
  }

  void _onSortByChanged(String value) {
    if (value == _sortBy) return;
    setState(() {
      _sortBy = value;
      _page = 1;
    });
    _fetchData();
  }

  void _onMerchantChanged(MerchantOption? picked) {
    if (picked?.id == _selectedMerchant?.id) return;
    setState(() {
      _selectedMerchant = picked;
      _page = 1;
    });
    _fetchData();
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _applySearchValue(raw);
    });
  }

  void _applySearchValue(String raw) {
    _searchDebounce?.cancel();
    final trimmed = raw.trim();
    final normalized = trimmed.isEmpty ? null : trimmed;
    if (normalized == _search) return;
    setState(() {
      _search = normalized;
      _page = 1;
    });
    _fetchData();
  }

  void _resetFilters() {
    _searchDebounce?.cancel();
    final range = currentMonthRangeInVietnam();
    final dateWillChange =
        !isSameCalendarDay(widget.startDate, range.start) ||
        !isSameCalendarDay(widget.endDate, range.end);
    _searchController.clear();
    setState(() {
      _txType = 'ALL';
      _sortBy = 'revenue';
      _selectedMerchant = null;
      _search = null;
      _page = 1;
    });
    if (dateWillChange) {
      widget.onDateRangeChanged(range.start, range.end);
    } else {
      _fetchData();
    }
  }

  void _changePage(int nextPage) {
    if (nextPage == _page) return;
    setState(() => _page = nextPage);
    _fetchData();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final rows = data?.rows ?? const <MerchantReportRow>[];

    final tableRows = rows
        .map(
          (r) => ReportTableRowData(
            id: r.merchantId,
            cells: {
              'merchant_name': r.merchantName,
              'merchant_code': r.merchantCode,
              'payment_fee': formatReportVnd(r.paymentFee),
              'transfer_fee': formatReportVnd(r.transferFee),
              'total_fee': formatReportVnd(r.totalFee),
              'gross': formatReportVnd(r.gross),
              'tx_count': formatReportInt(r.txCount),
              'effective_fee_rate': formatReportPercent(r.effectiveFeeRate),
              'revenue_share': formatReportPercent(r.revenueShare),
            },
          ),
        )
        .toList();

    final totalCells = data == null
        ? const <String, String>{}
        : {
            'merchant_name':
                'Tổng (${formatReportInt(data.totals.merchantCount)} đối tác)',
            'merchant_code': 'Toàn tập lọc',
            'payment_fee': formatReportVnd(data.totals.paymentFee),
            'transfer_fee': formatReportVnd(data.totals.transferFee),
            'total_fee': formatReportVnd(data.totals.totalFee),
            'gross': formatReportVnd(data.totals.gross),
            'tx_count': formatReportInt(data.totals.txCount),
            'effective_fee_rate': formatReportPercent(
              data.totals.effectiveFeeRate,
            ),
            'revenue_share': formatReportPercent(data.totals.revenueShare),
          };

    final shareCells = data == null
        ? const <String, String>{}
        : {
            'merchant_name': 'Tỷ lệ',
            'merchant_code': '—',
            'payment_fee': formatReportPercent(data.shares.paymentFee),
            'transfer_fee': formatReportPercent(data.shares.transferFee),
            'total_fee': formatReportPercent(data.shares.totalFee),
            'gross': '—',
            'tx_count': '—',
            'effective_fee_rate': formatReportPercent(
              data.shares.effectiveFeeRate,
            ),
            'revenue_share': formatReportPercent(data.shares.revenueShare),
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
              options: _kMerchantTxTypeOptions,
              onChanged: _onTxTypeChanged,
              minWidth: 205,
            ),
            ReportFilterDropdown<String>(
              label: 'Sắp xếp',
              value: _sortBy,
              options: _kMerchantSortOptions,
              onChanged: _onSortByChanged,
              minWidth: 195,
            ),
            ReportMerchantPicker(
              selectedMerchant: _selectedMerchant,
              onSearch: (q) => widget.api.searchMerchantOptions(
                startDate: formatApiDate(widget.startDate),
                endDate: formatApiDate(widget.endDate),
                search: q,
              ),
              onChanged: _onMerchantChanged,
            ),
            SizedBox(
              width: 220,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Tìm tên / mã Merchant',
                    style: AppTypography.labelSmall(
                      color: AppColors.getTextSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 40,
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      onSubmitted: _applySearchValue,
                      style: AppTypography.bodySmall(
                        color: AppColors.getTextPrimary(context),
                      ),
                      decoration: InputDecoration(
                        hintText: 'Tên cửa hàng hoặc MER-...',
                        hintStyle: AppTypography.bodySmall(
                          color: AppColors.getTextMuted(context),
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 16,
                          color: AppColors.getTextSecondary(context),
                        ),
                        filled: true,
                        fillColor: AppColors.getSurface(context),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 0,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: AppDimensions.borderRadiusMd,
                          borderSide: BorderSide(
                            color: AppColors.getBorder(context),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppDimensions.borderRadiusMd,
                          borderSide: BorderSide(
                            color: AppColors.getBorder(context),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppDimensions.borderRadiusMd,
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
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
                  '${formatReportInt(data.totals.merchantCount)} đối tác • Tổng phí toàn tập: ${formatReportVnd(data.totals.totalFee)}',
                  style: AppTypography.bodySmall(
                    color: AppColors.getTextSecondary(context),
                  ),
                )
              : null,
        ),
        const SizedBox(height: AppDimensions.spaceSm + 4),
        ReportAccountingTable(
          columns: _kMerchantColumns,
          rows: tableRows,
          totalRowCells: totalCells,
          shareRowCells: shareCells,
          isLoading: _loading,
          errorMessage: _error,
          onRetry: () => _fetchData(forceRefresh: true),
          onResetFilters: _resetFilters,
          pagination: data?.pagination,
          onPageChanged: _changePage,
        ),
      ],
    );
  }
}
