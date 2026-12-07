import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../models/system_config_models.dart';
import 'system_config_form_helpers.dart';

/// Audit history table card synchronized with `FeeHistoryCard` on Tab 1 & Tab 2
/// (pure Vietnamese header badge, empty state card, 6-column table, expandable
/// `Xem lại cấu hình` plain-Vietnamese comparison, and pagination footer).
class SystemConfigHistoryCard extends StatefulWidget {
  const SystemConfigHistoryCard({
    super.key,
    required this.activeKey,
    required this.historyPage,
    required this.isLoading,
    required this.onRefresh,
    this.offset = 0,
    this.pageSize = 10,
    this.errorMessage,
    this.onPrevPage,
    this.onNextPage,
  });

  final SystemConfigKey activeKey;
  final SystemConfigHistoryPage? historyPage;
  final bool isLoading;
  final int offset;
  final int pageSize;
  final String? errorMessage;
  final VoidCallback onRefresh;
  final VoidCallback? onPrevPage;
  final VoidCallback? onNextPage;

  @override
  State<SystemConfigHistoryCard> createState() =>
      _SystemConfigHistoryCardState();
}

class _SystemConfigHistoryCardState extends State<SystemConfigHistoryCard> {
  final Set<String> _expandedKeys = <String>{};

  void _toggleRow(String key) {
    setState(() {
      if (_expandedKeys.contains(key)) {
        _expandedKeys.remove(key);
      } else {
        _expandedKeys.add(key);
      }
    });
  }

