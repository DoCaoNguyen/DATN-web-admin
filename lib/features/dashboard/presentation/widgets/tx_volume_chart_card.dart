import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/financial_text.dart';
import '../../../transaction/models/transaction_model.dart';
import '../../models/dashboard_model.dart';

class TxVolumeChartCard extends StatefulWidget {
  final List<TransactionModel>? transactions;
  final List<VolumePointData>? points;
  final int? totalCount;
  final bool isQuarterMode;
  final ValueChanged<VolumePointData>? onQuarterSelected;

  const TxVolumeChartCard({
    super.key,
    this.transactions,
    this.points,
    this.totalCount,
    this.isQuarterMode = false,
    this.onQuarterSelected,
  });

  @override
  State<TxVolumeChartCard> createState() => _TxVolumeChartCardState();
}

class _TxVolumeChartCardState extends State<TxVolumeChartCard> {
  int? _hoveredIndex;

  int? _resolveIndex(double localDx, double totalWidth, int count) {
    if (count <= 0 || totalWidth <= 0) return null;
    final stepWidth = totalWidth / count;
    return (localDx / stepWidth).floor().clamp(0, count - 1);
  }

  void _updateHoveredIndex(double localDx, double totalWidth, int count) {
    final nextIndex = _resolveIndex(localDx, totalWidth, count);
    if (nextIndex != null && _hoveredIndex != nextIndex) {
      setState(() => _hoveredIndex = nextIndex);
    }
  }

  bool _isPointClickable(VolumePointData point) =>
      widget.isQuarterMode &&
      widget.onQuarterSelected != null &&
      point.startDate != null &&
      point.endDate != null;

  List<VolumePointData> get _currentData {
    if (widget.points != null) {
      return widget.points!;
    }
    final txs = widget.transactions ?? const <TransactionModel>[];
    return DashboardMetrics.computeVolumePoints(txs, ChartPeriod.month);
  }

  int get _totalCountInPeriod {
    if (widget.totalCount != null) {
      return widget.totalCount!;
    }
    final data = _currentData;
    int sum = 0;
    for (final p in data) {
      sum += p.count;
    }
    return sum;
  }

