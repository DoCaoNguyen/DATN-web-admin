import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';

/// Formats integer numbers with dot thousands separators for Vietnamese display.
String formatGroupedInt(int value) {
  final sign = value < 0 ? '-' : '';
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final posFromRight = digits.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return '$sign$buffer';
}

/// Formats VND integers cleanly (`1.000.000 đ`), handling null cleanly.
String formatVndAmount(num? value, {String nullLabel = 'Không giới hạn'}) {
  if (value == null) return nullLabel;
  return '${formatGroupedInt(value.round())} đ';
}

/// Formats any leaf JSON value in diff or snapshot comparisons.
String formatConfigLeafValue(dynamic value) {
  if (value == null) return 'Không giới hạn';
  if (value is bool) return value ? 'Đang bật' : 'Đang tắt';
  if (value is int) return formatGroupedInt(value);
  if (value is num) return value.toString();
  return value.toString();
}

/// Formats a basis-point integer (e.g. `525` -> `5.25%`) for Vietnamese UI.
String formatPostpaidBpsPercent(num? bps) {
  final pct = (bps ?? 0) / 100;
  if (pct == pct.roundToDouble()) return '${pct.round()}%';
  final fixed = pct.toStringAsFixed(2);
  return '${fixed.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')}%';
}

/// Maps raw `POSTPAID_CONFIG` field keys to pure Vietnamese display labels.
String postpaidConfigFieldLabel(String path) {
  switch (path) {
    case 'enabled':
      return 'Trạng thái kích hoạt';
    case 'default_credit_limit':
      return 'Hạn mức mặc định';
    case 'min_account_days':
      return 'Tuổi tài khoản tối thiểu';
    case 'billing_day':
      return 'Ngày chốt sao kê';
    case 'due_day':
      return 'Ngày đến hạn thanh toán';
    case 'monthly_service_fee':
      return 'Phí dịch vụ hàng tháng';
    case 'free_service_fee_tx_count':
      return 'Giao dịch miễn phí ban đầu';
    case 'late_fee_tier1_bps':
      return 'Phí chậm trả 1–4 ngày';
    case 'late_fee_tier2_bps':
      return 'Phí chậm trả 5–9 ngày';
    case 'late_fee_tier3_bps':
      return 'Phí chậm trả 10–13 ngày';
    case 'late_fee_tier4_bps':
      return 'Phí chậm trả từ 14 ngày';
    default:
      return path;
  }
}

/// Formats a `POSTPAID_CONFIG` field value into readable pure Vietnamese text.
String formatPostpaidFieldValue(String path, dynamic value) {
  if (value == null) return 'Không giới hạn';
  switch (path) {
    case 'enabled':
      return value == true ? 'Đang bật' : 'Đang tắt';
    case 'default_credit_limit':
    case 'monthly_service_fee':
      return value is num ? formatVndAmount(value) : value.toString();
    case 'min_account_days':
      return value is num ? '${value.round()} ngày' : value.toString();
    case 'billing_day':
    case 'due_day':
      return value is num
          ? 'Ngày ${value.round()} hằng tháng'
          : value.toString();
    case 'free_service_fee_tx_count':
      return value is num ? '${value.round()} giao dịch' : value.toString();
    case 'late_fee_tier1_bps':
    case 'late_fee_tier2_bps':
    case 'late_fee_tier3_bps':
    case 'late_fee_tier4_bps':
      return value is num ? formatPostpaidBpsPercent(value) : value.toString();
    default:
      return formatConfigLeafValue(value);
  }
}

/// Attempts to parse an integer input string safely; returns null when invalid/empty.
int? tryParseStrictInt(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  if (!RegExp(r'^-?\d+$').hasMatch(trimmed)) return null;
  return int.tryParse(trimmed);
}

/// Shared surface card container consistent across all system config editors.
class SystemConfigSectionCard extends StatelessWidget {
  const SystemConfigSectionCard({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.getSurface(context);
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title!,
                        style: AppTypography.titleSmall(color: textPrimary),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: AppTypography.bodySmall(color: textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 12),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: 16),
          ],
          child,
        ],
      ),
    );
  }
}

/// Labeled integer input field with tabular digits, optional unit suffix, and key.
class SystemConfigIntField extends StatelessWidget {
  const SystemConfigIntField({
    super.key,
    required this.controller,
    required this.label,
    required this.onChanged,
    this.suffixText,
    this.helperText,
    this.enabled = true,
    this.errorText,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;
  final String? suffixText;
  final String? helperText;
  final bool enabled;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);
    final border = AppColors.getBorder(context);
    final fillColor = enabled
        ? AppColors.getSurfaceMuted(context)
        : AppColors.getSurfaceMuted(context).withValues(alpha: 0.45);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.labelMedium(color: textSecondary),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          onChanged: onChanged,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: AppTypography.monoCode(color: textPrimary, fontSize: 13),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: fillColor,
            suffixText: suffixText,
            suffixStyle: AppTypography.labelSmall(color: textMuted),
            helperText: helperText,
            helperMaxLines: 2,
            helperStyle: AppTypography.labelSmall(color: textMuted),
            errorText: errorText,
            errorMaxLines: 2,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              borderSide: BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              borderSide: BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

/// Info or warning banner tailored to light/dark modes.
class SystemConfigAlertBanner extends StatelessWidget {
  const SystemConfigAlertBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline,
    this.isWarning = false,
  });

  final String message;
  final IconData icon;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final bg = isWarning
        ? AppColors.getWarningBg(context)
        : AppColors.getPrimaryContainer(context);
    final border = isWarning
        ? AppColors.getWarningBorder(context)
        : AppColors.primary.withValues(alpha: 0.35);
    final fg = isWarning
        ? AppColors.getWarningText(context)
        : AppColors.getTextPrimary(context);
    final iconColor = isWarning ? AppColors.warning : AppColors.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySmall(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