  String _actorInitials(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return 'AD';
    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts.first.characters.first}${parts[1].characters.first}'
          .toUpperCase();
    }
    return trimmed.characters.first.toUpperCase();
  }

  ({String date, String time}) _historyDateLines(String? raw) {
    final dt = tryParseLocalDateTime(raw);
    if (dt == null) {
      return (date: raw ?? '--', time: '');
    }
    final full = formatDateTimeFull(dt);
    final parts = full.split(' ');
    return (
      date: parts.isNotEmpty ? parts.first : formatDateOnly(dt),
      time: parts.length > 1 ? parts[1] : '',
    );
  }

  String _formatFieldValue(String path, dynamic value) =>
      formatPostpaidFieldValue(path, value);

  List<({String label, String value})> _buildVietnameseRows(
    Map<String, dynamic> cfg,
  ) {
    if (cfg.isEmpty) return const [];
    const orderedKeys = <String>[
      'enabled',
      'default_credit_limit',
      'min_account_days',
      'billing_day',
      'due_day',
      'monthly_service_fee',
      'free_service_fee_tx_count',
      'late_fee_tier1_bps',
      'late_fee_tier2_bps',
      'late_fee_tier3_bps',
      'late_fee_tier4_bps',
    ];
    final rows = <({String label, String value})>[];
    final seen = <String>{};
    for (final key in orderedKeys) {
      if (!cfg.containsKey(key)) continue;
      seen.add(key);
      rows.add((
        label: _fieldLabel(key),
        value: _formatFieldValue(key, cfg[key]),
      ));
    }
    for (final entry in cfg.entries) {
      if (seen.contains(entry.key)) continue;
      rows.add((
        label: _fieldLabel(entry.key),
        value: _formatFieldValue(entry.key, entry.value),
      ));
    }
    return rows;
  }

  String _summarizeConfig(Map<String, dynamic> cfg) {
    if (cfg.isEmpty) return 'Không có dữ liệu cấu hình';
    final parts = <String>[];
    if (cfg.containsKey('enabled')) {
      parts.add(cfg['enabled'] == true ? 'Đang bật' : 'Đang tắt');
    }
    if (cfg['default_credit_limit'] is num) {
      parts.add(
        'Hạn mức: ${formatVndAmount(cfg['default_credit_limit'] as num)}',
      );
    }
    if (cfg['billing_day'] != null && cfg['due_day'] != null) {
      parts.add(
        'Chốt ngày ${cfg['billing_day']} • Hạn trả ngày ${cfg['due_day']}',
      );
    }
    if (cfg['monthly_service_fee'] is num) {
      parts.add(
        'Phí DV: ${formatVndAmount(cfg['monthly_service_fee'] as num)}',
      );
    }
    if (parts.isEmpty) return '${cfg.length} tham số cấu hình';
    return parts.join(' • ');
  }

  String _fieldLabel(String path) => postpaidConfigFieldLabel(path);

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);
    final borderColor = AppColors.getBorder(context);

    final page = widget.historyPage;
    final items = page?.items ?? const <SystemConfigHistoryItem>[];
    final totalItems = page?.totalItems ?? items.length;
    final effectivePageSize = widget.pageSize > 0 ? widget.pageSize : 10;

    return Container(
      key: const Key('history-section-card'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(color: borderColor),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final titleBlock = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 20,
                          color: textPrimary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Lịch sử thay đổi cấu hình ${widget.activeKey.shortTitle}',
                            style: AppTypography.titleSmall(color: textPrimary)
                                .copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Nhật ký kiểm toán',
                          style: AppTypography.bodySmall(color: textSecondary),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.getInfoSurface(context),
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusSm,
                            ),
                            border: Border.all(
                              color: AppColors.getInfoBorder(context),
                            ),
                          ),
                          child: Text(
                            'Cập nhật cấu hình hệ thống',
                            style: AppTypography.labelSmall(
                              color: AppColors.getPrimaryText(context),
                            ).copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          'được lọc theo khóa cấu hình đang chọn.',
                          style: AppTypography.bodySmall(color: textSecondary),
                        ),
                      ],
                    ),
                  ],
                );

                final refreshBtn = OutlinedButton.icon(
                  key: const Key('btn-refresh-history'),
                  onPressed: widget.isLoading ? null : widget.onRefresh,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textPrimary,
                    side: BorderSide(color: borderColor),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusMd,
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text(
                    'Làm mới',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                );

                if (constraints.maxWidth >= 640) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: titleBlock),
                      const SizedBox(width: 12),
                      refreshBtn,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleBlock,
                    const SizedBox(height: 10),
                    refreshBtn,
                  ],
                );
              },
            ),
          ),

          if (widget.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.getDangerBg(context),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.getDangerBorder(context)),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: widget.onRefresh,
                    child: Text('${widget.errorMessage} — Thử lại'),
                  ),
                ),
              ),
            ),

          if (widget.isLoading && page == null)
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 8, 22, 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (items.isEmpty && widget.errorMessage == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkBackground : AppColors.slate50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceHover
                            : AppColors.slate100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.history_toggle_off_rounded,
                        size: 22,
                        color: textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Chưa có lịch sử thay đổi',
                      textAlign: TextAlign.center,
                      style: AppTypography.titleSmall(
                        color: textPrimary,
                      ).copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Các cập nhật cấu hình ${widget.activeKey.shortTitle} sau khi xác nhận sẽ được lưu lại tại đây để đối soát.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall(color: textSecondary),
                    ),
                  ],
                ),
              ),
            )
          else if (items.isNotEmpty)
            LayoutBuilder(
              builder: (context, constraints) {
                const baseWidths = <double>[
                  96.0,
                  130.0,
                  204.0,
                  290.0,
                  136.0,
                  164.0,
                ];
                const minTableWidth = 1020.0;
                final tableWidth = constraints.maxWidth > minTableWidth
                    ? constraints.maxWidth
                    : minTableWidth;
                final scale = tableWidth / minTableWidth;
                final colWidths = baseWidths.map((w) => w * scale).toList();

                Widget headerCell(
                  String title,
                  double width, {
                  Alignment alignment = Alignment.centerLeft,
                }) {
                  return SizedBox(
                    width: width,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Align(
                        alignment: alignment,
                        child: Text(
                          title,
                          style: AppTypography.labelSmall(
                            color: textSecondary,
                          ).copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkBackground
                                : AppColors.slate50,
                            border: Border(
                              top: BorderSide(color: borderColor),
                              bottom: BorderSide(color: borderColor),
                            ),
                          ),
                          child: Row(
                            children: [
                              headerCell('MÃ VERSION', colWidths[0]),
                              headerCell('NGÀY GIỜ ÁP DỤNG', colWidths[1]),
                              headerCell('NGƯỜI CẬP NHẬT', colWidths[2]),
                              headerCell('NỘI DUNG THAY ĐỔI', colWidths[3]),
                              headerCell(
                                'TRẠNG THÁI',
                                colWidths[4],
                                alignment: Alignment.center,
                              ),
                              headerCell(
                                'THAO TÁC',
                                colWidths[5],
                                alignment: Alignment.center,
                              ),
                            ],
                          ),
                        ),
                        for (int idx = 0; idx < items.length; idx++)
                          _SystemHistoryTableRow(
                            index: idx,
                            item: items[idx],
                            colWidths: colWidths,
                            isLast: idx == items.length - 1,
                            isActiveRow: idx == 0 && widget.offset == 0,
                            isExpanded: _expandedKeys.contains(
                              items[idx].id.isNotEmpty
                                  ? items[idx].id
                                  : '$idx',
                            ),
                            versionNumber:
                                (totalItems > 0 ? totalItems : items.length) -
                                widget.offset -
                                idx,
                            dateLines: _historyDateLines(items[idx].createdAt),
                            initialsBuilder: _actorInitials,
                            summaryBuilder: _summarizeConfig,
                            fieldLabelBuilder: _fieldLabel,
                            fieldValueFormatter: _formatFieldValue,
                            rowsBuilder: _buildVietnameseRows,
                            onToggle: () => _toggleRow(
                              items[idx].id.isNotEmpty
                                  ? items[idx].id
                                  : '$idx',
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),

          Divider(color: borderColor, height: 1),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkBackground : AppColors.slate50,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(12),
              ),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  'Hiển thị ${items.length} phiên bản cấu hình',
                  style: AppTypography.bodySmall(
                    color: textSecondary,
                  ).copyWith(fontSize: 12.5),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: const Key('btn-history-prev'),
                      tooltip: 'Trang trước',
                      onPressed: widget.onPrevPage,
                      icon: const Icon(Icons.chevron_left, size: 18),
                      color: textPrimary,
                      disabledColor: textMuted,
                      visualDensity: VisualDensity.compact,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.getSurface(context),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        '${(widget.offset ~/ effectivePageSize) + 1}',
                        style: AppTypography.monoCode(
                          color: textPrimary,
                          fontSize: 12,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      key: const Key('btn-history-next'),
                      tooltip: 'Trang sau',
                      onPressed: widget.onNextPage,
                      icon: const Icon(Icons.chevron_right, size: 18),
                      color: textPrimary,
                      disabledColor: textMuted,
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SystemHistoryTableRow extends StatelessWidget {
  const _SystemHistoryTableRow({
    required this.index,
    required this.item,
    required this.colWidths,
    required this.isLast,
    required this.isActiveRow,
    required this.isExpanded,
    required this.versionNumber,
    required this.dateLines,
    required this.initialsBuilder,
    required this.summaryBuilder,
    required this.fieldLabelBuilder,
    required this.fieldValueFormatter,
    required this.rowsBuilder,
    required this.onToggle,
  });

  final int index;
  final SystemConfigHistoryItem item;
  final List<double> colWidths;
  final bool isLast;
  final bool isActiveRow;
  final bool isExpanded;
  final int versionNumber;
  final ({String date, String time}) dateLines;
  final String Function(String) initialsBuilder;
  final String Function(Map<String, dynamic>) summaryBuilder;
  final String Function(String) fieldLabelBuilder;
  final String Function(String, dynamic) fieldValueFormatter;
  final List<({String label, String value})> Function(Map<String, dynamic>)
      rowsBuilder;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);
    final borderColor = AppColors.getBorder(context);

    final actorDisplay = (item.adminName?.trim().isNotEmpty == true)
        ? item.adminName!.trim()
        : (item.adminPhone?.trim().isNotEmpty == true)
            ? item.adminPhone!.trim()
            : 'Quản trị viên';
    final actorSub = (item.adminPhone?.trim().isNotEmpty == true &&
            item.adminPhone!.trim() != actorDisplay)
        ? item.adminPhone!.trim()
        : '';
    final summaryText = summaryBuilder(item.newConfigSnapshot);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key('history-item-${item.id}'),
            onTap: onToggle,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                border: isLast && !isExpanded
                    ? null
                    : Border(bottom: BorderSide(color: borderColor)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // MÃ VERSION
                  SizedBox(
                    width: colWidths[0],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        'v$versionNumber.0',
                        style: AppTypography.monoCode(
                          color: textPrimary,
                          fontSize: 12.5,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  // NGÀY GIỜ ÁP DỤNG
                  SizedBox(
                    width: colWidths[1],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dateLines.date,
                            style: AppTypography.monoCode(
                              color: textPrimary,
                              fontSize: 12.5,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                          if (dateLines.time.isNotEmpty)
                            Text(
                              dateLines.time,
                              style: AppTypography.monoCode(
                                color: textSecondary,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  // NGƯỜI CẬP NHẬT
                  SizedBox(
                    width: colWidths[2],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.getActiveSegmentBg(context),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              initialsBuilder(actorDisplay),
                              style: AppTypography.labelSmall(
                                color: Colors.white,
                              ).copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  actorDisplay,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySmall(
                                    color: textPrimary,
                                  ).copyWith(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (actorSub.isNotEmpty)
                                  Text(
                                    actorSub,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelSmall(
                                      color: textSecondary,
                                    ).copyWith(fontSize: 11),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // NỘI DUNG THAY ĐỔI
                  SizedBox(
                    width: colWidths[3],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.reason.isNotEmpty
                                ? item.reason
                                : 'Cập nhật cấu hình Ví trả sau',
                            style: AppTypography.bodySmall(
                              color: textPrimary,
                            ).copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            summaryText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall(
                              color: textSecondary,
                            ).copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // TRẠNG THÁI
                  SizedBox(
                    width: colWidths[4],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Align(
                        alignment: Alignment.center,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isActiveRow
                                ? AppColors.getSuccessBg(context)
                                : (isDark
                                      ? AppColors.darkSurfaceHover
                                      : AppColors.slate100),
                            borderRadius: BorderRadius.circular(14),
                            border: isActiveRow
                                ? Border.all(
                                    color: AppColors.getSuccessBorder(context),
                                  )
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isActiveRow) ...[
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.success,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: Text(
                                  isActiveRow ? 'Đang áp dụng' : 'Lịch sử',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.labelSmall(
                                    color: isActiveRow
                                        ? AppColors.getSuccessText(context)
                                        : textSecondary,
                                  ).copyWith(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // THAO TÁC
                  SizedBox(
                    width: colWidths[5],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Align(
                        alignment: Alignment.center,
                        child: Tooltip(
                          message: isExpanded
                              ? 'Thu gọn cấu hình'
                              : 'Xem lại cấu hình',
                          child: InkWell(
                            key: ValueKey('system-config-history-diff-$index'),
                            onTap: onToggle,
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: isExpanded
                                    ? AppColors.getInfoSurface(context)
                                    : (isDark
                                          ? AppColors.darkBackground
                                          : AppColors.slate50),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isExpanded
                                      ? AppColors.getInfoBorder(context)
                                      : borderColor,
                                ),
                              ),
                              child: Text(
                                'Xem lại cấu hình',
                                textAlign: TextAlign.center,
                                style: AppTypography.labelSmall(
                                  color: AppColors.getPrimaryText(context),
                                ).copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (isExpanded)
          Container(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkBackground : AppColors.slate50,
              border: isLast
                  ? null
                  : Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (item.diffEntries.isNotEmpty) ...[
                  Text(
                    'Thay đổi (${item.diffEntries.length} thông số):',
                    style: AppTypography.labelMedium(color: textPrimary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: item.diffEntries.map((diff) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.getSurface(context),
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusSm,
                          ),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          '${fieldLabelBuilder(diff.path)}: ${fieldValueFormatter(diff.path, diff.oldValue)} → ${fieldValueFormatter(diff.path, diff.newValue)}',
                          style: AppTypography.bodySmall(
                            color: textPrimary,
                          ).copyWith(fontSize: 11.5),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                LayoutBuilder(
                  builder: (context, constraints) {
                    final beforeRows = rowsBuilder(item.oldConfigSnapshot);
                    final afterRows = rowsBuilder(item.newConfigSnapshot);
                    final beforeMap = {
                      for (final r in beforeRows) r.label: r.value,
                    };
                    final afterMap = {
                      for (final r in afterRows) r.label: r.value,
                    };

                    final beforeCard = _SnapshotCompareCard(
                      title: 'Trước thay đổi',
                      icon: Icons.history_toggle_off_rounded,
                      iconColor: textMuted,
                      titleColor: textSecondary,
                      rows: beforeRows,
                      counterpartMap: afterMap,
                      isAfterCard: false,
                      emptyMessage: 'Chưa có dữ liệu cấu hình trước đó.',
                    );
                    final afterCard = _SnapshotCompareCard(
                      title: 'Sau thay đổi',
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: AppColors.success,
                      titleColor: AppColors.getSuccessText(context),
                      rows: afterRows,
                      counterpartMap: beforeMap,
                      isAfterCard: true,
                      emptyMessage: 'Không có dữ liệu cấu hình sau thay đổi.',
                    );
                    if (constraints.maxWidth >= 700) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: beforeCard),
                          const SizedBox(width: 14),
                          Expanded(child: afterCard),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        beforeCard,
                        const SizedBox(height: 10),
                        afterCard,
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SnapshotCompareCard extends StatelessWidget {
  const _SnapshotCompareCard({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.titleColor,
    required this.rows,
    required this.counterpartMap,
    required this.isAfterCard,
    required this.emptyMessage,
  });

  final String title;
  final IconData icon;
  final Color iconColor;
  final Color titleColor;
  final List<({String label, String value})> rows;
  final Map<String, String> counterpartMap;
  final bool isAfterCard;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final borderColor = AppColors.getBorder(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: iconColor),
              const SizedBox(width: 6),
              Text(
                title,
                style: AppTypography.labelMedium(
                  color: titleColor,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            Text(
              emptyMessage,
              style: AppTypography.bodySmall(color: textSecondary),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < rows.length; i++) ...[
                  Builder(
                    builder: (context) {
                      final row = rows[i];
                      final hasCounterpart = counterpartMap.isNotEmpty;
                      final isChanged = hasCounterpart &&
                          counterpartMap[row.label] != row.value;
                      final rowBg = isChanged
                          ? (isAfterCard
                                ? AppColors.getSuccessBg(context)
                                : (isDark
                                      ? AppColors.darkSurfaceHover
                                      : AppColors.slate100))
                          : Colors.transparent;
                      final rowBorder = isChanged
                          ? (isAfterCard
                                ? AppColors.getSuccessBorder(context)
                                : borderColor)
                          : Colors.transparent;

                      return Container(
                        margin: EdgeInsets.only(
                          bottom: i == rows.length - 1 ? 0 : 6,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: isChanged ? 10 : 4,
                          vertical: isChanged ? 6 : 4,
                        ),
                        decoration: BoxDecoration(
                          color: rowBg,
                          borderRadius: BorderRadius.circular(6),
                          border: isChanged
                              ? Border.all(color: rowBorder)
                              : null,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                row.label,
                                style: AppTypography.bodySmall(
                                  color: textSecondary,
                                ).copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 6,
                              child: Text(
                                row.value,
                                textAlign: TextAlign.right,
                                style: AppTypography.bodySmall(
                                  color: isChanged && isAfterCard
                                      ? AppColors.getSuccessText(context)
                                      : textPrimary,
                                ).copyWith(
                                  fontSize: 12,
                                  fontWeight: isChanged
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}
