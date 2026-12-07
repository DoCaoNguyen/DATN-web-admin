import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_time_utils.dart';
import '../data/audit_logs_api_service.dart';
import '../models/audit_logs_models.dart';
import 'widgets/audit_action_detail_drawer.dart';
import 'widgets/audit_actions_tab.dart';
import 'widgets/audit_change_diff_drawer.dart';
import 'widgets/audit_changes_tab.dart';

class AuditLogsScreen extends StatefulWidget {
  final AuditLogsApiService apiService;
  final bool isActive;
  final Duration autoRefreshInterval;
  final DateTime Function()? nowProvider;

  const AuditLogsScreen({
    super.key,
    required this.apiService,
    this.isActive = true,
    this.autoRefreshInterval = const Duration(seconds: 30),
    this.nowProvider,
  });

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  static const int _pageLimit = 20;

  int _tabIndex = 0; // 0 = Actions (MongoDB), 1 = Changes (PostgreSQL)
  bool _changesLoadedOnce = false;
  List<AuditActorItem> _actors = const [];
  bool _autoRefreshEnabled = true;
  DateTime? _lastSyncTime;
  Timer? _autoSyncTimer;

  // Tab 1 state (Actions)
  late DateTime _actionsStartDate;
  late DateTime _actionsEndDate;
  String _actionsSearch = '';
  String _actionsIp = '';
  String _actionsAdminId = 'ALL';
  String _actionsModule = 'ALL';
  String _actionsCategory = 'ALL';
  String _actionsOutcome = 'ALL';
  bool _excludeSelfRead = true;
  int _actionsPage = 1;
  int _actionsResetCounter = 0;
  final TextEditingController _ipController = TextEditingController();
  Timer? _actionsDebounce;

  bool _isActionsLoading = false;
  bool _isActionsInFlight = false;
  int _actionsRequestId = 0;
  String? _actionsError;
  AuditPaginatedResult<AuditActionLogItem> _actionsPageData =
      AuditPaginatedResult<AuditActionLogItem>.empty(limit: _pageLimit);

  // Tab 2 state (Changes)
  late DateTime _changesStartDate;
  late DateTime _changesEndDate;
  String _changesSearch = '';
  String _changesAdminId = 'ALL';
  String _changesActionGroup = 'ALL';
  int _changesPage = 1;
  int _changesResetCounter = 0;
  Timer? _changesDebounce;

  bool _isChangesLoading = false;
  bool _isChangesInFlight = false;
  int _changesRequestId = 0;
  String? _changesError;
  AuditPaginatedResult<AuditChangeLogItem> _changesPageData =
      AuditPaginatedResult<AuditChangeLogItem>.empty(limit: _pageLimit);

  DateTime _currentNow() => widget.nowProvider?.call() ?? DateTime.now();

  bool _isEndDateBeforeTodayInVietnam(DateTime endDate) {
    final vnNow = nowInVietnam(_currentNow());
    final todayVn = DateTime(vnNow.year, vnNow.month, vnNow.day);
    final normalizedEnd = DateTime(endDate.year, endDate.month, endDate.day);
    return normalizedEnd.isBefore(todayVn);
  }

  int get _activeTabPage => _tabIndex == 0 ? _actionsPage : _changesPage;

  DateTime get _activeTabEndDate =>
      _tabIndex == 0 ? _actionsEndDate : _changesEndDate;

  bool get _isActiveTabInFlight =>
      _tabIndex == 0 ? _isActionsInFlight : _isChangesInFlight;

  bool _isTabAutoSyncEligible(int tabIndex) {
    if (!widget.isActive || !_autoRefreshEnabled) return false;
    if (tabIndex == 0) {
      return _actionsPage == 1 &&
          !_isEndDateBeforeTodayInVietnam(_actionsEndDate);
    }
    return _changesLoadedOnce &&
        _changesPage == 1 &&
        !_isEndDateBeforeTodayInVietnam(_changesEndDate);
  }

