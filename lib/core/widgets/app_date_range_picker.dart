import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_typography.dart';
import '../utils/date_time_utils.dart';

/// Preset khoảng thời gian lựa chọn nhanh
enum DateRangePreset {
  today('Hôm nay'),
  last7Days('7 ngày qua'),
  last30Days('30 ngày qua'),
  thisMonth('Tháng này'),
  lastMonth('Tháng trước'),
  thisYear('Năm nay'),
  allTime('Toàn thời gian');

  final String label;
  const DateRangePreset(this.label);
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _todayInVietnam([DateTime Function()? nowProvider]) =>
    _dateOnly(nowInVietnam(nowProvider?.call()));

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

int _yearPageStartFor(int year) => 2020 + ((year - 2020) / 12).floor() * 12;

DateTimeRange _rangeForPreset(
  DateRangePreset preset, {
  DateTime Function()? nowProvider,
}) {
  final now = _todayInVietnam(nowProvider);
  late final DateTime start;
  late final DateTime end;

  switch (preset) {
    case DateRangePreset.today:
      start = now;
      end = now;
      break;
    case DateRangePreset.last7Days:
      start = now.subtract(const Duration(days: 6));
      end = now;
      break;
    case DateRangePreset.last30Days:
      start = now.subtract(const Duration(days: 29));
      end = now;
      break;
    case DateRangePreset.thisMonth:
      start = DateTime(now.year, now.month, 1);
      end = now;
      break;
    case DateRangePreset.lastMonth:
      start = DateTime(now.year, now.month - 1, 1);
      end = DateTime(now.year, now.month, 0);
      break;
    case DateRangePreset.thisYear:
      start = DateTime(now.year, 1, 1);
      end = now;
      break;
    case DateRangePreset.allTime:
      start = DateTime(2022, 1, 1);
      end = now;
      break;
  }
  return DateTimeRange(start: start, end: end);
}

DateRangePreset? _inferPresetFromRange(
  DateTime start,
  DateTime end, {
  DateRangePreset? preferredPreset,
  DateTime Function()? nowProvider,
}) {
  if (preferredPreset != null) {
    final preferredRange = _rangeForPreset(
      preferredPreset,
      nowProvider: nowProvider,
    );
    if (_isSameDay(preferredRange.start, start) &&
        _isSameDay(preferredRange.end, end)) {
      return preferredPreset;
    }
  }
  for (final preset in DateRangePreset.values) {
    final r = _rangeForPreset(preset, nowProvider: nowProvider);
    if (_isSameDay(r.start, start) && _isSameDay(r.end, end)) {
      return preset;
    }
  }
  return null;
}

enum _CalendarViewMode { days, months, years }

String _formatShortDate(DateTime date) {
  final d = date.day.toString().padLeft(2, '0');
  final m = date.month.toString().padLeft(2, '0');
  final y = date.year.toString();
  return '$d/$m/$y';
}

class _DatePickerResult {
  final DateTimeRange range;
  final DateRangePreset? preset;

  const _DatePickerResult({
    required this.range,
    this.preset,
  });
}

/// Widget Date Range Picker toàn cục theo chuẩn thiết kế StitchAI & Fintech Design System
class AppDateRangePicker extends StatefulWidget {
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;
  final DateRangePreset? initialPreset;
  final void Function(DateTime start, DateTime end)? onDateRangeSelected;
  final DateTime Function()? nowProvider;

  const AppDateRangePicker({
    super.key,
    this.initialStartDate,
    this.initialEndDate,
    this.initialPreset = DateRangePreset.thisMonth,
    this.onDateRangeSelected,
    this.nowProvider,
  });

  @override
  State<AppDateRangePicker> createState() => _AppDateRangePickerState();
}

class _AppDateRangePickerState extends State<AppDateRangePicker> {
  late DateTime _startDate;
  late DateTime _endDate;
  DateRangePreset? _selectedPreset;

  @override
  void initState() {
    super.initState();
    final defaultRange = currentMonthRangeInVietnam(widget.nowProvider?.call());
    _startDate = _dateOnly(widget.initialStartDate ?? defaultRange.start);
    _endDate = _dateOnly(widget.initialEndDate ?? defaultRange.end);
    if (_endDate.isBefore(_startDate)) {
      _endDate = _startDate;
    }
    if (widget.initialStartDate == null && widget.initialEndDate == null) {
      _selectedPreset = widget.initialPreset;
    } else {
      _selectedPreset = _inferPresetFromRange(
        _startDate,
        _endDate,
        preferredPreset: widget.initialPreset,
        nowProvider: widget.nowProvider,
      );
    }
  }

