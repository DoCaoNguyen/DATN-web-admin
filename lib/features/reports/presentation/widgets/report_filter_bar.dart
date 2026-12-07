// report_filter_bar.dart: Thanh bộ lọc ngang cân đối cho 5 Tab Báo cáo & Thống kê (tự động chọn độ mịn thời gian theo khoảng ngày).
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_date_range_picker.dart';

class ReportDropdownOption<T> {
  final T value;
  final String label;

  const ReportDropdownOption({
    required this.value,
    required this.label,
  });
}

/// Tự động xác định độ mịn mốc thời gian (`day|week|month|quarter|year`) dựa trên độ dài khoảng ngày đã chọn.
String resolveReportAutoGroupBy(DateTime start, DateTime end) {
  final startDay = DateTime(start.year, start.month, start.day);
  final endDay = DateTime(end.year, end.month, end.day);
  final totalDays = endDay.difference(startDay).inDays.abs() + 1;
  if (totalDays <= 31) return 'day';
  if (totalDays <= 120) return 'week';
  if (totalDays <= 548) return 'month';
  if (totalDays <= 1460) return 'quarter';
  return 'year';
}

/// Widget chọn giá trị dạng Dropdown thống nhất Light/Dark Mode trên thanh lọc báo cáo.
class ReportFilterDropdown<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<ReportDropdownOption<T>> options;
  final ValueChanged<T> onChanged;
  final double minWidth;

  const ReportFilterDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.minWidth = 190,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = AppColors.getBorder(context);
    final surfaceColor = AppColors.getSurface(context);
    final textColor = AppColors.getTextPrimary(context);
    final labelColor = AppColors.getTextSecondary(context);

    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: minWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall(color: labelColor),
          ),
          const SizedBox(height: 6),
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: AppDimensions.borderRadiusMd,
              border: Border.all(color: borderColor),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: value,
                isDense: true,
                dropdownColor: surfaceColor,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: labelColor,
                ),
                style: AppTypography.bodySmall(color: textColor).copyWith(
                  fontWeight: FontWeight.w500,
                ),
                items: options
                    .map(
                      (opt) => DropdownMenuItem<T>(
                        value: opt.value,
                        child: Text(opt.label),
                      ),
                    )
                    .toList(),
                onChanged: (next) {
                  if (next != null) {
                    onChanged(next);
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thanh lọc ERP/BI cân đối dùng chung cho 5 Tab Báo cáo & Thống kê.
/// Mọi tiêu chí (bao gồm bấm `Áp dụng` trên bộ chọn ngày và đổi bộ lọc) đều áp dụng tải dữ liệu ngay lập tức.
class ReportFilterBar extends StatelessWidget {
  final DateTime startDate;
  final DateTime endDate;
  final void Function(DateTime start, DateTime end) onDateRangeChanged;
  final List<Widget> extraFilters;
  final VoidCallback? onReset;
  final bool isLoading;

  const ReportFilterBar({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.onDateRangeChanged,
    this.extraFilters = const [],
    this.onReset,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    final filterChildren = <Widget>[
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Khoảng thời gian',
            style: AppTypography.labelSmall(
              color: AppColors.getTextSecondary(context),
            ),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 230),
            child: SizedBox(
              height: 40,
              child: AppDateRangePicker(
                initialStartDate: startDate,
                initialEndDate: endDate,
                initialPreset: null,
                onDateRangeSelected: onDateRangeChanged,
              ),
            ),
          ),
        ],
      ),
      ...extraFilters,
      if (onReset != null)
        SizedBox(
          height: 40,
          child: OutlinedButton.icon(
            onPressed: isLoading ? null : onReset,
            icon: const Icon(Icons.restart_alt_rounded, size: 17),
            label: const Text('Đặt lại'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.getTextSecondary(context),
              side: BorderSide(color: AppColors.getBorder(context)),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusMd,
              ),
              textStyle: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ).copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: AppDimensions.borderRadiusLg,
        border: Border.all(color: AppColors.getBorder(context)),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: filterChildren,
      ),
    );
  }
}
