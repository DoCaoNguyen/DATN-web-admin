import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';

/// Khung thẻ KPI thống nhất giao diện cho hàng 1 & hàng 2 trên Dashboard.
class KpiCardShell extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Widget valueChild;
  final Widget bottomChild;
  final double minHeight;

  const KpiCardShell({
    super.key,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.valueChild,
    required this.bottomChild,
    this.minHeight = 144,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surfaceColor = AppColors.getSurface(context);
    final Color borderColor = AppColors.getBorder(context);
    final Color textSecondaryColor = AppColors.getTextSecondary(context);

    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: AppDimensions.borderRadiusLg,
        border: Border.all(color: borderColor, width: 1),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0A0F172A),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      title,
                      style: AppTypography.labelMedium(
                        color: textSecondaryColor,
                      ).copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.1,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: isDark ? iconColor.withValues(alpha: 0.16) : iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 12),
            valueChild,
            const SizedBox(height: 12),
            bottomChild,
          ],
        ),
      ),
    );
  }
}

/// Thành phần hiển thị giá trị KPI dùng chung trên Dashboard và Quản lý Ví trả sau.
/// Đồng nhất cỡ chữ số Tabular Numbers (`22px`) và hậu tố đơn vị (`15px`, vd ` ₫`, ` ví`, ` hồ sơ`)
/// qua `Text.rich`, giữ nguyên chuỗi văn bản đầy đủ và bọc `FittedBox(scaleDown)`.
class KpiValueText extends StatelessWidget {
  static const double numberFontSize = 22;
  static const double currencySuffixFontSize = 15;

  final String text;
  final Color color;
  final Color? currencySuffixColor;
  final bool showCurrencySuffix;
  final String? suffix;

  const KpiValueText({
    super.key,
    required this.text,
    required this.color,
    this.currencySuffixColor,
    this.showCurrencySuffix = false,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    final TextStyle numberStyle = AppTypography.monoCode(
      color: color,
      fontSize: numberFontSize,
    ).copyWith(
      fontWeight: FontWeight.w700,
      height: 1.28,
      letterSpacing: -0.5,
    );

    final String? effectiveSuffix = (suffix != null && suffix!.isNotEmpty)
        ? suffix
        : (showCurrencySuffix ? ' ₫' : null);

    final Widget textWidget;
    if (effectiveSuffix != null) {
      final Color effectiveSuffixColor =
          currencySuffixColor ?? AppColors.getTextSecondary(context);
      final bool isCurrencyUnit = effectiveSuffix.trim() == '₫';
      final TextStyle suffixStyle = isCurrencyUnit
          ? AppTypography.monoCode(
              color: effectiveSuffixColor,
              fontSize: currencySuffixFontSize,
            ).copyWith(
              fontWeight: FontWeight.w500,
              height: 1.28,
            )
          : AppTypography.bodyMedium(
              color: effectiveSuffixColor,
            ).copyWith(
              fontSize: currencySuffixFontSize,
              fontWeight: FontWeight.w500,
              height: 1.28,
            );
      textWidget = Text.rich(
        TextSpan(
          children: [
            TextSpan(text: text, style: numberStyle),
            TextSpan(text: effectiveSuffix, style: suffixStyle),
          ],
        ),
        maxLines: 1,
        softWrap: false,
      );
    } else {
      textWidget = Text(
        text,
        style: numberStyle,
        maxLines: 1,
        softWrap: false,
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: textWidget,
    );
  }
}

/// Hàng chân thẻ KPI gồm nhãn trạng thái/chỉ số dạng pill và chú thích bổ sung.
class KpiBottomInfoRow extends StatelessWidget {
  final String pillText;
  final Color pillBg;
  final Color pillDarkBg;
  final Color pillTextColor;
  final Color pillDarkTextColor;
  final IconData? pillIcon;
  final Color? pillIconColor;
  final String? caption;
  final bool tooltipOnCaption;

  const KpiBottomInfoRow({
    super.key,
    required this.pillText,
    required this.pillBg,
    required this.pillDarkBg,
    required this.pillTextColor,
    required this.pillDarkTextColor,
    this.pillIcon,
    this.pillIconColor,
    this.caption,
    this.tooltipOnCaption = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textMutedColor = AppColors.getTextMuted(context);
    final Color effectiveTextColor = isDark ? pillDarkTextColor : pillTextColor;
    final bool hasCaption = caption != null && caption!.isNotEmpty;

    final Widget pillWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? pillDarkBg : pillBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pillIcon != null) ...[
            Icon(
              pillIcon,
              size: 13,
              color: pillIconColor ?? effectiveTextColor,
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              pillText,
              style: AppTypography.labelMedium(
                color: effectiveTextColor,
              ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    if (!hasCaption) {
      return Row(
        children: [Flexible(child: pillWidget)],
      );
    }

    final Widget captionText = Text(
      caption!,
      style: AppTypography.monoCode(color: textMutedColor, fontSize: 10.5),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    return Row(
      children: [
        Flexible(flex: 0, child: pillWidget),
        const SizedBox(width: 8),
        Expanded(
          child: tooltipOnCaption
              ? Tooltip(message: caption!, child: captionText)
              : captionText,
        ),
      ],
    );
  }
}
