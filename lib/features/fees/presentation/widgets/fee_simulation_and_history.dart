import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../system_configs/presentation/widgets/system_config_form_helpers.dart';
import 'fee_config_panels.dart';

/// Preview simulation table comparing current vs proposed fees across QR, Transfer, and Withdraw.
class FeeSimulationCard extends StatelessWidget {
  const FeeSimulationCard({super.key, required this.simulation});

  final List<dynamic> simulation;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final borderColor = AppColors.getBorder(context);

    return FeeSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.getSuccessBg(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.calculate_outlined,
                    size: 20,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bảng mô phỏng phí dự kiến',
                        style: AppTypography.titleSmall(
                          color: textPrimary,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'So sánh chi phí khấu trừ hiện tại và mức phí mới trên các mệnh giá hóa đơn mẫu.',
                        style: AppTypography.bodySmall(color: textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.getSuccessBg(context),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.getSuccessBorder(context),
                    ),
                  ),
                  child: Text(
                    '${simulation.length} mốc mẫu',
                    style: AppTypography.labelSmall(
                      color: AppColors.getSuccessText(context),
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Divider(color: borderColor, height: 1),
          LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: DataTable(
                    headingRowHeight: 46,
                    dataRowMinHeight: 48,
                    dataRowMaxHeight: 54,
                    horizontalMargin: 22,
                    columnSpacing: 32,
                    headingRowColor: WidgetStatePropertyAll(
                      isDark ? AppColors.darkBackground : AppColors.slate50,
                    ),
                    headingTextStyle: AppTypography.labelMedium(
                      color: textSecondary,
                    ).copyWith(fontWeight: FontWeight.w700),
                    dividerThickness: 1,
                    columns: const [
                      DataColumn(label: Text('Giá trị hóa đơn')),
                      DataColumn(label: Text('Phí hiện tại')),
                      DataColumn(label: Text('Phí dự kiến')),
                      DataColumn(label: Text('Merchant nhận')),
                      DataColumn(label: Text('Chuyển tiền (Cũ → Mới)')),
                      DataColumn(label: Text('Tổng trừ chuyển')),
                      DataColumn(label: Text('Rút tiền (Cũ → Mới)')),
                      DataColumn(label: Text('Tổng trừ rút')),
                    ],
                    rows: simulation.map((dynamic r) {
                      final qr = r['qr_payment'] is Map
                          ? r['qr_payment'] as Map
                          : const <String, dynamic>{};
                      final transfer = r['transfer_outbound'] is Map
                          ? r['transfer_outbound'] as Map
                          : null;
                      final withdraw = r['withdraw'] is Map
                          ? r['withdraw'] as Map
                          : null;
                      return DataRow(
                        cells: [
                          DataCell(
                            Text(
                              '${r['amount']}đ',
                              style: AppTypography.monoCode(
                                color: textPrimary,
                                fontSize: 13,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          DataCell(
                            Text(
                              '${qr['old_fee'] ?? 0}đ',
                              style: AppTypography.monoCode(
                                color: textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              '${qr['new_fee'] ?? 0}đ',
                              style: AppTypography.monoCode(
                                color: AppColors.getPrimaryText(context),
                                fontSize: 13,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          DataCell(
                            Text(
                              '${qr['new_net'] ?? 0}đ',
                              style: AppTypography.monoCode(
                                color: AppColors.getSuccessText(context),
                                fontSize: 13,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          DataCell(
                            Text(
                              transfer == null
                                  ? '—'
                                  : '${transfer['old_fee'] ?? 0}đ → ${transfer['new_fee'] ?? 0}đ',
                              style: AppTypography.monoCode(
                                color: textPrimary,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              transfer == null
                                  ? '—'
                                  : '${transfer['new_total_debit'] ?? 0}đ',
                              style: AppTypography.monoCode(
                                color: textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              withdraw == null
                                  ? '—'
                                  : '${withdraw['old_fee'] ?? 0}đ → ${withdraw['new_fee'] ?? 0}đ',
                              style: AppTypography.monoCode(
                                color: textPrimary,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              withdraw == null
                                  ? '—'
                                  : '${withdraw['new_total_debit'] ?? 0}đ',
                              style: AppTypography.monoCode(
                                color: textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Audit history table card styled after the reference design (`Lịch sử thay đổi`,
/// `SYSTEM_FEE_CONFIG_UPDATED` badge, `Làm mới` button, 6 columns, `Diff / JSON` toggle).
class FeeHistoryCard extends StatelessWidget {
  const FeeHistoryCard({
    super.key,
    required this.selectedRole,
    required this.historyItems,
    required this.rawHistoryLength,
    required this.totalHistoryItems,
    required this.offset,
    required this.historyError,
    required this.expandedKeys,
    required this.busy,
    required this.onRefresh,
    required this.onToggleRow,
    required this.onPrevPage,
    required this.onNextPage,
    required this.summaryBuilder,
  });

  final String selectedRole;
  final List<dynamic> historyItems;
  final int rawHistoryLength;
  final int totalHistoryItems;
  final int offset;
  final String? historyError;
  final Set<String> expandedKeys;
  final bool busy;
  final VoidCallback onRefresh;
  final ValueChanged<String> onToggleRow;
  final VoidCallback? onPrevPage;
  final VoidCallback? onNextPage;
  final String Function(dynamic values) summaryBuilder;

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

  ({String date, String time}) _historyDateLines(dynamic raw) {
    final dt = tryParseLocalDateTime(raw);
    if (dt == null) {
      return (date: '${raw ?? ''}', time: '');
    }
    final full = formatDateTimeFull(dt);
    final parts = full.split(' ');
    return (
      date: parts.isNotEmpty ? parts.first : formatDateOnly(dt),
      time: parts.length > 1 ? parts[1] : '',
    );
  }

  static String _formatBpsPercent(num? bps) {
    final pct = (bps ?? 0) / 100;
    if (pct == pct.roundToDouble()) {
      return '${pct.round()}%';
    }
    final fixed = pct.toStringAsFixed(2);
    return '${fixed.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')}%';
  }

  static Map<String, dynamic> _extractConfigMap(dynamic values) {
    if (values is! Map) return const <String, dynamic>{};
    final nested = values['config'];
    if (nested is Map) {
      return Map<String, dynamic>.from(nested);
    }
    return Map<String, dynamic>.from(values);
  }

  static List<({String label, String value})> _buildVietnameseRows(
    dynamic values,
  ) {
    final cfg = _extractConfigMap(values);
    if (cfg.isEmpty) return const [];

    final rows = <({String label, String value})>[];
    final rawTiers = cfg['tiers'] is List ? cfg['tiers'] as List : const [];

    if (rawTiers.isNotEmpty) {
      for (int i = 0; i < rawTiers.length; i++) {
        final dynamic tier = rawTiers[i];
        if (tier is! Map) continue;
        final fromAmt = tier['from_amount'] as num? ?? 0;
        final rateBps = tier['rate_bps'] as num? ?? 0;
        rows.add((
          label: 'Biểu phí bậc ${i + 1}',
          value: 'Từ ${formatVndAmount(fromAmt)}: ${_formatBpsPercent(rateBps)}',
        ));
      }
    } else if (cfg.containsKey('rate_bps')) {
      rows.add((
        label: 'Biểu phí phẳng',
        value:
            '${_formatBpsPercent(cfg['rate_bps'] as num?)} (mọi mức giao dịch)',
      ));
    }

    if (cfg.containsKey('min_fee')) {
      rows.add((
        label: 'Phí tối thiểu',
        value: formatVndAmount(cfg['min_fee'] as num? ?? 0),
      ));
    }

    if (cfg.containsKey('max_fee')) {
      rows.add((
        label: 'Phí tối đa',
        value: formatVndAmount(
          cfg['max_fee'] as num?,
          nullLabel: 'Không giới hạn',
        ),
      ));
    }

    if (cfg.containsKey('free_threshold_amount')) {
      final threshold = cfg['free_threshold_amount'] as num? ?? 0;
      rows.add((
        label: 'Ngưỡng miễn phí',
        value: threshold > 0
            ? 'Miễn phí dưới ${formatVndAmount(threshold)}'
            : 'Không áp dụng',
      ));
    }

    if (cfg.containsKey('transfer_fee_bps')) {
      final rateText = _formatBpsPercent(cfg['transfer_fee_bps'] as num?);
      final minText = formatVndAmount(cfg['transfer_min_fee'] as num? ?? 0);
      final maxText = formatVndAmount(
        cfg['transfer_max_fee'] as num?,
        nullLabel: 'không giới hạn',
      );
      rows.add((
        label: 'Phí chuyển tiền',
        value: '$rateText · Tối thiểu $minText · Tối đa $maxText',
      ));
    }

    if (cfg.containsKey('withdraw_fee_bps')) {
      final rateText = _formatBpsPercent(cfg['withdraw_fee_bps'] as num?);
      final quota = cfg['withdraw_free_quota_per_month'] as num? ?? 0;
      final quotaText = quota > 0
          ? 'Miễn phí đến ${formatVndAmount(quota)}/tháng'
          : 'Thu phí toàn bộ';
      rows.add((
        label: 'Phí rút tiền về ngân hàng',
        value: '$rateText · $quotaText',
      ));
    }

    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);
    final borderColor = AppColors.getBorder(context);
    final historyTitle = selectedRole == 'USER'
        ? 'Lịch sử thay đổi cấu hình phí người dùng'
        : 'Lịch sử thay đổi cấu hình phí chiết khấu đối tác';

    return FeeSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
            child: LayoutBuilder(
              builder: (context, headerConstraints) {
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
                            historyTitle,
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
                            'Cập nhật biểu phí mặc định',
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
                  onPressed: busy ? null : onRefresh,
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

                if (headerConstraints.maxWidth >= 640) {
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

          if (historyError != null)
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
                    onPressed: onRefresh,
                    child: Text('$historyError — Thử lại'),
                  ),
                ),
              ),
            ),

          if (historyItems.isEmpty && historyError == null)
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
                      'Các cập nhật biểu phí chung sau khi xác nhận sẽ được lưu lại tại đây để đối soát.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall(color: textSecondary),
                    ),
                  ],
                ),
              ),
            )
          else if (historyItems.isNotEmpty)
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
                        for (int idx = 0; idx < historyItems.length; idx++)
                          _HistoryTableRow(
                            index: idx,
                            item: historyItems[idx],
                            colWidths: colWidths,
                            isLast: idx == historyItems.length - 1,
                            isActiveRow: idx == 0 && offset == 0,
                            isExpanded: expandedKeys.contains(
                              '${historyItems[idx]['id'] ?? idx}',
                            ),
                            versionNumber:
                                (totalHistoryItems > 0
                                    ? totalHistoryItems
                                    : historyItems.length) -
                                offset -
                                idx,
                            dateLines: _historyDateLines(
                              historyItems[idx]['created_at'],
                            ),
                            initialsBuilder: _actorInitials,
                            summaryBuilder: summaryBuilder,
                            rowsBuilder: _buildVietnameseRows,
                            onToggle: () => onToggleRow(
                              '${historyItems[idx]['id'] ?? idx}',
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
                  'Hiển thị ${historyItems.length} phiên bản cấu hình',
                  style: AppTypography.bodySmall(
                    color: textSecondary,
                  ).copyWith(fontSize: 12.5),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Trang trước',
                      onPressed: onPrevPage,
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
                        '${(offset ~/ 50) + 1}',
                        style: AppTypography.monoCode(
                          color: textPrimary,
                          fontSize: 12,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Trang sau',
                      onPressed: (offset + rawHistoryLength) >=
                                  (totalHistoryItems > 0
                                      ? totalHistoryItems
                                      : (offset + rawHistoryLength)) ||
                              rawHistoryLength < 50
                          ? null
                          : onNextPage,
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

class _HistoryTableRow extends StatelessWidget {
  const _HistoryTableRow({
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
    required this.rowsBuilder,
    required this.onToggle,
  });

  final int index;
  final dynamic item;
  final List<double> colWidths;
  final bool isLast;
  final bool isActiveRow;
  final bool isExpanded;
  final int versionNumber;
  final ({String date, String time}) dateLines;
  final String Function(String) initialsBuilder;
  final String Function(dynamic) summaryBuilder;
  final List<({String label, String value})> Function(dynamic) rowsBuilder;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);
    final borderColor = AppColors.getBorder(context);

    final adminMap = item['admin'] is Map ? item['admin'] as Map : null;
    final actorDisplay =
        (adminMap?['full_name']?.toString().trim().isNotEmpty == true)
            ? adminMap!['full_name'].toString()
            : '${item['actor'] ?? 'Admin'}';
    final actorSub =
        adminMap?['email']?.toString().trim().isNotEmpty == true
            ? adminMap!['email'].toString()
            : (item['actor']?.toString() ?? '');
    final reasonText = '${item['reason'] ?? ''}';
    final summaryText = summaryBuilder(item['new_values']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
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
                                if (actorSub.isNotEmpty &&
                                    actorSub != actorDisplay)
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
                            reasonText,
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
                            key: ValueKey('fee-history-diff-$index'),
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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final beforeRows = rowsBuilder(item['old_values']);
                final afterRows = rowsBuilder(item['new_values']);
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
