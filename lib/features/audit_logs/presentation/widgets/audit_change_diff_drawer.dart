import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../models/audit_logs_models.dart';
import 'audit_change_diff_formatter.dart';

Future<void> showAuditChangeDiffDrawer(
  BuildContext context, {
  required AuditChangeLogItem item,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Đóng đối chiếu lịch sử thay đổi',
    barrierColor: Colors.black.withValues(alpha: 0.4),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogCtx, _, _) {
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: Colors.transparent,
          child: AuditChangeDiffDrawer(item: item),
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final offset = Tween<Offset>(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      return SlideTransition(position: offset, child: child);
    },
  );
}

class AuditChangeDiffDrawer extends StatelessWidget {
  final AuditChangeLogItem item;

  const AuditChangeDiffDrawer({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final drawerWidth = screenWidth < 720 ? screenWidth * 0.94 : 660.0;
    final diffRows = AuditChangeDiffFormatter.buildDiffRows(item);
    final changedCount = diffRows.where((r) => r.changed).length;
    final targetDisplay = item.target.displaySublabel.isNotEmpty
        ? '${item.target.displayLabel} (${item.target.displaySublabel})'
        : item.target.displayLabel;

    return Container(
      width: drawerWidth,
      height: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        border: Border(
          left: BorderSide(color: AppColors.getBorder(context)),
        ),
        boxShadow: AppDimensions.drawerShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.getBorder(context)),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Đối chiếu lịch sử thay đổi dữ liệu',
                        style: AppTypography.labelMedium(
                          color: AppColors.getTextSecondary(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.displayActionLabel,
                        style: AppTypography.titleMedium(
                          color: AppColors.getTextPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.getPrimaryContainer(context),
                          borderRadius: AppDimensions.borderRadiusSm,
                        ),
                        child: Text(
                          item.actionGroupLabel,
                          style: AppTypography.labelSmall(
                            color: AppColors.getPrimaryText(context),
                          ).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close,
                    color: AppColors.getTextSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.getBackground(context),
                      borderRadius: AppDimensions.borderRadiusMd,
                      border: Border.all(color: AppColors.getBorder(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'NGỮ CẢNH THAO TÁC',
                          style: AppTypography.labelMedium(
                            color: AppColors.getTextSecondary(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _MetaRow(
                          label: 'Thời điểm',
                          value: formatDateTimeFull(item.createdAt),
                          isMono: true,
                        ),
                        _MetaRow(
                          label: 'Quản trị viên',
                          value: item.adminEmail.isNotEmpty
                              ? '${item.adminName} (${item.adminEmail})'
                              : item.adminName,
                        ),
                        _MetaRow(
                          label: 'Loại đối tượng',
                          value: item.target.typeLabel,
                        ),
                        _MetaRow(
                          label: 'Đối tượng tác động',
                          value: targetDisplay,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.getInfoSurface(context),
                            borderRadius: AppDimensions.borderRadiusMd,
                            border: Border.all(
                              color: AppColors.getInfoBorder(context),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Lý do thực hiện',
                                style: AppTypography.labelSmall(
                                  color: AppColors.getPrimaryText(context),
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.reason.isNotEmpty
                                    ? item.reason
                                    : 'Không có lý do ghi nhận',
                                style: AppTypography.bodySmall(
                                  color: AppColors.getTextPrimary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'ĐỐI CHIẾU GIÁ TRỊ CŨ → GIÁ TRỊ MỚI',
                          style: AppTypography.labelMedium(
                            color: AppColors.getTextSecondary(context),
                          ),
                        ),
                      ),
                      if (changedCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.getWarningBg(context),
                            borderRadius: AppDimensions.borderRadiusSm,
                            border: Border.all(
                              color: AppColors.getWarningBorder(context),
                            ),
                          ),
                          child: Text(
                            '$changedCount mục thay đổi',
                            style: AppTypography.labelSmall(
                              color: AppColors.getWarningText(context),
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (diffRows.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.getBackground(context),
                        borderRadius: AppDimensions.borderRadiusMd,
                        border: Border.all(color: AppColors.getBorder(context)),
                      ),
                      child: Text(
                        'Bản ghi này không lưu chi tiết so sánh giá trị cũ và mới.',
                        style: AppTypography.bodySmall(
                          color: AppColors.getTextSecondary(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.getSurface(context),
                        borderRadius: AppDimensions.borderRadiusMd,
                        border: Border.all(color: AppColors.getBorder(context)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            color: AppColors.getBackground(context),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    'TRƯỜNG THÔNG TIN',
                                    style: AppTypography.labelSmall(
                                      color:
                                          AppColors.getTextSecondary(context),
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'GIÁ TRỊ CŨ',
                                    style: AppTypography.labelSmall(
                                      color:
                                          AppColors.getTextSecondary(context),
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'GIÁ TRỊ MỚI',
                                    style: AppTypography.labelSmall(
                                      color:
                                          AppColors.getTextSecondary(context),
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (int i = 0; i < diffRows.length; i++)
                            _DiffRowWidget(
                              row: diffRows[i],
                              isLast: i == diffRows.length - 1,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiffRowWidget extends StatelessWidget {
  final AuditDiffRowData row;
  final bool isLast;

  const _DiffRowWidget({required this.row, required this.isLast});

  TextStyle _valueStyle({
    required Color color,
    required FontWeight fontWeight,
  }) {
    if (row.isMonoValue) {
      return AppTypography.monoCode(
        color: color,
        fontSize: 12,
      ).copyWith(fontWeight: fontWeight);
    }
    return AppTypography.bodySmall(color: color).copyWith(
      fontSize: 12.5,
      fontWeight: fontWeight,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: row.changed
            ? AppColors.getWarningBg(context).withValues(alpha: 0.45)
            : Colors.transparent,
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(color: AppColors.getBorder(context)),
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              row.fieldLabel,
              style: AppTypography.bodySmall(
                color: AppColors.getTextPrimary(context),
              ).copyWith(
                fontWeight: row.changed ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: SelectableText(
              row.oldValue,
              style: _valueStyle(
                color: row.changed
                    ? AppColors.getDangerText(context)
                    : AppColors.getTextSecondary(context),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: SelectableText(
              row.newValue,
              style: _valueStyle(
                color: row.changed
                    ? AppColors.getSuccessText(context)
                    : AppColors.getTextPrimary(context),
                fontWeight: row.changed ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isMono;

  const _MetaRow({
    required this.label,
    required this.value,
    this.isMono = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: isMono
                  ? AppTypography.monoCode(
                      color: AppColors.getTextPrimary(context),
                      fontSize: 12,
                    )
                  : AppTypography.bodySmall(
                      color: AppColors.getTextPrimary(context),
                    ).copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
