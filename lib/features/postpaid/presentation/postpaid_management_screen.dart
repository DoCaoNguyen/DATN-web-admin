import 'package:flutter/material.dart';
import '../../../core/utils/date_time_utils.dart';
import '../data/postpaid_admin_api_service.dart';
import '../models/postpaid_admin_models.dart';
import 'widgets/postpaid_overview_header.dart';
import 'widgets/postpaid_tab_views.dart';
import 'widgets/postpaid_wallet_detail_drawer.dart';

class PostpaidManagementScreen extends StatefulWidget {
  const PostpaidManagementScreen({super.key, required this.apiService});

  final PostpaidAdminApiService apiService;

  @override
  State<PostpaidManagementScreen> createState() =>
      _PostpaidManagementScreenState();
}

class _PostpaidManagementScreenState extends State<PostpaidManagementScreen> {
  static const int _walletsPageLimit = 20;
  static const int _entriesPageLimit = 25;

  int _tabIndex = 0; // 0 = Wallets, 1 = Unlock Requests, 2 = Global Ledger
  DateTime _lastUpdated = DateTime.now();

  PostpaidOverviewModel? _overview;
  bool _isOverviewLoading = false;
  String? _overviewError;

  // Wallets tab state
  final TextEditingController _walletSearchCtrl = TextEditingController();
  String _walletStatusFilter = 'ALL';
  String _walletSortOption = 'used_amount:desc';
  List<PostpaidWalletItem> _wallets = const [];
  int _walletsTotal = 0;
  int _walletsOffset = 0;
  int _walletsReqSeq = 0;
  bool _isWalletsLoading = false;
  String? _walletsError;

  // Unlock requests tab state
  final TextEditingController _unlockSearchCtrl = TextEditingController();
  String _unlockStatusFilter = 'PENDING';
  List<PostpaidUnlockRequestItem> _unlockRequests = const [];
  int _unlocksTotal = 0;
  int _unlocksOffset = 0;
  bool _isUnlocksLoading = false;
  String? _unlocksError;

  // Global ledger tab state
  final TextEditingController _entrySearchCtrl = TextEditingController();
  late DateTime _entryStartDate;
  late DateTime _entryEndDate;
  String _entryActionFilter = 'ALL';
  List<PostpaidEntryItem> _entries = const [];
  int _entriesTotal = 0;
  int _entriesUsageCount = 0;
  int _entriesOffset = 0;
  int _entriesReqSeq = 0;
  bool _isEntriesLoading = false;
  String? _entriesError;

  @override
  void initState() {
    super.initState();
    final defaultRange = currentMonthRangeInVietnam();
    _entryStartDate = defaultRange.start;
    _entryEndDate = defaultRange.end;
    _refreshAll();
  }

  @override
  void dispose() {
    _walletSearchCtrl.dispose();
    _unlockSearchCtrl.dispose();
    _entrySearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshAll({bool forceRefresh = false}) async {
    await Future.wait([
      _loadOverview(forceRefresh: forceRefresh),
      _loadWallets(forceRefresh: forceRefresh),
      _loadUnlockRequests(forceRefresh: forceRefresh),
      _loadEntries(forceRefresh: forceRefresh),
    ]);
    if (mounted) {
      setState(() => _lastUpdated = DateTime.now());
    }
  }

  Future<void> _loadOverview({bool forceRefresh = false}) async {
    setState(() {
      _isOverviewLoading = true;
      _overviewError = null;
    });
    try {
      final res = await widget.apiService.getOverview(
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _overview = res;
        _isOverviewLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _overviewError = e.toString().replaceFirst('Exception: ', '');
        _isOverviewLoading = false;
      });
    }
  }

  (String sortBy, String sortDir) _parseWalletSortOption(String option) {
    final parts = option.split(':');
    if (parts.length == 2 &&
        parts[0].isNotEmpty &&
        (parts[1] == 'asc' || parts[1] == 'desc')) {
      return (parts[0], parts[1]);
    }
    return ('used_amount', 'desc');
  }

  Future<void> _loadWallets({bool forceRefresh = false}) async {
    final seq = ++_walletsReqSeq;
    final (sortBy, sortDir) = _parseWalletSortOption(_walletSortOption);
    setState(() {
      _isWalletsLoading = true;
      _walletsError = null;
    });
    try {
      final res = await widget.apiService.listWallets(
        status: _walletStatusFilter,
        search: _walletSearchCtrl.text,
        sortBy: sortBy,
        sortDir: sortDir,
        limit: _walletsPageLimit,
        offset: _walletsOffset,
        forceRefresh: forceRefresh,
      );
      if (!mounted || seq != _walletsReqSeq) return;
      setState(() {
        _wallets = res.items;
        _walletsTotal = res.totalItems;
        _isWalletsLoading = false;
      });
    } catch (e) {
      if (!mounted || seq != _walletsReqSeq) return;
      setState(() {
        _walletsError = e.toString().replaceFirst('Exception: ', '');
        _isWalletsLoading = false;
      });
    }
  }

