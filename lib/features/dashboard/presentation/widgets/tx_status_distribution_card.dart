import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/financial_text.dart';
import '../../../transaction/models/transaction_model.dart';
import '../../models/dashboard_model.dart';

/// Tính chiều rộng từng đoạn thanh xếp chồng theo đúng thứ tự [counts],
/// bảo đảm mọi trạng thái có `count > 0` nhận tối thiểu `minSegmentWidth` px
/// (không bị làm tròn về 0 px) và tổng bề rộng khớp `totalWidth`.
List<double> computeStatusBarSegmentWidths(
  double totalWidth,
  List<int> counts, {
  double minSegmentWidth = 4.0,
}) {
  if (totalWidth <= 0 || counts.isEmpty) {
    return List<double>.filled(counts.length, 0.0);
  }
  final activeIndices = <int>[
    for (int i = 0; i < counts.length; i++)
      if (counts[i] > 0) i,
  ];
  if (activeIndices.isEmpty) {
    return List<double>.filled(counts.length, 0.0);
  }
  if (activeIndices.length == 1) {
    final result = List<double>.filled(counts.length, 0.0);
    result[activeIndices.first] = totalWidth;
    return result;
  }

  final effectiveMin = math.min(
    minSegmentWidth,
    totalWidth / activeIndices.length,
  );
  final pinned = <int>{};
  final widths = List<double>.filled(counts.length, 0.0);

  while (true) {
    final pinnedWidth = pinned.length * effectiveMin;
    final remainingWidth = math.max(0.0, totalWidth - pinnedWidth);
    final unpinned = activeIndices.where((i) => !pinned.contains(i)).toList();
    if (unpinned.isEmpty) {
      for (final i in pinned) {
        widths[i] = effectiveMin;
      }
      break;
    }

    final unpinnedTotal = unpinned.fold<int>(0, (sum, i) => sum + counts[i]);
    bool newlyPinned = false;
    for (final i in unpinned) {
      final proportional =
          unpinnedTotal > 0 ? remainingWidth * (counts[i] / unpinnedTotal) : 0.0;
      if (proportional < effectiveMin) {
        pinned.add(i);
        widths[i] = effectiveMin;
        newlyPinned = true;
      } else {
        widths[i] = proportional;
      }
    }

    if (!newlyPinned) {
      for (final i in pinned) {
        widths[i] = effectiveMin;
      }
      break;
    }
  }

  final sumWidths = widths.fold<double>(0.0, (a, b) => a + b);
  final diff = totalWidth - sumWidths;
  if (diff.abs() > 1e-6) {
    int widestIdx = activeIndices.first;
    for (final i in activeIndices) {
      if (widths[i] > widths[widestIdx]) {
        widestIdx = i;
      }
    }
    widths[widestIdx] = math.max(0.0, widths[widestIdx] + diff);
  }

  return widths;
}

class TxStatusDistributionCard extends StatelessWidget {
  final List<TransactionModel>? transactions;
  final List<StatusDistributionData>? distributions;

  const TxStatusDistributionCard({
    super.key,
    this.transactions,
    this.distributions,
  });

  static String _formatCount(int value) =>
      FinancialText.formatVnd(value).replaceAll(' ₫', '');