  @override
  void initState() {
    super.initState();
    final defaultRange = currentMonthRangeInVietnam(_currentNow());
    _actionsStartDate = defaultRange.start;
    _actionsEndDate = defaultRange.end;
    _changesStartDate = defaultRange.start;
    _changesEndDate = defaultRange.end;
    _loadActors();
    _loadTab1();
    if (widget.isActive && _autoRefreshEnabled) {
      _startAutoSyncTimer();
    }
  }

  @override
  void didUpdateWidget(covariant AuditLogsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final becameActive = !oldWidget.isActive && widget.isActive;
    final becameInactive = oldWidget.isActive && !widget.isActive;
    final intervalChanged =
        oldWidget.autoRefreshInterval != widget.autoRefreshInterval;

    if (becameInactive) {
      _stopAutoSyncTimer();
    } else if (becameActive) {
      if (_autoRefreshEnabled) {
        _startAutoSyncTimer();
      }
      if (_isTabAutoSyncEligible(_tabIndex) && !_isActiveTabInFlight) {
        _triggerSilentSync();
      }
    } else if (intervalChanged && widget.isActive && _autoRefreshEnabled) {
      _startAutoSyncTimer();
    }
  }

  void _startAutoSyncTimer() {
    _autoSyncTimer?.cancel();
    if (!widget.isActive || !_autoRefreshEnabled) return;
    _autoSyncTimer = Timer.periodic(widget.autoRefreshInterval, (_) {
      if (!mounted) return;
      if (_isTabAutoSyncEligible(_tabIndex) && !_isActiveTabInFlight) {
        _triggerSilentSync();
      }
    });
  }

  void _stopAutoSyncTimer() {
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
  }

  void _triggerSilentSync() {
    if (_tabIndex == 0) {
      _loadTab1(
        forceRefresh: true,
        isSilent: true,
        isBackgroundPoll: true,
      );
    } else if (_changesLoadedOnce) {
      _loadTab2(
        forceRefresh: true,
        isSilent: true,
        isBackgroundPoll: true,
      );
    }
  }

  void _toggleAutoRefresh(bool enabled) {
    if (_autoRefreshEnabled == enabled) return;
    setState(() => _autoRefreshEnabled = enabled);
    if (enabled) {
      if (widget.isActive) {
        _startAutoSyncTimer();
        if (_isTabAutoSyncEligible(_tabIndex) && !_isActiveTabInFlight) {
          _triggerSilentSync();
        }
      }
    } else {
      _stopAutoSyncTimer();
    }
  }

  @override
  void dispose() {
    _stopAutoSyncTimer();
    _actionsDebounce?.cancel();
    _changesDebounce?.cancel();
    _ipController.dispose();
    super.dispose();
  }

  Future<void> _loadActors({bool forceRefresh = false}) async {
    try {
      final list = await widget.apiService.listActors(
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() => _actors = list);
    } catch (_) {
      // Bộ lọc Admin là bổ trợ; giữ danh sách rỗng thay vì chặn màn hình
    }
  }

  Future<void> _loadTab1({
    bool forceRefresh = false,
    bool isSilent = false,
    bool isBackgroundPoll = false,
  }) async {
    final requestId = ++_actionsRequestId;
    _isActionsInFlight = true;
    if (!isSilent) {
      setState(() {
        _isActionsLoading = true;
        _actionsError = null;
      });
    }

    try {
      final res = await widget.apiService.listActions(
        startDate: _actionsStartDate,
        endDate: _actionsEndDate,
        adminId: _actionsAdminId,
        module: _actionsModule,
        category: _actionsCategory,
        outcome: _actionsOutcome,
        ip: _actionsIp,
        search: _actionsSearch,
        excludeSelfRead: _excludeSelfRead,
        page: _actionsPage,
        limit: _pageLimit,
        forceRefresh: forceRefresh,
        isBackgroundPoll: isBackgroundPoll,
      );
      if (!mounted || requestId != _actionsRequestId) return;
      setState(() {
        _actionsPageData = res;
        _actionsError = null;
        _isActionsLoading = false;
        _isActionsInFlight = false;
        _lastSyncTime = _currentNow();
      });
    } catch (e) {
      if (!mounted || requestId != _actionsRequestId) return;
      if (isSilent) {
        _isActionsInFlight = false;
        return;
      }
      setState(() {
        _actionsError = e.toString().replaceFirst('Exception: ', '');
        _isActionsLoading = false;
        _isActionsInFlight = false;
      });
    }
  }

