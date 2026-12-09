import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/widgets/app_data_table.dart';
import '../../../../core/widgets/app_date_range_picker.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_search_input.dart';
import '../../../../core/widgets/app_shimmer_loading.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../models/audit_logs_models.dart';

class AuditActionsTab extends StatelessWidget {
  final DateTime startDate;
  final DateTime endDate;
  final String selectedAdminId;
  final String selectedModule;
  final String selectedCategory;
  final String selectedOutcome;
  final bool excludeSelfRead;
  final int resetCounter;
  final TextEditingController ipController;
  final List<AuditActorItem> actors;

  final bool isListLoading;
  final String? errorMessage;
  final AuditPaginatedResult<AuditActionLogItem> pageData;

  final void Function(DateTime start, DateTime end) onDateRangeSelected;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onIpSubmitted;
  final ValueChanged<String> onAdminChanged;
  final ValueChanged<String> onModuleChanged;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onOutcomeChanged;
  final ValueChanged<bool> onExcludeSelfReadChanged;
  final VoidCallback onResetFilters;
  final VoidCallback onRefresh;
  final VoidCallback onPreviousPage;
  final VoidCallback onNextPage;
  final ValueChanged<AuditActionLogItem> onRowTap;

  const AuditActionsTab({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.selectedAdminId,
    required this.selectedModule,
    required this.selectedCategory,
    required this.selectedOutcome,
    required this.excludeSelfRead,
    required this.resetCounter,
    required this.ipController,
    required this.actors,
    required this.isListLoading,
    required this.errorMessage,
    required this.pageData,
    required this.onDateRangeSelected,
    required this.onSearchChanged,
    required this.onIpSubmitted,
    required this.onAdminChanged,
    required this.onModuleChanged,
    required this.onCategoryChanged,
    required this.onOutcomeChanged,
    required this.onExcludeSelfReadChanged,
    required this.onResetFilters,
    required this.onRefresh,
    required this.onPreviousPage,
    required this.onNextPage,
    required this.onRowTap,
  });

  static const List<(String, String)> _moduleOptions = [
    ('ALL', 'Tất cả phân hệ'),
    ('auth', 'Xác thực'),
    ('dashboard', 'Dashboard'),
    ('users', 'Người dùng'),
    ('transactions', 'Giao dịch'),
    ('merchants', 'Merchant'),
    ('postpaid', 'Ví trả sau'),
    ('system_configs', 'Cấu hình hệ thống'),
    ('reports', 'Báo cáo & Thống kê'),
    ('audit_logs', 'Nhật ký quản trị'),
  ];

  static const List<(String, String)> _categoryOptions = [
    ('ALL', 'Tất cả loại'),
    ('READ', 'Truy vấn'),
    ('WRITE', 'Thay đổi dữ liệu'),
    ('AUTH', 'Xác thực'),
  ];

  static const List<(String, String)> _outcomeOptions = [
    ('ALL', 'Tất cả kết quả'),
    ('SUCCESS', 'Thành công'),
    ('FAILED', 'Thất bại'),
    ('ABORTED', 'Hủy giữa chừng'),
  ];