  Future<void> _loadUnlockRequests({bool forceRefresh = false}) async {
    setState(() {
      _isUnlocksLoading = true;
      _unlocksError = null;
    });
    try {
      final res = await widget.apiService.listUnlockRequests(
        status: _unlockStatusFilter,
        search: _unlockSearchCtrl.text,
        limit: 20,
        offset: _unlocksOffset,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _unlockRequests = res.items;
        _unlocksTotal = res.totalItems;
        _isUnlocksLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _unlocksError = e.toString().replaceFirst('Exception: ', '');
        _isUnlocksLoading = false;
      });
    }
  }

  Future<void> _loadEntries({bool forceRefresh = false}) async {
    final seq = ++_entriesReqSeq;
    setState(() {
      _isEntriesLoading = true;
      _entriesError = null;
    });
    try {
      final res = await widget.apiService.listEntries(
        action: _entryActionFilter,
        startDate: formatApiDate(_entryStartDate),
        endDate: formatApiDate(_entryEndDate),
        search: _entrySearchCtrl.text,
        limit: _entriesPageLimit,
        offset: _entriesOffset,
        forceRefresh: forceRefresh,
      );
      if (!mounted || seq != _entriesReqSeq) return;
      setState(() {
        _entries = res.items;
        _entriesTotal = res.totalItems;
        _entriesUsageCount = res.usageCount ?? 0;
        _isEntriesLoading = false;
      });
    } catch (e) {
      if (!mounted || seq != _entriesReqSeq) return;
      setState(() {
        _entriesError = e.toString().replaceFirst('Exception: ', '');
        _isEntriesLoading = false;
      });
    }
  }

  void _openWalletDrawer(String userId) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Đóng ngăn chi tiết',
      barrierColor: Colors.black54,
      pageBuilder: (dialogCtx, animation, secondaryAnimation) {
        return PostpaidWalletDetailDrawer(
          userId: userId,
          apiService: widget.apiService,
          onMutated: () => _refreshAll(forceRefresh: true),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _overview?.pendingUnlockRequestsCount ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PostpaidOverviewHeader(
            lastUpdated: _lastUpdated,
            overview: _overview,
            isOverviewLoading: _isOverviewLoading,
            overviewError: _overviewError,
            tabIndex: _tabIndex,
            walletsTotal: _walletsTotal,
            pendingCount: pendingCount,
            onSelectTab: (next) => setState(() => _tabIndex = next),
            onRefresh: () => _refreshAll(forceRefresh: true),
          ),
          const SizedBox(height: 16),
          if (_tabIndex == 0)
            PostpaidWalletsTabView(
              searchController: _walletSearchCtrl,
              statusFilter: _walletStatusFilter,
              sortBy: _walletSortOption,
              wallets: _wallets,
              totalItems: _walletsTotal,
              offset: _walletsOffset,
              pageLimit: _walletsPageLimit,
              isLoading: _isWalletsLoading,
              error: _walletsError,
              onSearchSubmit: () {
                _walletsOffset = 0;
                _loadWallets(forceRefresh: true);
              },
              onStatusChanged: (next) {
                setState(() {
                  _walletStatusFilter = next;
                  _walletsOffset = 0;
                });
                _loadWallets(forceRefresh: true);
              },
              onSortChanged: (next) {
                if (next == _walletSortOption) return;
                setState(() {
                  _walletSortOption = next;
                  _walletsOffset = 0;
                });
                _loadWallets(forceRefresh: true);
              },
              onOpenWallet: _openWalletDrawer,
              onPrevPage: _walletsOffset > 0 && !_isWalletsLoading
                  ? () {
                      setState(() {
                        _walletsOffset = (_walletsOffset - _walletsPageLimit)
                            .clamp(0, 1 << 30);
                      });
                      _loadWallets();
                    }
                  : null,
              onNextPage:
                  (_walletsOffset + _wallets.length) < _walletsTotal &&
                      !_isWalletsLoading
                  ? () {
                      setState(() {
                        _walletsOffset += _walletsPageLimit;
                      });
                      _loadWallets();
                    }
                  : null,
            )
          else if (_tabIndex == 1)
            PostpaidUnlockRequestsTabView(
              apiService: widget.apiService,
              searchController: _unlockSearchCtrl,
              statusFilter: _unlockStatusFilter,
              requests: _unlockRequests,
              totalItems: _unlocksTotal,
              isLoading: _isUnlocksLoading,
              error: _unlocksError,
              onSearchSubmit: () {
                _unlocksOffset = 0;
                _loadUnlockRequests(forceRefresh: true);
              },
              onStatusChanged: (next) {
                setState(() {
                  _unlockStatusFilter = next;
                  _unlocksOffset = 0;
                });
                _loadUnlockRequests(forceRefresh: true);
              },
              onReviewed: () => _refreshAll(forceRefresh: true),
            )
          else
            PostpaidEntriesTabView(
              searchController: _entrySearchCtrl,
              startDate: _entryStartDate,
              endDate: _entryEndDate,
              actionFilter: _entryActionFilter,
              entries: _entries,
              totalItems: _entriesTotal,
              usageCount: _entriesUsageCount,
              offset: _entriesOffset,
              pageLimit: _entriesPageLimit,
              isLoading: _isEntriesLoading,
              error: _entriesError,
              onSearchSubmit: () {
                _entriesOffset = 0;
                _loadEntries(forceRefresh: true);
              },
              onDateRangeChanged: (start, end) {
                setState(() {
                  _entryStartDate = start;
                  _entryEndDate = end;
                  _entriesOffset = 0;
                });
                _loadEntries(forceRefresh: true);
              },
              onActionChanged: (next) {
                setState(() {
                  _entryActionFilter = next;
                  _entriesOffset = 0;
                });
                _loadEntries(forceRefresh: true);
              },
              onOpenWallet: _openWalletDrawer,
              onPrevPage: _entriesOffset > 0 && !_isEntriesLoading
                  ? () {
                      setState(() {
                        _entriesOffset = (_entriesOffset - _entriesPageLimit)
                            .clamp(0, 1 << 30);
                      });
                      _loadEntries();
                    }
                  : null,
              onNextPage:
                  (_entriesOffset + _entries.length) < _entriesTotal &&
                      !_isEntriesLoading
                  ? () {
                      setState(() {
                        _entriesOffset += _entriesPageLimit;
                      });
                      _loadEntries();
                    }
                  : null,
            ),
        ],
      ),
    );
  }
}