  @override
  Widget build(BuildContext context) {
    final rows = distributions ??
        DashboardMetrics.computeStatusDistribution(
          transactions ?? const <TransactionModel>[],
        );

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 390),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.getSurface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.getBorder(context), width: 1),
          boxShadow: Theme.of(context).brightness == Brightness.dark
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x060F172A),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Row + Legend (tự xếp dọc ở khung hẹp để tránh overflow)
            LayoutBuilder(
              builder: (context, constraints) {
                final titleBlock = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trạng thái giao dịch theo loại',
                      style: AppTypography.titleSmall(
                        color: AppColors.getTextPrimary(context),
                      ).copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Số lượng chính xác và tỷ lệ Thành công, Đang xử lý, Thất bại',
                      style: AppTypography.bodySmall(
                        color: AppColors.getTextSecondary(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                );

                final legendBlock = Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    _buildLegendDot(
                      context,
                      const Color(0xFF10B981),
                      'Thành công',
                    ),
                    _buildLegendDot(
                      context,
                      const Color(0xFFF59E0B),
                      'Đang xử lý',
                    ),
                    _buildLegendDot(
                      context,
                      const Color(0xFFEF4444),
                      'Thất bại',
                    ),
                  ],
                );

                if (constraints.maxWidth < 460) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      titleBlock,
                      const SizedBox(height: 8),
                      legendBlock,
                    ],
                  );
                }

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: titleBlock),
                    const SizedBox(width: 8),
                    legendBlock,
                  ],
                );
              },
            ),

            const SizedBox(height: 10),
            Divider(color: AppColors.getBorder(context), height: 1),
            const SizedBox(height: 10),

            // 5 Horizontal Stacked Bar Rows with Exact Counts
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < rows.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildStatusRow(context, rows[i]),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow(BuildContext context, StatusDistributionData data) {
    final sRate = data.successRate;
    final rates = data.formattedStatusRates;
    final sPct = rates[0];
    final pPct = rates[1];
    final fPct = rates[2];
    final isDark = AppColors.isDark(context);

    final totalText = _formatCount(data.totalCount);
    final successText = _formatCount(data.successCount);
    final pendingText = _formatCount(data.pendingCount);
    final failedText = _formatCount(data.failedCount);

    final typeKey = data.effectiveTypeKey;
    final tooltipMessage =
        'Thành công: $successText ($sPct)\n'
        'Đang xử lý: $pendingText ($pPct)\n'
        'Thất bại: $failedText ($fPct)';

    final Color rateColor = data.totalCount == 0
        ? AppColors.getTextSecondary(context)
        : sRate >= 80
            ? (isDark ? const Color(0xFF34D399) : const Color(0xFF059669))
            : (isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Line 1: Title + Total Count + Exact Adaptive Success Rate
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: data.title,
                  style: AppTypography.labelMedium(
                    color: AppColors.getTextPrimary(context),
                  ).copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  children: [
                    const TextSpan(text: ' '),
                    TextSpan(
                      text: '($totalText GD)',
                      style: AppTypography.monoCode(
                        color: AppColors.getTextSecondary(context),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$sPct Thành công',
              style: AppTypography.monoCode(
                color: rateColor,
                fontSize: 12,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 4),

        // Line 2: Unified Tooltip + Stacked Bar (Guaranteed min 4px for any count > 0)
        Tooltip(
          key: ValueKey('status-bar-tooltip-$typeKey'),
          message: tooltipMessage,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 9,
              width: double.infinity,
              color: isDark ? AppColors.darkSurfaceHover : const Color(0xFFF1F5F9),
              child: data.totalCount == 0
                  ? Container(
                      color: isDark
                          ? AppColors.darkBorder
                          : const Color(0xFFE2E8F0),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final widths = computeStatusBarSegmentWidths(
                          constraints.maxWidth,
                          [data.successCount, data.pendingCount, data.failedCount],
                        );
                        return Row(
                          children: [
                            if (widths[0] > 0)
                              SizedBox(
                                key: ValueKey('status-bar-$typeKey-success'),
                                width: widths[0],
                                height: 9,
                                child: const ColoredBox(color: Color(0xFF10B981)),
                              ),
                            if (widths[1] > 0)
                              SizedBox(
                                key: ValueKey('status-bar-$typeKey-pending'),
                                width: widths[1],
                                height: 9,
                                child: const ColoredBox(color: Color(0xFFF59E0B)),
                              ),
                            if (widths[2] > 0)
                              SizedBox(
                                key: ValueKey('status-bar-$typeKey-failed'),
                                width: widths[2],
                                height: 9,
                                child: const ColoredBox(color: Color(0xFFEF4444)),
                              ),
                          ],
                        );
                      },
                    ),
            ),
          ),
        ),
        const SizedBox(height: 4),

        // Line 3: Exact Integer Counts for All 3 Statuses
        Wrap(
          spacing: 12,
          runSpacing: 2,
          children: [
            _buildCountBadge(
              context,
              dotColor: const Color(0xFF10B981),
              label: 'Thành công: $successText',
              textColor: AppColors.getTextSecondary(context),
              highlight: false,
            ),
            _buildCountBadge(
              context,
              dotColor: const Color(0xFFF59E0B),
              label: 'Đang xử lý: $pendingText',
              textColor: data.pendingCount > 0
                  ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309))
                  : AppColors.getTextMuted(context),
              highlight: data.pendingCount > 0,
            ),
            _buildCountBadge(
              context,
              dotColor: const Color(0xFFEF4444),
              label: 'Thất bại: $failedText',
              textColor: data.failedCount > 0
                  ? (isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626))
                  : AppColors.getTextMuted(context),
              highlight: data.failedCount > 0,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCountBadge(
    BuildContext context, {
    required Color dotColor,
    required String label,
    required Color textColor,
    required bool highlight,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTypography.monoCode(
            color: textColor,
            fontSize: 10.5,
          ).copyWith(
            fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildLegendDot(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTypography.labelSmall(
            color: AppColors.getTextSecondary(context),
          ).copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
