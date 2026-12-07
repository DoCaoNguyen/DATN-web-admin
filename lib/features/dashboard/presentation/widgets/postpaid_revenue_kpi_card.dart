import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../models/dashboard_model.dart';
import 'kpi_card_shell.dart';

/// Thẻ KPI Doanh thu Ví trả sau hiển thị tổng thực thu tối giản.
class PostpaidRevenueKpiCard extends StatelessWidget {
  final PostpaidRevenueData? data;
  final bool isLoading;
  final bool hasError;

  const PostpaidRevenueKpiCard({
    super.key,
    this.data,
    this.isLoading = false,
    this.hasError = false,
  });

  static final NumberFormat _viNumberFormat = NumberFormat.decimalPattern('vi_VN');

  String _formatAmount(num amount) => _viNumberFormat.format(amount);

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textPrimaryColor = AppColors.getTextPrimary(context);
    final Color textMutedColor = AppColors.getTextMuted(context);

    final Widget valueWidget;
    final Widget bottomWidget;

    if (data != null) {
      final current = data!;
      valueWidget = KpiValueText(
        key: const ValueKey('postpaid-wallet-revenue-value'),
        text: _formatAmount(current.totalRevenue),
        color: textPrimaryColor,
        showCurrencySuffix: true,
      );
      bottomWidget = KpiBottomInfoRow(
        pillText: 'Thực thu',
        pillIcon: Icons.receipt_long_outlined,
        pillBg: const Color(0xFFE0F2FE),
        pillDarkBg: const Color(0xFF0C4A6E).withValues(alpha: 0.55),
        pillTextColor: const Color(0xFF0369A1),
        pillDarkTextColor: const Color(0xFF7DD3FC),
      );
    } else if (isLoading) {
      valueWidget = const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: LinearProgressIndicator(),
      );
      bottomWidget = KpiBottomInfoRow(
        pillText: 'Đang tải',
        pillIcon: Icons.schedule_rounded,
        pillBg: const Color(0xFFE0F2FE),
        pillDarkBg: const Color(0xFF0C4A6E).withValues(alpha: 0.55),
        pillTextColor: const Color(0xFF0369A1),
        pillDarkTextColor: const Color(0xFF7DD3FC),
        caption: 'Đang đồng bộ dữ liệu Ví trả sau',
      );
    } else if (hasError) {
      valueWidget = KpiValueText(
        key: const ValueKey('postpaid-wallet-revenue-error'),
        text: '—',
        color: textMutedColor,
        currencySuffixColor: textMutedColor,
        showCurrencySuffix: true,
      );
      bottomWidget = const KpiBottomInfoRow(
        pillText: 'Lỗi tải dữ liệu',
        pillIcon: Icons.error_outline_rounded,
        pillBg: AppColors.dangerBg,
        pillDarkBg: Color(0xFF7F1D1D),
        pillTextColor: AppColors.dangerText,
        pillDarkTextColor: Color(0xFFFECACA),
        caption: 'Không thể đồng bộ doanh thu Ví trả sau',
        tooltipOnCaption: true,
      );
    } else {
      valueWidget = KpiValueText(
        text: '—',
        color: textMutedColor,
        currencySuffixColor: textMutedColor,
        showCurrencySuffix: true,
      );
      bottomWidget = KpiBottomInfoRow(
        pillText: 'Chưa có dữ liệu',
        pillIcon: Icons.info_outline_rounded,
        pillBg: const Color(0xFFE0F2FE),
        pillDarkBg: const Color(0xFF0C4A6E).withValues(alpha: 0.55),
        pillTextColor: const Color(0xFF0369A1),
        pillDarkTextColor: const Color(0xFF7DD3FC),
        caption: 'Chưa có số liệu Ví trả sau',
      );
    }

    return KpiCardShell(
      key: const ValueKey('postpaid-wallet-revenue-card'),
      title: 'Doanh thu Ví trả sau',
      icon: Icons.credit_card_rounded,
      iconColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
      iconBg: const Color(0xFFE0F2FE),
      valueChild: valueWidget,
      bottomChild: bottomWidget,
    );
  }
}
