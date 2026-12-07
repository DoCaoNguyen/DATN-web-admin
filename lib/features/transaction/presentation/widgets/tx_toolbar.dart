import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_search_input.dart';

enum TxDateFilter {
  all('Tất cả'),
  today('Hôm nay'),
  week('Tuần này'),
  month('Tháng này');

  final String label;
  const TxDateFilter(this.label);

  String toApiPeriod() {
    switch (this) {
      case TxDateFilter.today:
        return 'today';
      case TxDateFilter.week:
        return 'week';
      case TxDateFilter.month:
        return 'month';
      case TxDateFilter.all:
        return 'all';
    }
  }
}

class TxToolbar extends StatelessWidget {
  final ValueChanged<String> onSearchTxId;
  final TxDateFilter selectedFilter;
  final ValueChanged<TxDateFilter> onFilterChanged;
  final String selectedType;
  final ValueChanged<String>? onTypeChanged;
  final String selectedStatus;
  final ValueChanged<String>? onStatusChanged;
  final String selectedInitiatedBy;
  final ValueChanged<String>? onInitiatedByChanged;
  final String selectedAnomaly;
  final ValueChanged<String>? onAnomalyChanged;
  final String sortBy;
  final String sortDir;
  final void Function(String sortBy, String sortDir)? onSortChanged;
  final VoidCallback? onRefresh;
  final VoidCallback onExportExcel;
  final bool isExporting;

  const TxToolbar({
    super.key,
    required this.onSearchTxId,
    required this.selectedFilter,
    required this.onFilterChanged,
    this.selectedType = 'ALL',
    this.onTypeChanged,
    this.selectedStatus = 'ALL',
    this.onStatusChanged,
    this.selectedInitiatedBy = 'ALL',
    this.onInitiatedByChanged,
    this.selectedAnomaly = 'ALL',
    this.onAnomalyChanged,
    this.sortBy = 'created_at',
    this.sortDir = 'desc',
    this.onSortChanged,
    this.onRefresh,
    required this.onExportExcel,
    this.isExporting = false,
  });

