// report_action_toolbar.dart: Thanh công cụ phía trên bảng báo cáo gồm nút trực tiếp Xuất Excel báo cáo và tóm tắt nhanh.
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';

class ReportActionToolbar extends StatelessWidget {
  final VoidCallback? onExportExcel;
  final bool isExporting;
  final Widget? leadingExtra;
  final Widget? trailingExtra;

  const ReportActionToolbar({
    super.key,
    required this.onExportExcel,
    this.isExporting = false,
    this.leadingExtra,
    this.trailingExtra,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 10,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              height: 38,
              child: ElevatedButton.icon(
                onPressed: isExporting ? null : onExportExcel,
                icon: isExporting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textOnPrimary,
                        ),
                      )
                    : const Icon(Icons.file_download_rounded, size: 17),
                label: Text(
                  isExporting ? 'Đang xuất Excel...' : 'Xuất Excel báo cáo',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: AppColors.textOnPrimary,
                  disabledBackgroundColor:
                      AppColors.success.withValues(alpha: 0.6),
                  disabledForegroundColor: AppColors.textOnPrimary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusMd,
                  ),
                  textStyle:
                      AppTypography.bodySmall(color: AppColors.textOnPrimary)
                          .copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            ?leadingExtra,
          ],
        ),
        ?trailingExtra,
      ],
    );
  }
}
