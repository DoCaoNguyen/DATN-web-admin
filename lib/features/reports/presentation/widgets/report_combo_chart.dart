// report_combo_chart.dart: Biểu đồ kết hợp hiện đại (cột gradient bo tròn + đường xu hướng Bezier mượt + Legend pill phía trên + Crosshair & Tooltip) bằng CustomPaint thuần Flutter.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/percent_formatter.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_shimmer_loading.dart';
import '../../models/report_models.dart';
import 'report_chart_card.dart';

const List<Color> kDefaultReportChartPalette = [
  Color(0xFF2563EB), // Blue 600
  Color(0xFF10B981), // Emerald 500
  Color(0xFFF59E0B), // Amber 500
  Color(0xFF06B6D4), // Cyan 500
  Color(0xFFEC4899), // Pink 500
  Color(0xFFEF4444), // Red 500
];

const Color kLightLineSeriesColor = Color(0xFF7C3AED); // Violet 600
const Color kDarkLineSeriesColor = Color(0xFFA78BFA); // Violet 400

final NumberFormat _viNumberFmt = NumberFormat('#,##0', 'vi_VN');

String _formatViCompact(double value, String unit) {
  if (unit == '%') {
    final pct = value.clamp(0.0, 100.0);
    final str = pct % 1 == 0
        ? pct.round().toString()
        : pct.toStringAsFixed(1).replaceAll('.', ',');
    return '$str%';
  }
  final abs = value.abs();
  final sign = value < 0 ? '-' : '';
  String fmt(double v) {
    final s = (v >= 10 || (v - v.roundToDouble()).abs() < 0.05)
        ? v.round().toString()
        : v.toStringAsFixed(1).replaceAll('.', ',');
    return s;
  }

  if (abs >= 1e9) return '$sign${fmt(abs / 1e9)} Tỷ';
  if (abs >= 1e6) return '$sign${fmt(abs / 1e6)} Tr';
  if (abs >= 1e3) return '$sign${fmt(abs / 1e3)}K';
  return '$sign${abs.round()}';
}

String _formatTooltipSeriesValue(double? value, String unit) {
  if (value == null || !value.isFinite) {
    return 'Không khả dụng';
  }
  if (unit == '%') {
    return formatAdaptivePercentValue(value);
  }
  final rounded = _viNumberFmt.format(value.round());
  return unit.isNotEmpty ? '$rounded $unit' : rounded;
}

class ReportComboChart extends StatefulWidget {
  final String title;
  final String? subtitle;
  final ReportChartData? data;
  final Map<String, Color> seriesColors;
  final String leftAxisUnit;
  final String rightAxisUnit;
  final bool stackedBars;
  final bool autoZoomRightPercentAxis;
  final double? rightAxisThreshold;
  final String? rightAxisThresholdLabel;
  final bool isLoading;
  final String? errorMessage;
  final double height;
  final Widget? headerTrailing;
  final String emptyTitle;
  final String emptyMessage;

  const ReportComboChart({
    super.key,
    required this.title,
    this.subtitle,
    required this.data,
    this.seriesColors = const {},
    this.leftAxisUnit = '₫',
    this.rightAxisUnit = '%',
    this.stackedBars = true,
    this.autoZoomRightPercentAxis = false,
    this.rightAxisThreshold,
    this.rightAxisThresholdLabel,
    this.isLoading = false,
    this.errorMessage,
    this.height = 310,
    this.headerTrailing,
    this.emptyTitle = 'Chưa có dữ liệu biểu đồ',
    this.emptyMessage =
        'Không phát sinh số liệu trong khoảng thời gian hoặc bộ lọc đã chọn.',
  });

  @override
  State<ReportComboChart> createState() => _ReportComboChartState();
}

class _ReportComboChartState extends State<ReportComboChart> {
  int? _hoveredIndex;
  Offset? _hoverPosition;
  final Set<String> _hiddenSeriesKeys = <String>{};

