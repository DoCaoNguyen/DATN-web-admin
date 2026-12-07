// report_accounting_table.dart: Bảng kế toán dùng chung với khối 2 dòng tổng hợp tách biệt rõ (Tổng/Tỷ lệ), tự mở rộng cột số để hiển thị đầy đủ không cắt dấu "...", Shimmer & Empty State.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_shimmer_loading.dart';
import '../../models/report_models.dart';

class ReportTableColumn {
  final String id;
  final String label;
  final String code;
  final double width;
  final Alignment alignment;
  final bool isNumeric;
  final bool locked;
  final String? tooltip;

  const ReportTableColumn({
    required this.id,
    required this.label,
    this.code = '',
    this.width = 110,
    this.alignment = Alignment.centerRight,
    this.isNumeric = true,
    this.locked = false,
    this.tooltip,
  });
}

class ReportTableRowData {
  final String id;
  final Map<String, String> cells;
  final VoidCallback? onTap;

  const ReportTableRowData({required this.id, required this.cells, this.onTap});
}

class ReportAccountingTable extends StatefulWidget {
  final List<ReportTableColumn> columns;
  final Set<String>? visibleColumnIds;
  final List<ReportTableRowData> rows;
  final Map<String, String> totalRowCells;
  final Map<String, String> shareRowCells;
  final bool showSummaryRows;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final String emptyTitle;
  final String emptyMessage;
  final VoidCallback? onResetFilters;
  final ReportPagination? pagination;
  final ValueChanged<int>? onPageChanged;

  const ReportAccountingTable({
    super.key,
    required this.columns,
    this.visibleColumnIds,
    required this.rows,
    this.totalRowCells = const {},
    this.shareRowCells = const {},
    this.showSummaryRows = true,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.emptyTitle = 'Không có dữ liệu báo cáo',
    this.emptyMessage =
        'Vui lòng thử chọn khoảng thời gian hoặc tiêu chí lọc khác.',
    this.onResetFilters,
    this.pagination,
    this.onPageChanged,
  });

  @override
  State<ReportAccountingTable> createState() => _ReportAccountingTableState();
}

class _ReportAccountingTableState extends State<ReportAccountingTable> {
  final ScrollController _horizontalController = ScrollController();

  String? _cachedWidthsSignature;
  TextScaler? _cachedTextScaler;
  List<double>? _cachedColMinWidths;

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  List<ReportTableColumn> get _activeColumns {
    final visible = widget.visibleColumnIds;
    if (visible == null) return widget.columns;
    return widget.columns
        .where((c) => c.locked || visible.contains(c.id))
        .toList();
  }

  /// Tính bề rộng tối thiểu thực tế cho từng cột sao cho mọi con số đều hiển thị trọn vẹn, không bị cắt "...".
  /// Memoize theo chữ ký cột hiển thị, dữ liệu dòng/tổng và textScaler để tránh đo TextPainter lặp lại khi không đổi dữ liệu.
  List<double> _computeColumnMinWidths(
    BuildContext context,
    List<ReportTableColumn> cols,
  ) {
    final textScaler = MediaQuery.textScalerOf(context);
    final longestSummaries = List<String>.filled(cols.length, '');
    final longestDetails = List<String>.filled(cols.length, '');
    final sig = StringBuffer()
      ..write(textScaler.scale(12))
      ..write('|')
      ..write(cols.length);

    for (var idx = 0; idx < cols.length; idx++) {
      final col = cols[idx];
      sig
        ..write('|')
        ..write(col.id)
        ..write(':')
        ..write(col.width)
        ..write(':')
        ..write(col.isNumeric ? 1 : 0);

      if (!col.isNumeric) continue;

      String longestSummary = '';
      for (final map in [
        widget.totalRowCells,
        widget.shareRowCells,
      ]) {
        final v = map[col.id] ?? '';
        if (v != 'Không khả dụng' &&
            v != 'Chưa đủ dữ liệu' &&
            v.length > longestSummary.length) {
          longestSummary = v;
        }
      }

      String longestDetail = '';
      for (final row in widget.rows) {
        final v = row.cells[col.id] ?? '';
        if (v != 'Không khả dụng' &&
            v != 'Chưa đủ dữ liệu' &&
            v.length > longestDetail.length) {
          longestDetail = v;
        }
      }

      longestSummaries[idx] = longestSummary;
      longestDetails[idx] = longestDetail;
      sig
        ..write(':')
        ..write(longestSummary)
        ..write('/')
        ..write(longestDetail);
    }

    final signature = sig.toString();
    if (_cachedColMinWidths != null &&
        _cachedWidthsSignature == signature &&
        _cachedTextScaler == textScaler) {
      return _cachedColMinWidths!;
    }

    final summaryNumStyle = AppTypography.monoCode(
      fontSize: 12,
    ).copyWith(fontWeight: FontWeight.w700);
    final detailNumStyle = AppTypography.monoCode(fontSize: 12);

    double measure(String text, TextStyle style) {
      if (text.isEmpty) return 0;
      final tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      return tp.width + 20;
    }

    final computed = List<double>.generate(cols.length, (idx) {
      final col = cols[idx];
      double requiredWidth = col.width;
      if (!col.isNumeric) return requiredWidth;

      requiredWidth = math.max(
        requiredWidth,
        measure(longestSummaries[idx], summaryNumStyle),
      );
      requiredWidth = math.max(
        requiredWidth,
        measure(longestDetails[idx], detailNumStyle),
      );
      return requiredWidth;
    });

    _cachedWidthsSignature = signature;
    _cachedTextScaler = textScaler;
    _cachedColMinWidths = computed;
    return computed;
  }

