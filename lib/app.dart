import 'dart:async';
import 'package:flutter/material.dart';
import 'core/cache/admin_read_cache.dart';
import 'core/network/authenticated_http_client.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_theme_controller.dart';
import 'core/widgets/app_shell.dart';
import 'core/widgets/sidebar.dart';
import 'features/auth/data/auth_api_service.dart';
import 'features/auth/data/admin_session_coordinator.dart';
import 'features/auth/data/admin_refresh_lock.dart';
import 'features/auth/data/admin_session_events.dart';
import 'features/auth/data/auth_storage_service.dart';
import 'features/auth/data/jwt_token_utils.dart';
import 'features/auth/models/admin_session_model.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/dashboard/data/dashboard_api_service.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/transaction/data/transaction_api_service.dart';
import 'features/transaction/models/transaction_model.dart';
import 'features/transaction/presentation/transaction_detail_screen.dart';
import 'features/transaction/presentation/transaction_list_screen.dart';
import 'features/user/data/user_api_service.dart';
import 'features/user/models/user_model.dart';
import 'features/user/presentation/user_list_screen.dart';
import 'features/merchant/data/merchant_api_service.dart';
import 'features/merchant/presentation/merchant_screen.dart';
import 'features/fees/data/fee_api_service.dart';
import 'features/fees/presentation/fee_config_screen.dart';
import 'features/reports/data/report_api_service.dart';
import 'features/reports/presentation/reports_screen.dart';
import 'features/system_configs/data/system_config_api_service.dart';
import 'features/postpaid/data/postpaid_admin_api_service.dart';
import 'features/postpaid/presentation/postpaid_management_screen.dart';
import 'features/audit_logs/data/audit_logs_api_service.dart';
import 'features/audit_logs/presentation/audit_logs_screen.dart';

class WebAdminApp extends StatefulWidget {
  final bool initialAuthenticated;
  final AdminSessionModel? initialSession;
  final DashboardApiService? dashboardApiService;
  final UserApiService? userApiService;
  final TransactionApiService? transactionApiService;
  final MerchantApiService? merchantApiService;
  final FeeApiService? feeApiService;
  final SystemConfigApiService? systemConfigApiService;
  final PostpaidAdminApiService? postpaidAdminApiService;
  final ReportApiService? reportApiService;
  final AuditLogsApiService? auditLogsApiService;
  final AdminReadCache? readCache;
  final List<UserModel>? initialUsers;
  final AuthStorageService? authStorageService;
  final AuthApiService? authApiService;
  final AuthenticatedHttpClient? authenticatedHttpClient;
  final Stream<void>? sessionChanges;
  final AppThemeController? themeController;
  final ThemeMode? initialThemeMode;

  const WebAdminApp({
    super.key,
    this.initialAuthenticated = false,
    this.initialSession,
    this.dashboardApiService,
    this.userApiService,
    this.transactionApiService,
    this.merchantApiService,
    this.feeApiService,
    this.systemConfigApiService,
    this.postpaidAdminApiService,
    this.reportApiService,
    this.auditLogsApiService,
    this.readCache,
    this.initialUsers,
    this.authStorageService,
    this.authApiService,
    this.authenticatedHttpClient,
    this.sessionChanges,
    this.themeController,
    this.initialThemeMode,
  });

  @override
  State<WebAdminApp> createState() => _WebAdminAppState();
}

