import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/file_download_helper.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_shimmer_loading.dart';
import '../data/transaction_api_service.dart';
import '../models/transaction_model.dart';
import 'widgets/tx_data_table.dart';
import 'widgets/tx_toolbar.dart';
import '../../../core/widgets/app_date_range_picker.dart';

class TransactionListScreen extends StatefulWidget {
  final ValueChanged<TransactionModel> onOpenDetail;
  final TransactionApiService? apiService;
  final List<TransactionModel>? initialTransactions;
  final int refreshTick;

  const TransactionListScreen({
    super.key,
    required this.onOpenDetail,
    this.apiService,
    this.initialTransactions,
    this.refreshTick = 0,
  });

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  late final TransactionApiService _apiService;

  bool _isLoading = false;
  bool _isExporting = false;
  String? _errorMessage;
  List<TransactionModel> _transactions = [];
  PaginationModel _pagination = const PaginationModel(
    page: 1,
    limit: 20,
    total: 0,
    totalPages: 1,
  );

  // Filters State
  String _keyword = '';
  Timer? _debounceTimer;
  String _selectedType = 'ALL';
  String _selectedStatus = 'ALL';
  String _selectedInitiatedBy = 'ALL';
  String _selectedAnomaly = 'ALL';
  String _sortBy = 'created_at';
  String _sortDir = 'desc';
  DateTime? _lastSyncTime;
  TxDateFilter _selectedDateFilter = TxDateFilter.all;
  late DateTime _startDate;
  late DateTime _endDate;
  int _currentPage = 1;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    final defaultRange = currentMonthRangeInVietnam();
    _startDate = defaultRange.start;
    _endDate = defaultRange.end;
    _apiService = widget.apiService ?? TransactionApiService();
    if (widget.initialTransactions != null && widget.initialTransactions!.isNotEmpty) {
      _transactions = widget.initialTransactions!;
      _pagination = PaginationModel(
        page: 1,
        limit: 20,
        total: widget.initialTransactions!.length,
        totalPages: (widget.initialTransactions!.length / 20).ceil(),
      );
    } else {
      _loadTransactions();
    }
  }

  @override
  void didUpdateWidget(covariant TransactionListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTick != oldWidget.refreshTick) {
      _loadTransactions(forceRefresh: true);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadTransactions({int? page, bool forceRefresh = false}) async {
    final requestId = ++_requestId;
    final targetPage = page ?? _currentPage;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _apiService.getTransactions(
        page: targetPage,
        limit: 20,
        type: _selectedType,
        status: _selectedStatus,
        initiatedBy: _selectedInitiatedBy,
        anomaly: _selectedAnomaly,
        keyword: _keyword,
        period: _selectedDateFilter.toApiPeriod(),
        startDate: formatApiDate(_startDate),
        endDate: formatApiDate(_endDate),
        sortBy: _sortBy,
        sortDir: _sortDir,
        forceRefresh: forceRefresh,
      );

      if (!mounted || requestId != _requestId) return;

      setState(() {
        _transactions = result.items;
        _pagination = result.pagination;
        _currentPage = result.pagination.page;
        _lastSyncTime = DateTime.now();
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _transactions = [];
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    _keyword = query;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      _loadTransactions(page: 1);
    });
  }

  void _onTypeChanged(String type) {
    setState(() {
      _selectedType = type;
    });
    _loadTransactions(page: 1);
  }

  void _onStatusChanged(String status) {
    setState(() {
      _selectedStatus = status;
    });
    _loadTransactions(page: 1);
  }

  void _onInitiatedByChanged(String initiatedBy) {
    setState(() {
      _selectedInitiatedBy = initiatedBy;
    });
    _loadTransactions(page: 1);
  }

  void _onAnomalyChanged(String anomaly) {
    setState(() {
      _selectedAnomaly = anomaly;
    });
    _loadTransactions(page: 1);
  }

  void _onDateFilterChanged(TxDateFilter filter) {
    setState(() {
      _selectedDateFilter = filter;
    });
    _loadTransactions(page: 1);
  }

  void _onSortChanged(String sortBy, String sortDir) {
    if (_sortBy == sortBy && _sortDir == sortDir) return;
    setState(() {
      _sortBy = sortBy;
      _sortDir = sortDir;
      _currentPage = 1;
    });
    _loadTransactions(page: 1);
  }

  void _onNextPage() {
    if (_pagination.page < _pagination.totalPages && !_isLoading) {
      _loadTransactions(page: _pagination.page + 1);
    }
  }

  void _onPreviousPage() {
    if (_pagination.page > 1 && !_isLoading) {
      _loadTransactions(page: _pagination.page - 1);
    }
  }

  Future<void> _handleExportExcel() async {
    if (_isExporting) return;
    setState(() {
      _isExporting = true;
    });

    try {
      final result = await _apiService.exportTransactions(
        type: _selectedType,
        status: _selectedStatus,
        initiatedBy: _selectedInitiatedBy,
        anomaly: _selectedAnomaly,
        keyword: _keyword,
        period: _selectedDateFilter.toApiPeriod(),
        startDate: formatApiDate(_startDate),
        endDate: formatApiDate(_endDate),
        sortBy: _sortBy,
        sortDir: _sortDir,
      );

      triggerBrowserDownload(result.bytes, result.fileName);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Đã bắt đầu tải báo cáo Excel (${result.fileName}).'),
              ),
            ],
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          width: 480,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(e.toString())),
            ],
          ),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          width: 480,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  Widget _buildErrorView() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.danger),
            const SizedBox(height: 16),
            Text(
              'Không thể tải dữ liệu giao dịch',
              style: AppTypography.titleMedium(
                color: AppColors.getTextPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Đã xảy ra lỗi khi kết nối đến máy chủ.',
              style: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _loadTransactions(forceRefresh: true),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Thử lại'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusMd,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return AppEmptyState(
      icon: Icons.receipt_long_outlined,
      title: 'Không tìm thấy giao dịch nào phù hợp',
      message: 'Vui lòng thử thay đổi từ khóa tìm kiếm hoặc điều chỉnh lại các bộ lọc hiện tại.',
      actionLabel: 'Đặt lại bộ lọc',
      onAction: () {
        final defaultRange = currentMonthRangeInVietnam();
        setState(() {
          _keyword = '';
          _selectedType = 'ALL';
          _selectedStatus = 'ALL';
          _selectedInitiatedBy = 'ALL';
          _selectedAnomaly = 'ALL';
          _selectedDateFilter = TxDateFilter.all;
          _startDate = defaultRange.start;
          _endDate = defaultRange.end;
          _sortBy = 'created_at';
          _sortDir = 'desc';
          _currentPage = 1;
        });
        _loadTransactions(page: 1);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final paginationText = _pagination.total > 0
        ? 'Hiển thị ${(_pagination.page - 1) * _pagination.limit + 1} - ${((_pagination.page - 1) * _pagination.limit + _transactions.length)} trong tổng số ${_pagination.total} giao dịch (Trang ${_pagination.page}/${_pagination.totalPages})'
        : '0 giao dịch';

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Heading
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Sổ cái Giao dịch Toàn hệ thống',
                          style: AppTypography.headlineMedium(
                            color: AppColors.getTextPrimary(context),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.isDark(context)
                                ? const Color(0xFF1D4ED8).withValues(alpha: 0.25)
                                : const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.isDark(context)
                                  ? const Color(0xFF3B82F6).withValues(alpha: 0.45)
                                  : const Color(0xFFBFDBFE),
                            ),
                          ),
                          child: Text(
                            'PCI-DSS Level 1',
                            style: TextStyle(
                              color: AppColors.isDark(context)
                                  ? const Color(0xFF60A5FA)
                                  : const Color(0xFF1D4ED8),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.sync_rounded,
                          size: 14,
                          color: AppColors.getTextSecondary(context),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _lastSyncTime == null
                              ? 'Đang đồng bộ...'
                              : 'Đồng bộ: ${formatDateTimeFull(_lastSyncTime!)} (UTC+7)',
                          key: const ValueKey('tx_last_sync_label'),
                          style: AppTypography.monoCode(
                            color: AppColors.getTextSecondary(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              AppDateRangePicker(
                initialStartDate: _startDate,
                initialEndDate: _endDate,
                onDateRangeSelected: (start, end) {
                  setState(() {
                    _startDate = DateTime(start.year, start.month, start.day);
                    _endDate = DateTime(end.year, end.month, end.day);
                    _currentPage = 1;
                  });
                  _loadTransactions(page: 1);
                },
              ),
            ],
          ),

          const SizedBox(height: 20),

          // 1. Toolbar: Search + Filter Type + Filter Initiator + Filter Status + Filter Anomaly + Filter Date + Export
          TxToolbar(
            selectedFilter: _selectedDateFilter,
            selectedType: _selectedType,
            selectedStatus: _selectedStatus,
            selectedInitiatedBy: _selectedInitiatedBy,
            selectedAnomaly: _selectedAnomaly,
            sortBy: _sortBy,
            sortDir: _sortDir,
            onSearchTxId: _onSearchChanged,
            onTypeChanged: _onTypeChanged,
            onStatusChanged: _onStatusChanged,
            onInitiatedByChanged: _onInitiatedByChanged,
            onAnomalyChanged: _onAnomalyChanged,
            onSortChanged: _onSortChanged,
            onFilterChanged: _onDateFilterChanged,
            onRefresh: () => _loadTransactions(forceRefresh: true),
            onExportExcel: _handleExportExcel,
            isExporting: _isExporting,
          ),

          const SizedBox(height: 20),

          // 2. Loading indicator progress bar when fetching
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(
                backgroundColor: AppColors.getSurfaceMuted(context),
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                minHeight: 3,
              ),
            ),

          // 3. Error, Loading or Table View
          if (_errorMessage != null && _transactions.isEmpty)
            _buildErrorView()
          else if (_isLoading && _transactions.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppDimensions.spaceMd),
              decoration: BoxDecoration(
                color: AppColors.getSurface(context),
                borderRadius: AppDimensions.borderRadiusMd,
                border: Border.all(color: AppColors.getBorder(context)),
              ),
              child: AppShimmerLoading.tableRows(rows: 6),
            )
          else
            TxDataTable(
              transactions: _transactions,
              onTransactionSelected: widget.onOpenDetail,
              paginationText: paginationText,
              hasPrevious: _pagination.page > 1,
              hasNext: _pagination.page < _pagination.totalPages,
              onPreviousPage: _onPreviousPage,
              onNextPage: _onNextPage,
              emptyState: _buildEmptyState(),
              sortBy: _sortBy,
              sortDir: _sortDir,
              onSortChanged: _onSortChanged,
            ),
        ],
      ),
    );
  }
}