  Widget _buildDropdownContainer({
    required BuildContext context,
    required Widget child,
  }) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: DropdownButtonHideUnderline(child: child),
    );
  }

  Widget _buildTypeChip({
    required BuildContext context,
    required String label,
    required String value,
    Color? dotColor,
  }) {
    final bool isSelected = selectedType == value;

    return InkWell(
      onTap: () => onTypeChanged?.call(value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF003D99) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF003D99)
                : AppColors.getBorder(context),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : AppColors.getTextPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.getBorder(context)),
        boxShadow: Theme.of(context).brightness == Brightness.dark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x060F172A),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hàng 1: Search Input (Rộng) + Nút Xuất File Excel (Xanh Lá)
          Row(
            children: [
              Expanded(
                child: AppSearchInput(
                  hintText:
                      'Tìm kiếm theo mã GD, tên hoặc SĐT khách hàng / Merchant...',
                  onChanged: onSearchTxId,
                ),
              ),
              const SizedBox(width: 16),
              if (onRefresh != null) ...[
                IconButton(
                  onPressed: onRefresh,
                  tooltip: 'Tải lại',
                  icon: const Icon(
                    Icons.refresh,
                    size: 20,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              ElevatedButton.icon(
                onPressed: isExporting ? null : onExportExcel,
                icon: isExporting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Icon(Icons.table_view_outlined, size: 18),
                label: Text(
                  isExporting ? 'Đang xuất...' : 'Xuất file Excel',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  minimumSize: const Size(0, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Divider(height: 1, color: AppColors.getBorder(context)),
          const SizedBox(height: 14),

          // Hàng 2: Chips Lọc Loại Giao Dịch + Dropdowns Trạng Thái
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Cụm Chips Loại Giao Dịch
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'LOẠI GIAO DỊCH:',
                    style:
                        AppTypography.labelSmall(
                          color: const Color(0xFF64748B),
                        ).copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          letterSpacing: 0.5,
                        ),
                  ),
                  const SizedBox(width: 4),
                  _buildTypeChip(
                    context: context,
                    label: 'Tất cả',
                    value: 'ALL',
                  ),
                  _buildTypeChip(
                    context: context,
                    label: 'Nạp tiền',
                    value: 'TOPUP',
                    dotColor: const Color(0xFF10B981),
                  ),
                  _buildTypeChip(
                    context: context,
                    label: 'Rút tiền',
                    value: 'WITHDRAW',
                    dotColor: const Color(0xFFF59E0B),
                  ),
                  _buildTypeChip(
                    context: context,
                    label: 'Thanh toán QR',
                    value: 'PAYMENT',
                    dotColor: const Color(0xFF6366F1),
                  ),
                  _buildTypeChip(
                    context: context,
                    label: 'Chuyển tiền',
                    value: 'TRANSFER',
                    dotColor: const Color(0xFF2563EB),
                  ),
                ],
              ),

              // Cụm Dropdown Lọc Trạng Thái & Nguồn
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _buildDropdownContainer(
                    context: context,
                    child: DropdownButton<String>(
                      value: selectedStatus,
                      icon: const Icon(
                        Icons.tune_rounded,
                        color: Color(0xFF64748B),
                        size: 18,
                      ),
                      style: AppTypography.bodySmall().copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.getTextPrimary(context),
                        fontSize: 12,
                      ),
                      dropdownColor: AppColors.getSurface(context),
                      borderRadius: BorderRadius.circular(8),
                      onChanged: (val) {
                        if (val != null && onStatusChanged != null) {
                          onStatusChanged!(val);
                        }
                      },
                      items: const [
                        DropdownMenuItem(
                          value: 'ALL',
                          child: Text('Trạng thái: Toàn bộ'),
                        ),
                        DropdownMenuItem(
                          value: 'SUCCESS',
                          child: Text('Thành công'),
                        ),
                        DropdownMenuItem(
                          value: 'PENDING',
                          child: Text('Đang xử lý'),
                        ),
                        DropdownMenuItem(
                          value: 'FAILED',
                          child: Text('Thất bại'),
                        ),
                      ],
                    ),
                  ),
                  _buildDropdownContainer(
                    context: context,
                    child: DropdownButton<String>(
                      key: const ValueKey('tx_initiated_by_filter'),
                      value: const {'ALL', 'USER', 'ADMIN'}
                              .contains(selectedInitiatedBy)
                          ? selectedInitiatedBy
                          : 'ALL',
                        icon: const Icon(
                          Icons.arrow_drop_down,
                          color: Color(0xFF64748B),
                          size: 18,
                        ),
                        style: AppTypography.bodySmall().copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.getTextPrimary(context),
                          fontSize: 12,
                        ),
                        dropdownColor: AppColors.getSurface(context),
                        borderRadius: BorderRadius.circular(8),
                        onChanged: (val) {
                          if (val != null && onInitiatedByChanged != null) {
                            onInitiatedByChanged!(val);
                          }
                        },
                        items: const [
                          DropdownMenuItem(
                            value: 'ALL',
                            child: Text('Nguồn: Tất cả'),
                          ),
                          DropdownMenuItem(
                            value: 'USER',
                            child: Text('Nguồn: Người dùng'),
                          ),
                          DropdownMenuItem(
                            value: 'ADMIN',
                            child: Text('Nguồn: Admin can thiệp'),
                          ),
                        ],
                      ),
                    ),
                  _buildDropdownContainer(
                    context: context,
                    child: DropdownButton<String>(
                      key: const ValueKey('tx_anomaly_filter'),
                      value: const {
                        'ALL',
                        'BALANCE_MISMATCH',
                        'MISSING_SNAPSHOT',
                        'STUCK_PENDING',
                        'HIGH_VALUE_TX',
                        'ACTIVE_DISPUTE',
                      }.contains(selectedAnomaly)
                          ? selectedAnomaly
                          : 'ALL',
                      icon: const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFF64748B),
                        size: 18,
                      ),
                      style: AppTypography.bodySmall().copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.getTextPrimary(context),
                        fontSize: 12,
                      ),
                      dropdownColor: AppColors.getSurface(context),
                      borderRadius: BorderRadius.circular(8),
                      onChanged: (val) {
                        if (val != null && onAnomalyChanged != null) {
                          onAnomalyChanged!(val);
                        }
                      },
                      items: const [
                        DropdownMenuItem(
                          value: 'ALL',
                          child: Text('Bất thường: Tất cả'),
                        ),
                        DropdownMenuItem(
                          value: 'BALANCE_MISMATCH',
                          child: Text('Sai lệch số dư'),
                        ),
                        DropdownMenuItem(
                          value: 'MISSING_SNAPSHOT',
                          child: Text('Thiếu ảnh chụp số dư'),
                        ),
                        DropdownMenuItem(
                          value: 'STUCK_PENDING',
                          child: Text('Treo quá hạn'),
                        ),
                        DropdownMenuItem(
                          value: 'HIGH_VALUE_TX',
                          child: Text('Giá trị cao'),
                        ),
                        DropdownMenuItem(
                          value: 'ACTIVE_DISPUTE',
                          child: Text('Đang tra soát'),
                        ),
                      ],
                    ),
                  ),
                  _buildDropdownContainer(
                    context: context,
                    child: DropdownButton<String>(
                      key: const ValueKey('tx_sort_by_dropdown'),
                      value: const {'created_at', 'id'}.contains(sortBy)
                          ? sortBy
                          : 'created_at',
                      icon: const Icon(
                        Icons.sort_rounded,
                        color: Color(0xFF64748B),
                        size: 18,
                      ),
                      style: AppTypography.bodySmall().copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.getTextPrimary(context),
                        fontSize: 12,
                      ),
                      dropdownColor: AppColors.getSurface(context),
                      borderRadius: BorderRadius.circular(8),
                      onChanged: (val) {
                        if (val == null || onSortChanged == null) return;
                        if (val == sortBy) return;
                        final defaultDir = val == 'id' ? 'asc' : 'desc';
                        onSortChanged!(val, defaultDir);
                      },
                      items: const [
                        DropdownMenuItem(
                          value: 'created_at',
                          child: Text('Sắp xếp: Thời gian'),
                        ),
                        DropdownMenuItem(
                          value: 'id',
                          child: Text('Sắp xếp: Mã giao dịch'),
                        ),
                      ],
                    ),
                  ),
                  Tooltip(
                    message: sortDir == 'asc'
                        ? 'Đang sắp xếp tăng dần — nhấn để chuyển giảm dần'
                        : 'Đang sắp xếp giảm dần — nhấn để chuyển tăng dần',
                    child: Material(
                      color: AppColors.getSurface(context),
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        key: const ValueKey('tx_sort_dir_toggle'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: onSortChanged == null
                            ? null
                            : () {
                                final effectiveSortBy =
                                    const {'created_at', 'id'}.contains(sortBy)
                                        ? sortBy
                                        : 'created_at';
                                final nextDir =
                                    sortDir == 'asc' ? 'desc' : 'asc';
                                onSortChanged!(effectiveSortBy, nextDir);
                              },
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.getBorder(context),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                sortDir == 'asc'
                                    ? Icons.arrow_upward_rounded
                                    : Icons.arrow_downward_rounded,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                sortDir == 'asc' ? 'Tăng dần' : 'Giảm dần',
                                style: AppTypography.bodySmall().copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.getTextPrimary(context),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