  BadgeStatus _outcomeStatus(String outcome) {
    switch (outcome.toUpperCase()) {
      case 'SUCCESS':
        return BadgeStatus.success;
      case 'ABORTED':
        return BadgeStatus.pending;
      default:
        return BadgeStatus.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFilterToolbar(context),
        const SizedBox(height: AppDimensions.spaceMd),
        _buildTableSection(context),
      ],
    );
  }

  Widget _buildFilterToolbar(BuildContext context) {
    final adminOptions = <(String, String)>[
      ('ALL', 'Tất cả quản trị viên'),
      ('UNAUTHENTICATED', 'Chưa xác thực'),
      for (final a in actors) (a.id, a.fullName),
    ];
    final effectiveAdmin = adminOptions.any((o) => o.$1 == selectedAdminId)
        ? selectedAdminId
        : 'ALL';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AppDateRangePicker(
            key: ValueKey('actions-date-$resetCounter'),
            initialStartDate: startDate,
            initialEndDate: endDate,
            onDateRangeSelected: onDateRangeSelected,
          ),
          AppSearchInput(
            key: ValueKey('actions-search-$resetCounter'),
            width: 240,
            hintText: 'Tìm mã đối tượng, đường dẫn, quản trị viên...',
            onChanged: onSearchChanged,
          ),
          SizedBox(
            width: 160,
            height: 40,
            child: TextField(
              controller: ipController,
              onSubmitted: onIpSubmitted,
              onChanged: onIpSubmitted,
              style: AppTypography.bodySmall(
                color: AppColors.getTextPrimary(context),
              ),
              decoration: InputDecoration(
                hintText: 'Lọc địa chỉ IP...',
                hintStyle: AppTypography.bodySmall(
                  color: AppColors.getTextMuted(context),
                ),
                prefixIcon: Icon(
                  Icons.public_rounded,
                  size: 16,
                  color: AppColors.getTextSecondary(context),
                ),
                filled: true,
                fillColor: AppColors.getSurface(context),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                border: OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusMd,
                  borderSide: BorderSide(
                    color: AppColors.getBorderStrong(context),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusMd,
                  borderSide: BorderSide(
                    color: AppColors.getBorderStrong(context),
                  ),
                ),
              ),
            ),
          ),
          _FilterDropdown(
            value: effectiveAdmin,
            options: adminOptions,
            width: 185,
            onChanged: onAdminChanged,
          ),
          _FilterDropdown(
            value: selectedModule,
            options: _moduleOptions,
            width: 165,
            onChanged: onModuleChanged,
          ),
          _FilterDropdown(
            value: selectedCategory,
            options: _categoryOptions,
            width: 160,
            onChanged: onCategoryChanged,
          ),
          _FilterDropdown(
            value: selectedOutcome,
            options: _outcomeOptions,
            width: 150,
            onChanged: onOutcomeChanged,
          ),
          FilterChip(
            selected: excludeSelfRead,
            label: Text(
              'Ẩn lượt xem nhật ký',
              style: AppTypography.labelSmall(
                color: excludeSelfRead
                    ? AppColors.getPrimaryText(context)
                    : AppColors.getTextSecondary(context),
              ),
            ),
            selectedColor: AppColors.getPrimaryContainer(context),
            side: BorderSide(color: AppColors.getBorder(context)),
            onSelected: onExcludeSelfReadChanged,
          ),
          OutlinedButton.icon(
            onPressed: onResetFilters,
            icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
            label: const Text('Đặt lại'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.getTextSecondary(context),
              side: BorderSide(color: AppColors.getBorderStrong(context)),
              minimumSize: const Size(0, 38),
            ),
          ),
          FilledButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Làm mới'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 38),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableSection(BuildContext context) {
    if (isListLoading) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.getSurface(context),
          borderRadius: AppDimensions.borderRadiusMd,
          border: Border.all(color: AppColors.getBorder(context)),
        ),
        child: AppShimmerLoading.tableRows(rows: 6),
      );
    }

    if (errorMessage != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
        decoration: BoxDecoration(
          color: AppColors.getSurface(context),
          borderRadius: AppDimensions.borderRadiusMd,
          border: Border.all(color: AppColors.getDangerBorder(context)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 36,
              color: AppColors.getDangerText(context),
            ),
            const SizedBox(height: 10),
            Text(
              errorMessage!,
              style: AppTypography.bodyMedium(
                color: AppColors.getTextPrimary(context),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    return AppDataTable(
      columns: const [
        AppTableColumn(label: 'Thời gian', width: 108),
        AppTableColumn(label: 'Quản trị viên', width: 144),
        AppTableColumn(label: 'Phân hệ', width: 124),
        AppTableColumn(label: 'Thao tác', width: 190),
        AppTableColumn(label: 'Đối tượng', width: 88),
        AppTableColumn(label: 'Địa chỉ IP', width: 100),
        AppTableColumn(label: 'Kết quả', width: 114),
        AppTableColumn(
          label: 'Độ trễ',
          width: 72,
          textAlign: TextAlign.right,
          isNumeric: true,
        ),
      ],
      itemCount: pageData.items.length,
      onRowTap: (idx) => onRowTap(pageData.items[idx]),
      emptyState: AppEmptyState(
        title: 'Không có bản ghi nhật ký phù hợp',
        message:
            'Thử điều chỉnh khoảng thời gian, địa chỉ IP hoặc đặt lại bộ lọc hiện tại.',
        actionLabel: 'Đặt lại bộ lọc',
        onAction: onResetFilters,
      ),
      paginationText:
          'Trang ${pageData.currentPage}/${pageData.totalPages} • Tổng ${pageData.totalItems} bản ghi',
      hasPrevious: pageData.currentPage > 1,
      hasNext: pageData.currentPage < pageData.totalPages,
      onPreviousPage: onPreviousPage,
      onNextPage: onNextPage,
      rowBuilder: (context, index) {
        final item = pageData.items[index];
        final fullTime = formatDateTimeFull(item.occurredAt);
        final timeParts = fullTime.split(' ');
        final datePart = timeParts.isNotEmpty ? timeParts.first : fullTime;
        final clockPart = timeParts.length > 1 ? timeParts.last : '';
        return [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                datePart,
                style: AppTypography.monoCode(
                  color: AppColors.getTextPrimary(context),
                  fontSize: 11.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (clockPart.isNotEmpty)
                Text(
                  clockPart,
                  style: AppTypography.monoCode(
                    color: AppColors.getTextMuted(context),
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                item.adminName,
                style: AppTypography.bodySmall(
                  color: AppColors.getTextPrimary(context),
                ).copyWith(fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (item.adminEmail.isNotEmpty)
                Text(
                  item.adminEmail,
                  style: AppTypography.labelSmall(
                    color: AppColors.getTextMuted(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
          Text(
            item.moduleLabel,
            style: AppTypography.bodySmall(
              color: AppColors.getTextPrimary(context),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                item.actionLabel,
                style: AppTypography.bodySmall(
                  color: AppColors.getTextPrimary(context),
                ).copyWith(fontWeight: FontWeight.w500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                item.categoryLabel,
                style: AppTypography.labelSmall(
                  color: AppColors.getTextMuted(context),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          Text(
            item.displayTargetId ?? '—',
            style:
                (item.displayTargetId != null &&
                    item.displayTargetId != item.targetId)
                ? AppTypography.bodySmall(
                    color: AppColors.getTextSecondary(context),
                  ).copyWith(fontSize: 12)
                : AppTypography.monoCode(
                    color: AppColors.getTextSecondary(context),
                    fontSize: 11.5,
                  ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            item.ip ?? '—',
            style: AppTypography.monoCode(
              color: AppColors.getTextPrimary(context),
              fontSize: 11.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          StatusBadge(
            label: item.outcomeLabel,
            status: _outcomeStatus(item.outcome),
          ),
          Text(
            '${item.durationMs} ms',
            textAlign: TextAlign.right,
            style: AppTypography.currencyCell(
              color: AppColors.getTextSecondary(context),
            ).copyWith(fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ];
      },
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  final String value;
  final List<(String, String)> options;
  final double width;
  final ValueChanged<String> onChanged;

  const _FilterDropdown({
    required this.value,
    required this.options,
    required this.width,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 40,
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          filled: true,
          fillColor: AppColors.getSurface(context),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
          border: OutlineInputBorder(
            borderRadius: AppDimensions.borderRadiusMd,
            borderSide: BorderSide(color: AppColors.getBorderStrong(context)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: AppDimensions.borderRadiusMd,
            borderSide: BorderSide(color: AppColors.getBorderStrong(context)),
          ),
        ),
        dropdownColor: AppColors.getSurface(context),
        style: AppTypography.bodySmall(
          color: AppColors.getTextPrimary(context),
        ),
        items: [
          for (final opt in options)
            DropdownMenuItem<String>(
              value: opt.$1,
              child: Text(
                opt.$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    );
  }
}