  Future<void> _loadTab2({
    bool forceRefresh = false,
    bool isSilent = false,
    bool isBackgroundPoll = false,
  }) async {
    _changesLoadedOnce = true;
    final requestId = ++_changesRequestId;
    _isChangesInFlight = true;
    if (!isSilent) {
      setState(() {
        _isChangesLoading = true;
        _changesError = null;
      });
    }
    try {
      final res = await widget.apiService.listChanges(
        startDate: _changesStartDate,
        endDate: _changesEndDate,
        adminId: _changesAdminId,
        actionGroup: _changesActionGroup,
        search: _changesSearch,
        page: _changesPage,
        limit: _pageLimit,
        forceRefresh: forceRefresh,
        isBackgroundPoll: isBackgroundPoll,
      );
      if (!mounted || requestId != _changesRequestId) return;
      setState(() {
        _changesPageData = res;
        _changesError = null;
        _isChangesLoading = false;
        _isChangesInFlight = false;
        _lastSyncTime = _currentNow();
      });
    } catch (e) {
      if (!mounted || requestId != _changesRequestId) return;
      if (isSilent) {
        _isChangesInFlight = false;
        return;
      }
      setState(() {
        _changesError = e.toString().replaceFirst('Exception: ', '');
        _isChangesLoading = false;
        _isChangesInFlight = false;
      });
    }
  }

  void _selectTab(int idx) {
    if (_tabIndex == idx) return;
    setState(() => _tabIndex = idx);
    if (idx == 1 && !_changesLoadedOnce) {
      _loadTab2();
    } else if (_isTabAutoSyncEligible(idx)) {
      if (idx == 0 && !_isActionsInFlight) {
        _loadTab1(
          forceRefresh: true,
          isSilent: true,
          isBackgroundPoll: true,
        );
      } else if (idx == 1 && !_isChangesInFlight) {
        _loadTab2(
          forceRefresh: true,
          isSilent: true,
          isBackgroundPoll: true,
        );
      }
    }
  }

  void _scheduleTab1Reload() {
    _actionsDebounce?.cancel();
    _actionsDebounce = Timer(const Duration(milliseconds: 280), () {
      if (mounted) _loadTab1();
    });
  }

  void _scheduleTab2Reload() {
    _changesDebounce?.cancel();
    _changesDebounce = Timer(const Duration(milliseconds: 280), () {
      if (mounted) _loadTab2();
    });
  }

  void _resetTab1Filters() {
    final defaultRange = currentMonthRangeInVietnam(_currentNow());
    _actionsDebounce?.cancel();
    _ipController.clear();
    setState(() {
      _actionsStartDate = defaultRange.start;
      _actionsEndDate = defaultRange.end;
      _actionsSearch = '';
      _actionsIp = '';
      _actionsAdminId = 'ALL';
      _actionsModule = 'ALL';
      _actionsCategory = 'ALL';
      _actionsOutcome = 'ALL';
      _excludeSelfRead = true;
      _actionsPage = 1;
      _actionsResetCounter++;
    });
    _loadTab1();
  }

