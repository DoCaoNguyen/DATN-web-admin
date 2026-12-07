import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/widgets/financial_text.dart';
import '../../../transaction/models/transaction_model.dart';
import '../../models/dashboard_model.dart';

class TxStatsChart extends StatefulWidget {
  final List<TransactionModel>? transactions;
  final List<ChartPointData>? points;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isQuarterMode;
  final ValueChanged<ChartPointData>? onQuarterSelected;
  final String? quarterReturnLabel;
  final VoidCallback? onReturnToQuarterly;

  const TxStatsChart({
    super.key,
    this.transactions,
    this.points,
    this.startDate,
    this.endDate,
    this.isQuarterMode = false,
    this.onQuarterSelected,
    this.quarterReturnLabel,
    this.onReturnToQuarterly,
  });

  @override
  State<TxStatsChart> createState() => _TxStatsChartState();
}

class _TxStatsChartState extends State<TxStatsChart> {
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

  bool _isPointClickable(ChartPointData point) =>
      widget.isQuarterMode &&
      widget.onQuarterSelected != null &&
      point.startDate != null &&
      point.endDate != null;

  List<ChartPointData> get _currentData {
    if (widget.points != null) {
      return widget.points!;
    }
    final txs = widget.transactions ?? const <TransactionModel>[];
    return DashboardMetrics.computeStatsChartPoints(txs, ChartPeriod.month);
  }