  @override
  void didUpdateWidget(covariant AppDateRangePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final defaultRange = currentMonthRangeInVietnam(widget.nowProvider?.call());
    if (widget.initialStartDate != oldWidget.initialStartDate ||
        widget.initialEndDate != oldWidget.initialEndDate ||
        widget.initialPreset != oldWidget.initialPreset ||
        widget.nowProvider != oldWidget.nowProvider) {
      var nextStart = _dateOnly(widget.initialStartDate ?? defaultRange.start);
      var nextEnd = _dateOnly(widget.initialEndDate ?? defaultRange.end);
      if (nextEnd.isBefore(nextStart)) {
        nextEnd = nextStart;
      }

      final isSameRangeAsInternal =
          _isSameDay(nextStart, _startDate) && _isSameDay(nextEnd, _endDate);
      final presetPropChanged = widget.initialPreset != oldWidget.initialPreset;

      _startDate = nextStart;
      _endDate = nextEnd;

      if (presetPropChanged) {
        _selectedPreset = widget.initialPreset;
      } else if (!isSameRangeAsInternal) {
        // Khi màn hình cha đặt lại hoặc truyền khoảng ngày mới từ bên ngoài,
        // tự suy luận preset tương ứng với khoảng ngày mới đó.
        _selectedPreset = _inferPresetFromRange(
          _startDate,
          _endDate,
          preferredPreset: widget.initialPreset,
          nowProvider: widget.nowProvider,
        );
      }
    }
  }

