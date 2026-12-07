import 'dart:async';
import 'package:flutter/material.dart';
import '../data/merchant_api_service.dart';
import '../models/merchant_model.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/file_download_helper.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_shimmer_loading.dart';
import '../../../core/widgets/app_date_range_picker.dart';
import 'widgets/create_merchant_dialog.dart';
import 'widgets/merchant_ui.dart';

class MerchantListView extends StatefulWidget {
  final ValueChanged<int> onOpenDetail;
  final void Function(String merchantId, int tab)? onOpenMerchantDetail;
  final MerchantApiService? apiService;
  final void Function(List<int> bytes, String fileName)? onExportExcel;

  const MerchantListView({
    super.key,
    required this.onOpenDetail,
    this.onOpenMerchantDetail,
    this.apiService,
    this.onExportExcel,
  });

  @override
  State<MerchantListView> createState() => _MerchantListViewState();
}

class _MerchantListViewState extends State<MerchantListView> {
  late final MerchantApiService _apiService;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  bool _isLoading = true;
  String? _errorMessage;

  MerchantStats _stats = const MerchantStats();
  List<MerchantListItem> _items = const [];
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalItems = 0;
  final int _limit = 10;

  String _selectedTab = 'ALL';
  String _selectedApproval = 'ALL';
  String _selectedStatus = 'ALL';
  String _selectedApiStatus = 'ALL';
  String _selectedPeriod = 'ALL';
  DateTime? _startDate;
  DateTime? _endDate;
  String _sortBy = 'created_at';
  String _sortDir = 'desc';
  int _fetchRequestId = 0;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? MerchantApiService();
    _fetchMerchants();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchMerchants({int? page, bool forceRefresh = false}) async {
    final requestId = ++_fetchRequestId;
    final targetPage = page ?? _currentPage;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _apiService.getMerchants(
        page: targetPage,
        limit: _limit,
        search: _searchController.text,
        tab: _selectedTab,
        approvalStatus: _selectedApproval,
        status: _selectedStatus,
        apiStatus: _selectedApiStatus,
        period: _selectedPeriod,
        startDate: _startDate != null ? formatApiDate(_startDate!) : null,
        endDate: _endDate != null ? formatApiDate(_endDate!) : null,
        sortBy: _sortBy,
        sortDir: _sortDir,
        forceRefresh: forceRefresh,
      );

      if (!mounted || requestId != _fetchRequestId) return;
      setState(() {
        _stats = result.stats;
        _items = result.items;
        _totalItems = result.totalItems;
        _totalPages = result.totalPages < 1 ? 1 : result.totalPages;
        _currentPage = result.currentPage;
        _isLoading = false;
      });
    } on MerchantApiException catch (e) {
      if (!mounted || requestId != _fetchRequestId) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _fetchRequestId) return;
      setState(() {
        _errorMessage = 'Đã xảy ra lỗi khi tải danh sách đối tác Merchant.';
        _isLoading = false;
      });
    }
  }

  void _onSortChanged(String sortBy, String sortDir) {
    if (_sortBy == sortBy && _sortDir == sortDir) return;
    setState(() {
      _sortBy = sortBy;
      _sortDir = sortDir;
      _currentPage = 1;
    });
    _fetchMerchants(page: 1);
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      _fetchMerchants(page: 1);
    });
    setState(() {});
  }

  void _resetFilters() {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() {
      _selectedTab = 'ALL';
      _selectedApproval = 'ALL';
      _selectedStatus = 'ALL';
      _selectedApiStatus = 'ALL';
      _selectedPeriod = 'ALL';
      _startDate = null;
      _endDate = null;
      _sortBy = 'created_at';
      _sortDir = 'desc';
      _currentPage = 1;
    });
    _fetchMerchants(page: 1);
  }

  Future<void> _handleExportExcel() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final result = await _apiService.exportMerchants(
        search: _searchController.text,
        tab: _selectedTab,
        approvalStatus: _selectedApproval,
        status: _selectedStatus,
        apiStatus: _selectedApiStatus,
        period: _selectedPeriod,
        startDate: _startDate != null ? formatApiDate(_startDate!) : null,
        endDate: _endDate != null ? formatApiDate(_endDate!) : null,
        sortBy: _sortBy,
        sortDir: _sortDir,
      );
      final exporter = widget.onExportExcel ?? triggerBrowserDownload;
      exporter(result.bytes, result.fileName);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã bắt đầu tải báo cáo Merchant (${result.fileName}).'),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
          width: 440,
        ),
      );
    } on MerchantApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: merchantRed,
          behavior: SnackBarBehavior.floating,
          width: 440,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể xuất dữ liệu đối tác Merchant.'),
          backgroundColor: merchantRed,
          behavior: SnackBarBehavior.floating,
          width: 440,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  void _openMerchant(String merchantId, int tab) {
    if (widget.onOpenMerchantDetail != null) {
      widget.onOpenMerchantDetail!(merchantId, tab);
    } else {
      widget.onOpenDetail(tab);
    }
  }

  Future<void> _handleCreateMerchant() async {
    final created = await CreateMerchantDialog.show(
      context,
      onCreate:
          ({
            required String fullName,
            required String taxCode,
            required String phone,
            required String email,
            String? callBackUrl,
            String? address,
            required String reason,
          }) => _apiService.createMerchant(
            fullName: fullName,
            taxCode: taxCode,
            phone: phone,
            email: email,
            callBackUrl: callBackUrl,
            address: address,
            reason: reason,
          ),
    );
    if (created == null || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created.emailSent
              ? 'Tạo đối tác Merchant "${created.fullName}" thành công. Mật khẩu tạm thời đã được gửi qua email.'
              : 'Đã tạo tài khoản Merchant "${created.fullName}", nhưng gửi email mật khẩu tạm thất bại (${created.emailError ?? "SMTP"}).',
        ),
        backgroundColor: created.emailSent
            ? const Color(0xFF16A34A)
            : const Color(0xFFD97706),
        behavior: SnackBarBehavior.floating,
        width: 460,
      ),
    );
    await _fetchMerchants(page: 1, forceRefresh: true);
    if (!mounted) return;
    _openMerchant(created.id, 0);
  }

  String get _approvalFilterLabel {
    switch (_selectedApproval) {
      case 'APPROVED':
        return 'eKYC: Đã xác thực';
      case 'PENDING':
        return 'eKYC: Chờ xác thực';
      case 'REJECTED':
        return 'eKYC: Đã từ chối';
      default:
        return 'Hồ sơ eKYC: Tất cả';
    }
  }

  String get _statusFilterLabel {
    switch (_selectedStatus) {
      case 'ACTIVE':
        return 'Hoạt động: Đang mở';
      case 'PENDING_ACTIVATION':
        return 'Hoạt động: Chờ kích hoạt';
      case 'SUSPENDED':
        return 'Hoạt động: Tạm khóa';
      case 'DISABLED':
        return 'Hoạt động: Vô hiệu hóa';
      default:
        return 'Hoạt động: Tất cả';
    }
  }

  String get _apiFilterLabel {
    switch (_selectedApiStatus) {
      case 'LINKED':
        return 'Liên kết API: Đã liên kết';
      case 'PENDING_KEY':
        return 'Liên kết API: Chờ cấp khóa';
      case 'NOT_CONNECTED':
        return 'Liên kết API: Chưa kết nối';
      case 'LOCKED':
        return 'Liên kết API: Khóa kết nối';
      default:
        return 'Liên kết API: Tất cả';
    }
  }

  String get _periodFilterLabel {
    switch (_selectedPeriod) {
      case 'TODAY':
        return 'Hôm nay';
      case 'THIS_WEEK':
        return 'Tuần này';
      case 'THIS_MONTH':
        return 'Tháng này';
      default:
        return 'Mọi thời gian';
    }
  }

  String get _sortFilterLabel => _sortBy == 'merchant_code'
      ? 'Sắp xếp: Mã Merchant'
      : 'Sắp xếp: Ngày đăng ký';

  @override
  Widget build(BuildContext context) {
    final tabEntries = <MapEntry<String, String>>[
      MapEntry('ALL', 'Tất cả Merchant (${_stats.totalMerchants})'),
      MapEntry('LINKED', 'Đã liên kết (${_stats.linkedMerchants})'),
      MapEntry('PENDING', 'Chờ xác thực eKYC (${_stats.pendingMerchants})'),
      MapEntry(
        'UNCONFIGURED',
        'Chưa cấu hình kết nối (${_stats.unconfiguredMerchants})',
      ),
      MapEntry('SUSPENDED', 'Tạm khóa (${_stats.suspendedMerchants})'),
    ];

    final startItem = _totalItems == 0 ? 0 : (_currentPage - 1) * _limit + 1;
    final endItem = _totalItems == 0
        ? 0
        : ((_currentPage - 1) * _limit + _items.length).clamp(0, _totalItems);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 20,
          runSpacing: 16,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    merchantText(
                      'Quản lý Merchant',
                      size: 22,
                      weight: FontWeight.w700,
                    ),
                    const MerchantBadge(
                      'Cổng Doanh Nghiệp',
                      color: merchantBlue,
                      dot: false,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                merchantText(
                  'Quản lý các đối tác và cửa hàng liên kết thanh toán với hệ thống ví điện tử.',
                  size: 12,
                  color: merchantMuted,
                ),
              ],
            ),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppDateRangePicker(
                  initialStartDate: _startDate,
                  initialEndDate: _endDate,
                  initialPreset: null,
                  onDateRangeSelected: (start, end) {
                    setState(() {
                      _startDate = DateTime(start.year, start.month, start.day);
                      _endDate = DateTime(end.year, end.month, end.day);
                      _selectedPeriod = 'ALL';
                      _currentPage = 1;
                    });
                    _fetchMerchants(page: 1);
                  },
                ),
                OutlinedButton.icon(
                  key: const ValueKey('merchant_export_excel_button'),
                  onPressed: _isExporting ? null : _handleExportExcel,
                  icon: _isExporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.file_download_outlined, size: 18),
                  label: Text(
                    _isExporting ? 'Đang xuất...' : 'Xuất dữ liệu',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFF334155),
                    side: BorderSide(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF475569)
                          : const Color(0xFFCBD5E1),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    minimumSize: const Size(0, 38),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _handleCreateMerchant,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text(
                    'Thêm Merchant Mới',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0052CC),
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
        const SizedBox(height: 24),
        MerchantGrid(
          columns: 3,
          minWidth: 190,
          gap: 16,
          children: [
            MerchantMetricCard(
              title: 'Tổng số Merchant',
              value: '${_stats.totalMerchants}',
              note: 'Đối tác đã đăng ký trên hệ thống',
              icon: Icons.storefront_outlined,
              trendIcon: Icons.trending_up,
              color: merchantBlue,
            ),
            MerchantMetricCard(
              title: 'Merchant đã liên kết thanh toán',
              value: '${_stats.linkedMerchants}',
              note:
                  '${_stats.linkedPercentage.toStringAsFixed(1)}% đã kích hoạt API live',
              icon: Icons.verified_outlined,
              color: merchantGreen,
            ),
            MerchantMetricCard(
              title: 'Merchant bị tạm khóa',
              value: '${_stats.suspendedMerchants}',
              note: 'Vi phạm điều khoản / Rủi ro',
              icon: Icons.gpp_bad_outlined,
              trendIcon: Icons.warning_amber_rounded,
              color: merchantRed,
              bottomAccentBar: true,
            ),
          ],
        ),
        const SizedBox(height: 24),
        MerchantPanel(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        merchantText(
                          'Danh sách Đối tác Merchant',
                          size: 16,
                          weight: FontWeight.w600,
                        ),
                        merchantText(
                          'Danh sách các Merchant đã đăng ký và liên kết thanh toán với hệ thống.',
                          size: 11,
                          color: merchantMuted,
                        ),
                      ],
                    ),
                    if (_isLoading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              ),
              Container(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF0F172A)
                    : const Color(0xFFF7F9FF),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in tabEntries)
                        InkWell(
                          onTap: () {
                            if (_selectedTab == entry.key) return;
                            setState(() {
                              _selectedTab = entry.key;
                              _currentPage = 1;
                            });
                            _fetchMerchants(page: 1);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 15,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: _selectedTab == entry.key
                                      ? merchantBlue
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                            ),
                            child: merchantText(
                              entry.value,
                              size: 11,
                              weight: _selectedTab == entry.key
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: _selectedTab == entry.key
                                  ? merchantBlue
                                  : merchantMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    MerchantSearchField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      onClear: () {
                        _searchController.clear();
                        _fetchMerchants(page: 1);
                        setState(() {});
                      },
                    ),
                    MerchantDropdownFilter<String>(
                      label: _approvalFilterLabel,
                      value: _selectedApproval,
                      width: 176,
                      options: const [
                        MerchantFilterOption(
                          value: 'ALL',
                          label: 'Hồ sơ eKYC: Tất cả',
                        ),
                        MerchantFilterOption(
                          value: 'APPROVED',
                          label: 'Đã xác thực eKYC',
                        ),
                        MerchantFilterOption(
                          value: 'PENDING',
                          label: 'Chờ xác thực eKYC',
                        ),
                        MerchantFilterOption(
                          value: 'REJECTED',
                          label: 'Đã từ chối',
                        ),
                      ],
                      onSelected: (val) {
                        setState(() {
                          _selectedApproval = val;
                          _currentPage = 1;
                        });
                        _fetchMerchants(page: 1);
                      },
                    ),
                    MerchantDropdownFilter<String>(
                      label: _statusFilterLabel,
                      value: _selectedStatus,
                      width: 168,
                      options: const [
                        MerchantFilterOption(
                          value: 'ALL',
                          label: 'Hoạt động: Tất cả',
                        ),
                        MerchantFilterOption(
                          value: 'ACTIVE',
                          label: 'Đang hoạt động',
                        ),
                        MerchantFilterOption(
                          value: 'PENDING_ACTIVATION',
                          label: 'Chờ kích hoạt',
                        ),
                        MerchantFilterOption(
                          value: 'SUSPENDED',
                          label: 'Tạm khóa',
                        ),
                        MerchantFilterOption(
                          value: 'DISABLED',
                          label: 'Vô hiệu hóa',
                        ),
                      ],
                      onSelected: (val) {
                        setState(() {
                          _selectedStatus = val;
                          _currentPage = 1;
                        });
                        _fetchMerchants(page: 1);
                      },
                    ),
                    MerchantDropdownFilter<String>(
                      label: _apiFilterLabel,
                      value: _selectedApiStatus,
                      width: 192,
                      options: const [
                        MerchantFilterOption(
                          value: 'ALL',
                          label: 'Liên kết API: Tất cả',
                        ),
                        MerchantFilterOption(
                          value: 'LINKED',
                          label: 'Đã liên kết',
                        ),
                        MerchantFilterOption(
                          value: 'PENDING_KEY',
                          label: 'Chờ cấp khóa',
                        ),
                        MerchantFilterOption(
                          value: 'NOT_CONNECTED',
                          label: 'Chưa kết nối',
                        ),
                        MerchantFilterOption(
                          value: 'LOCKED',
                          label: 'Khóa kết nối',
                        ),
                      ],
                      onSelected: (val) {
                        setState(() {
                          _selectedApiStatus = val;
                          _currentPage = 1;
                        });
                        _fetchMerchants(page: 1);
                      },
                    ),
                    MerchantDropdownFilter<String>(
                      label: _periodFilterLabel,
                      value: _selectedPeriod,
                      icon: Icons.calendar_today_outlined,
                      width: 140,
                      options: const [
                        MerchantFilterOption(
                          value: 'ALL',
                          label: 'Mọi thời gian',
                        ),
                        MerchantFilterOption(value: 'TODAY', label: 'Hôm nay'),
                        MerchantFilterOption(
                          value: 'THIS_WEEK',
                          label: 'Tuần này',
                        ),
                        MerchantFilterOption(
                          value: 'THIS_MONTH',
                          label: 'Tháng này',
                        ),
                      ],
                      onSelected: (val) {
                        setState(() {
                          _selectedPeriod = val;
                          _startDate = null;
                          _endDate = null;
                          _currentPage = 1;
                        });
                        _fetchMerchants(page: 1);
                      },
                    ),
                    MerchantDropdownFilter<String>(
                      key: const ValueKey('merchant_sort_by_filter'),
                      label: _sortFilterLabel,
                      value: _sortBy,
                      icon: Icons.sort_rounded,
                      width: 178,
                      options: const [
                        MerchantFilterOption(
                          value: 'created_at',
                          label: 'Sắp xếp: Ngày đăng ký',
                        ),
                        MerchantFilterOption(
                          value: 'merchant_code',
                          label: 'Sắp xếp: Mã Merchant',
                        ),
                      ],
                      onSelected: (val) {
                        if (val == _sortBy) return;
                        final defaultDir =
                            val == 'merchant_code' ? 'asc' : 'desc';
                        _onSortChanged(val, defaultDir);
                      },
                    ),
                    Tooltip(
                      message: _sortDir == 'asc'
                          ? 'Đang sắp xếp tăng dần — nhấn để chuyển giảm dần'
                          : 'Đang sắp xếp giảm dần — nhấn để chuyển tăng dần',
                      child: InkWell(
                        key: const ValueKey('merchant_sort_dir_toggle'),
                        borderRadius: BorderRadius.circular(4),
                        onTap: () => _onSortChanged(
                          _sortBy,
                          _sortDir == 'asc' ? 'desc' : 'asc',
                        ),
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: merchantTintColor(context),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _sortDir == 'asc'
                                    ? Icons.arrow_upward_rounded
                                    : Icons.arrow_downward_rounded,
                                size: 15,
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? const Color(0xFF60A5FA)
                                    : merchantBlue,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _sortDir == 'asc' ? 'Tăng dần' : 'Giảm dần',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: merchantInkColor(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    MerchantButton(
                      'Đặt lại',
                      icon: Icons.restart_alt,
                      onPressed: _resetFilters,
                    ),
                    MerchantButton(
                      'Làm mới',
                      icon: Icons.refresh,
                      onPressed: () {
                        if (!_isLoading) {
                          _fetchMerchants(forceRefresh: true);
                        }
                      },
                    ),
                  ],
                ),
              ),
              _buildTableContent(),
              MerchantPagination(
                'Hiển thị $startItem – $endItem trên $_totalItems Merchant     |     $_limit dòng / trang',
                currentPage: _currentPage,
                totalPages: _totalPages,
                lastPage: '$_totalPages',
                onPageChanged: (newPage) => _fetchMerchants(page: newPage),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTableContent() {
    if (_isLoading && _items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: AppShimmerLoading.tableRows(rows: 5),
      );
    }

    if (_errorMessage != null && _items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(
          children: [
            const Icon(Icons.error_outline, color: merchantRed, size: 36),
            const SizedBox(height: 12),
            merchantText(
              _errorMessage!,
              size: 13,
              color: merchantRed,
              weight: FontWeight.w600,
            ),
            const SizedBox(height: 12),
            MerchantButton(
              'Thử lại',
              icon: Icons.refresh,
              primary: true,
              onPressed: () => _fetchMerchants(forceRefresh: true),
            ),
          ],
        ),
      );
    }

    if (_items.isEmpty) {
      return AppEmptyState(
        icon: Icons.storefront_outlined,
        title: 'Không tìm thấy đối tác Merchant phù hợp',
        message:
            'Vui lòng kiểm tra lại từ khóa tìm kiếm hoặc điều chỉnh bộ lọc hiện tại.',
        actionLabel: 'Đặt lại bộ lọc',
        onAction: _resetFilters,
      );
    }

    return MerchantTable(
      headings: const [
        'MÃ MERCHANT',
        'TÊN MERCHANT / DOANH NGHIỆP',
        'CHỦ SỞ HỮU & SĐT',
        'EMAIL LIÊN HỆ',
        'HỒ SƠ EKYC',
        'HOẠT ĐỘNG',
        'LIÊN KẾT API',
        'NGÀY ĐĂNG KÝ',
        'TÁC VỤ NHANH',
      ],
      widths: const [130, 225, 150, 200, 145, 120, 130, 130, 155],
      sortKeys: const [
        'merchant_code',
        null,
        null,
        null,
        null,
        null,
        null,
        'created_at',
        null,
      ],
      defaultSortDirs: const [
        'asc',
        'desc',
        'desc',
        'desc',
        'desc',
        'desc',
        'desc',
        'desc',
        'desc',
      ],
      sortBy: _sortBy,
      sortDir: _sortDir,
      onSortChanged: _onSortChanged,
      rowColors: [
        for (final merchant in _items)
          merchant.approvalStatus == 'PENDING'
              ? const Color(0xFFFFFBF0)
              : merchant.operationalStatus == 'SUSPENDED'
              ? const Color(0xFFFFF5F5)
              : null,
      ],
      onRowTap: (index) {
        if (index >= 0 && index < _items.length) {
          _openMerchant(_items[index].id, 0);
        }
      },
      rows: [
        for (final merchant in _items)
          [
            merchantText(
              merchant.merchantCode,
              size: 11,
              color: merchantNavy,
              mono: true,
            ),
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: merchantTintColor(context),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: merchantText(
                    merchant.initials,
                    size: 11,
                    color: merchantNavy,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      merchantText(
                        merchant.storeName,
                        size: 12,
                        weight: FontWeight.w600,
                      ),
                      merchantText(
                        merchant.subtitleText,
                        size: 10,
                        color: merchantMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                merchantText(merchant.ownerName, size: 11),
                merchantText(
                  merchant.phone,
                  size: 10,
                  mono: true,
                  color: merchantMuted,
                ),
              ],
            ),
            merchantText(
              merchant.email ?? 'Chưa cập nhật',
              size: 10,
              mono: true,
              color: merchantMuted,
            ),
            MerchantBadge(
              merchant.approvalLabel,
              color: merchant.approvalStatus == 'APPROVED'
                  ? merchantGreen
                  : merchant.approvalStatus == 'REJECTED'
                  ? merchantRed
                  : merchantAmber,
            ),
            MerchantBadge(
              merchant.operationalLabel,
              color: merchant.operationalStatus == 'ACTIVE'
                  ? merchantGreen
                  : merchant.operationalStatus == 'SUSPENDED'
                  ? merchantRed
                  : merchantMuted,
              dot: false,
            ),
            MerchantBadge(
              merchant.apiStatusLabel,
              color: merchant.apiStatus == 'LOCKED'
                  ? merchantRed
                  : merchant.apiStatus == 'PENDING_KEY'
                  ? merchantAmber
                  : merchant.apiStatus == 'NOT_CONNECTED'
                  ? merchantMuted
                  : merchantBlue,
              dot: false,
            ),
            merchantText(
              merchant.formattedCreatedDate,
              size: 10,
              mono: true,
              color: merchantNavy,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: () => _openMerchant(merchant.id, 0),
                borderRadius: BorderRadius.circular(4),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.visibility_outlined,
                    size: 18,
                    color: merchantBlue,
                  ),
                ),
              ),
            ),
          ],
      ],
    );
  }
}
