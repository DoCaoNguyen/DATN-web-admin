// report_chart_card.dart: Khung thẻ biểu đồ chuẩn hóa, bố cục chia cột phản hồi (68/32, 50/50), nút chuyển chế độ và bộ bố cục nhãn trục X chống chồng lấn.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_shimmer_loading.dart';

class ReportChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? headerTrailing;
  final Widget child;
  final bool isLoading;
  final String? errorMessage;
  final bool hasData;
  final double shimmerHeight;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyMessage;
  final String errorTitle;
  final double? minHeight;

  const ReportChartCard({
    super.key,
    required this.title,
    this.subtitle,
    this.headerTrailing,
    required this.child,
    this.isLoading = false,
    this.errorMessage,
    this.hasData = true,
    this.shimmerHeight = 300,
    this.emptyIcon = Icons.bar_chart_rounded,
    this.emptyTitle = 'Chưa có dữ liệu biểu đồ',
    this.emptyMessage =
        'Không phát sinh số liệu trong khoảng thời gian hoặc bộ lọc đã chọn.',
    this.errorTitle = 'Không thể tải dữ liệu biểu đồ',
    this.minHeight,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final borderColor = AppColors.getBorder(context);
    final surfaceColor = AppColors.getSurface(context);

    Widget body;
    if (isLoading) {
      body = AppShimmerLoading(
        child: Container(
          height: shimmerHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurfaceHover : AppColors.slate100,
            borderRadius: AppDimensions.borderRadiusMd,
          ),
        ),
      );
    } else if (errorMessage != null && !hasData) {
      body = SizedBox(
        height: 210,
        child: AppEmptyState(
          icon: Icons.cloud_off_rounded,
          title: errorTitle,
          message: errorMessage,
          actionLabel: null,
        ),
      );
    } else if (!hasData) {
      body = SizedBox(
        height: 210,
        child: AppEmptyState(
          icon: emptyIcon,
          title: emptyTitle,
          message: emptyMessage,
          actionLabel: null,
        ),
      );
    } else {
      body = child;
    }

    return Container(
      width: double.infinity,
      constraints: minHeight != null ? BoxConstraints(minHeight: minHeight!) : null,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0A0F172A),
                  blurRadius: 12,
                  offset: Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.titleSmall(
                        color: AppColors.getTextPrimary(context),
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: AppTypography.bodySmall(
                          color: AppColors.getTextSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (headerTrailing != null) ...[
                const SizedBox(width: 12),
                headerTrailing!,
              ],
            ],
          ),
          const SizedBox(height: 14),
          body,
        ],
      ),
    );
  }
}

class ReportChartSplitRow extends StatelessWidget {
  final Widget left;
  final Widget right;
  final int leftFlex;
  final int rightFlex;
  final double breakpoint;
  final double gap;

  const ReportChartSplitRow({
    super.key,
    required this.left,
    required this.right,
    this.leftFlex = 68,
    this.rightFlex = 32,
    this.breakpoint = 1024,
    this.gap = AppDimensions.spaceMd,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: leftFlex, child: left),
              SizedBox(width: gap),
              Expanded(flex: rightFlex, child: right),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            left,
            SizedBox(height: gap),
            right,
          ],
        );
      },
    );
  }
}

class ReportToggleOption<T> {
  final T value;
  final String label;

  const ReportToggleOption({
    required this.value,
    required this.label,
  });
}

class ReportSegmentedToggle<T> extends StatelessWidget {
  final T value;
  final List<ReportToggleOption<T>> options;
  final ValueChanged<T> onChanged;

