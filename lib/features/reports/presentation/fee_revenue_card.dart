import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../dashboard/models/dashboard_model.dart';
import '../../dashboard/presentation/widgets/kpi_card_shell.dart';

/// Thẻ KPI Doanh thu phí Merchant trên Dashboard, nhận dữ liệu trực tiếp từ API tổng quan Dashboard.
class FeeRevenueCard extends StatelessWidget {
  final MerchantFeeRevenueData? data;
  final bool isLoading;
  final bool hasError;
  final VoidCallback? onRetry;

  const FeeRevenueCard({
    super.key,
    this.data,
    this.isLoading = false,
    this.hasError = false,
    this.onRetry,
  });

  static final NumberFormat _viNumberFormat =
      NumberFormat.decimalPattern('vi_VN');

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
        key: const ValueKey('merchant-fee-revenue'),
        text: _formatAmount(current.totalRevenue),
        color: textPrimaryColor,
        showCurrencySuffix: true,
      );
      bottomWidget = const KpiBottomInfoRow(
        pillText: 'Khấu trừ tự động',
        pillIcon: Icons.receipt_outlined,
        pillBg: AppColors.successBg,
        pillDarkBg: Color(0xFF064E3B),
        pillTextColor: AppColors.successText,
        pillDarkTextColor: Color(0xFFA7F3D0),
      );
    } else if (isLoading) {
      valueWidget = const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: LinearProgressIndicator(),
      );
      bottomWidget = const KpiBottomInfoRow(
        pillText: 'Đang tải',
        pillIcon: Icons.schedule_rounded,
        pillBg: AppColors.successBg,
        pillDarkBg: Color(0xFF064E3B),
        pillTextColor: AppColors.successText,
        pillDarkTextColor: Color(0xFFA7F3D0),
        caption: 'Đang đồng bộ doanh thu phí Merchant',
      );
    } else if (hasError) {
      valueWidget = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: KpiValueText(
              key: const ValueKey('merchant-fee-revenue-error'),
              text: '—',
              color: textMutedColor,
              currencySuffixColor: textMutedColor,
              showCurrencySuffix: true,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 8),
            TextButton(
              key: const ValueKey('merchant-fee-revenue-retry'),
              onPressed: onRetry,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Thử lại'),
            ),
          ],
        ],
      );
      bottomWidget = const KpiBottomInfoRow(
        pillText: 'Lỗi tải dữ liệu',
        pillIcon: Icons.error_outline_rounded,
        pillBg: AppColors.dangerBg,
        pillDarkBg: Color(0xFF7F1D1D),
        pillTextColor: AppColors.dangerText,
        pillDarkTextColor: Color(0xFFFECACA),
        caption: 'Không thể đồng bộ doanh thu phí Merchant',
        tooltipOnCaption: true,
      );
    } else {
      valueWidget = KpiValueText(
        text: '—',
        color: textMutedColor,
        currencySuffixColor: textMutedColor,
        showCurrencySuffix: true,
      );
      bottomWidget = const KpiBottomInfoRow(
        pillText: 'Chưa có dữ liệu',
        pillIcon: Icons.info_outline_rounded,
        pillBg: AppColors.successBg,
        pillDarkBg: Color(0xFF064E3B),
        pillTextColor: AppColors.successText,
        pillDarkTextColor: Color(0xFFA7F3D0),
        caption: 'Chưa có số liệu phí Merchant',
      );
    }

    return KpiCardShell(
      key: const ValueKey('merchant-fee-revenue-card'),
      title: 'Doanh thu phí Merchant',
      icon: Icons.point_of_sale_rounded,
      iconColor: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
      iconBg: AppColors.successBg,
      valueChild: valueWidget,
      bottomChild: bottomWidget,
    );
  }
}