  Widget _buildFullNumberText(
    String text, {
    required Alignment alignment,
    required TextStyle style,
  }) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        style: style,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final surface = AppColors.getSurface(context);
    final border = AppColors.getBorder(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppDimensions.borderRadiusLg,
        border: Border.all(color: border),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: AppShimmerLoading.tableRows(rows: 6),
            )
          else if (widget.errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceLg),
              child: AppEmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Không thể tải dữ liệu báo cáo',
                message: widget.errorMessage,
                actionLabel: widget.onRetry != null ? 'Thử lại' : null,
                onAction: widget.onRetry,
              ),
            )
          else if (widget.rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceLg),
              child: AppEmptyState(
                icon: Icons.table_rows_outlined,
                title: widget.emptyTitle,
                message: widget.emptyMessage,
                actionLabel: widget.onResetFilters != null
                    ? 'Đặt lại bộ lọc'
                    : null,
                onAction: widget.onResetFilters,
              ),
            )
          else
            _buildScrollableTable(context, isDark),
          if (!widget.isLoading &&
              widget.errorMessage == null &&
              widget.pagination != null &&
              widget.pagination!.total > 0)
            _buildPaginationFooter(context, widget.pagination!),
        ],
      ),
    );
  }

  Widget _buildScrollableTable(BuildContext context, bool isDark) {
    final activeCols = _activeColumns;
    final colMinWidths = _computeColumnMinWidths(context, activeCols);
    final totalMinWidth = colMinWidths.fold<double>(0, (sum, w) => sum + w);

    return LayoutBuilder(
      builder: (context, constraints) {
        final needsScroll = totalMinWidth > constraints.maxWidth + 0.5;
        final tableWidth = needsScroll ? totalMinWidth : constraints.maxWidth;
        final scale = totalMinWidth > 0 && tableWidth > totalMinWidth
            ? tableWidth / totalMinWidth
            : 1.0;
        final colWidths = [for (final w in colMinWidths) w * scale];

        final tableContent = SizedBox(
          width: tableWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeaderRow(context, activeCols, colWidths, isDark),
              if (widget.showSummaryRows) ...[
                _buildSummaryBlock(context, activeCols, colWidths, isDark),
                _buildSummaryDetailSeparator(context, isDark),
              ],
              for (int i = 0; i < widget.rows.length; i++)
                _buildDetailRow(
                  context,
                  activeCols,
                  colWidths,
                  widget.rows[i],
                  index: i,
                  isDark: isDark,
                ),
            ],
          ),
        );

        if (!needsScroll) {
          return tableContent;
        }

        return Scrollbar(
          controller: _horizontalController,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _horizontalController,
            scrollDirection: Axis.horizontal,
            child: tableContent,
          ),
        );
      },
    );
  }

  Widget _buildHeaderRow(
    BuildContext context,
    List<ReportTableColumn> cols,
    List<double> colWidths,
    bool isDark,
  ) {
    final bg = isDark ? const Color(0xFF253247) : const Color(0xFFE5ECF5);
    final border = isDark ? AppColors.darkBorderStrong : const Color(0xFFCBD5E1);
    final headerTextColor =
        isDark ? AppColors.darkTextPrimary : const Color(0xFF1E293B);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border(bottom: BorderSide(color: border, width: 1.2)),
      ),
      child: Row(
        children: List.generate(cols.length, (idx) {
          final col = cols[idx];
          final cellContent = Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: col.alignment == Alignment.centerRight
                ? MainAxisAlignment.end
                : col.alignment == Alignment.center
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  col.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: col.alignment == Alignment.centerRight
                      ? TextAlign.right
                      : col.alignment == Alignment.center
                      ? TextAlign.center
                      : TextAlign.left,
                  style: AppTypography.labelMedium(color: headerTextColor)
                      .copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                ),
              ),
              if (col.tooltip != null) ...[
                const SizedBox(width: 3),
                Tooltip(
                  message: col.tooltip!,
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 13.5,
                    color: AppColors.getTextSecondary(context),
                  ),
                ),
              ],
            ],
          );

          return Container(
            width: colWidths[idx],
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            alignment: col.alignment,
            child: cellContent,
          );
        }),
      ),
    );
  }

  Widget _buildSummaryBlock(
    BuildContext context,
    List<ReportTableColumn> cols,
    List<double> colWidths,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSummaryRow(
          context,
          cols,
          colWidths,
          label: 'Tổng',
          cells: widget.totalRowCells,
          backgroundColor: isDark
              ? AppColors.primary.withValues(alpha: 0.16)
              : const Color(0xFFF3F7FE),
          badgeBg: isDark
              ? AppColors.primary.withValues(alpha: 0.28)
              : const Color(0xFFDBEAFE),
          badgeText: isDark
              ? const Color(0xFF93C5FD)
              : AppColors.getPrimaryText(context),
          fontWeight: FontWeight.w700,
          textColor: AppColors.getTextPrimary(context),
          isDark: isDark,
        ),
        _buildSummaryRow(
          context,
          cols,
          colWidths,
          label: 'Tỷ lệ',
          cells: widget.shareRowCells,
          backgroundColor: isDark
              ? const Color(0xFF172033)
              : const Color(0xFFF8FAFC),
          badgeBg: isDark
              ? AppColors.primary.withValues(alpha: 0.16)
              : const Color(0xFFE0E7FF),
          badgeText: AppColors.getPrimaryText(context),
          fontWeight: FontWeight.w600,
          textColor: AppColors.getPrimaryText(context),
          isLastSummary: true,
          isDark: isDark,
        ),
      ],
    );
  }

  /// Dải ngăn cách trung tính giữa khối 3 dòng tổng hợp đầu bảng và danh sách dữ liệu chi tiết bên dưới.
  Widget _buildSummaryDetailSeparator(BuildContext context, bool isDark) {
    final stripBg = isDark
        ? AppColors.slate900.withValues(alpha: 0.85)
        : const Color(0xFFE2E8F0).withValues(alpha: 0.55);
    final edgeBorder =
        isDark ? AppColors.darkBorderStrong : const Color(0xFFCBD5E1);

    return Container(
      height: 8,
      decoration: BoxDecoration(
        color: stripBg,
        border: Border(
          top: BorderSide(color: edgeBorder, width: 1),
          bottom: BorderSide(color: edgeBorder, width: 1),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(
    BuildContext context,
    List<ReportTableColumn> cols,
    List<double> colWidths, {
    required String label,
    required Map<String, String> cells,
    required Color backgroundColor,
    required Color badgeBg,
    required Color badgeText,
    required FontWeight fontWeight,
    required Color textColor,
    required bool isDark,
    bool isLastSummary = false,
  }) {
    final dividerColor = isDark
        ? AppColors.darkBorderStrong.withValues(alpha: 0.6)
        : const Color(0xFFCBD5E1).withValues(alpha: 0.7);

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          bottom: isLastSummary
              ? BorderSide.none
              : BorderSide(color: dividerColor, width: 0.8),
        ),
      ),
      child: Row(
        children: List.generate(cols.length, (idx) {
          final col = cols[idx];
          final rawText = cells[col.id] ?? (idx == 0 ? label : '—');

          if (idx == 0) {
            return Container(
              width: colWidths[idx],
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              alignment: col.alignment,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: AppDimensions.borderRadiusSm,
                ),
                child: Text(
                  rawText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall(
                    color: badgeText,
                  ).copyWith(fontWeight: FontWeight.w700, fontSize: 11),
                ),
              ),
            );
          }

          final style = col.isNumeric
              ? AppTypography.monoCode(
                  color: textColor,
                  fontSize: 12,
                ).copyWith(fontWeight: fontWeight)
              : AppTypography.bodySmall(
                  color: textColor,
                ).copyWith(fontWeight: fontWeight, fontSize: 12);

          return Container(
            width: colWidths[idx],
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            alignment: col.alignment,
            child: col.isNumeric
                ? _buildFullNumberText(
                    rawText,
                    alignment: col.alignment,
                    style: style,
                  )
                : Text(
                    rawText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
          );
        }),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    List<ReportTableColumn> cols,
    List<double> colWidths,
    ReportTableRowData rowData, {
    required int index,
    required bool isDark,
  }) {
    final baseBg = index.isOdd
        ? (isDark
              ? AppColors.darkSurfaceHover.withValues(alpha: 0.25)
              : AppColors.slate50)
        : Colors.transparent;
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);

    final rowWidget = Container(
      decoration: BoxDecoration(
        color: baseBg,
        border: Border(bottom: BorderSide(color: border, width: 0.6)),
      ),
      child: Row(
        children: List.generate(cols.length, (idx) {
          final col = cols[idx];
          final text = rowData.cells[col.id] ?? '—';
          final isUnavailable = text == 'Không khả dụng';
          final style = isUnavailable
              ? AppTypography.bodySmall(
                  color: textSecondary,
                ).copyWith(fontStyle: FontStyle.italic, fontSize: 11.5)
              : col.isNumeric
              ? AppTypography.monoCode(color: textPrimary, fontSize: 12)
              : AppTypography.bodySmall(
                  color: textPrimary,
                ).copyWith(fontSize: 12);

          return Container(
            width: colWidths[idx],
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            alignment: col.alignment,
            child: col.isNumeric && !isUnavailable
                ? _buildFullNumberText(
                    text,
                    alignment: col.alignment,
                    style: style,
                  )
                : Text(
                    text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
          );
        }),
      ),
    );

    if (rowData.onTap != null) {
      return InkWell(
        onTap: rowData.onTap,
        hoverColor: AppColors.getSurfaceHover(context),
        child: rowWidget,
      );
    }
    return rowWidget;
  }

  Widget _buildPaginationFooter(
    BuildContext context,
    ReportPagination pagination,
  ) {
    final start = ((pagination.page - 1) * pagination.limit) + 1;
    final end = (pagination.page * pagination.limit).clamp(0, pagination.total);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.getSurfaceMuted(context),
        border: Border(top: BorderSide(color: AppColors.getBorder(context))),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Hiển thị $start–$end trên tổng ${pagination.total} bản ghi',
            style: AppTypography.bodySmall(
              color: AppColors.getTextSecondary(context),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Trang trước',
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                onPressed: pagination.page > 1 && widget.onPageChanged != null
                    ? () => widget.onPageChanged!(pagination.page - 1)
                    : null,
              ),
              Text(
                'Trang ${pagination.page} / ${pagination.totalPages}',
                style: AppTypography.bodySmall(
                  color: AppColors.getTextPrimary(context),
                ).copyWith(fontWeight: FontWeight.w600),
              ),
              IconButton(
                tooltip: 'Trang sau',
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
                onPressed:
                    pagination.page < pagination.totalPages &&
                        widget.onPageChanged != null
                    ? () => widget.onPageChanged!(pagination.page + 1)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
