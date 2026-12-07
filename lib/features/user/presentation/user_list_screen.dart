import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_search_input.dart';
import '../../../core/widgets/app_shimmer_loading.dart';
import '../data/user_api_service.dart';
import '../models/user_model.dart';
import 'widgets/create_user_dialog.dart';
import 'widgets/deactivate_dialog.dart';
import 'widgets/edit_user_profile_dialog.dart';
import 'widgets/user_data_table.dart';
import 'widgets/user_detail_drawer.dart';
import 'widgets/user_login_stats_card.dart';
import '../../../core/widgets/app_date_range_picker.dart';

class UserListScreen extends StatefulWidget {
  final String? token;
  final UserApiService? apiService;
  final List<UserModel>? initialUsers;

  const UserListScreen({
    super.key,
    this.token,
    this.apiService,
    this.initialUsers,
  });

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  late final UserApiService _apiService;
  List<UserModel> _users = [];
  UserStats? _stats;
  bool _isLoading = true;
  String? _errorMessage;

  String _searchQuery = '';
  String _selectedStatus = 'ALL';
  String _sortBy = 'created_at';
  String _sortDir = 'desc';
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalItems = 0;
  final int _limit = 10;

  UserModel? _selectedUser;
  int _transactionRefreshTick = 0;
  Timer? _debounceTimer;

  // State riêng cho Biểu đồ Thống kê đăng nhập App (không ảnh hưởng đến danh sách tài khoản)
  late DateTime _loginStartDate;
  late DateTime _loginEndDate;
  List<UserLoginStatPoint>? _loginStatPoints;
  String? _loginStatsUpdatedText;
  LoginStatsViewState _loginStatsState = LoginStatsViewState.loading;
  String? _loginStatsError;
  int _loginRequestId = 0;
  int _usersRequestId = 0;
  int _statsRequestId = 0;