  Color _resolveSeriesColor(
    ReportChartSeries s,
    int index,
    bool isDark,
  ) {
    if (widget.seriesColors.containsKey(s.key)) {
      return widget.seriesColors[s.key]!;
    }
    if (s.isLine) {
      return isDark ? kDarkLineSeriesColor : kLightLineSeriesColor;
    }
    return kDefaultReportChartPalette[
        index % kDefaultReportChartPalette.length];
  }

  void _toggleSeries(String key) {
    setState(() {
      if (_hiddenSeriesKeys.contains(key)) {
        _hiddenSeriesKeys.remove(key);
      } else {
        _hiddenSeriesKeys.add(key);
      }
    });
  }

  bool _hasAnyData(ReportChartData chartData) {
    if (chartData.buckets.isEmpty || chartData.series.isEmpty) return false;
    for (final s in chartData.series) {
      for (final v in s.values) {
        if (v != null && v != 0) return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final borderColor = AppColors.getBorder(context);
    final surfaceColor = AppColors.getSurface(context);
    final chartData = widget.data;
    final hasData = chartData != null && _hasAnyData(chartData);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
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
        children: [
          // Header: Tiêu đề + mô tả + Legend pill hiện đại nằm gọn phía trên
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: AppTypography.titleSmall(
                        color: AppColors.getTextPrimary(context),
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (widget.subtitle != null &&
                        widget.subtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        widget.subtitle!,
                        style: AppTypography.bodySmall(
                          color: AppColors.getTextSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.headerTrailing != null) widget.headerTrailing!,
            ],
          ),
          if (!widget.isLoading && hasData) ...[
            const SizedBox(height: 14),
            _buildPillLegend(context, chartData.series, isDark),
          ],
          const SizedBox(height: 16),
          if (widget.isLoading)
            AppShimmerLoading(
              child: Container(
                height: widget.height,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurfaceHover
                      : AppColors.slate100,
                  borderRadius: AppDimensions.borderRadiusMd,
                ),
              ),
            )
          else if (widget.errorMessage != null && widget.data == null)
            SizedBox(
              height: 190,
              child: AppEmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Không thể tải dữ liệu biểu đồ',
                message: widget.errorMessage,
                actionLabel: null,
              ),
            )
          else if (!hasData)
            SizedBox(
              height: 200,
              child: AppEmptyState(
                icon: Icons.bar_chart_rounded,
                title: widget.emptyTitle,
                message: widget.emptyMessage,
                actionLabel: null,
              ),
            )
          else
            _buildChartCanvas(context, chartData, isDark),
        ],
      ),
    );
  }

  Widget _buildPillLegend(
    BuildContext context,
    List<ReportChartSeries> series,
    bool isDark,
  ) {
    final textPrimary = AppColors.getTextPrimary(context);
    final textMuted = AppColors.getTextMuted(context);
    final border = AppColors.getBorder(context);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(series.length, (i) {
        final s = series[i];
        final color = _resolveSeriesColor(s, i, isDark);
        final hidden = _hiddenSeriesKeys.contains(s.key);

        return InkWell(
          onTap: () => _toggleSeries(s.key),
          borderRadius: AppDimensions.borderRadiusFull,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: hidden
                  ? Colors.transparent
                  : color.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: AppDimensions.borderRadiusFull,
              border: Border.all(
                color: hidden
                    ? border
                    : color.withValues(alpha: isDark ? 0.40 : 0.28),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (s.isLine)
                  SizedBox(
                    width: 16,
                    height: 10,
                    child: Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            height: 2.5,
                            width: 16,
                            decoration: BoxDecoration(
                              color: hidden
                                  ? color.withValues(alpha: 0.35)
                                  : color,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: hidden
                                  ? color.withValues(alpha: 0.35)
                                  : color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: hidden ? color.withValues(alpha: 0.3) : color,
                      shape: BoxShape.circle,
                    ),
                  ),
                const SizedBox(width: 7),
                Text(
                  s.label,
                  style: AppTypography.bodySmall(
                    color: hidden ? textMuted : textPrimary,
                  ).copyWith(
                    fontSize: 12,
                    fontWeight: hidden ? FontWeight.w400 : FontWeight.w600,
                    decoration: hidden ? TextDecoration.lineThrough : null,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildChartCanvas(
    BuildContext context,
    ReportChartData chartData,
    bool isDark,
  ) {
    final visibleSeries = <ReportChartSeries>[];
    final colorByKey = <String, Color>{};

    for (int i = 0; i < chartData.series.length; i++) {
      final s = chartData.series[i];
      final c = _resolveSeriesColor(s, i, isDark);
      colorByKey[s.key] = c;
      if (!_hiddenSeriesKeys.contains(s.key)) {
        visibleSeries.add(s);
      }
    }

    final hasRightAxis = visibleSeries.any((s) => s.isRightAxis);
    final rightUnit = visibleSeries
            .where((s) => s.isRightAxis && (s.unit?.isNotEmpty ?? false))
            .map((s) => s.unit!)
            .firstOrNull ??
        widget.rightAxisUnit;

    const double leftPad = 62;
    final double rightPad = hasRightAxis ? 52 : 14;
    const double topPad = 30;
    const double bottomPad = 36;

    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final plotWidth = math.max(1.0, width - leftPad - rightPad);
          final bucketCount = chartData.buckets.length;

          return MouseRegion(
            cursor: bucketCount > 0
                ? SystemMouseCursors.precise
                : SystemMouseCursors.basic,
            onExit: (_) => setState(() {
              _hoveredIndex = null;
              _hoverPosition = null;
            }),
            onHover: (event) {
              if (bucketCount == 0) return;
              final dx = event.localPosition.dx - leftPad;
              if (dx < 0 || dx > plotWidth) {
                if (_hoveredIndex != null) {
                  setState(() {
                    _hoveredIndex = null;
                    _hoverPosition = null;
                  });
                }
                return;
              }
              final step = plotWidth / bucketCount;
              final idx = (dx / step).floor().clamp(0, bucketCount - 1);
              setState(() {
                _hoveredIndex = idx;
                _hoverPosition = event.localPosition;
              });
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CustomPaint(
                  size: Size(width, widget.height),
                  painter: _ModernComboChartPainter(
                    buckets: chartData.buckets,
                    series: visibleSeries,
                    colorByKey: colorByKey,
                    stackedBars: widget.stackedBars,
                    leftAxisUnit: widget.leftAxisUnit,
                    rightAxisUnit: rightUnit,
                    hasRightAxis: hasRightAxis,
                    autoZoomRightPercentAxis: widget.autoZoomRightPercentAxis,
                    rightAxisThreshold: widget.rightAxisThreshold,
                    rightAxisThresholdLabel: widget.rightAxisThresholdLabel,
                    hoveredIndex: _hoveredIndex,
                    leftPad: leftPad,
                    rightPad: rightPad,
                    topPad: topPad,
                    bottomPad: bottomPad,
                    isDark: isDark,
                    gridColor: AppColors.getBorder(context),
                    axisTextColor: AppColors.getTextSecondary(context),
                    axisMutedColor: AppColors.getTextMuted(context),
                    surfaceColor: AppColors.getSurface(context),
                    spotlightColor: AppColors.primary
                        .withValues(alpha: isDark ? 0.14 : 0.06),
                    crosshairColor: AppColors.getBorderStrong(context),
                  ),
                ),
                if (_hoveredIndex != null &&
                    _hoverPosition != null &&
                    _hoveredIndex! < chartData.buckets.length)
                  _buildModernTooltip(
                    context,
                    chartData: chartData,
                    visibleSeries: visibleSeries,
                    colorByKey: colorByKey,
                    bucketIndex: _hoveredIndex!,
                    hoverPos: _hoverPosition!,
                    canvasWidth: width,
                    rightUnit: rightUnit,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildModernTooltip(
    BuildContext context, {
    required ReportChartData chartData,
    required List<ReportChartSeries> visibleSeries,
    required Map<String, Color> colorByKey,
    required int bucketIndex,
    required Offset hoverPos,
    required double canvasWidth,
    required String rightUnit,
  }) {
    final bucket = chartData.buckets[bucketIndex];
    final isDark = AppColors.isDark(context);
    const tooltipWidth = 264.0;
    final placeLeft = hoverPos.dx + tooltipWidth + 24 > canvasWidth;
    final left = placeLeft
        ? math.max(8.0, hoverPos.dx - tooltipWidth - 16)
        : math.min(canvasWidth - tooltipWidth - 8, hoverPos.dx + 16);
    final top = math.max(8.0, math.min(widget.height - 155, hoverPos.dy - 28));

    final bgColor = isDark ? const Color(0xFF0B1220) : const Color(0xFF0F172A);
    const titleColor = Color(0xFFF8FAFC);
    const labelColor = Color(0xFFCBD5E1);
    const valueColor = Color(0xFFFFFFFF);
    const dividerColor = Color(0xFF334155);

    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: Container(
          width: tooltipWidth,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            color: bgColor.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: dividerColor),
            boxShadow: const [
              BoxShadow(
                color: Color(0x330F172A),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      bucket.merchantCode != null &&
                              bucket.merchantCode!.isNotEmpty
                          ? '${bucket.label} (${bucket.merchantCode})'
                          : bucket.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMedium(color: titleColor)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Divider(height: 1, color: dividerColor),
              const SizedBox(height: 6),
              for (final s in visibleSeries) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.5),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: colorByKey[s.key] ?? AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall(color: labelColor)
                              .copyWith(fontSize: 11.5),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _formatTooltipSeriesValue(
                          bucketIndex < s.values.length
                              ? s.values[bucketIndex]
                              : null,
                          s.unit ??
                              (s.isRightAxis ? rightUnit : widget.leftAxisUnit),
                        ),
                        style: AppTypography.monoCode(
                          color: valueColor,
                          fontSize: 11.5,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ModernComboChartPainter extends CustomPainter {
  final List<ReportChartBucket> buckets;
  final List<ReportChartSeries> series;
  final Map<String, Color> colorByKey;
  final bool stackedBars;
  final String leftAxisUnit;
  final String rightAxisUnit;
  final bool hasRightAxis;
  final bool autoZoomRightPercentAxis;
  final double? rightAxisThreshold;
  final String? rightAxisThresholdLabel;
  final int? hoveredIndex;
  final double leftPad;
  final double rightPad;
  final double topPad;
  final double bottomPad;
  final bool isDark;
  final Color gridColor;
  final Color axisTextColor;
  final Color axisMutedColor;
  final Color surfaceColor;
  final Color spotlightColor;
  final Color crosshairColor;

  _ModernComboChartPainter({
    required this.buckets,
    required this.series,
    required this.colorByKey,
    required this.stackedBars,
    required this.leftAxisUnit,
    required this.rightAxisUnit,
    required this.hasRightAxis,
    this.autoZoomRightPercentAxis = false,
    this.rightAxisThreshold,
    this.rightAxisThresholdLabel,
    required this.hoveredIndex,
    required this.leftPad,
    required this.rightPad,
    required this.topPad,
    required this.bottomPad,
    required this.isDark,
    required this.gridColor,
    required this.axisTextColor,
    required this.axisMutedColor,
    required this.surfaceColor,
    required this.spotlightColor,
    required this.crosshairColor,
  });

  double _niceCeil(double maxVal) {
    if (maxVal <= 0) return 10;
    final exp = (math.log(maxVal) / math.ln10).floor();
    final magnitude = math.pow(10, exp).toDouble();
    final normalized = maxVal / magnitude;
    double nice;
    if (normalized <= 1.2) {
      nice = 1.2;
    } else if (normalized <= 1.5) {
      nice = 1.5;
    } else if (normalized <= 2) {
      nice = 2;
    } else if (normalized <= 2.5) {
      nice = 2.5;
    } else if (normalized <= 5) {
      nice = 5;
    } else {
      nice = 10;
    }
    return nice * magnitude;
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    double dash = 4,
    double gap = 4,
  }) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final length = math.sqrt(dx * dx + dy * dy);
    if (length <= 0) return;
    final ux = dx / length;
    final uy = dy / length;
    double dist = 0;
    while (dist < length) {
      final segEnd = math.min(dist + dash, length);
      canvas.drawLine(
        Offset(start.dx + ux * dist, start.dy + uy * dist),
        Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
        paint,
      );
      dist += dash + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plotWidth = math.max(1.0, size.width - leftPad - rightPad);
    final plotHeight = math.max(1.0, size.height - topPad - bottomPad);
    final n = buckets.length;
    if (n == 0) return;

    final barSeries = series.where((s) => s.isBar).toList();
    final leftLineSeries =
        series.where((s) => s.isLine && !s.isRightAxis).toList();
    final rightLineSeries =
        series.where((s) => s.isLine && s.isRightAxis).toList();

    // Tính max trục Y trái
    double rawLeftMax = 0;
    for (int i = 0; i < n; i++) {
      if (stackedBars) {
        double stackSum = 0;
        for (final s in barSeries) {
          final double v = i < s.values.length ? (s.values[i] ?? 0.0) : 0.0;
          if (v > 0) stackSum += v;
        }
        if (stackSum > rawLeftMax) rawLeftMax = stackSum;
      } else {
        for (final s in barSeries) {
          final double v = i < s.values.length ? (s.values[i] ?? 0.0) : 0.0;
          if (v > rawLeftMax) rawLeftMax = v;
        }
      }
      for (final s in leftLineSeries) {
        final double v = i < s.values.length ? (s.values[i] ?? 0.0) : 0.0;
        if (v > rawLeftMax) rawLeftMax = v;
      }
    }
    final leftMax = _niceCeil(rawLeftMax);

    // Tính min/max trục Y phải (hỗ trợ tự động thu phóng vùng SLA %)
    double rightMin = 0.0;
    double rightMax = rightAxisUnit == '%' ? 100.0 : 10.0;
    if (hasRightAxis) {
      double rawRightMax = 0;
      double? rawRightMin;
      for (final s in rightLineSeries) {
        for (final v in s.values) {
          if (v == null || !v.isFinite) continue;
          if (v > rawRightMax) rawRightMax = v;
          if (rawRightMin == null || v < rawRightMin) rawRightMin = v;
        }
      }
      if (rightAxisUnit == '%') {
        if (autoZoomRightPercentAxis && rawRightMin != null) {
          rightMax = 100.0;
          if (rawRightMin >= 95.0) {
            rightMin = 90.0;
          } else if (rawRightMin >= 80.0) {
            rightMin = math.max(0.0, ((rawRightMin / 10).floor() - 1) * 10.0);
          } else {
            rightMin = 0.0;
          }
        } else {
          rightMax = rawRightMax <= 10 && rawRightMax > 0
              ? _niceCeil(rawRightMax * 1.15)
              : 100.0;
        }
      } else {
        rightMax = _niceCeil(rawRightMax);
      }
    }

    // Nhãn đơn vị gọn ở đỉnh trục Y trái / phải
    if (leftAxisUnit.isNotEmpty) {
      final unitTp = TextPainter(
        text: TextSpan(
          text: '($leftAxisUnit)',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: axisMutedColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      unitTp.paint(canvas, Offset(leftPad - unitTp.width - 10, 2));
    }
    if (hasRightAxis && rightAxisUnit.isNotEmpty && rightAxisUnit != '%') {
      final rUnitTp = TextPainter(
        text: TextSpan(
          text: '($rightAxisUnit)',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: axisMutedColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      rUnitTp.paint(canvas, Offset(leftPad + plotWidth + 10, 2));
    }

    // 1. Lưới ngang nét đứt tinh tế & trục đáy nét liền
    const gridSteps = 4;
    final dashedPaint = Paint()
      ..color = gridColor.withValues(alpha: isDark ? 0.55 : 0.75)
      ..strokeWidth = 1;
    final baselinePaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.2;

    for (int step = 0; step <= gridSteps; step++) {
      final ratio = step / gridSteps;
      final y = topPad + plotHeight - (ratio * plotHeight);
      if (step == 0) {
        canvas.drawLine(
          Offset(leftPad, y),
          Offset(leftPad + plotWidth, y),
          baselinePaint,
        );
      } else {
        _drawDashedLine(
          canvas,
          Offset(leftPad, y),
          Offset(leftPad + plotWidth, y),
          dashedPaint,
        );
      }

      final leftLabel = _formatViCompact(leftMax * ratio, leftAxisUnit);
      final leftPainter = TextPainter(
        text: TextSpan(
          text: leftLabel,
          style: TextStyle(
            fontSize: 11,
            color: axisTextColor,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: leftPad - 10);
      leftPainter.paint(
        canvas,
        Offset(leftPad - leftPainter.width - 10, y - leftPainter.height / 2),
      );

      if (hasRightAxis) {
        final rightVal = rightMin + (rightMax - rightMin) * ratio;
        final rightLabel = _formatViCompact(rightVal, rightAxisUnit);
        final rightPainter = TextPainter(
          text: TextSpan(
            text: rightLabel,
            style: TextStyle(
              fontSize: 11,
              color: axisTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: rightPad - 8);
        rightPainter.paint(
          canvas,
          Offset(leftPad + plotWidth + 10, y - rightPainter.height / 2),
        );
      }
    }

    final slotWidth = plotWidth / n;

    // 2. Spotlight cột & đường gióng nét đứt khi hover
    if (hoveredIndex != null && hoveredIndex! >= 0 && hoveredIndex! < n) {
      final x = leftPad + hoveredIndex! * slotWidth;
      final centerX = x + slotWidth / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + 2, topPad, math.max(0, slotWidth - 4), plotHeight),
          const Radius.circular(6),
        ),
        Paint()..color = spotlightColor,
      );
      _drawDashedLine(
        canvas,
        Offset(centerX, topPad),
        Offset(centerX, topPad + plotHeight),
        Paint()
          ..color = crosshairColor.withValues(alpha: 0.7)
          ..strokeWidth = 1,
        dash: 3,
        gap: 3,
      );
    }

    // 3. Cột gradient bo tròn mềm mại với hiệu ứng làm nổi cột đang hover
    final maxBarWidth = math.min(32.0, slotWidth * 0.56);
    for (int i = 0; i < n; i++) {
      final slotCenterX = leftPad + (i + 0.5) * slotWidth;
      final bool isDimmed = hoveredIndex != null && hoveredIndex != i;
      final double alphaScale = isDimmed ? 0.58 : 1.0;

      if (stackedBars) {
        double yCursor = topPad + plotHeight;
        final nonZeroIndices = <int>[];
        for (int si = 0; si < barSeries.length; si++) {
          final double v = i < barSeries[si].values.length
              ? (barSeries[si].values[i] ?? 0.0)
              : 0.0;
          if (v > 0) nonZeroIndices.add(si);
        }
        final topNonZeroSi = nonZeroIndices.isNotEmpty ? nonZeroIndices.last : -1;

        for (int si = 0; si < barSeries.length; si++) {
          final s = barSeries[si];
          final double v = i < s.values.length ? (s.values[i] ?? 0.0) : 0.0;
          if (v <= 0) continue;
          final barH = math.max(2.0, (v / leftMax).clamp(0.0, 1.0) * plotHeight);
          final rect = Rect.fromLTWH(
            slotCenterX - maxBarWidth / 2,
            yCursor - barH,
            maxBarWidth,
            barH,
          );
          final baseColor = (colorByKey[s.key] ?? AppColors.primary)
              .withValues(alpha: alphaScale);
          final topHighlight =
              Color.lerp(baseColor, Colors.white, isDark ? 0.12 : 0.20)!
                  .withValues(alpha: alphaScale);

          final paint = Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [topHighlight, baseColor],
            ).createShader(rect);

          if (si == topNonZeroSi) {
            final radius = math.min(6.0, maxBarWidth / 2);
            canvas.drawRRect(
              RRect.fromRectAndCorners(
                rect,
                topLeft: Radius.circular(radius),
                topRight: Radius.circular(radius),
              ),
              paint,
            );
          } else {
            canvas.drawRect(rect, paint);
          }
          yCursor -= barH;
        }
      } else if (barSeries.isNotEmpty) {
        final singleW = math.max(
          4.0,
          (maxBarWidth - (barSeries.length - 1) * 2.5) / barSeries.length,
        );
        final startX = slotCenterX - maxBarWidth / 2;
        for (int si = 0; si < barSeries.length; si++) {
          final s = barSeries[si];
          final double v = i < s.values.length ? (s.values[i] ?? 0.0) : 0.0;
          if (v <= 0) continue;
          final barH = math.max(2.0, (v / leftMax).clamp(0.0, 1.0) * plotHeight);
          final rect = Rect.fromLTWH(
            startX + si * (singleW + 2.5),
            topPad + plotHeight - barH,
            singleW,
            barH,
          );
          final baseColor = (colorByKey[s.key] ?? AppColors.primary)
              .withValues(alpha: alphaScale);
          final topHighlight =
              Color.lerp(baseColor, Colors.white, 0.18)!
                  .withValues(alpha: alphaScale);
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              rect,
              topLeft: const Radius.circular(4),
              topRight: const Radius.circular(4),
            ),
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [topHighlight, baseColor],
              ).createShader(rect),
          );
        }
      }
    }

    // 4. Đường xu hướng Bezier mượt (không chấm đen dày đặc ở mốc 0; nổi bật điểm đang hover hoặc tụt ngưỡng SLA)
    void drawSmoothLineSeries(
      List<ReportChartSeries> lines,
      double axisMin,
      double axisMax, {
      double? alertThreshold,
    }) {
      final baselineY = topPad + plotHeight;
      final axisSpan = math.max(0.0001, axisMax - axisMin);
      final showStaticDots = n <= 12;

      for (final s in lines) {
        final color = colorByKey[s.key] ?? kLightLineSeriesColor;
        final segments = <List<({int index, Offset pt, double val})>>[];
        var currentSeg = <({int index, Offset pt, double val})>[];

        for (int i = 0; i < n; i++) {
          final v = i < s.values.length ? s.values[i] : null;
          if (v == null || !v.isFinite) {
            if (currentSeg.isNotEmpty) {
              segments.add(currentSeg);
              currentSeg = [];
            }
            continue;
          }
          final x = leftPad + (i + 0.5) * slotWidth;
          final ratio = ((v - axisMin) / axisSpan).clamp(0.0, 1.0);
          final y = baselineY - ratio * plotHeight;
          currentSeg.add((index: i, pt: Offset(x, y), val: v));
        }
        if (currentSeg.isNotEmpty) {
          segments.add(currentSeg);
        }

        for (final seg in segments) {
          if (seg.length >= 2) {
            final path = Path()..moveTo(seg.first.pt.dx, seg.first.pt.dy);
            for (int k = 0; k < seg.length - 1; k++) {
              final p0 = seg[k].pt;
              final p1 = seg[k + 1].pt;
              final midX = (p0.dx + p1.dx) / 2;
              path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
            }

            // Vầng mờ nhẹ dưới đường xu hướng nếu không có cột nền
            if (barSeries.isEmpty) {
              final areaPath = Path.from(path)
                ..lineTo(seg.last.pt.dx, baselineY)
                ..lineTo(seg.first.pt.dx, baselineY)
                ..close();
              canvas.drawPath(
                areaPath,
                Paint()
                  ..shader = LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      color.withValues(alpha: isDark ? 0.24 : 0.16),
                      color.withValues(alpha: 0.0),
                    ],
                  ).createShader(
                    Rect.fromLTWH(leftPad, topPad, plotWidth, plotHeight),
                  ),
              );
            }

            // Viền halo mảnh giúp đường nổi rõ khi đi qua đỉnh cột màu
            canvas.drawPath(
              path,
              Paint()
                ..color = surfaceColor.withValues(alpha: 0.85)
                ..strokeWidth = 4.6
                ..style = PaintingStyle.stroke
                ..strokeCap = StrokeCap.round
                ..strokeJoin = StrokeJoin.round,
            );

            canvas.drawPath(
              path,
              Paint()
                ..color = color
                ..strokeWidth = 2.4
                ..style = PaintingStyle.stroke
                ..strokeCap = StrokeCap.round
                ..strokeJoin = StrokeJoin.round,
            );
          }

          for (final node in seg) {
            final isHovered = hoveredIndex == node.index;
            final isAlert =
                alertThreshold != null && node.val < alertThreshold;
            final dotColor = isAlert ? const Color(0xFFEF4444) : color;
            if (isHovered) {
              canvas.drawCircle(
                node.pt,
                8.5,
                Paint()..color = dotColor.withValues(alpha: 0.22),
              );
              canvas.drawCircle(node.pt, 5.2, Paint()..color = surfaceColor);
              canvas.drawCircle(node.pt, 3.6, Paint()..color = dotColor);
            } else if (isAlert) {
              canvas.drawCircle(
                node.pt,
                7.0,
                Paint()..color = dotColor.withValues(alpha: 0.20),
              );
              canvas.drawCircle(node.pt, 4.4, Paint()..color = surfaceColor);
              canvas.drawCircle(node.pt, 3.0, Paint()..color = dotColor);
            } else if (showStaticDots && node.val > 0) {
              canvas.drawCircle(node.pt, 3.8, Paint()..color = surfaceColor);
              canvas.drawCircle(node.pt, 2.5, Paint()..color = dotColor);
            }
          }
        }
      }
    }

    // Vạch ngưỡng cảnh báo SLA trên trục phải (ví dụ 98.5%)
    if (hasRightAxis &&
        rightAxisThreshold != null &&
        rightAxisThreshold! >= rightMin &&
        rightAxisThreshold! <= rightMax) {
      final tRatio = ((rightAxisThreshold! - rightMin) /
              math.max(0.0001, rightMax - rightMin))
          .clamp(0.0, 1.0);
      final threshY = topPad + plotHeight - tRatio * plotHeight;
      const alertColor = Color(0xFFF59E0B);
      _drawDashedLine(
        canvas,
        Offset(leftPad, threshY),
        Offset(leftPad + plotWidth, threshY),
        Paint()
          ..color = alertColor.withValues(alpha: 0.85)
          ..strokeWidth = 1.4,
        dash: 5,
        gap: 4,
      );
      if (rightAxisThresholdLabel != null &&
          rightAxisThresholdLabel!.isNotEmpty) {
        final labelTp = TextPainter(
          text: TextSpan(
            text: rightAxisThresholdLabel!,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFFB45309),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final badgeW = labelTp.width + 10;
        final badgeH = labelTp.height + 4;
        final badgeRect = Rect.fromLTWH(
          leftPad + plotWidth - badgeW - 4,
          math.max(topPad, threshY - badgeH - 3),
          badgeW,
          badgeH,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(badgeRect, const Radius.circular(6)),
          Paint()
            ..color = isDark
                ? const Color(0xFF451A03).withValues(alpha: 0.92)
                : const Color(0xFFFEF3C7).withValues(alpha: 0.95),
        );
        labelTp.paint(canvas, Offset(badgeRect.left + 5, badgeRect.top + 2));
      }
    }

    drawSmoothLineSeries(leftLineSeries, 0.0, leftMax);
    if (hasRightAxis) {
      drawSmoothLineSeries(
        rightLineSeries,
        rightMin,
        rightMax,
        alertThreshold: rightAxisThreshold,
      );
    }

    // 5. Nhãn trục X gọn gàng, chống chồng lấn ở mốc cuối và khi hover
    paintNonOverlappingXAxisLabels(
      canvas,
      labels: [for (final b in buckets) b.label],
      plotLeft: leftPad,
      plotWidth: plotWidth,
      labelTopY: topPad + plotHeight + 10,
      axisTextColor: axisTextColor,
      hoveredIndex: hoveredIndex,
    );
  }

  @override
  bool shouldRepaint(covariant _ModernComboChartPainter oldDelegate) {
    return oldDelegate.buckets != buckets ||
        oldDelegate.series != series ||
        oldDelegate.hoveredIndex != hoveredIndex ||
        oldDelegate.stackedBars != stackedBars ||
        oldDelegate.autoZoomRightPercentAxis != autoZoomRightPercentAxis ||
        oldDelegate.rightAxisThreshold != rightAxisThreshold ||
        oldDelegate.isDark != isDark ||
        oldDelegate.gridColor != gridColor;
  }
}