  @override
  Widget build(BuildContext context) {
    final data = _currentData;
    int maxVal = 0;
    for (final p in data) {
      if (p.count > maxVal) maxVal = p.count;
    }
    final bool isEmptyData = maxVal == 0;
    if (maxVal == 0) maxVal = 1;

    return Container(
      height: 390,
      padding: const EdgeInsets.all(22),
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
        children: [
          // Header Row
          Text(
            'Số lượng giao dịch theo thời gian',
            style: AppTypography.titleSmall(
              color: AppColors.getTextPrimary(context),
            ).copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 6),

          // Subtitle
          Text.rich(
            TextSpan(
              text: 'Tổng: ',
              style: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ),
              children: [
                TextSpan(
                  text: '${FinancialText.formatVnd(_totalCountInPeriod).replaceAll(' ₫', '')} ',
                  style: AppTypography.monoCode(color: const Color(0xFF1D4ED8), fontSize: 13).copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const TextSpan(
                  text: 'lượt giao dịch (Bao gồm Nạp, Rút, Chuyển tiền, Thanh toán, Hoàn tiền)',
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 12),
          Divider(color: AppColors.getBorder(context), height: 1),
          const SizedBox(height: 16),

          // Spline Area Chart Canvas
          Expanded(
            child: isEmptyData
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.show_chart_rounded,
                          size: 40,
                          color: AppColors.getTextMuted(context).withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Chưa có giao dịch phát sinh trong kỳ',
                          style: AppTypography.bodySmall(
                            color: AppColors.getTextMuted(context),
                          ),
                        ),
                      ],
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final isDark = AppColors.isDark(context);
                      final int? activeHoveredIndex =
                          (_hoveredIndex != null && _hoveredIndex! < data.length)
                              ? _hoveredIndex
                              : null;
                      final double stepWidth = data.isNotEmpty
                          ? constraints.maxWidth / data.length
                          : constraints.maxWidth;
                      final bool useCompactQuarterLabels =
                          widget.isQuarterMode && data.length > 6;

                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Y-Axis Horizontal Guide Lines
                          Positioned.fill(
                            bottom: 24,
                            child: IgnorePointer(
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: List.generate(4, (i) {
                                  return Container(
                                    height: 1,
                                    color: i == 3
                                        ? AppColors.getBorderStrong(context)
                                        : (isDark
                                            ? AppColors.darkBorder
                                            : const Color(0xFFF8FAFC)),
                                  );
                                }),
                              ),
                            ),
                          ),

                          // Subtle Vertical Highlight Band for Hovered Column
                          if (activeHoveredIndex != null)
                            Positioned(
                              left: stepWidth * activeHoveredIndex,
                              width: stepWidth,
                              top: 0,
                              bottom: 24,
                              child: IgnorePointer(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: (isDark
                                            ? const Color(0xFF60A5FA)
                                            : const Color(0xFF2563EB))
                                        .withValues(alpha: isDark ? 0.14 : 0.07),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),

                          // Area & Spline Line Overlay
                          Positioned.fill(
                            bottom: 24,
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _VolumeSplinePainter(
                                  data: data,
                                  maxValue: maxVal,
                                  hoveredIndex: activeHoveredIndex,
                                ),
                              ),
                            ),
                          ),

                          // X-Axis Labels
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: IgnorePointer(
                              child: Row(
                                children: List.generate(data.length, (idx) {
                                  final point = data[idx];
                                  final bool isHovered =
                                      activeHoveredIndex == idx;
                                  final axisLabel = formatDashboardAxisLabel(
                                    timeLabel: point.timeLabel,
                                    bucketKey: point.bucketKey,
                                    compactQuarter: useCompactQuarterLabels,
                                  );
                                  return Expanded(
                                    child: Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 1,
                                          ),
                                          child: Text(
                                            axisLabel,
                                            style: AppTypography.labelSmall(
                                              color: isHovered ||
                                                      point.isCurrent
                                                  ? (isDark
                                                      ? const Color(0xFF60A5FA)
                                                      : const Color(0xFF1E40AF))
                                                  : AppColors.getTextSecondary(
                                                      context,
                                                    ),
                                            ).copyWith(
                                              fontWeight:
                                                  isHovered || point.isCurrent
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),

                          // Full-Area Interactive Hover & Tap Layer
                          Positioned.fill(
                            child: MouseRegion(
                              key: const ValueKey(
                                'tx-volume-chart-hover-layer',
                              ),
                              cursor: (activeHoveredIndex != null &&
                                      _isPointClickable(
                                        data[activeHoveredIndex],
                                      ))
                                  ? SystemMouseCursors.click
                                  : SystemMouseCursors.basic,
                              hitTestBehavior: HitTestBehavior.opaque,
                              onEnter: (event) => _updateHoveredIndex(
                                event.localPosition.dx,
                                constraints.maxWidth,
                                data.length,
                              ),
                              onHover: (event) => _updateHoveredIndex(
                                event.localPosition.dx,
                                constraints.maxWidth,
                                data.length,
                              ),
                              onExit: (_) {
                                if (_hoveredIndex != null) {
                                  setState(() => _hoveredIndex = null);
                                }
                              },
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapDown: (details) => _updateHoveredIndex(
                                  details.localPosition.dx,
                                  constraints.maxWidth,
                                  data.length,
                                ),
                                onTapUp: (details) {
                                  final idx = _resolveIndex(
                                    details.localPosition.dx,
                                    constraints.maxWidth,
                                    data.length,
                                  );
                                  if (idx != null &&
                                      idx < data.length &&
                                      _isPointClickable(data[idx])) {
                                    widget.onQuarterSelected!(data[idx]);
                                  }
                                },
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),

                          // Floating Hover Detail Tooltip (non-blocking, auto-flipped)
                          if (activeHoveredIndex != null)
                            _buildFloatingTooltip(
                              point: data[activeHoveredIndex],
                              index: activeHoveredIndex,
                              stepWidth: stepWidth,
                              chartWidth: constraints.maxWidth,
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingTooltip({
    required VolumePointData point,
    required int index,
    required double stepWidth,
    required double chartWidth,
  }) {
    const double tooltipWidth = 248.0;
    final double effectiveWidth = chartWidth > 16
        ? tooltipWidth.clamp(0.0, chartWidth - 8).toDouble()
        : tooltipWidth;
    final double colCenterX = stepWidth * index + stepWidth / 2;
    final bool placeRight = colCenterX + 12 + effectiveWidth <= chartWidth;
    final double rawLeft =
        placeRight ? colCenterX + 12 : colCenterX - 12 - effectiveWidth;
    final double maxLeft = (chartWidth - effectiveWidth - 4).clamp(
      4.0,
      double.infinity,
    );
    final double clampedLeft = rawLeft.clamp(4.0, maxLeft);
    final formattedCount =
        FinancialText.formatVnd(point.count).replaceAll(' ₫', '');
    final dateSpan =
        formatDashboardBucketDateSpan(point.startDate, point.endDate);

    return Positioned(
      top: 4,
      left: clampedLeft,
      width: effectiveWidth,
      child: IgnorePointer(
        child: Container(
          key: const ValueKey('tx-volume-chart-tooltip'),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xF20F172A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF334155)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Chi tiết ${formatDashboardBucketTooltipTitle(timeLabel: point.timeLabel, bucketKey: point.bucketKey)}',
                style: AppTypography.bodySmall(color: Colors.white).copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (dateSpan != null) ...[
                const SizedBox(height: 2),
                Text(
                  dateSpan,
                  style: AppTypography.monoCode(
                    color: const Color(0xFF94A3B8),
                    fontSize: 10.5,
                  ),
                ),
              ],
              const SizedBox(height: 7),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF60A5FA),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Số giao dịch',
                      style: AppTypography.bodySmall(
                        color: const Color(0xFFCBD5E1),
                      ).copyWith(fontSize: 11.5),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$formattedCount lượt',
                    textAlign: TextAlign.right,
                    style: AppTypography.monoCode(
                      color: Colors.white,
                      fontSize: 11.5,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              if (_isPointClickable(point)) ...[
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Icon(
                      Icons.touch_app_rounded,
                      size: 13,
                      color: Color(0xFF60A5FA),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'Bấm để xem chi tiết 3 tháng',
                        style: AppTypography.labelSmall(
                          color: const Color(0xFF93C5FD),
                        ).copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _VolumeSplinePainter extends CustomPainter {
  final List<VolumePointData> data;
  final int maxValue;
  final int? hoveredIndex;

  _VolumeSplinePainter({
    required this.data,
    required this.maxValue,
    this.hoveredIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty || maxValue == 0) return;

    final points = <Offset>[];
    final stepWidth = size.width / data.length;

    for (int i = 0; i < data.length; i++) {
      final x = stepWidth * i + stepWidth / 2;
      final fraction = (data[i].count / maxValue).clamp(0.0, 1.0);
      final y = size.height - (size.height * fraction * 0.82 + 8);
      points.add(Offset(x, y));
    }

    if (points.length >= 2) {
      final path = Path();
      path.moveTo(points.first.dx, points.first.dy);

      for (int i = 1; i < points.length; i++) {
        final p0 = points[i - 1];
        final p1 = points[i];
        final midX = (p0.dx + p1.dx) / 2;
        path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      // Gradient fill area
      final areaPath = Path.from(path)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();

      final areaPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, points.first.dy),
          Offset(0, size.height),
          [const Color(0x352563EB), const Color(0x022563EB)],
        )
        ..style = PaintingStyle.fill;
      canvas.drawPath(areaPath, areaPaint);

      // Spline Line
      final linePaint = Paint()
        ..color = const Color(0xFF2563EB)
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(path, linePaint);
    }

    // Dots
    final dotBgPaint = Paint()..color = Colors.white;
    final dotBorderPaint = Paint()
      ..color = const Color(0xFF2563EB)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final isHovered = hoveredIndex == i;
      final isCurrent = data[i].isCurrent;

      if (isHovered || isCurrent) {
        final highlightPaint = Paint()..color = const Color(0xFF2563EB);
        canvas.drawCircle(p, 5.5, highlightPaint);
        canvas.drawCircle(p, 5.5, dotBgPaint..color = Colors.white);
        canvas.drawCircle(p, 3.5, highlightPaint);
      } else {
        canvas.drawCircle(p, 3.0, dotBgPaint..color = Colors.white);
        canvas.drawCircle(p, 3.0, dotBorderPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VolumeSplinePainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.hoveredIndex != hoveredIndex;
  }
}
