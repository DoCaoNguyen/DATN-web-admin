import 'package:flutter/material.dart';
import '../../models/dashboard_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/financial_text.dart';
import 'kpi_card_shell.dart';

/// Thẻ KPI tổng quan dòng tiền & giao dịch trên màn hình Dashboard.
class KpiCard extends StatelessWidget {
  final KpiItemData data;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final bool isAccentCard;
  final Color? valueColor;
  final Color? darkValueColor;
  final Color? pillBg;
  final Color? pillDarkBg;
  final Color? pillTextColor;
  final Color? pillDarkTextColor;
  final IconData? pillIcon;
  final String? pillTextOverride;
  final bool preferSubtextInPill;

  const KpiCard({
    super.key,
    required this.data,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.isAccentCard = false,
    this.valueColor,
    this.darkValueColor,
    this.pillBg,
    this.pillDarkBg,
    this.pillTextColor,
    this.pillDarkTextColor,
    this.pillIcon,
    this.pillTextOverride,
    this.preferSubtextInPill = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isPositiveChange = data.changePercentage >= 0;
    final bool isNetFlow =
        data.title.contains('ròng') || data.title.contains('Net Flow');
    final Color textPrimaryColor = AppColors.getTextPrimary(context);
    final Color textSecondaryColor = AppColors.getTextSecondary(context);

    final bool isNegativeNetFlow = isNetFlow && data.value < 0;
    final Color effectiveValueColor;
    if (isNegativeNetFlow) {
      effectiveValueColor =
          isDark ? const Color(0xFFF87171) : AppColors.dangerText;
    } else if (isNetFlow || isAccentCard) {
      effectiveValueColor = textPrimaryColor;
    } else if (valueColor != null) {
      effectiveValueColor = isDark ? (darkValueColor ?? valueColor!) : valueColor!;
    } else {
      effectiveValueColor = textPrimaryColor;
    }

    final String formattedBaseNumber = FinancialText.formatVnd(
      data.value,
      showSign: isNetFlow,
    ).replaceAll(' ₫', '');

    final Widget valueWidget = KpiValueText(
      text: formattedBaseNumber,
      color: effectiveValueColor,
      currencySuffixColor: isNegativeNetFlow
          ? effectiveValueColor.withValues(alpha: 0.8)
          : null,
      showCurrencySuffix: data.isCurrency,
    );

    final Widget bottomWidget = _buildBottomRow(
      isNetFlow: isNetFlow,
      isPositiveChange: isPositiveChange,
      textSecondaryColor: textSecondaryColor,
    );

    return KpiCardShell(
      title: data.title,
      icon: icon,
      iconColor: iconColor,
      iconBg: iconBg,
      valueChild: valueWidget,
      bottomChild: bottomWidget,
    );
  }

  Widget _buildBottomRow({
    required bool isNetFlow,
    required bool isPositiveChange,
    required Color textSecondaryColor,
  }) {
    if (data.changePercentage != 0.0) {
      return KpiBottomInfoRow(
        pillText: '${isPositiveChange ? '+' : ''}${data.changePercentage}%',
        pillIcon: isPositiveChange ? Icons.trending_up : Icons.trending_down,
        pillIconColor: isPositiveChange ? AppColors.success : AppColors.danger,
        pillBg: isPositiveChange ? AppColors.successBg : AppColors.dangerBg,
        pillDarkBg: isPositiveChange
            ? const Color(0xFF064E3B)
            : const Color(0xFF7F1D1D),
        pillTextColor:
            isPositiveChange ? AppColors.successText : AppColors.dangerText,
        pillDarkTextColor: isPositiveChange
            ? const Color(0xFFA7F3D0)
            : const Color(0xFFFECACA),
        caption: data.formulaDescription,
      );
    }

    if (isNetFlow) {
      final bool isSurplus = data.value >= 0;
      return KpiBottomInfoRow(
        pillText: isSurplus ? 'Thặng dư' : 'Thâm hụt',
        pillBg: isSurplus ? const Color(0xFFEFF6FF) : AppColors.dangerBg,
        pillDarkBg: isSurplus
            ? const Color(0xFF1E3A8A).withValues(alpha: 0.45)
            : const Color(0xFF7F1D1D),
        pillTextColor: isSurplus ? const Color(0xFF1D4ED8) : AppColors.dangerText,
        pillDarkTextColor:
            isSurplus ? const Color(0xFF93C5FD) : const Color(0xFFFECACA),
        caption: data.formulaDescription,
      );
    }

    final bool useSubtextInPill =
        preferSubtextInPill && data.subtext != null && data.subtext!.isNotEmpty;
    final String primaryPill = pillTextOverride ??
        (useSubtextInPill ? data.subtext! : data.formulaDescription);
    final String? secondaryCaption = pillTextOverride != null
        ? (data.subtext?.isNotEmpty == true
            ? data.subtext
            : data.formulaDescription)
        : (useSubtextInPill ? data.formulaDescription : data.subtext);

    return KpiBottomInfoRow(
      pillText: primaryPill,
      pillIcon: pillIcon,
      pillBg: pillBg ?? const Color(0xFFF1F5F9),
      pillDarkBg: pillDarkBg ?? AppColors.darkSurfaceHover,
      pillTextColor: pillTextColor ?? textSecondaryColor,
      pillDarkTextColor: pillDarkTextColor ?? AppColors.darkTextSecondary,
      caption: secondaryCaption,
    );
  }
}
