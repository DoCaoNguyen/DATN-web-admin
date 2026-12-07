// reports_screen.dart: Màn hình Báo cáo & Thống kê ERP/BI gồm Breadcrumb, 5 Tab khởi tạo lười và luồng xuất Workbook Excel 6 sheet quản trị.
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/file_download_helper.dart';
import '../data/report_api_service.dart';
import 'tabs/cashflow_report_tab.dart';
import 'tabs/fee_revenue_report_tab.dart';
import 'tabs/gateway_report_tab.dart';
import 'tabs/growth_activity_report_tab.dart';
import 'tabs/merchant_report_tab.dart';

class _ReportTabMeta {
  final String label;
  final IconData icon;

  const _ReportTabMeta({
    required this.label,
    required this.icon,
  });
}

const List<_ReportTabMeta> _kReportTabs = [
  _ReportTabMeta(
    label: 'Doanh thu phí',
    icon: Icons.payments_outlined,
  ),
  _ReportTabMeta(
    label: 'Dòng tiền & Giao dịch',
    icon: Icons.swap_horiz_rounded,
  ),
  _ReportTabMeta(
    label: 'Đối tác Merchant',
    icon: Icons.storefront_outlined,
  ),
  _ReportTabMeta(
    label: 'Cổng thanh toán',
    icon: Icons.account_balance_wallet_outlined,
  ),
  _ReportTabMeta(
    label: 'Tăng trưởng & Hoạt động',
    icon: Icons.trending_up_rounded,
  ),
];

class ReportsScreen extends StatefulWidget {
  final ReportApiService api;
  final void Function(List<int>, String) download;

  const ReportsScreen({
    super.key,
    required this.api,
    this.download = triggerBrowserDownload,
  });

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _activeTabIndex = 0;
  final Set<int> _initializedTabs = <int>{0};
  late DateTime _startDate;
  late DateTime _endDate;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    final range = currentMonthRangeInVietnam();
    _startDate = range.start;
    _endDate = range.end;
  }

  void _selectTab(int index) {
    if (index == _activeTabIndex) return;
    setState(() {
      _activeTabIndex = index;
      _initializedTabs.add(index);
    });
  }

  void _handleDateRangeChanged(DateTime start, DateTime end) {
    final nextStart = DateTime(start.year, start.month, start.day);
    final nextEnd = DateTime(end.year, end.month, end.day);
    if (isSameCalendarDay(_startDate, nextStart) &&
        isSameCalendarDay(_endDate, nextEnd)) {
      return;
    }
    setState(() {
      _startDate = nextStart;
      _endDate = nextEnd;
    });
  }

  Future<void> _handleExportExcel({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final file = await widget.api.exportExecutiveReport(
        startDate: formatApiDate(startDate),
        endDate: formatApiDate(endDate),
      );
      widget.download(file.bytes, file.fileName);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã xuất báo cáo quản trị 6 sheet: ${file.fileName}'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Không thể xuất báo cáo Excel: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Widget _buildBreadcrumbAndHeader(BuildContext context) {
    final activeTab = _kReportTabs[_activeTabIndex];
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Trang chủ',
              style: AppTypography.bodySmall(color: textSecondary),
            ),
            Icon(Icons.chevron_right_rounded, size: 16, color: textMuted),
            Text(
              'Báo cáo & Thống kê',
              style: AppTypography.bodySmall(color: textSecondary),
            ),
            Icon(Icons.chevron_right_rounded, size: 16, color: textMuted),
            Text(
              activeTab.label,
              style: AppTypography.bodySmall(
                color: AppColors.getPrimaryText(context),
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Báo cáo & Thống kê',
          style: AppTypography.headlineLarge(color: textPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          'Phân tích doanh thu phí thực thu, dòng tiền giao dịch, hiệu suất đối tác Merchant, cổng thanh toán và tăng trưởng hoạt động.',
          style: AppTypography.bodySmall(color: textSecondary),
        ),
      ],
    );
  }

  Widget _buildTabBar(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final border = AppColors.getBorder(context);
    final surface = AppColors.getSurface(context);

    Widget buildTabItem(int index, {required bool expanded}) {
      final tab = _kReportTabs[index];
      final active = index == _activeTabIndex;
      final activeBg = AppColors.getPrimaryContainer(context);
      final activeColor = AppColors.getPrimaryText(context);
      final inactiveColor = AppColors.getTextSecondary(context);

      final item = Padding(
        padding: EdgeInsets.only(
          right: index == _kReportTabs.length - 1 ? 0 : 6,
        ),
        child: InkWell(
          onTap: () => _selectTab(index),
          borderRadius: AppDimensions.borderRadiusMd,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: active ? activeBg : Colors.transparent,
              borderRadius: AppDimensions.borderRadiusMd,
              border: Border.all(
                color: active
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  tab.icon,
                  size: 17,
                  color: active ? activeColor : inactiveColor,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    tab.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall(
                      color: active ? activeColor : inactiveColor,
                    ).copyWith(
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      return expanded ? Expanded(child: item) : item;
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppDimensions.borderRadiusLg,
        border: Border.all(color: border),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      padding: const EdgeInsets.all(6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useEqualWidth = constraints.maxWidth >= 900;
          if (useEqualWidth) {
            return Row(
              children: List.generate(
                _kReportTabs.length,
                (index) => buildTabItem(index, expanded: true),
              ),
            );
          }

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  _kReportTabs.length,
                  (index) => buildTabItem(index, expanded: false),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTabContent(int index) {
    if (!_initializedTabs.contains(index)) {
      return const SizedBox.shrink();
    }
    final isActive = _activeTabIndex == index;
    switch (index) {
      case 0:
        return FeeRevenueReportTab(
          api: widget.api,
          startDate: _startDate,
          endDate: _endDate,
          onDateRangeChanged: _handleDateRangeChanged,
          isActive: isActive,
          onExportExcel: _handleExportExcel,
          isExporting: _isExporting,
        );
      case 1:
        return CashflowReportTab(
          api: widget.api,
          startDate: _startDate,
          endDate: _endDate,
          onDateRangeChanged: _handleDateRangeChanged,
          isActive: isActive,
          onExportExcel: _handleExportExcel,
          isExporting: _isExporting,
        );
      case 2:
        return MerchantReportTab(
          api: widget.api,
          startDate: _startDate,
          endDate: _endDate,
          onDateRangeChanged: _handleDateRangeChanged,
          isActive: isActive,
          onExportExcel: _handleExportExcel,
          isExporting: _isExporting,
        );
      case 3:
        return GatewayReportTab(
          api: widget.api,
          startDate: _startDate,
          endDate: _endDate,
          onDateRangeChanged: _handleDateRangeChanged,
          isActive: isActive,
          onExportExcel: _handleExportExcel,
          isExporting: _isExporting,
        );
      case 4:
        return GrowthActivityReportTab(
          api: widget.api,
          startDate: _startDate,
          endDate: _endDate,
          onDateRangeChanged: _handleDateRangeChanged,
          isActive: isActive,
          onExportExcel: _handleExportExcel,
          isExporting: _isExporting,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.paddingCanvas),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildBreadcrumbAndHeader(context),
          const SizedBox(height: AppDimensions.spaceMd),
          _buildTabBar(context),
          const SizedBox(height: AppDimensions.spaceMd),
          IndexedStack(
            index: _activeTabIndex,
            children: List.generate(
              _kReportTabs.length,
              _buildTabContent,
            ),
          ),
        ],
      ),
    );
  }
}