class _WebAdminAppState extends State<WebAdminApp> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late bool _isAuthenticated;
  late bool _isCheckingAuth;
  late AdminSessionModel? _adminSession;
  bool _authRecoveryError = false;
  late final AdminReadCache _readCache;
  late final AuthStorageService _authStorage;
  late final AuthApiService _authApiService;
  late final AdminSessionCoordinator _sessionCoordinator;
  late final AuthenticatedHttpClient _authHttpClient;
  late final UserApiService _userApiService;
  late final TransactionApiService _transactionApiService;
  late final MerchantApiService _merchantApiService;
  late final FeeApiService _feeApiService;
  late final SystemConfigApiService _systemConfigApiService;
  late final PostpaidAdminApiService _postpaidAdminApiService;
  late final ReportApiService _reportApiService;
  late final AuditLogsApiService _auditLogsApiService;
  late final AppThemeController _themeController;
  StreamSubscription<void>? _sessionChangesSubscription;
  AdminNavItem _currentItem = AdminNavItem.dashboard;
  final Set<AdminNavItem> _visitedTabs = <AdminNavItem>{AdminNavItem.dashboard};
  TransactionModel? _selectedTransaction;
  int _transactionRefreshTick = 0;

  @override
  void initState() {
    super.initState();
    _readCache = widget.readCache ?? AdminReadCache.instance;
    _authStorage = widget.authStorageService ?? AuthStorageService();
    _authApiService = widget.authApiService ?? AuthApiService();
    _sessionCoordinator = AdminSessionCoordinator(
      storage: _authStorage,
      authApi: _authApiService,
      onSessionUpdated: _handleSessionUpdated,
    );
    _authHttpClient =
        widget.authenticatedHttpClient ??
        AuthenticatedHttpClient(
          storageService: _authStorage,
          authApiService: _authApiService,
          refreshCoordinator: _sessionCoordinator,
          onSessionExpired: _handleSessionExpired,
          onSessionUpdated: _handleSessionUpdated,
        );
    _userApiService =
        widget.userApiService ??
        UserApiService(client: _authHttpClient, cache: _readCache);
    _transactionApiService =
        widget.transactionApiService ??
        TransactionApiService(client: _authHttpClient, cache: _readCache);
    _merchantApiService =
        widget.merchantApiService ??
        MerchantApiService(client: _authHttpClient, cache: _readCache);
    final sharedClient = widget.authenticatedHttpClient != null
        ? _authHttpClient
        : _transactionApiService.httpClient;
    final sharedToken = _transactionApiService.token;
    _feeApiService =
        widget.feeApiService ??
        FeeApiService(
          client: sharedClient,
          token: sharedToken,
          cache: _readCache,
        );
    _systemConfigApiService =
        widget.systemConfigApiService ??
        SystemConfigApiService(
          client: sharedClient,
          token: sharedToken,
          cache: _readCache,
        );
    _postpaidAdminApiService =
        widget.postpaidAdminApiService ??
        PostpaidAdminApiService(
          client: sharedClient,
          token: sharedToken,
          cache: _readCache,
        );
    _reportApiService =
        widget.reportApiService ??
        ReportApiService(
          client: sharedClient,
          token: sharedToken,
          cache: _readCache,
        );
    _auditLogsApiService =
        widget.auditLogsApiService ??
        AuditLogsApiService(
          client: sharedClient,
          token: sharedToken,
          cache: _readCache,
        );
    _themeController = widget.themeController ??
        AppThemeController(initialMode: widget.initialThemeMode ?? ThemeMode.light);
    _themeController.addListener(_onThemeChanged);
    if (widget.themeController == null && widget.initialThemeMode == null) {
      _initSavedTheme();
    }
    _isAuthenticated = widget.initialAuthenticated;
    _adminSession = widget.initialSession;
    _sessionChangesSubscription = (widget.sessionChanges ?? adminSessionChanges).listen((_) {
      _syncSessionFromAnotherTab();
    });
    if (widget.initialSession?.accessToken != null) {
      _setDefaultTokens(widget.initialSession!.accessToken);
    }

    if (_isAuthenticated) {
      _isCheckingAuth = false;
    } else {
      _isCheckingAuth = true;
      _checkExistingSession();
    }
  }

  @override
  void dispose() {
    _themeController.removeListener(_onThemeChanged);
    if (widget.themeController == null) {
      _themeController.dispose();
    }
    _sessionChangesSubscription?.cancel();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _initSavedTheme() async {
    final saved = await AppThemeController.loadSavedThemeMode();
    if (mounted && _themeController.value != saved) {
      await _themeController.setThemeMode(saved);
    }
  }

  void _resetWorkspaceAndCache() {
    _readCache.clearAll();
    _currentItem = AdminNavItem.dashboard;
    _visitedTabs
      ..clear()
      ..add(AdminNavItem.dashboard);
    _selectedTransaction = null;
  }

  void _setDefaultTokens(String? accessToken) {
    UserApiService.defaultToken = accessToken;
    TransactionApiService.defaultToken = accessToken;
    MerchantApiService.defaultToken = accessToken;
    DashboardApiService.defaultToken = accessToken;
  }

  void _handleSessionUpdated(AdminSessionModel session) {
    if (!mounted) return;
    _setDefaultTokens(session.accessToken);
    setState(() {
      _adminSession = session;
    });
  }

  Future<void> _syncSessionFromAnotherTab() async {
    final session = await _authStorage.getSession();
    if (!mounted) return;
    if (session == null) {
      _setDefaultTokens(null);
      setState(() {
        _adminSession = null;
        _isAuthenticated = false;
        _isCheckingAuth = false;
        _authRecoveryError = false;
        _resetWorkspaceAndCache();
      });
      return;
    }
    if (_adminSession?.refreshToken == session.refreshToken &&
        _adminSession?.accessToken == session.accessToken) {
      return;
    }
    try {
      final previousRefreshToken = _adminSession?.refreshToken;
      final adminInfo = await _authApiService.getMe(
        accessToken: session.accessToken,
      );
      if (!mounted) return;
      final latest = await _authStorage.getSession();
      if (latest?.refreshToken != session.refreshToken) return;
      final updated = session.copyWith(adminInfo: adminInfo);
      _setDefaultTokens(updated.accessToken);
      setState(() {
        _adminSession = updated;
        _isAuthenticated = true;
        _isCheckingAuth = false;
        _authRecoveryError = false;
        if (previousRefreshToken != updated.refreshToken) {
          _resetWorkspaceAndCache();
        }
      });
    } on AuthApiException catch (error) {
      if (error.statusCode == 401) {
        await _checkExistingSession();
      }
    }
  }

  void _handleSessionExpired() {
    if (!mounted) return;
    _setDefaultTokens(null);
    setState(() {
      _adminSession = null;
      _isAuthenticated = false;
      _resetWorkspaceAndCache();
    });
    _messengerKey.currentState?.showSnackBar(
      const SnackBar(
        content: Text(
          'Phiên làm việc đã hết hạn hoặc tài khoản bị khóa. Vui lòng đăng nhập lại.',
        ),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
        width: 480,
      ),
    );
  }

  Future<String?> _refreshSessionForRecovery(AdminSessionModel session) async {
    String refreshedToken;
    try {
      refreshedToken = await _sessionCoordinator.refreshAccessToken(
            sentAccessToken: session.accessToken,
          ) ??
          '';
    } on AuthApiException catch (refreshError) {
      if (refreshError.isTransientError) {
        _showAuthRecoveryError();
        return null;
      }
      refreshedToken = '';
    }

    if (refreshedToken.isEmpty) {
      final cleared = await _authStorage.clearSessionIfRefreshToken(
        session.refreshToken,
      );
      if (cleared) {
        _showLoginAfterRecovery();
      } else {
        await _checkExistingSession();
      }
      return null;
    }
    return refreshedToken;
  }

  /// Tự động kiểm tra và khôi phục phiên đăng nhập khi F5 hoặc khởi động
  Future<void> _checkExistingSession() async {
    if (mounted) {
      setState(() {
        _isCheckingAuth = true;
        _authRecoveryError = false;
      });
    }

    final session = await _authStorage.getSession();
    if (session == null || session.accessToken.isEmpty) {
      _setDefaultTokens(null);
      if (!mounted) return;
      setState(() {
        _isCheckingAuth = false;
        _isAuthenticated = false;
        _adminSession = null;
      });
      return;
    }

    try {
      var accessToken = session.accessToken;
      if (session.refreshToken.isNotEmpty &&
          isJwtExpiredOrExpiring(accessToken)) {
        final refreshed = await _refreshSessionForRecovery(session);
        if (refreshed == null) return;
        accessToken = refreshed;
      }

      AdminInfo adminInfo;
      try {
        adminInfo = await _authApiService.getMe(accessToken: accessToken);
      } on AuthApiException catch (error) {
        if (error.statusCode == 401 && session.refreshToken.isNotEmpty) {
          final refreshed = await _refreshSessionForRecovery(
            session.copyWith(accessToken: accessToken),
          );
          if (refreshed == null) return;
          accessToken = refreshed;
          adminInfo = await _authApiService.getMe(accessToken: accessToken);
        } else if (error.isTransientError) {
          _showAuthRecoveryError();
          return;
        } else {
          final cleared = await _authStorage.clearSessionIfRefreshToken(session.refreshToken);
          if (cleared) {
            _showLoginAfterRecovery();
          } else {
            await _checkExistingSession();
          }
          return;
        }
      }

      final restoredSession = await withAdminRefreshLock(() async {
        final latest = await _authStorage.getSession();
        if (latest == null || latest.accessToken != accessToken) return null;
        final updated = latest.copyWith(adminInfo: adminInfo);
        await _authStorage.saveSession(updated);
        return updated;
      });
      if (restoredSession == null) {
        await _checkExistingSession();
        return;
      }
      _setDefaultTokens(restoredSession.accessToken);

      if (!mounted) return;
      setState(() {
        _adminSession = restoredSession;
        _isAuthenticated = true;
        _isCheckingAuth = false;
        _authRecoveryError = false;
      });
    } on AuthApiException catch (error) {
      if (error.isTransientError) {
        _showAuthRecoveryError();
        return;
      }
      final cleared = await _authStorage.clearSessionIfRefreshToken(session.refreshToken);
      if (cleared) {
        _showLoginAfterRecovery();
      } else {
        await _checkExistingSession();
      }
    } catch (_) {
      _showAuthRecoveryError();
    }
  }

  void _showAuthRecoveryError() {
    if (!mounted) return;
    setState(() {
      _isCheckingAuth = false;
      _isAuthenticated = false;
      _authRecoveryError = true;
    });
  }

  void _showLoginAfterRecovery() {
    _setDefaultTokens(null);
    if (!mounted) return;
    setState(() {
      _adminSession = null;
      _isCheckingAuth = false;
      _isAuthenticated = false;
      _authRecoveryError = false;
      _resetWorkspaceAndCache();
    });
  }

  void _navigateToItem(AdminNavItem item) {
    setState(() {
      _visitedTabs.add(item);
      _currentItem = item;
      _selectedTransaction = null; // reset detail view when switching tabs
    });
  }

  String get _currentTitle {
    if (_selectedTransaction != null) {
      return 'Chi tiết giao dịch';
    }
    switch (_currentItem) {
      case AdminNavItem.dashboard:
        return 'Tổng quan Dashboard';
      case AdminNavItem.users:
        return 'Quản lý người dùng';
      case AdminNavItem.transactions:
        return 'Quản lý giao dịch';
      case AdminNavItem.merchants:
        return 'Quản lý Merchant';
      case AdminNavItem.postpaid:
        return 'Quản lý Ví trả sau';
      case AdminNavItem.fees:
        return 'Cấu hình phí & chiết khấu';
      case AdminNavItem.reports:
        return 'Báo cáo & Thống kê';
      case AdminNavItem.auditLogs:
        return 'Nhật ký quản trị';
    }
  }

  String? get _currentSubtitle {
    if (_selectedTransaction != null) {
      return 'Mã TxID: ${_selectedTransaction!.id}';
    }
    switch (_currentItem) {
      case AdminNavItem.dashboard:
        return 'Báo cáo tài chính & chỉ số dòng tiền ví điện tử';
      case AdminNavItem.users:
        return 'Danh sách tài khoản, số dư khả dụng và hồ sơ KYC';
      case AdminNavItem.transactions:
        return 'Nhật ký đối soát dòng tiền và lịch sử giao dịch';
      case AdminNavItem.merchants:
        return 'Danh sách đối tác thanh toán, trạng thái kết nối API và xét duyệt hồ sơ';
      case AdminNavItem.postpaid:
        return 'Giám sát quỹ nguồn, danh sách ví, hồ sơ chứng minh thu nhập và sổ cái Ví trả sau';
      case AdminNavItem.fees:
        return 'Biểu phí chung, cấu hình Ví trả sau, xem trước và lịch sử cập nhật';
      case AdminNavItem.reports:
        return 'Doanh thu phí Merchant, cổng thanh toán và tăng trưởng';
      case AdminNavItem.auditLogs:
        return 'Theo dõi truy vấn API quản trị và lịch sử thay đổi dữ liệu toàn hệ thống';
    }
  }

  Widget _buildTabContent(AdminNavItem item) {
    switch (item) {
      case AdminNavItem.dashboard:
        return DashboardScreen(
          dashboardApiService: widget.dashboardApiService,
          transactionApiService: _transactionApiService,
          reportApiService: _reportApiService,
          isActive:
              _currentItem == AdminNavItem.dashboard &&
              _selectedTransaction == null,
        );
      case AdminNavItem.merchants:
        return MerchantScreen(apiService: _merchantApiService);
      case AdminNavItem.postpaid:
        return PostpaidManagementScreen(apiService: _postpaidAdminApiService);
      case AdminNavItem.fees:
        return FeeConfigScreen(
          api: _feeApiService,
          systemConfigApi: _systemConfigApiService,
        );
      case AdminNavItem.reports:
        return ReportsScreen(api: _reportApiService);
      case AdminNavItem.auditLogs:
        return AuditLogsScreen(
          apiService: _auditLogsApiService,
          isActive:
              _currentItem == AdminNavItem.auditLogs &&
              _selectedTransaction == null,
        );
      case AdminNavItem.users:
        return UserListScreen(
          token: _adminSession?.accessToken,
          apiService: _userApiService,
          initialUsers: widget.initialUsers,
        );
      case AdminNavItem.transactions:
        return TransactionListScreen(
          apiService: _transactionApiService,
          refreshTick: _transactionRefreshTick,
          onOpenDetail: (tx) {
            setState(() {
              _selectedTransaction = tx;
            });
          },
        );
    }
  }

  Widget _buildBody() {
    final tabStack = IndexedStack(
      index: AdminNavItem.values.indexOf(_currentItem),
      children: AdminNavItem.values
          .map(
            (item) => _visitedTabs.contains(item)
                ? _buildTabContent(item)
                : const SizedBox.shrink(),
          )
          .toList(growable: false),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        Visibility(
          visible: _selectedTransaction == null,
          maintainState: true,
          maintainAnimation: true,
          maintainSize: false,
          child: tabStack,
        ),
        if (_selectedTransaction != null)
          TransactionDetailScreen(
            key: ValueKey(_selectedTransaction!.id),
            transaction: _selectedTransaction!,
            apiService: _transactionApiService,
            onBack: () {
              setState(() {
                _selectedTransaction = null;
              });
            },
            onTransactionMutated: () {
              setState(() {
                _transactionRefreshTick++;
              });
            },
            onOpenRelatedTransaction: (relatedTxId) async {
              try {
                final relatedTx = await _transactionApiService.getTransactionDetail(
                  relatedTxId,
                  forceRefresh: true,
                );
                if (!mounted) return;
                setState(() {
                  _selectedTransaction = relatedTx;
                });
              } catch (e) {
                _messengerKey.currentState?.showSnackBar(
                  SnackBar(
                    content: Text('Không thể tải giao dịch liên kết: $e'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isShowingLogin =
        !_isCheckingAuth && !_authRecoveryError && !_isAuthenticated;
    final ThemeMode effectiveThemeMode =
        isShowingLogin ? ThemeMode.light : _themeController.value;

    return MaterialApp(
      title: 'E-Wallet Web Admin',
      scaffoldMessengerKey: _messengerKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: effectiveThemeMode,
      home: _isCheckingAuth
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _authRecoveryError
          ? Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off, size: 42),
                    const SizedBox(height: 12),
                    const Text('Không thể kết nối để khôi phục phiên đăng nhập.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _checkExistingSession,
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            )
          : _isAuthenticated
          ? AdminShell(
              currentItem: _currentItem,
              onItemSelected: _navigateToItem,
              title: _currentTitle,
              subtitle: _currentSubtitle,
              adminName: _adminSession?.adminInfo.fullName,
              adminEmail: _adminSession?.adminInfo.email,
              isDarkMode: _themeController.isDarkMode,
              onToggleTheme: () => _themeController.toggleTheme(),
              onLogout: () async {
                final outcome = await withAdminRefreshLock<
                    ({bool cleared, String refreshToken})?>(
                  () async {
                    final token = _adminSession?.refreshToken;
                    if (token == null || token.isEmpty) return null;
                    final cleared =
                        await _authStorage.clearSessionIfRefreshToken(token);
                    return (cleared: cleared, refreshToken: token);
                  },
                );
                if (outcome == null) return;
                if (outcome.cleared && mounted) {
                  _setDefaultTokens(null);
                  setState(() {
                    _adminSession = null;
                    _isAuthenticated = false;
                    _resetWorkspaceAndCache();
                  });
                } else if (!outcome.cleared) {
                  await _syncSessionFromAnotherTab();
                }
                try {
                  await _authApiService.logout(
                    refreshToken: outcome.refreshToken,
                  );
                } on AuthApiException {
                  if (mounted) {
                    _messengerKey.currentState?.showSnackBar(
                      const SnackBar(content: Text(
                        'Đã đăng xuất trên trình duyệt, nhưng chưa thể thu hồi phiên trên máy chủ.',
                      )),
                    );
                  }
                }
              },
              child: _buildBody(),
            )
          : LoginScreen(
              authApiService: _authApiService,
              onLoginSuccess: (session) async {
                _setDefaultTokens(session.accessToken);
                await withAdminRefreshLock(
                  () => _authStorage.saveSession(session),
                );
                if (mounted) {
                  setState(() {
                    _adminSession = session;
                    _isAuthenticated = true;
                    _resetWorkspaceAndCache();
                  });
                }
              },
            ),
    );
  }
}