  Future<void> _openDatePickerPopover() async {
    final result = await showDialog<_DatePickerResult>(
      context: context,
      barrierColor: const Color(0x26000000),
      barrierDismissible: true,
      builder: (dialogCtx) => _DateRangePopoverDialog(
        initialStart: _startDate,
        initialEnd: _endDate,
        initialPreset: _selectedPreset,
        nowProvider: widget.nowProvider,
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _startDate = result.range.start;
        _endDate = result.range.end;
        _selectedPreset = result.preset;
      });
      widget.onDateRangeSelected?.call(result.range.start, result.range.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _openDatePickerPopover,
        borderRadius: BorderRadius.circular(8),
        hoverColor: AppColors.getSurfaceHover(context),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.getSurface(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.getBorder(context), width: 1),
            boxShadow: Theme.of(context).brightness == Brightness.dark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x080F172A),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: Color(0xFF2563EB),
              ),
              const SizedBox(width: 8),
              Text(
                '${_formatShortDate(_startDate)} – ${_formatShortDate(_endDate)}',
                style: AppTypography.monoCode(
                  color: AppColors.getTextPrimary(context),
                  fontSize: 12,
                ).copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.expand_more_rounded,
                size: 18,
                color: AppColors.getTextSecondary(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateRangePopoverDialog extends StatefulWidget {
  final DateTime initialStart;
  final DateTime initialEnd;
  final DateRangePreset? initialPreset;
  final DateTime Function()? nowProvider;

  const _DateRangePopoverDialog({
    required this.initialStart,
    required this.initialEnd,
    this.initialPreset,
    this.nowProvider,
  });

  @override
  State<_DateRangePopoverDialog> createState() => _DateRangePopoverDialogState();
}

class _DateRangePopoverDialogState extends State<_DateRangePopoverDialog> {
  late DateTime _tempStart;
  late DateTime _tempEnd;
  DateRangePreset? _preset;

  late int _startMonth;
  late int _startYear;
  late int _endMonth;
  late int _endYear;

  _CalendarViewMode _viewMode = _CalendarViewMode.days;
  late int _browsingYear;
  late int _yearPageStart;

  DateTime get _today => _todayInVietnam(widget.nowProvider);

  int _clampedBrowsingYear(int year) =>
      year > _today.year ? _today.year : year;

  @override
  void initState() {
    super.initState();
    _tempStart = _dateOnly(widget.initialStart);
    _tempEnd = _dateOnly(widget.initialEnd);
    _preset = widget.initialPreset;
    _browsingYear = _clampedBrowsingYear(_tempStart.year);
    _yearPageStart = _yearPageStartFor(_browsingYear);
    _syncCalendarMonths(_tempStart, _tempEnd);
  }

  void _syncCalendarMonths(DateTime start, DateTime end) {
    _startMonth = start.month;
    _startYear = start.year;
    if (start.year == end.year && start.month == end.month) {
      // Hiển thị tháng kế tiếp ở khung bên phải để tránh lặp 2 tháng giống nhau
      if (start.month == 12) {
        _endMonth = 1;
        _endYear = start.year + 1;
      } else {
        _endMonth = start.month + 1;
        _endYear = start.year;
      }
    } else {
      _endMonth = end.month;
      _endYear = end.year;
    }
  }

  void _openMonthPicker(int targetYear) {
    final clampedYear = _clampedBrowsingYear(targetYear);
    setState(() {
      _browsingYear = clampedYear;
      _yearPageStart = _yearPageStartFor(clampedYear);
      _viewMode = _CalendarViewMode.months;
    });
  }

  void _openYearPicker() {
    setState(() {
      _yearPageStart = _yearPageStartFor(_browsingYear);
      _viewMode = _CalendarViewMode.years;
    });
  }

  void _toggleSelectedRangeView() {
    if (_viewMode == _CalendarViewMode.days) {
      _openMonthPicker(_tempStart.year);
      return;
    }
    setState(() {
      _syncCalendarMonths(_tempStart, _tempEnd);
      _viewMode = _CalendarViewMode.days;
    });
  }

  void _onYearSelected(int year) {
    final today = _today;
    if (year > today.year) return;

    final start = DateTime(year, 1, 1);
    final end = (year == today.year) ? today : DateTime(year, 12, 31);

    setState(() {
      _tempStart = start;
      _tempEnd = end;
      _browsingYear = year;
      _yearPageStart = _yearPageStartFor(year);
      _syncCalendarMonths(start, end);
      _preset = _inferPresetFromRange(
        start,
        end,
        preferredPreset: year == today.year ? DateRangePreset.thisYear : null,
        nowProvider: widget.nowProvider,
      );
      _viewMode = _CalendarViewMode.months;
    });
  }

  void _onMonthSelected(int year, int month) {
    final today = _today;
    if (year > today.year || (year == today.year && month > today.month)) {
      return;
    }

    final start = DateTime(year, month, 1);
    final end = (year == today.year && month == today.month)
        ? today
        : DateTime(year, month + 1, 0);

    setState(() {
      _tempStart = start;
      _tempEnd = end;
      _browsingYear = year;
      _yearPageStart = _yearPageStartFor(year);
      _syncCalendarMonths(start, end);
      _preset = _inferPresetFromRange(
        start,
        end,
        preferredPreset: (year == today.year && month == today.month)
            ? DateRangePreset.thisMonth
            : null,
        nowProvider: widget.nowProvider,
      );
      _viewMode = _CalendarViewMode.days;
    });
  }

  void _applyPreset(DateRangePreset preset) {
    final range = _rangeForPreset(preset, nowProvider: widget.nowProvider);

    setState(() {
      _preset = preset;
      _tempStart = range.start;
      _tempEnd = range.end;
      _browsingYear = _clampedBrowsingYear(range.start.year);
      _yearPageStart = _yearPageStartFor(_browsingYear);
      _viewMode = _CalendarViewMode.days;
      _syncCalendarMonths(range.start, range.end);
    });
  }

  void _onDatePicked(DateTime date) {
    final picked = _dateOnly(date);
    setState(() {
      _preset = null;
      if (!_isSameDay(_tempStart, _tempEnd)) {
        // Đang có khoảng nhiều ngày: lần click tiếp theo bắt đầu khoảng mới
        _tempStart = picked;
        _tempEnd = picked;
      } else if (picked.isBefore(_tempStart)) {
        _tempEnd = _tempStart;
        _tempStart = picked;
      } else {
        _tempEnd = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      alignment: Alignment.topRight,
      insetPadding: const EdgeInsets.only(top: 60, right: 32, left: 32, bottom: 32),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.getBorder(context), width: 1),
      ),
      elevation: 8,
      backgroundColor: AppColors.getSurface(context),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Body 2 Cột (tự xuống dòng trên màn hình hẹp)
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 560) {
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildPresetsSidebar(isCompact: false),
                          Expanded(
                            child: _buildCalendarsPanel(twoColumns: true),
                          ),
                        ],
                      ),
                    );
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildPresetsSidebar(isCompact: true),
                      _buildCalendarsPanel(twoColumns: false),
                    ],
                  );
                },
              ),

              // Footer: Hủy & Áp Dụng
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.getBackground(context),
                  border: Border(top: BorderSide(color: AppColors.getBorder(context))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.getTextSecondary(context),
                        side: BorderSide(color: AppColors.getBorderStrong(context)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      child: const Text('Hủy', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop(
                          _DatePickerResult(
                            range: DateTimeRange(start: _tempStart, end: _tempEnd),
                            preset: _preset,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0052CC),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        elevation: 0,
                      ),
                      child: const Text('Áp dụng', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPresetsSidebar({required bool isCompact}) {
    if (isCompact) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.getBackground(context),
          border: Border(bottom: BorderSide(color: AppColors.getBorder(context))),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CHỌN NHANH',
              style: AppTypography.labelSmall(color: AppColors.getTextSecondary(context)).copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final p in DateRangePreset.values) _buildPresetItem(p, isCompact: true),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      width: 140,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.getBackground(context),
        border: Border(
          right: BorderSide(color: AppColors.getBorder(context)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Text(
              'CHỌN NHANH',
              style: AppTypography.labelSmall(color: AppColors.getTextSecondary(context)).copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 6),
          for (final p in DateRangePreset.values) _buildPresetItem(p, isCompact: false),
        ],
      ),
    );
  }

  Widget _buildPresetItem(DateRangePreset p, {required bool isCompact}) {
    final isSelected = _preset == p;
    final isDark = AppColors.isDark(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _applyPreset(p),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: isCompact ? 6 : 8),
          margin: isCompact ? EdgeInsets.zero : const EdgeInsets.only(bottom: 2),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF0052CC) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            p.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected
                  ? Colors.white
                  : (isDark ? AppColors.darkTextPrimary : const Color(0xFF334155)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarsPanel({required bool twoColumns}) {
    final isDark = AppColors.isDark(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildCalendarContent(twoColumns: twoColumns),
          const SizedBox(height: 12),
          Divider(height: 1, color: AppColors.getBorder(context)),
          const SizedBox(height: 8),
          // Nhãn Khoảng Thời Gian Đã Chọn (bấm được để mở lưới Tháng hoặc quay lại lưới Ngày)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              Text(
                'Khoảng thời gian đã chọn:',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.getTextSecondary(context),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const ValueKey('selected_range_drill_trigger'),
                  onTap: _toggleSelectedRangeView,
                  borderRadius: AppDimensions.borderRadiusSm,
                  hoverColor: AppColors.getSurfaceHover(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_formatShortDate(_tempStart)} – ${_formatShortDate(_tempEnd)}',
                          style: AppTypography.monoCode(
                            color: isDark
                                ? const Color(0xFF60A5FA)
                                : AppColors.primary,
                            fontSize: 12,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          _viewMode == _CalendarViewMode.days
                              ? Icons.keyboard_arrow_down_rounded
                              : Icons.keyboard_arrow_up_rounded,
                          size: 16,
                          color: isDark
                              ? const Color(0xFF60A5FA)
                              : AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarContent({required bool twoColumns}) {
    switch (_viewMode) {
      case _CalendarViewMode.days:
        if (twoColumns) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildMonthCalendar(
                  year: _startYear,
                  month: _startMonth,
                  isLeft: true,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildMonthCalendar(
                  year: _endYear,
                  month: _endMonth,
                  isLeft: false,
                ),
              ),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildMonthCalendar(
              year: _startYear,
              month: _startMonth,
              isLeft: true,
            ),
            const SizedBox(height: 16),
            _buildMonthCalendar(
              year: _endYear,
              month: _endMonth,
              isLeft: false,
            ),
          ],
        );
      case _CalendarViewMode.months:
        return _buildMonthPickerPanel();
      case _CalendarViewMode.years:
        return _buildYearPickerPanel();
    }
  }

  Widget _buildPeriodGridCell({
    required Key key,
    required String label,
    required bool isFuture,
    required bool isBoundary,
    required bool inRange,
    required bool isCurrent,
    required VoidCallback? onTap,
  }) {
    final Color backgroundColor;
    final Color textColor;
    final FontWeight fontWeight;
    final BoxBorder? border;

    if (isFuture) {
      backgroundColor = Colors.transparent;
      textColor = AppColors.getTextMuted(context).withValues(alpha: 0.45);
      fontWeight = FontWeight.w500;
      border = null;
    } else if (isBoundary) {
      backgroundColor = AppColors.primary;
      textColor = AppColors.textOnPrimary;
      fontWeight = FontWeight.w700;
      border = null;
    } else if (inRange) {
      backgroundColor = AppColors.getPrimaryContainer(context);
      textColor = AppColors.getPrimaryText(context);
      fontWeight = FontWeight.w600;
      border = null;
    } else {
      backgroundColor = Colors.transparent;
      textColor = AppColors.getTextPrimary(context);
      fontWeight = FontWeight.w500;
      border = isCurrent
          ? Border.all(
              color: AppColors.primary.withValues(alpha: 0.55),
              width: 1,
            )
          : null;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: key,
        onTap: isFuture ? null : onTap,
        borderRadius: AppDimensions.borderRadiusMd,
        hoverColor: isFuture || isBoundary
            ? Colors.transparent
            : AppColors.getSurfaceHover(context),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: AppDimensions.borderRadiusMd,
            border: border,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: fontWeight,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMonthPickerPanel() {
    final today = _today;
    final canGoNextYear = _browsingYear < today.year;
    final startMonthKey = _tempStart.year * 12 + (_tempStart.month - 1);
    final endMonthKey = _tempEnd.year * 12 + (_tempEnd.month - 1);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _buildMonthNavButton(
              key: const ValueKey('month_picker_prev_year'),
              icon: Icons.chevron_left,
              onPressed: () {
                setState(() {
                  _browsingYear--;
                  _yearPageStart = _yearPageStartFor(_browsingYear);
                });
              },
            ),
            Expanded(
              child: Center(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const ValueKey('month_picker_year_header'),
                    onTap: _openYearPicker,
                    borderRadius: AppDimensions.borderRadiusSm,
                    hoverColor: AppColors.getSurfaceHover(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$_browsingYear',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.getTextPrimary(context),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: AppColors.getTextSecondary(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _buildMonthNavButton(
              key: const ValueKey('month_picker_next_year'),
              icon: Icons.chevron_right,
              onPressed: canGoNextYear
                  ? () {
                      setState(() {
                        _browsingYear++;
                        _yearPageStart = _yearPageStartFor(_browsingYear);
                      });
                    }
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Lưới tĩnh 3x4 cho 12 tháng (an toàn bên trong IntrinsicHeight)
        Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (rowIndex) {
            return Padding(
              padding: EdgeInsets.only(bottom: rowIndex < 2 ? 10 : 0),
              child: Row(
                children: List.generate(4, (colIndex) {
                  final month = rowIndex * 4 + colIndex + 1;
                  final isFuture = _browsingYear > today.year ||
                      (_browsingYear == today.year && month > today.month);
                  final monthKey = _browsingYear * 12 + (month - 1);
                  final isBoundary = !isFuture &&
                      (monthKey == startMonthKey || monthKey == endMonthKey);
                  final inRange = !isFuture &&
                      monthKey > startMonthKey &&
                      monthKey < endMonthKey;
                  final isCurrent =
                      _browsingYear == today.year && month == today.month;

                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: colIndex < 3 ? 8 : 0),
                      child: _buildPeriodGridCell(
                        key: ValueKey('month_cell_${_browsingYear}_$month'),
                        label: 'Tháng $month',
                        isFuture: isFuture,
                        isBoundary: isBoundary,
                        inRange: inRange,
                        isCurrent: isCurrent,
                        onTap: () => _onMonthSelected(_browsingYear, month),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildYearPickerPanel() {
    final today = _today;
    final canGoNextPage = _yearPageStart + 12 <= today.year;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _buildMonthNavButton(
              key: const ValueKey('year_picker_prev_page'),
              icon: Icons.chevron_left,
              onPressed: () {
                setState(() {
                  _yearPageStart -= 12;
                });
              },
            ),
            Expanded(
              child: Center(
                child: Text(
                  '$_yearPageStart – ${_yearPageStart + 11}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.getTextPrimary(context),
                  ),
                ),
              ),
            ),
            _buildMonthNavButton(
              key: const ValueKey('year_picker_next_page'),
              icon: Icons.chevron_right,
              onPressed: canGoNextPage
                  ? () {
                      setState(() {
                        _yearPageStart += 12;
                      });
                    }
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Lưới tĩnh 3x4 cho 12 năm (an toàn bên trong IntrinsicHeight)
        Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (rowIndex) {
            return Padding(
              padding: EdgeInsets.only(bottom: rowIndex < 2 ? 10 : 0),
              child: Row(
                children: List.generate(4, (colIndex) {
                  final year = _yearPageStart + rowIndex * 4 + colIndex;
                  final isFuture = year > today.year;
                  final isBoundary = !isFuture &&
                      (year == _tempStart.year || year == _tempEnd.year);
                  final inRange = !isFuture &&
                      year > _tempStart.year &&
                      year < _tempEnd.year;
                  final isCurrent = year == today.year;

                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: colIndex < 3 ? 8 : 0),
                      child: _buildPeriodGridCell(
                        key: ValueKey('year_cell_$year'),
                        label: '$year',
                        isFuture: isFuture,
                        isBoundary: isBoundary,
                        inRange: inRange,
                        isCurrent: isCurrent,
                        onTap: () => _onYearSelected(year),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildMonthNavButton({
    Key? key,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    final isDisabled = onPressed == null;
    return SizedBox(
      width: 28,
      height: 28,
      child: IconButton(
        key: key,
        icon: Icon(
          icon,
          size: 20,
          color: isDisabled
              ? AppColors.getTextMuted(context).withValues(alpha: 0.4)
              : AppColors.getTextSecondary(context),
        ),
        onPressed: onPressed,
        style: IconButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(28, 28),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );
  }

  Widget _buildMonthCalendar({required int year, required int month, required bool isLeft}) {
    final monthName = 'Tháng $month, $year';
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstWeekday = DateTime(year, month, 1).weekday; // 1 = T2, 7 = CN
    final isDark = AppColors.isDark(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Navigation Month Header
        Row(
          children: [
            if (isLeft)
              _buildMonthNavButton(
                icon: Icons.chevron_left,
                onPressed: () {
                  setState(() {
                    if (_startMonth == 1) {
                      _startMonth = 12;
                      _startYear--;
                    } else {
                      _startMonth--;
                    }
                  });
                },
              )
            else
              const SizedBox(width: 28),
            Expanded(
              child: Center(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _openMonthPicker(year),
                    borderRadius: AppDimensions.borderRadiusSm,
                    hoverColor: AppColors.getSurfaceHover(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              monthName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.getTextPrimary(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: AppColors.getTextSecondary(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (!isLeft)
              _buildMonthNavButton(
                icon: Icons.chevron_right,
                onPressed: () {
                  setState(() {
                    if (_endMonth == 12) {
                      _endMonth = 1;
                      _endYear++;
                    } else {
                      _endMonth++;
                    }
                  });
                },
              )
            else
              const SizedBox(width: 28),
          ],
        ),
        const SizedBox(height: 8),
        // Day-of-Week Row
        const Row(
          children: [
            _DayOfWeekLabel('T2'),
            _DayOfWeekLabel('T3'),
            _DayOfWeekLabel('T4'),
            _DayOfWeekLabel('T5'),
            _DayOfWeekLabel('T6'),
            _DayOfWeekLabel('T7'),
            _DayOfWeekLabel('CN'),
          ],
        ),
        const SizedBox(height: 6),
        // Lưới 6 tuần x 7 ngày tĩnh (không dùng GridView để an toàn bên trong IntrinsicHeight)
        Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(6, (weekIndex) {
            return Padding(
              padding: EdgeInsets.only(bottom: weekIndex < 5 ? 3 : 0),
              child: Row(
                children: List.generate(7, (dayIndex) {
                  final cellIndex = weekIndex * 7 + dayIndex;
                  final dayNumber = cellIndex - (firstWeekday - 1) + 1;
                  if (dayNumber < 1 || dayNumber > daysInMonth) {
                    return const Expanded(child: SizedBox(height: 30));
                  }

                  final current = DateTime(year, month, dayNumber);
                  final isStart = _isSameDay(current, _tempStart);
                  final isEnd = _isSameDay(current, _tempEnd);
                  final inRange = current.isAfter(_tempStart) && current.isBefore(_tempEnd);

                  BoxDecoration? decoration;
                  Color textColor = isDark ? AppColors.darkTextPrimary : const Color(0xFF1E293B);

                  if (isStart || isEnd) {
                    decoration = const BoxDecoration(
                      color: Color(0xFF0052CC),
                      shape: BoxShape.circle,
                    );
                    textColor = Colors.white;
                  } else if (inRange) {
                    decoration = BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1D4ED8).withValues(alpha: 0.25)
                          : const Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                    );
                    textColor = isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);
                  }

                  return Expanded(
                    child: SizedBox(
                      height: 30,
                      child: Center(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _onDatePicked(current),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: decoration,
                              alignment: Alignment.center,
                              child: Text(
                                '$dayNumber',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: (isStart || isEnd) ? FontWeight.w700 : FontWeight.w500,
                                  color: textColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _DayOfWeekLabel extends StatelessWidget {
  final String text;
  const _DayOfWeekLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }
}