  @override
  void initState() {
    super.initState();
    final defaultRange = currentMonthRangeInVietnam();
    _loginStartDate = defaultRange.start;
    _loginEndDate = defaultRange.end;

    _apiService =
        widget.apiService ??
        UserApiService(token: widget.token ?? UserApiService.defaultToken);

    if (widget.initialUsers != null) {
      _users = List.from(widget.initialUsers!);
      _totalItems = _users.length;
      _totalPages = (_users.length / _limit).ceil().clamp(1, 9999);
      _stats = UserStats(
        totalUsers: _users.length,
        activeUsers: _users.where((u) => u.status == UserStatus.active).length,
        suspendedUsers: _users
            .where((u) => u.status == UserStatus.suspended)
            .length,
      );
      _isLoading = false;
    } else {
      _loadStats();
      _loadUsers();
    }

    _loadLoginStats();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadStats({bool forceRefresh = false}) async {
    final requestId = ++_statsRequestId;
    try {
      final stats = await _apiService.getStats(forceRefresh: forceRefresh);
      if (!mounted || requestId != _statsRequestId) return;
      setState(() {
        _stats = stats;
      });
    } catch (_) {
      // Thất bại tải stats tổng không chặn danh sách tài khoản
    }
  }

  Future<void> _loadUsers({bool forceRefresh = false}) async {
    final requestId = ++_usersRequestId;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final paginated = await _apiService.getUsers(
        page: _currentPage,
        limit: _limit,
        search: _searchQuery.trim().isEmpty ? null : _searchQuery.trim(),
        status: _selectedStatus == 'ALL' ? null : _selectedStatus,
        sortBy: _sortBy,
        sortDir: _sortDir,
        forceRefresh: forceRefresh,
      );
      if (!mounted || requestId != _usersRequestId) return;

      setState(() {
        _users = paginated.items;
        _totalItems = paginated.totalItems;
        _totalPages = paginated.totalPages;
        _currentPage = paginated.currentPage;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || requestId != _usersRequestId) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _handleRefresh() async {
    await Future.wait([
      _loadStats(forceRefresh: true),
      _loadUsers(forceRefresh: true),
      _loadLoginStats(forceRefresh: true),
    ]);
  }

  Future<void> _loadLoginStats({bool forceRefresh = false}) async {
    final requestId = ++_loginRequestId;
    final startStr = formatApiDate(_loginStartDate);
    final endStr = formatApiDate(_loginEndDate);
    setState(() {
      _loginStatsState = LoginStatsViewState.loading;
      _loginStatsError = null;
      _loginStatPoints = null;
      _loginStatsUpdatedText = null;
    });

    try {
      final result = await _apiService.getUserLoginStats(
        startDate: startStr,
        endDate: endStr,
        forceRefresh: forceRefresh,
      );
      if (!mounted || requestId != _loginRequestId) return;

      final points = result.buckets.map((b) {
        final fullTitle = b.startDate == b.endDate
            ? 'Ngày ${b.label}'
            : '${b.label} (${b.startDate} – ${b.endDate})';
        return UserLoginStatPoint(
          label: b.label,
          fullTitle: fullTitle,
          totalLogins: b.totalLogins,
          uniqueUsers: b.uniqueUsers,
        );
      }).toList();

      setState(() {
        _loginStatPoints = points;
        _loginStatsState =
            points.every((p) => p.totalLogins == 0 && p.uniqueUsers == 0)
            ? LoginStatsViewState.empty
            : LoginStatsViewState.loaded;
        _loginStatsUpdatedText =
            'Cập nhật lúc ${formatTimeShort(DateTime.now())}';
      });
    } catch (_) {
      if (!mounted || requestId != _loginRequestId) return;
      setState(() {
        _loginStatsState = LoginStatsViewState.error;
        _loginStatsError =
            'Không thể tải thống kê đăng nhập. Vui lòng thử lại.';
      });
    }
  }

  void _onSearchChanged(String val) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _searchQuery = val;
        _currentPage = 1;
      });
      _loadUsers();
    });
  }

  void _onSortChanged(String sortBy, String sortDir) {
    if (_sortBy == sortBy && _sortDir == sortDir) return;
    setState(() {
      _sortBy = sortBy;
      _sortDir = sortDir;
      _currentPage = 1;
    });
    _loadUsers();
  }

  Future<void> _handleUserSelected(UserModel user) async {
    setState(() {
      _selectedUser = user;
    });

    try {
      final detailedUser = await _apiService.getUserDetail(user.id);
      if (mounted && _selectedUser?.id == user.id) {
        setState(() {
          _selectedUser = detailedUser;
        });
      }
    } catch (_) {
      // Giữ nguyên thông tin cơ bản nếu API chi tiết có lỗi
    }
  }

  void _handleDeactivate(UserModel user) {
    DeactivateUserDialog.show(
      context,
      user: user,
      onDeactivate: (reason) async {
        final isActivating = user.status == UserStatus.suspended;
        final targetStatus = isActivating ? 'ACTIVE' : 'BLOCKED';

        try {
          await _apiService.updateUserStatus(
            id: user.id,
            status: targetStatus,
            reason: reason,
          );
          if (!mounted) return;

          final updatedStatus = isActivating
              ? UserStatus.active
              : UserStatus.suspended;
          final updatedUser = user.copyWith(
            status: updatedStatus,
            suspensionReason: isActivating ? null : reason,
          );

          setState(() {
            _transactionRefreshTick++;
            final idx = _users.indexWhere((u) => u.id == user.id);
            if (idx != -1) {
              _users[idx] = updatedUser;
            }
            if (_selectedUser?.id == user.id) {
              _selectedUser = updatedUser;
            }
            if (_stats != null) {
              final activeDiff = isActivating ? 1 : -1;
              final suspendedDiff = isActivating ? -1 : 1;
              _stats = UserStats(
                totalUsers: _stats!.totalUsers,
                activeUsers: (_stats!.activeUsers + activeDiff).clamp(
                  0,
                  _stats!.totalUsers,
                ),
                suspendedUsers: (_stats!.suspendedUsers + suspendedDiff).clamp(
                  0,
                  _stats!.totalUsers,
                ),
              );
            }
          });

          unawaited(_loadStats(forceRefresh: true));

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isActivating
                    ? 'Đã mở khóa tài khoản ${user.name} thành công'
                    : 'Đã vô hiệu hóa tài khoản ${user.name} thành công',
              ),
              backgroundColor: isActivating
                  ? AppColors.success
                  : AppColors.danger,
              behavior: SnackBarBehavior.floating,
              width: 400,
            ),
          );
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Lỗi: ${e.toString()}'),
              backgroundColor: AppColors.danger,
              behavior: SnackBarBehavior.floating,
              width: 400,
            ),
          );
        }
      },
    );
  }

  void _handleEditProfile(UserModel user) {
    EditUserProfileDialog.show(
      context,
      user: user,
      onSave:
          ({
            required String? fullName,
            required String? phone,
            required String? email,
            required String reason,
          }) async {
            final updatedUser = await _apiService.updateUserProfile(
              id: user.id,
              fullName: fullName,
              phone: phone,
              email: email,
              reason: reason,
            );

            if (!mounted) return;

            setState(() {
              _transactionRefreshTick++;
              final idx = _users.indexWhere((u) => u.id == user.id);
              if (idx != -1) {
                _users[idx] = updatedUser;
              }
              if (_selectedUser?.id == user.id) {
                _selectedUser = updatedUser;
              }
            });

            unawaited(_loadStats(forceRefresh: true));

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Đã cập nhật thông tin người dùng ${updatedUser.name} thành công',
                ),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
                width: 400,
              ),
            );
          },
    );
  }

  Future<void> _handleCreateUser() async {
    final created = await CreateUserDialog.show(
      context,
      onCreate:
          ({
            required String fullName,
            required String phone,
            required String email,
            required String reason,
          }) => _apiService.createUser(
            fullName: fullName,
            phone: phone,
            email: email,
            reason: reason,
          ),
    );
    if (created == null || !mounted) return;

    setState(() {
      _currentPage = 1;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created.emailSent
              ? 'Tạo tài khoản "${created.fullName}" thành công. Mật khẩu tạm thời đã được gửi qua email.'
              : 'Đã tạo tài khoản "${created.fullName}", nhưng gửi email mật khẩu tạm thất bại (${created.emailError ?? "SMTP"}).',
        ),
        backgroundColor: created.emailSent
            ? AppColors.success
            : const Color(0xFFD97706),
        behavior: SnackBarBehavior.floating,
        width: 460,
      ),
    );
    await Future.wait([
      _loadStats(forceRefresh: true),
      _loadUsers(forceRefresh: true),
    ]);
  }

  Future<void> _handleP2PTransferSuccess(AdminP2PTransferResult result) async {
    if (!mounted) return;

    final formatter = NumberFormat('#,###', 'vi_VN');
    final formattedAmount = formatter.format(result.amount.abs());

    setState(() {
      _transactionRefreshTick++;

      // Cập nhật nhanh số dư người gửi và người nhận nếu đang hiển thị trên bảng
      final srcIdx = _users.indexWhere((u) => u.id == result.sourceUserId);
      if (srcIdx != -1) {
        final srcUser = _users[srcIdx];
        _users[srcIdx] = srcUser.copyWith(
          balance: result.sourceBalanceAfter,
          dailyUsed: srcUser.dailyUsed + result.amount + result.fee,
        );
      }

      final destIdx = _users.indexWhere(
        (u) => u.id == result.destinationUserId,
      );
      if (destIdx != -1 && !result.replayed) {
        final destUser = _users[destIdx];
        _users[destIdx] = destUser.copyWith(
          balance: destUser.balance + result.amount,
        );
      }

      if (_selectedUser?.id == result.sourceUserId) {
        _selectedUser = _selectedUser!.copyWith(
          balance: result.sourceBalanceAfter,
          dailyUsed: _selectedUser!.dailyUsed + result.amount + result.fee,
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${result.message}: Đã chuyển $formattedAmount đ tới ${result.destinationUserName} (Mã GD: #${result.transactionId})',
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        width: 480,
      ),
    );

    // Làm mới đồng bộ dữ liệu danh sách và hồ sơ chi tiết từ máy chủ
    await Future.wait([
      _loadStats(forceRefresh: true),
      _loadUsers(forceRefresh: true),
    ]);
    if (!mounted) return;
    if (_selectedUser != null) {
      final currentSelectedId = _selectedUser!.id;
      try {
        final refreshedDetail = await _apiService.getUserDetail(
          currentSelectedId,
          forceRefresh: true,
        );
        if (mounted && _selectedUser?.id == currentSelectedId) {
          setState(() {
            _selectedUser = refreshedDetail;
            _transactionRefreshTick++;
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _handleBankOpSuccess(AdminBankOpResult result) async {
    if (!mounted) return;

    final formatter = NumberFormat('#,###', 'vi_VN');
    final formattedAmount = formatter.format(result.amount.abs());
    final actionText = result.isTopup ? 'Nạp tiền' : 'Rút tiền';

    setState(() {
      _transactionRefreshTick++;

      final userIdx = _users.indexWhere((u) => u.id == result.userId);
      if (userIdx != -1) {
        final existingUser = _users[userIdx];
        _users[userIdx] = existingUser.copyWith(balance: result.balanceAfter);
      }

      if (_selectedUser?.id == result.userId) {
        _selectedUser = _selectedUser!.copyWith(balance: result.balanceAfter);
      }
    });

    final snackBarMessage = result.replayed
        ? '${result.message}: Đã hiển thị kết quả giao dịch trước đó (Mã GD: #${result.transactionId})'
        : '$actionText thành công: Đã ${result.isTopup ? "cộng" : "trừ"} $formattedAmount đ ${result.isTopup ? "vào" : "từ"} ví của ${result.userName} (Mã GD: #${result.transactionId})';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(snackBarMessage),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        width: 480,
      ),
    );

    await Future.wait([
      _loadStats(forceRefresh: true),
      _loadUsers(forceRefresh: true),
    ]);
    if (!mounted) return;
    if (_selectedUser != null && _selectedUser!.id == result.userId) {
      try {
        final refreshedDetail = await _apiService.getUserDetail(
          result.userId,
          forceRefresh: true,
        );
        if (mounted && _selectedUser?.id == result.userId) {
          setState(() {
            _selectedUser = refreshedDetail;
            _transactionRefreshTick++;
          });
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Main Screen Content
        SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Screen Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Danh sách Tài khoản Người dùng Ví',
                          style: AppTypography.headlineMedium(
                            color: AppColors.getTextPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tổng cộng: ${_stats?.totalUsers ?? _totalItems} người dùng hoạt động trên hệ sinh thái thanh toán số',
                          style: AppTypography.bodySmall(
                            color: AppColors.getTextSecondary(context),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppDateRangePicker(
                        initialStartDate: _loginStartDate,
                        initialEndDate: _loginEndDate,
                        onDateRangeSelected: (start, end) {
                          setState(() {
                            _loginStartDate = DateTime(
                              start.year,
                              start.month,
                              start.day,
                            );
                            _loginEndDate = DateTime(
                              end.year,
                              end.month,
                              end.day,
                            );
                          });
                          _loadLoginStats();
                        },
                      ),
                      ElevatedButton.icon(
                        onPressed: _handleCreateUser,
                        icon: const Icon(
                          Icons.person_add_alt_1_rounded,
                          size: 18,
                        ),
                        label: const Text(
                          'Thêm người dùng mới',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          minimumSize: const Size(0, 38),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Biểu đồ Thống kê đăng nhập Mobile App (Grouped Bar Chart)
              UserLoginStatsCard(
                buckets: _loginStatPoints,
                lastUpdatedText: _loginStatsUpdatedText,
                periodLabel:
                    '${formatDateOnly(_loginStartDate)} – ${formatDateOnly(_loginEndDate)}',
                viewState: _loginStatsState,
                errorMessage: _loginStatsError,
                onRetry: () => _loadLoginStats(forceRefresh: true),
              ),

              const SizedBox(height: 20),

              // Toolbar: Search Input
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppSearchInput(
                          hintText: 'Tìm theo họ tên, số điện thoại ví...',
                          width: 340,
                          onChanged: _onSearchChanged,
                        ),
                        Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.getSurface(context),
                            borderRadius: AppDimensions.borderRadiusMd,
                            border: Border.all(
                              color: AppColors.getBorder(context),
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              key: const ValueKey('user_status_filter'),
                              value: _selectedStatus,
                              icon: const Icon(
                                Icons.arrow_drop_down,
                                color: Color(0xFF64748B),
                                size: 18,
                              ),
                              style: AppTypography.bodySmall(
                                color: AppColors.getTextPrimary(context),
                              ).copyWith(fontWeight: FontWeight.w600),
                              dropdownColor: AppColors.getSurface(context),
                              borderRadius: BorderRadius.circular(8),
                              onChanged: (val) {
                                if (val == null || val == _selectedStatus) return;
                                setState(() {
                                  _selectedStatus = val;
                                  _currentPage = 1;
                                });
                                _loadUsers();
                              },
                              items: const [
                                DropdownMenuItem(
                                  value: 'ALL',
                                  child: Text('Trạng thái: Tất cả'),
                                ),
                                DropdownMenuItem(
                                  value: 'ACTIVE',
                                  child: Text('Đang hoạt động'),
                                ),
                                DropdownMenuItem(
                                  value: 'BLOCKED',
                                  child: Text('Đã khóa'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.getSurface(context),
                            borderRadius: AppDimensions.borderRadiusMd,
                            border: Border.all(
                              color: AppColors.getBorder(context),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.swap_vert_rounded,
                                color: Color(0xFF64748B),
                                size: 17,
                              ),
                              const SizedBox(width: 6),
                              DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  key: const ValueKey('user_sort_dropdown'),
                                  value: _sortDir,
                                  icon: const Icon(
                                    Icons.arrow_drop_down,
                                    color: Color(0xFF64748B),
                                    size: 18,
                                  ),
                                  style: AppTypography.bodySmall(
                                    color: AppColors.getTextPrimary(context),
                                  ).copyWith(fontWeight: FontWeight.w600),
                                  dropdownColor: AppColors.getSurface(context),
                                  borderRadius: BorderRadius.circular(8),
                                  onChanged: (val) {
                                    if (val != null) {
                                      _onSortChanged('created_at', val);
                                    }
                                  },
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'desc',
                                      child: Text('Ngày tham gia: Mới nhất'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'asc',
                                      child: Text('Ngày tham gia: Cũ nhất'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.only(right: 12),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        Text(
                          'Tổng: $_totalItems tài khoản',
                          style: AppTypography.bodySmall(
                            color: AppColors.getTextSecondary(context),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: _isLoading ? null : _handleRefresh,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Làm mới'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Error banner if any
              if (_errorMessage != null && _users.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.getDangerBg(context),
                    borderRadius: AppDimensions.borderRadiusMd,
                    border: Border.all(
                      color: AppColors.getDangerBorder(context),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.danger,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: AppTypography.bodyMedium(
                            color: AppColors.getDangerText(context),
                          ),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _handleRefresh,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.danger),
                          foregroundColor: AppColors.danger,
                        ),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),

              // User Data Table / Loading / Empty State
              if (_isLoading && _users.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppDimensions.spaceMd),
                  decoration: BoxDecoration(
                    color: AppColors.getSurface(context),
                    borderRadius: AppDimensions.borderRadiusLg,
                    border: Border.all(color: AppColors.getBorder(context)),
                  ),
                  child: AppShimmerLoading.tableRows(rows: 5),
                )
              else if (!_isLoading && _users.isEmpty && _errorMessage == null)
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.getSurface(context),
                    borderRadius: AppDimensions.borderRadiusLg,
                    border: Border.all(color: AppColors.getBorder(context)),
                  ),
                  child: AppEmptyState(
                    title: 'Không tìm thấy người dùng phù hợp',
                    message:
                        'Vui lòng kiểm tra lại họ tên, số điện thoại hoặc trạng thái lọc.',
                    onAction: () {
                      setState(() {
                        _searchQuery = '';
                        _selectedStatus = 'ALL';
                        _sortBy = 'created_at';
                        _sortDir = 'desc';
                        _currentPage = 1;
                      });
                      _loadUsers();
                    },
                  ),
                )
              else
                UserDataTable(
                  users: _users,
                  onUserSelected: _handleUserSelected,
                  onDeactivateTap: _handleDeactivate,
                  sortBy: _sortBy,
                  sortDir: _sortDir,
                  onSortChanged: _onSortChanged,
                  paginationText:
                      'Hiển thị ${_users.length} / $_totalItems người dùng (Trang $_currentPage/$_totalPages)',
                  hasPrevious: _currentPage > 1,
                  hasNext: _currentPage < _totalPages,
                  onPreviousPage: () {
                    if (_currentPage > 1) {
                      setState(() => _currentPage--);
                      _loadUsers();
                    }
                  },
                  onNextPage: () {
                    if (_currentPage < _totalPages) {
                      setState(() => _currentPage++);
                      _loadUsers();
                    }
                  },
                ),
            ],
          ),
        ),

        // Slide-over Details Drawer
        if (_selectedUser != null) ...[
          // Backdrop
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedUser = null;
                });
              },
              child: Container(color: const Color(0x330F172A)),
            ),
          ),

          // Drawer
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            child: UserDetailDrawer(
              user: _selectedUser!,
              apiService: _apiService,
              transactionRefreshTick: _transactionRefreshTick,
              onP2PTransferSuccess: _handleP2PTransferSuccess,
              onBankOpSuccess: _handleBankOpSuccess,
              onClose: () {
                setState(() {
                  _selectedUser = null;
                });
              },
              onDeactivateTap: () => _handleDeactivate(_selectedUser!),
              onEditTap: () => _handleEditProfile(_selectedUser!),
            ),
          ),
        ],
      ],
    );
  }
}