  const ReportSegmentedToggle({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final bg = AppColors.getSurfaceMuted(context);
    final activeBg = AppColors.getSurface(context);
    final border = AppColors.getBorder(context);
    final textSecondary = AppColors.getTextSecondary(context);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((opt) {
          final active = opt.value == value;
          return MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () {
                if (!active) onChanged(opt.value);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: active ? activeBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: active
                        ? (isDark
                            ? AppColors.primary.withValues(alpha: 0.45)
                            : border)
                        : Colors.transparent,
                  ),
                  boxShadow: active && !isDark
                      ? const [
                          BoxShadow(
                            color: Color(0x0F0F172A),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  opt.label,
                  style: AppTypography.labelSmall(
                    color: active ? AppColors.primary : textSecondary,
                  ).copyWith(
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Vị trí đã bố cục của một nhãn trục X bảo đảm không bao giờ chồng lấn nhau.
class ReportPlacedXAxisLabel {
  final int index;
  final double left;
  final double right;
  final bool isHovered;

  const ReportPlacedXAxisLabel({
    required this.index,
    required this.left,
    required this.right,
    required this.isHovered,
  });
}

/// Tính danh sách các nhãn trục X được phép hiển thị sao cho mọi cặp nhãn liền kề
/// đều cách nhau tối thiểu [minGap] px, ưu tiên hiển thị mốc đầu, mốc cuối và mốc đang hover.
List<ReportPlacedXAxisLabel> computeNonOverlappingXAxisLabels({
  required int count,
  required double plotLeft,
  required double plotWidth,
  required double Function(int index, bool isHovered) measureWidth,
  int? hoveredIndex,
  double minGap = 12.0,
}) {
  if (count <= 0 || plotWidth <= 0) return const [];

  final slotWidth = plotWidth / count;
  final plotRight = plotLeft + plotWidth;

  ReportPlacedXAxisLabel buildPlacement(int index, bool isHovered) {
    final width = measureWidth(index, isHovered).clamp(0.0, plotWidth);
    final rawLeft = plotLeft + (index + 0.5) * slotWidth - width / 2;
    final maxLeft = math.max(plotLeft, plotRight - width);
    final clampedLeft = rawLeft.clamp(plotLeft, maxLeft);
    return ReportPlacedXAxisLabel(
      index: index,
      left: clampedLeft,
      right: clampedLeft + width,
      isHovered: isHovered,
    );
  }

  bool overlaps(ReportPlacedXAxisLabel a, ReportPlacedXAxisLabel b) {
    return !(a.right + minGap <= b.left || b.right + minGap <= a.left);
  }

  if (count == 1) {
    final isHovered = hoveredIndex == 0;
    return [buildPlacement(0, isHovered)];
  }

  // Đo bề rộng đại diện thực tế của nhãn để tính bước nhảy (step) cân đối
  final sampleIndices = <int>{0, count ~/ 2, count - 1};
  double sampleWidth = 0;
  for (final idx in sampleIndices) {
    final w = measureWidth(idx, false);
    if (w > sampleWidth) sampleWidth = w;
  }

  final minPitch = math.max(64.0, sampleWidth + minGap + 14.0);
  final maxLabels = math.max(2, (plotWidth / minPitch).floor());
  final step = count <= maxLabels
      ? 1
      : math.max(1, ((count - 1) / math.max(1, maxLabels - 1)).ceil());

  final placed = <ReportPlacedXAxisLabel>[];
  ReportPlacedXAxisLabel? hoverPlacement;

  if (hoveredIndex != null && hoveredIndex >= 0 && hoveredIndex < count) {
    hoverPlacement = buildPlacement(hoveredIndex, true);
    placed.add(hoverPlacement);
  }

  bool canPlace(ReportPlacedXAxisLabel candidate) {
    for (final existing in placed) {
      if (existing.index == candidate.index || overlaps(existing, candidate)) {
        return false;
      }
    }
    return true;
  }

  // Neo mốc đầu (0) và mốc cuối (count - 1) trước để không bao giờ bị đè ở mép phải (vd: 29/11 vs 30/11)
  final firstPlacement = buildPlacement(0, false);
  if (canPlace(firstPlacement)) {
    placed.add(firstPlacement);
  }

  final lastPlacement = buildPlacement(count - 1, false);
  if (canPlace(lastPlacement)) {
    placed.add(lastPlacement);
  }

  // Rải các mốc ở giữa theo bước nhảy đều, tự động bỏ qua mốc quá sát mốc cuối hoặc mốc đang hover
  for (int i = step; i < count - 1; i += step) {
    final candidate = buildPlacement(i, false);
    if (canPlace(candidate)) {
      placed.add(candidate);
    }
  }

  placed.sort((a, b) => a.index.compareTo(b.index));
  return placed;
}

/// Vẽ nhãn trục X gọn gàng, chống chồng lấn tuyệt đối cho các biểu đồ CustomPaint.
void paintNonOverlappingXAxisLabels(
  Canvas canvas, {
  required List<String> labels,
  required double plotLeft,
  required double plotWidth,
  required double labelTopY,
  required Color axisTextColor,
  int? hoveredIndex,
  double minGap = 12.0,
}) {
  final n = labels.length;
  if (n == 0 || plotWidth <= 0) return;

  final maxLabelWidth = math.min(plotWidth, 108.0);
  final painters = <String, TextPainter>{};

  TextPainter getPainter(int index, bool isHovered) {
    final cacheKey = '$index:$isHovered';
    return painters.putIfAbsent(cacheKey, () {
      final raw = labels[index];
      final truncated = raw.length > 14 ? '${raw.substring(0, 12)}…' : raw;
      return TextPainter(
        text: TextSpan(
          text: truncated,
          style: TextStyle(
            fontSize: 11,
            color: isHovered ? AppColors.primary : axisTextColor,
            fontWeight: isHovered ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: maxLabelWidth);
    });
  }

  final placements = computeNonOverlappingXAxisLabels(
    count: n,
    plotLeft: plotLeft,
    plotWidth: plotWidth,
    measureWidth: (idx, isHovered) => getPainter(idx, isHovered).width,
    hoveredIndex: hoveredIndex,
    minGap: minGap,
  );

  for (final item in placements) {
    final tp = getPainter(item.index, item.isHovered);
    tp.paint(canvas, Offset(item.left, labelTopY));
  }
}
