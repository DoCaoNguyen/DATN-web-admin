import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';

/// Enum phân đoạn thời gian cho biểu đồ thống kê
enum LoginStatPeriod { day, week, month }

enum LoginStatsViewState { loading, loaded, empty, error }

/// Model dữ liệu cho mỗi mốc trên biểu đồ cột kép
class UserLoginStatPoint {
  final String label;
  final String fullTitle;
  final int totalLogins;
  final int uniqueUsers;

  const UserLoginStatPoint({
    required this.label,
    required this.fullTitle,
    required this.totalLogins,
    required this.uniqueUsers,
  });
}

/// Widget Biểu đồ Thống kê đăng nhập Mobile App dạng cột kép
/// Chuẩn theo bản thiết kế StitchAI cho màn hình Quản lý người dùng
class UserLoginStatsCard extends StatefulWidget {
  final List<UserLoginStatPoint>? buckets;
  final List<UserLoginStatPoint>? customMonthData;
  final List<UserLoginStatPoint>? customWeekData;
  final List<UserLoginStatPoint>? customDayData;
  final String? lastUpdatedText;
  final String? periodLabel;
  final LoginStatsViewState viewState;
  final String? errorMessage;
  final VoidCallback? onRetry;

  const UserLoginStatsCard({
    super.key,
    this.buckets,
    this.customMonthData,
    this.customWeekData,
    this.customDayData,
    this.lastUpdatedText,
    this.periodLabel,
    this.viewState = LoginStatsViewState.loaded,
    this.errorMessage,
    this.onRetry,
  });

  @override
  State<UserLoginStatsCard> createState() => _UserLoginStatsCardState();
}

class _UserLoginStatsCardState extends State<UserLoginStatsCard> {
  int? _hoveredIndex;

  static List<UserLoginStatPoint> _buildDefaultCurrentMonthBuckets() {
    final range = currentMonthRangeInVietnam();
    final days = range.end.difference(range.start).inDays + 1;
    final count = days.clamp(1, 31);
    return List.generate(count, (i) {
      final d = range.start.add(Duration(days: i));
      final dd = d.day.toString().padLeft(2, '0');
      final mm = d.month.toString().padLeft(2, '0');
      return UserLoginStatPoint(
        label: '$dd/$mm',
        fullTitle: 'Ngày $dd/$mm/${d.year}',
        totalLogins: 0,
        uniqueUsers: 0,
      );
    });
  }

  List<UserLoginStatPoint> get _currentData {
    if (widget.buckets != null && widget.buckets!.isNotEmpty) {
      return widget.buckets!;
    }
    if (widget.customMonthData != null && widget.customMonthData!.isNotEmpty) {
      return widget.customMonthData!;
    }
    return _buildDefaultCurrentMonthBuckets();
  }

  static const Color _primaryBarColor = Color(
    0xFF2563EB,
  ); // Tổng lượt đăng nhập
  static const Color _uniqueBarColor = Color(0xFF16A34A); // Người dùng duy nhất
  static const Color _tooltipBgColor = Color(
    0xFF213145,
  ); // Nền Tooltip inverse-surface

