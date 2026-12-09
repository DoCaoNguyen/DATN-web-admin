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
import '../../models/audit_logs_models.dart';

class AuditChangesTab extends StatelessWidget {
  final DateTime startDate;
  final DateTime endDate;
  final String selectedAdminId;
  final String selectedActionGroup;
  final int resetCounter;
  final List<AuditActorItem> actors;

  final bool isLoading;
  final String? errorMessage;
  final AuditPaginatedResult<AuditChangeLogItem> pageData;

  final void Function(DateTime start, DateTime end) onDateRangeSelected;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onAdminChanged;
  final ValueChanged<String> onActionGroupChanged;
  final VoidCallback onResetFilters;
  final VoidCallback onRefresh;
  final VoidCallback onPreviousPage;
  final VoidCallback onNextPage;
  final ValueChanged<AuditChangeLogItem> onRowTap;

  const AuditChangesTab({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.selectedAdminId,
    required this.selectedActionGroup,
    required this.resetCounter,
    required this.actors,
    required this.isLoading,
    required this.errorMessage,
    required this.pageData,
    required this.onDateRangeSelected,
    required this.onSearchChanged,
    required this.onAdminChanged,
    required this.onActionGroupChanged,
    required this.onResetFilters,
    required this.onRefresh,
    required this.onPreviousPage,
    required this.onNextPage,
    required this.onRowTap,
  });

  static const List<(String, String)> _groupOptions = [
    ('ALL', 'Tất cả nhóm hành động'),
    ('USER', 'Người dùng'),
    ('MERCHANT', 'Merchant'),
    ('TRANSACTION', 'Giao dịch & Tra soát'),
    ('POSTPAID', 'Ví trả sau'),
    ('CONFIG', 'Cấu hình & Biểu phí'),
  ];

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
            key: ValueKey('changes-date-$resetCounter'),
            initialStartDate: startDate,
            initialEndDate: endDate,
            onDateRangeSelected: onDateRangeSelected,
          ),
          AppSearchInput(
            key: ValueKey('changes-search-$resetCounter'),
            width: 280,
            hintText: 'Tìm lý do, đối tượng, mã giao dịch...',
            onChanged: onSearchChanged,
          ),
          _ChangesDropdown(
            value: effectiveAdmin,
            options: adminOptions,
            width: 195,
            onChanged: onAdminChanged,
          ),
          _ChangesDropdown(
            value: selectedActionGroup,
            options: _groupOptions,
            width: 205,
            onChanged: onActionGroupChanged,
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
    if (isLoading) {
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
              Icons.error_outline_rounded,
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
        AppTableColumn(label: 'Quản trị viên', width: 148),
        AppTableColumn(label: 'Nhóm', width: 130),
        AppTableColumn(label: 'Hành động', width: 178),
        AppTableColumn(label: 'Đối tượng tác động', width: 176),
        AppTableColumn(label: 'Lý do', width: 200),
      ],
      itemCount: pageData.items.length,
      onRowTap: (idx) => onRowTap(pageData.items[idx]),
      emptyState: AppEmptyState(
        title: 'Không có lịch sử thay đổi dữ liệu phù hợp',
        message: 'Thử điều chỉnh khoảng thời gian, nhóm hành động hoặc đặt lại bộ lọc.',
        actionLabel: 'Đặt lại bộ lọc',
        onAction: onResetFilters,
      ),
      paginationText:
          'Trang ${pageData.currentPage}/${pageData.totalPages} • Tổng ${pageData.totalItems} thay đổi',
      hasPrevious: pageData.currentPage > 1,
      hasNext: pageData.currentPage < pageData.totalPages,
      onPreviousPage: onPreviousPage,
      onNextPage: onNextPage,
      rowBuilder: (context, index) {
        final item = pageData.items[index];
        final fullTime = formatDateTimeFull(item.createdAt);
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.getPrimaryContainer(context),
              borderRadius: AppDimensions.borderRadiusSm,
            ),
            child: Text(
              item.actionGroupLabel,
              style: AppTypography.labelSmall(
                color: AppColors.getPrimaryText(context),
              ).copyWith(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            item.displayActionLabel,
            style: AppTypography.bodySmall(
              color: AppColors.getTextPrimary(context),
            ).copyWith(fontWeight: FontWeight.w600),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                item.target.displayLabel,
                style: AppTypography.bodySmall(
                  color: AppColors.getTextPrimary(context),
                ).copyWith(fontWeight: FontWeight.w500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                item.target.displaySublabel.isNotEmpty
                    ? '${item.target.typeLabel} • ${item.target.displaySublabel}'
                    : item.target.typeLabel,
                style: AppTypography.labelSmall(
                  color: AppColors.getTextMuted(context),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          Text(
            item.reason.isNotEmpty ? item.reason : '—',
            style: AppTypography.bodySmall(
              color: AppColors.getTextSecondary(context),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ];
      },
    );
  }
}

class _ChangesDropdown extends StatelessWidget {
  final String value;
  final List<(String, String)> options;
  final double width;
  final ValueChanged<String> onChanged;

  const _ChangesDropdown({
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