  void _resetTab2Filters() {
    final defaultRange = currentMonthRangeInVietnam(_currentNow());
    _changesDebounce?.cancel();
    setState(() {
      _changesStartDate = defaultRange.start;
      _changesEndDate = defaultRange.end;
      _changesSearch = '';
      _changesAdminId = 'ALL';
      _changesActionGroup = 'ALL';
      _changesPage = 1;
      _changesResetCounter++;
    });
    _loadTab2();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.paddingCanvas),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeaderBar(context),
          const SizedBox(height: AppDimensions.spaceMd),
          IndexedStack(
            index: _tabIndex,
            children: [
              AuditActionsTab(
                startDate: _actionsStartDate,
                endDate: _actionsEndDate,
                selectedAdminId: _actionsAdminId,
                selectedModule: _actionsModule,
                selectedCategory: _actionsCategory,
                selectedOutcome: _actionsOutcome,
                excludeSelfRead: _excludeSelfRead,
                resetCounter: _actionsResetCounter,
                ipController: _ipController,
                actors: _actors,
                isListLoading: _isActionsLoading,
                errorMessage: _actionsError,
                pageData: _actionsPageData,
                onDateRangeSelected: (start, end) {
                  setState(() {
                    _actionsStartDate = start;
                    _actionsEndDate = end;
                    _actionsPage = 1;
                  });
                  _loadTab1();
                },
                onSearchChanged: (value) {
                  _actionsSearch = value.trim();
                  _actionsPage = 1;
                  _scheduleTab1Reload();
                },
                onIpSubmitted: (value) {
                  _actionsIp = value.trim();
                  _actionsPage = 1;
                  _scheduleTab1Reload();
                },
                onAdminChanged: (value) {
                  setState(() {
                    _actionsAdminId = value;
                    _actionsPage = 1;
                  });
                  _loadTab1();
                },
                onModuleChanged: (value) {
                  setState(() {
                    _actionsModule = value;
                    _actionsPage = 1;
                  });
                  _loadTab1();
                },
                onCategoryChanged: (value) {
                  setState(() {
                    _actionsCategory = value;
                    _actionsPage = 1;
                  });
                  _loadTab1();
                },
                onOutcomeChanged: (value) {
                  setState(() {
                    _actionsOutcome = value;
                    _actionsPage = 1;
                  });
                  _loadTab1();
                },
                onExcludeSelfReadChanged: (value) {
                  setState(() {
                    _excludeSelfRead = value;
                    _actionsPage = 1;
                  });
                  _loadTab1();
                },
                onResetFilters: _resetTab1Filters,
                onRefresh: () {
                  _loadActors(forceRefresh: true);
                  _loadTab1(forceRefresh: true);
                },
                onPreviousPage: () {
                  if (_actionsPage > 1) {
                    setState(() => _actionsPage--);
                    _loadTab1();
                  }
                },
                onNextPage: () {
                  if (_actionsPage < _actionsPageData.totalPages) {
                    setState(() => _actionsPage++);
                    _loadTab1();
                  }
                },
                onRowTap: (item) => showAuditActionDetailDrawer(
                  context,
                  initialItem: item,
                  apiService: widget.apiService,
                ),
              ),
              AuditChangesTab(
                startDate: _changesStartDate,
                endDate: _changesEndDate,
                selectedAdminId: _changesAdminId,
                selectedActionGroup: _changesActionGroup,
                resetCounter: _changesResetCounter,
                actors: _actors,
                isLoading: _isChangesLoading,
                errorMessage: _changesError,
                pageData: _changesPageData,
                onDateRangeSelected: (start, end) {
                  setState(() {
                    _changesStartDate = start;
                    _changesEndDate = end;
                    _changesPage = 1;
                  });
                  _loadTab2();
                },
                onSearchChanged: (value) {
                  _changesSearch = value.trim();
                  _changesPage = 1;
                  _scheduleTab2Reload();
                },
                onAdminChanged: (value) {
                  setState(() {
                    _changesAdminId = value;
                    _changesPage = 1;
                  });
                  _loadTab2();
                },
                onActionGroupChanged: (value) {
                  setState(() {
                    _changesActionGroup = value;
                    _changesPage = 1;
                  });
                  _loadTab2();
                },
                onResetFilters: _resetTab2Filters,
                onRefresh: () {
                  _loadActors(forceRefresh: true);
                  _loadTab2(forceRefresh: true);
                },
                onPreviousPage: () {
                  if (_changesPage > 1) {
                    setState(() => _changesPage--);
                    _loadTab2();
                  }
                },
                onNextPage: () {
                  if (_changesPage < _changesPageData.totalPages) {
                    setState(() => _changesPage++);
                    _loadTab2();
                  }
                },
                onRowTap: (item) =>
                    showAuditChangeDiffDrawer(context, item: item),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBar(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        _buildTabSwitcher(context),
        _buildAutoSyncControl(context),
      ],
    );
  }

  Widget _buildAutoSyncControl(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isPausedByPage = _autoRefreshEnabled && _activeTabPage > 1;
    final bool isPausedByHistory =
        _autoRefreshEnabled &&
        !isPausedByPage &&
        _isEndDateBeforeTodayInVietnam(_activeTabEndDate);
    final bool isPollingActive =
        _autoRefreshEnabled && !isPausedByPage && !isPausedByHistory;

    final String statusLabel;
    final Color dotColor;
    final Color badgeBg;
    final Color badgeBorder;
    final Color badgeText;

    if (!_autoRefreshEnabled) {
      statusLabel = 'Tự động cập nhật: Tắt';
      dotColor = isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
      badgeBg = AppColors.getSurface(context);
      badgeBorder = AppColors.getBorder(context);
      badgeText = AppColors.getTextSecondary(context);
    } else if (isPausedByPage) {
      statusLabel = 'Tạm dừng tự động • Trang $_activeTabPage';
      dotColor = const Color(0xFFD97706);
      badgeBg = isDark
          ? const Color(0xFF78350F).withValues(alpha: 0.35)
          : const Color(0xFFFFFBEB);
      badgeBorder = isDark
          ? const Color(0xFF92400E)
          : const Color(0xFFFDE68A);
      badgeText = isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
    } else if (isPausedByHistory) {
      statusLabel = 'Tạm dừng tự động • Dữ liệu lịch sử';
      dotColor = const Color(0xFFD97706);
      badgeBg = isDark
          ? const Color(0xFF78350F).withValues(alpha: 0.35)
          : const Color(0xFFFFFBEB);
      badgeBorder = isDark
          ? const Color(0xFF92400E)
          : const Color(0xFFFDE68A);
      badgeText = isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
    } else {
      final syncSuffix = _lastSyncTime != null
          ? ' • ${formatTimeShort(_lastSyncTime!)}'
          : '';
      statusLabel =
          'Tự động cập nhật (${widget.autoRefreshInterval.inSeconds}s)$syncSuffix';
      dotColor = const Color(0xFF2563EB);
      badgeBg = isDark
          ? const Color(0xFF1E3A8A).withValues(alpha: 0.4)
          : const Color(0xFFEFF6FF);
      badgeBorder = isDark
          ? const Color(0xFF1E40AF)
          : const Color(0xFFBFDBFE);
      badgeText = isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 6,
      children: [
        Container(
          key: const Key('audit-auto-sync-badge'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: badgeBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                statusLabel,
                style: AppTypography.labelSmall(color: badgeText).copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.only(left: 10, right: 4, top: 2, bottom: 2),
          decoration: BoxDecoration(
            color: AppColors.getSurface(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isPollingActive
                  ? badgeBorder
                  : AppColors.getBorder(context),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Tự động cập nhật',
                style: AppTypography.labelSmall(
                  color: AppColors.getTextPrimary(context),
                ).copyWith(fontWeight: FontWeight.w500, fontSize: 12),
              ),
              const SizedBox(width: 4),
              SizedBox(
                height: 28,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: Switch(
                    key: const Key('audit-auto-refresh-switch'),
                    value: _autoRefreshEnabled,
                    onChanged: _toggleAutoRefresh,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabSwitcher(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.getSegmentTrackBg(context),
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.getSegmentTrackBorder(context)),
      ),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          _SegmentTabButton(
            label: 'Nhật ký truy vấn & thao tác',
            icon: Icons.radar_rounded,
            selected: _tabIndex == 0,
            onTap: () => _selectTab(0),
          ),
          _SegmentTabButton(
            label: 'Lịch sử thay đổi dữ liệu',
            icon: Icons.compare_arrows_rounded,
            selected: _tabIndex == 1,
            onTap: () => _selectTab(1),
          ),
        ],
      ),
    );
  }
}

class _SegmentTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.getActiveSegmentBg(context)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? Colors.white
                    : AppColors.getTextSecondary(context),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: AppTypography.bodySmall(
                  color: selected
                      ? Colors.white
                      : AppColors.getTextPrimary(context),
                ).copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