  String get _formattedRangeLabel {
    final defaultRange = currentMonthRangeInVietnam();
    final start = widget.startDate ?? defaultRange.start;
    final end = widget.endDate ?? defaultRange.end;
    return '${formatDateOnly(start)} – ${formatDateOnly(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final data = _currentData;
    num maxVal = 0;
    for (final p in data) {
      if (p.topupAmount > maxVal) maxVal = p.topupAmount;
      if (p.withdrawAmount > maxVal) maxVal = p.withdrawAmount;
      if (p.qrPaymentAmount > maxVal) maxVal = p.qrPaymentAmount;
    }
    final bool isEmptyData = maxVal == 0;
    if (maxVal == 0) maxVal = 1;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorder(context), width: 1),
        boxShadow: Theme.of(context).brightness == Brightness.dark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x080F172A),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header Row (responsive để chứa nút quay lại + khoảng thời gian không tràn ở 1024px)
          LayoutBuilder(
            builder: (context, headerConstraints) {
              final isDark = AppColors.isDark(context);
              final titleBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Thống kê dòng tiền & giao dịch',
                    style: AppTypography.titleSmall(
                      color: AppColors.getTextPrimary(context),
                    ).copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Phân bổ 3 luồng: Nạp tiền, Rút tiền, Thanh toán QR & Dòng tiền ròng',
                    style: AppTypography.bodySmall(
                      color: AppColors.getTextSecondary(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              );

              final rightMetaBlock = Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.end,
                children: [
                  if (widget.quarterReturnLabel != null &&
                      widget.onReturnToQuarterly != null)
                    OutlinedButton.icon(
                      key: const ValueKey('btn-dashboard-return-quarterly'),
                      onPressed: widget.onReturnToQuarterly,
                      icon: const Icon(Icons.arrow_back_rounded, size: 15),
                      label: Text(
                        widget.quarterReturnLabel!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isDark
                            ? const Color(0xFF93C5FD)
                            : const Color(0xFF0052CC),
                        backgroundColor: isDark
                            ? const Color(0xFF1E3A8A).withValues(alpha: 0.28)
                            : const Color(0xFFEFF6FF),
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF1D4ED8)
                              : const Color(0xFFBFDBFE),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: const Size(0, 30),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  Text.rich(
                    key: const ValueKey('tx-stats-selected-range'),
                    TextSpan(
                      text: 'Khoảng thời gian đã chọn: ',
                      style: AppTypography.bodySmall(
                        color: AppColors.getTextSecondary(context),
                      ),
                      children: [
                        TextSpan(
                          text: _formattedRangeLabel,
                          style: AppTypography.monoCode(
                            color: isDark
                                ? const Color(0xFF60A5FA)
                                : const Color(0xFF0052CC),
                            fontSize: 12,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final hasReturnBtn = widget.quarterReturnLabel != null &&
                  widget.onReturnToQuarterly != null;
              if (headerConstraints.maxWidth >= (hasReturnBtn ? 1160 : 900)) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: titleBlock),
                    const SizedBox(width: 16),
                    Flexible(child: rightMetaBlock),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleBlock,
                  const SizedBox(height: 10),
                  rightMetaBlock,
                ],
              );
            },
          ),

          const SizedBox(height: 16),

          // 2. Legend Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.getBackground(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.getBorder(context)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 20,
                    runSpacing: 8,
                    children: [
                      _buildLegendItem(
                        color: const Color(0xFF10B981),
                        label: 'Nạp tiền',
                        isLine: false,
                      ),
                      _buildLegendItem(
                        color: const Color(0xFFF59E0B),
                        label: 'Rút tiền',
                        isLine: false,
                      ),
                      _buildLegendItem(
                        color: const Color(0xFF6366F1),
                        label: 'Thanh toán QR',
                        isLine: false,
                      ),
                      _buildLegendItem(
                        color: const Color(0xFF2563EB),
                        label: 'Dòng tiền ròng',
                        isLine: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Đơn vị: VNĐ',
                  style: AppTypography.labelSmall(
                    color: AppColors.getTextMuted(context),
                  ).copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 3. Chart Area with Stacked Bars + Net Flow Spline Overlay
          SizedBox(
            height: 280,
            child: isEmptyData
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.bar_chart_rounded,
                          size: 48,
                          color: AppColors.getTextMuted(context).withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Chưa có dữ liệu giao dịch trong kỳ',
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

                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Background Grid Guidelines
                          Positioned.fill(
                            bottom: 24,
                            child: IgnorePointer(
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: List.generate(5, (i) {
                                  return Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          height: 1,
                                          color: i == 4
                                              ? AppColors.getBorderStrong(
                                                  context,
                                                )
                                              : (isDark
                                                    ? AppColors.darkBorder
                                                    : const Color(0xFFF1F5F9)),
                                        ),
                                      ),
                                    ],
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

                          // Grouped Vertical Bars
                          Positioned.fill(
                            bottom: 24,
                            child: IgnorePointer(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: List.generate(data.length, (idx) {
                                  final point = data[idx];
                                  final bool isHovered =
                                      activeHoveredIndex == idx;
                                  final double barWidth =
                                      data.length > 16 ? 4.5 : 9.0;
                                  final double barGap =
                                      data.length > 16 ? 1.5 : 3.0;

                                  return Expanded(
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        _buildBar(
                                          value: point.topupAmount,
                                          maxValue: maxVal,
                                          color: const Color(0xFF10B981),
                                          isHovered: isHovered,
                                          width: barWidth,
                                        ),
                                        SizedBox(width: barGap),
                                        _buildBar(
                                          value: point.withdrawAmount,
                                          maxValue: maxVal,
                                          color: const Color(0xFFF59E0B),
                                          isHovered: isHovered,
                                          width: barWidth,
                                        ),
                                        SizedBox(width: barGap),
                                        _buildBar(
                                          value: point.qrPaymentAmount,
                                          maxValue: maxVal,
                                          color: const Color(0xFF6366F1),
                                          isHovered: isHovered,
                                          width: barWidth,
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),

                          // Net Flow Spline Overlay (Line + Dots)
                          Positioned.fill(
                            bottom: 24,
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _NetFlowSplinePainter(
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
                                    compactQuarter: widget.isQuarterMode &&
                                        data.length > 12,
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
                                                        ? const Color(
                                                            0xFF60A5FA,
                                                          )
                                                        : const Color(
                                                            0xFF1E40AF,
                                                          ))
                                                  : AppColors.getTextSecondary(
                                                      context,
                                                    ),
                                            ).copyWith(
                                              fontWeight:
                                                  isHovered || point.isCurrent
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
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

                          // Full-Area Interactive Hover & Tap Layer (covers 100% of chart width & height)
                          Positioned.fill(
                            child: MouseRegion(
                              key: const ValueKey('tx-stats-chart-hover-layer'),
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

                          // Floating Hover Detail Tooltip (non-blocking, auto-flipped left/right)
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
    required ChartPointData point,
    required int index,
    required double stepWidth,
    required double chartWidth,
  }) {
    const double tooltipWidth = 276.0;
    final double effectiveWidth =
        chartWidth > 16 ? tooltipWidth.clamp(0.0, chartWidth - 8).toDouble() : tooltipWidth;
    final double colCenterX = stepWidth * index + stepWidth / 2;
    final bool placeRight = colCenterX + 14 + effectiveWidth <= chartWidth;
    final double rawLeft =
        placeRight ? colCenterX + 14 : colCenterX - 14 - effectiveWidth;
    final double maxLeft = (chartWidth - effectiveWidth - 4).clamp(
      4.0,
      double.infinity,
    );
    final double clampedLeft = rawLeft.clamp(4.0, maxLeft);

    return Positioned(
      top: 6,
      left: clampedLeft,
      width: effectiveWidth,
      child: IgnorePointer(
        child: Container(
          key: const ValueKey('tx-stats-chart-tooltip'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
              if (formatDashboardBucketDateSpan(
                    point.startDate,
                    point.endDate,
                  ) !=
                  null) ...[
                const SizedBox(height: 2),
                Text(
                  formatDashboardBucketDateSpan(
                    point.startDate,
                    point.endDate,
                  )!,
                  style: AppTypography.monoCode(
                    color: const Color(0xFF94A3B8),
                    fontSize: 10.5,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              _buildTooltipMetricRow(
                dotColor: const Color(0xFF10B981),
                label: 'Nạp tiền',
                amount: point.topupAmount,
              ),
              const SizedBox(height: 4),
              _buildTooltipMetricRow(
                dotColor: const Color(0xFFF59E0B),
                label: 'Rút tiền',
                amount: point.withdrawAmount,
              ),
              const SizedBox(height: 4),
              _buildTooltipMetricRow(
                dotColor: const Color(0xFF6366F1),
                label: 'Thanh toán QR',
                amount: point.qrPaymentAmount,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Divider(height: 1, color: Color(0xFF334155)),
              ),
              _buildTooltipMetricRow(
                dotColor: const Color(0xFF60A5FA),
                label: 'Dòng tiền ròng',
                amount: point.netAmount,
                showSign: true,
                valueColor: point.netAmount >= 0
                    ? const Color(0xFF34D399)
                    : const Color(0xFFF87171),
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

  Widget _buildTooltipMetricRow({
    required Color dotColor,
    required String label,
    required num amount,
    bool showSign = false,
    Color valueColor = Colors.white,
  }) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodySmall(
              color: const Color(0xFFCBD5E1),
            ).copyWith(fontSize: 11.5),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          FinancialText.formatVnd(amount, showSign: showSign),
          textAlign: TextAlign.right,
          style: AppTypography.monoCode(
            color: valueColor,
            fontSize: 11.5,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _buildBar({
    required num value,
    required num maxValue,
    required Color color,
    required bool isHovered,
    double width = 9.0,
  }) {
    final double heightFraction = (value / maxValue).clamp(0.01, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxHeight = constraints.maxHeight;
        final double barHeight = (maxHeight * heightFraction).clamp(4.0, maxHeight);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: width,
          height: barHeight,
          decoration: BoxDecoration(
            color: isHovered ? color : color.withValues(alpha: 0.85),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
          ),
        );
      },
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    required bool isLine,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isLine)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 14, height: 2.5, color: color),
              Container(
                width: 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
              ),
              Container(width: 8, height: 2.5, color: color),
            ],
          )
        else
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.bodySmall(
            color: AppColors.isDark(context)
                ? AppColors.darkTextPrimary
                : const Color(0xFF334155),
          ).copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _NetFlowSplinePainter extends CustomPainter {
  final List<ChartPointData> data;
  final num maxValue;
  final int? hoveredIndex;

  _NetFlowSplinePainter({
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
      // Net flow normalized between 0 and size.height
      final netFraction = (data[i].netAmount.abs() / maxValue).clamp(0.0, 1.0);
      final y = size.height - (size.height * netFraction * 0.85 + 10);
      points.add(Offset(x, y));
    }

    if (points.length >= 2) {
      // Draw spline curve
      final path = Path();
      path.moveTo(points.first.dx, points.first.dy);

      for (int i = 1; i < points.length; i++) {
        final p0 = points[i - 1];
        final p1 = points[i];
        final midX = (p0.dx + p1.dx) / 2;
        path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      // Draw light gradient area fill under line
      final areaPath = Path.from(path)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();

      final areaPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, points.first.dy),
          Offset(0, size.height),
          [const Color(0x302563EB), const Color(0x022563EB)],
        )
        ..style = PaintingStyle.fill;
      canvas.drawPath(areaPath, areaPaint);

      // Draw the main spline line
      final linePaint = Paint()
        ..color = const Color(0xFF2563EB)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(path, linePaint);
    }

    // Draw dots at each point
    final dotBgPaint = Paint()..color = Colors.white;
    final dotBorderPaint = Paint()
      ..color = const Color(0xFF2563EB)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final isHovered = hoveredIndex == i;
      final isCurrent = data[i].isCurrent;

      if (isHovered || isCurrent) {
        // Highlighted dot
        final highlightPaint = Paint()..color = const Color(0xFF2563EB);
        canvas.drawCircle(p, 6.0, highlightPaint);
        canvas.drawCircle(p, 6.0, dotBgPaint..color = Colors.white);
        canvas.drawCircle(p, 4.0, highlightPaint);
      } else {
        canvas.drawCircle(p, 4.0, dotBgPaint..color = Colors.white);
        canvas.drawCircle(p, 4.0, dotBorderPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NetFlowSplinePainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.hoveredIndex != hoveredIndex;
  }
}