  @override
  Widget build(BuildContext context) {
    final data = _currentData;
    int maxDataVal = 1;
    for (final p in data) {
      if (p.totalLogins > maxDataVal) maxDataVal = p.totalLogins;
      if (p.uniqueUsers > maxDataVal) maxDataVal = p.uniqueUsers;
    }

    // Làm tròn maxVal lên mốc bội số đẹp (ví dụ 60, 120, 180, 240)
    final int chartMax = ((maxDataVal / 40).ceil() * 40).clamp(40, 99999);

    return Container(
      width: double.infinity,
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header Card: Tiêu đề + Chú thích Legend + Segmented Control
          _buildHeader(),
          const SizedBox(height: 16),
          const Divider(height: 1, thickness: 1, color: Color(0x1AE2E8F0)),
          const SizedBox(height: 16),

          // 2. Khu vực Đồ thị Cột kép
          if (widget.viewState == LoginStatsViewState.loading)
            const SizedBox(
              height: 250,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (widget.viewState == LoginStatsViewState.error)
            SizedBox(
              height: 250,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.errorMessage ??
                          'Không thể tải thống kê đăng nhập.',
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: widget.onRetry,
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            )
          else if (widget.viewState == LoginStatsViewState.empty)
            const SizedBox(
              height: 250,
              child: Center(
                child: Text(
                  'Chưa có lượt đăng nhập trong khoảng thời gian này',
                ),
              ),
            )
          else
            SizedBox(
              height: 250,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Lưới kẻ ngang và nhãn trục Y
                  _buildYAxisAndGrid(chartMax),

                  // Các cặp cột hiển thị
                  Positioned.fill(
                    left: 36,
                    right: 8,
                    bottom: 24,
                    top: 10,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (int i = 0; i < data.length; i++)
                          Expanded(
                            child: _buildBarGroup(
                              index: i,
                              point: data[i],
                              chartMax: chartMax,
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Hộp thoại Tooltip khi hover
                  if (_hoveredIndex != null && _hoveredIndex! < data.length)
                    _buildFloatingTooltip(data[_hoveredIndex!], data.length),
                ],
              ),
            ),

          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1, color: Color(0x1AE2E8F0)),
          const SizedBox(height: 12),

          // 3. Footer: Ghi chú giải thích & Thời gian cập nhật
          _buildFooter(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 900;
        final isDark = AppColors.isDark(context);
        final titleSection = Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark
                    ? _primaryBarColor.withValues(alpha: 0.2)
                    : const Color(0xFFEFF4FF),
                borderRadius: AppDimensions.borderRadiusMd,
              ),
              child: const Icon(
                Icons.bar_chart_rounded,
                color: _primaryBarColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Thống kê đăng nhập App',
                    style: AppTypography.titleSmall(
                      color: AppColors.getTextPrimary(context),
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Lượt đăng nhập thành công và người dùng duy nhất trên Mobile App',
                    style: AppTypography.bodySmall(
                      color: AppColors.getTextSecondary(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        );

        final controlsSection = Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 14,
          runSpacing: 8,
          children: [
            // Legend
            _buildLegendItem(_primaryBarColor, 'Tổng lượt đăng nhập'),
            _buildLegendItem(_uniqueBarColor, 'Người dùng duy nhất'),
          ],
        );

        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleSection,
              const SizedBox(height: 14),
              controlsSection,
            ],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: titleSection),
            const SizedBox(width: 16),
            controlsSection,
          ],
        );
      },
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.labelMedium(
            color: AppColors.getTextSecondary(context),
          ).copyWith(fontWeight: FontWeight.w500, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildYAxisAndGrid(int chartMax) {
    final int step = chartMax ~/ 4;
    final List<int> yTicks = [chartMax, step * 3, step * 2, step, 0];

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final tick in yTicks)
          Row(
            children: [
              SizedBox(
                width: 32,
                child: Text(
                  tick.toString(),
                  textAlign: TextAlign.right,
                  style: AppTypography.currencyCell(
                    color: AppColors.getTextMuted(context),
                  ).copyWith(fontSize: 11, height: 1),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 1,
                  color: AppColors.getBorder(context),
                ),
              ),
            ],
          ),
        const SizedBox(height: 16), // Khoảng trống cho nhãn trục X
      ],
    );
  }

  Widget _buildBarGroup({
    required int index,
    required UserLoginStatPoint point,
    required int chartMax,
  }) {
    final isHovered = _hoveredIndex == index;
    final double totalRatio = (point.totalLogins / chartMax).clamp(0.0, 1.0);
    final double uniqueRatio = (point.uniqueUsers / chartMax).clamp(0.0, 1.0);

    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredIndex = index),
      onExit: (_) => setState(() {
        if (_hoveredIndex == index) _hoveredIndex = null;
      }),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => setState(() => _hoveredIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: isHovered ? const Color(0x140052CC) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Cụm 2 cột (Tổng + Duy nhất)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final maxHeight = box.maxHeight;
                    final totalHeight = maxHeight * totalRatio;
                    final uniqueHeight = maxHeight * uniqueRatio;

                    return Align(
                      alignment: Alignment.bottomCenter,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // Cột Tổng lượt đăng nhập (Xanh dương)
                          Container(
                            width: _currentData.length > 16 ? 5.5 : 10,
                            height: totalHeight,
                            decoration: BoxDecoration(
                              color: isHovered
                                  ? const Color(0xFF1D4ED8)
                                  : _primaryBarColor,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(3),
                              ),
                            ),
                          ),
                          SizedBox(width: _currentData.length > 16 ? 1.5 : 3),

                          // Cột Người dùng duy nhất (Xanh lá)
                          Container(
                            width: _currentData.length > 16 ? 5.5 : 10,
                            height: uniqueHeight,
                            decoration: BoxDecoration(
                              color: isHovered
                                  ? const Color(0xFF15803D)
                                  : _uniqueBarColor,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(3),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),

              // Nhãn trục X
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: Text(
                    point.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isHovered ? FontWeight.w700 : FontWeight.w500,
                      color: isHovered
                          ? _primaryBarColor
                          : AppColors.getTextSecondary(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingTooltip(UserLoginStatPoint point, int totalCount) {
    final double leftRatio = ((_hoveredIndex! + 0.5) / totalCount).clamp(
      0.05,
      0.95,
    );

    return Positioned(
      top: 0,
      left: 36 + (leftRatio * 500).clamp(0.0, 700.0),
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _tooltipBgColor,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.white24, width: 1),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                point.fullTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: _primaryBarColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Tổng: ${point.totalLogins}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: _uniqueBarColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Duy nhất: ${point.uniqueUsers}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            'Dữ liệu đăng nhập App trong kỳ ${widget.periodLabel ?? 'đã chọn'}. Số người dùng duy nhất không vượt quá tổng lượt đăng nhập.',
            style: AppTypography.bodySmall(
              color: AppColors.getTextMuted(context),
            ).copyWith(fontSize: 11),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 12),
        if (widget.lastUpdatedText != null)
          Text(
            widget.lastUpdatedText!,
            style: AppTypography.currencyCell(
              color: _primaryBarColor,
            ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
          ),
      ],
    );
  }
}
