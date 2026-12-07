import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/percent_formatter.dart';
import '../../../core/widgets/admin_change_history_panel.dart';
import '../../../core/widgets/kyc_image_gallery.dart';
import '../data/merchant_api_service.dart';
import '../models/merchant_model.dart';
import 'merchant_credentials_view.dart';
import 'widgets/merchant_credential_history.dart';
import 'widgets/merchant_ui.dart';
import 'widgets/edit_merchant_profile_dialog.dart';
import 'widgets/merchant_status_dialog.dart';

class MerchantDetailView extends StatefulWidget {
  final String? merchantId;
  final MerchantApiService? apiService;
  final int tab;
  final ValueChanged<int> onTabChanged;
  final VoidCallback onBack;

  const MerchantDetailView({
    super.key,
    this.merchantId,
    this.apiService,
    required this.tab,
    required this.onTabChanged,
    required this.onBack,
  });

  @override
  State<MerchantDetailView> createState() => _MerchantDetailViewState();
}

class _MerchantDetailViewState extends State<MerchantDetailView> {
  late final MerchantApiService _apiService;
  bool _isLoading = true;
  String? _errorMessage;
  MerchantDetailModel? _detail;
  DateTime _lastRefreshedAt = DateTime.now();
  bool _changingStatus = false;
  int _detailRevision = 0;
  MerchantFeeConfigSummary? _feeConfig;
  bool _feeConfigLoading = false;
  int _historyRefreshTick = 0;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? MerchantApiService();
    _fetchDetail();
  }

  @override
  void didUpdateWidget(covariant MerchantDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.merchantId != widget.merchantId) {
      _fetchDetail();
    }
  }

  Future<void> _fetchDetail({bool forceRefresh = false}) async {
    final revision = ++_detailRevision;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      String? targetId = widget.merchantId;
      if (targetId == null || targetId.trim().isEmpty) {
        final listRes = await _apiService.getMerchants(page: 1, limit: 1);
        if (listRes.items.isNotEmpty) {
          targetId = listRes.items.first.id;
        }
      }

      if (targetId == null || targetId.trim().isEmpty) {
        if (!mounted || revision != _detailRevision) return;
        setState(() {
          _errorMessage = 'Không tìm thấy đối tác Merchant để hiển thị.';
          _isLoading = false;
        });
        return;
      }

      final detail = await _apiService.getMerchantDetail(
        targetId,
        forceRefresh: forceRefresh,
      );
      if (!mounted || revision != _detailRevision) return;
      setState(() {
        _detail = detail;
        _lastRefreshedAt = DateTime.now();
        _isLoading = false;
        _feeConfigLoading = true;
        if (forceRefresh) {
          _historyRefreshTick++;
        }
      });
      unawaited(_fetchFeeConfig(targetId, revision, forceRefresh: forceRefresh));
    } on MerchantApiException catch (e) {
      if (!mounted || revision != _detailRevision) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || revision != _detailRevision) return;
      setState(() {
        _errorMessage = 'Không thể tải thông tin chi tiết đối tác Merchant.';
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchFeeConfig(
    String merchantId,
    int revision, {
    bool forceRefresh = false,
  }) async {
    try {
      final summary = await _apiService.getMerchantFeeConfig(
        merchantId,
        forceRefresh: forceRefresh,
      );
      if (!mounted || revision != _detailRevision) return;
      setState(() {
        _feeConfig = summary;
        _feeConfigLoading = false;
      });
    } catch (_) {
      if (!mounted || revision != _detailRevision) return;
      setState(() {
        _feeConfigLoading = false;
      });
    }
  }

  Future<void> _changeMerchantStatus() async {
    final current = _detail;
    if (current == null || !current.canChangeStatus || _changingStatus) return;
    setState(() {
      _changingStatus = true;
    });
    final revision = ++_detailRevision;
    bool isCurrent() =>
        mounted && revision == _detailRevision && _detail?.id == current.id;
    try {
      final updated = await MerchantStatusDialog.show(
        context,
        merchant: current,
        onSave: ({required status, required expectedStatus, required reason}) =>
            _apiService.updateMerchantStatus(
              id: current.id,
              status: status,
              expectedStatus: expectedStatus,
              reason: reason,
            ),
        onReload: () async {
          final refreshed = await _apiService.getMerchantDetail(current.id);
          if (isCurrent()) {
            setState(() {
              _detail = refreshed;
              _lastRefreshedAt = DateTime.now();
            });
          }
          return refreshed;
        },
      );
      if (updated == null || !isCurrent()) return;
      setState(() {
        _detail = _detail!.copyWithStatus(
          status: updated.status,
          updatedAt: updated.updatedAt,
        );
        _lastRefreshedAt = DateTime.now();
        _historyRefreshTick++;
      });
      String message = updated.status == 'BLOCKED'
          ? 'Đã tạm khóa Merchant thành công.'
          : 'Đã mở khóa Merchant thành công.';
      try {
        final refreshed = await _apiService.getMerchantDetail(current.id);
        if (!isCurrent()) return;
        setState(() {
          _detail = refreshed;
          _lastRefreshedAt = DateTime.now();
        });
      } catch (_) {
        message +=
            ' Chưa tải lại được thông tin chi tiết khác. Vui lòng làm mới để kiểm tra.';
      }
      if (!mounted || !isCurrent()) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() {
          _changingStatus = false;
        });
      }
    }
  }

  Future<void> _editMerchantProfile() async {
    final current = _detail;
    if (current == null) return;
    final revision = ++_detailRevision;
    final updated = await EditMerchantProfileDialog.show(
      context,
      merchant: current,
      onSave: ({required profile, required reason}) =>
          _apiService.updateMerchantProfile(
            id: current.id,
            profile: profile,
            reason: reason,
          ),
    );
    if (updated == null || !mounted || revision != _detailRevision) return;

    final status = current.rawUserStatus.toUpperCase();
    final apiStatus = status == 'BLOCKED' || status == 'SUSPENDED'
        ? 'LOCKED'
        : status != 'ACTIVE'
        ? 'NOT_CONNECTED'
        : !current.integration.hasApiKey || !current.integration.hasSecretKey
        ? 'PENDING_KEY'
        : updated.callBackUrl == null || updated.callBackUrl!.trim().isEmpty
        ? 'NOT_CONNECTED'
        : 'LINKED';
    setState(() {
      _detail = current.copyWithProfile(
        fullName: updated.fullName,
        phone: updated.phone,
        email: updated.email,
        callBackUrl: updated.callBackUrl,
        updatedAt: updated.updatedAt,
        apiStatus: apiStatus,
      );
      _lastRefreshedAt = DateTime.now();
      _historyRefreshTick++;
    });

    // Reload all derived Merchant details after applying the API's safe profile result.
    try {
      final refreshed = await _apiService.getMerchantDetail(current.id);
      if (!mounted ||
          revision != _detailRevision ||
          _detail?.id != current.id) {
        return;
      }
      setState(() {
        _detail = refreshed;
        _lastRefreshedAt = DateTime.now();
      });
    } on MerchantApiException catch (error) {
      if (!mounted || revision != _detailRevision) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Hồ sơ đã được lưu. Không thể tải lại các thông tin chi tiết khác: ${error.message}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted || revision != _detailRevision) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hồ sơ đã được lưu; một số thông tin chi tiết chưa tải lại được.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _copyText(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label: $text'),
        behavior: SnackBarBehavior.floating,
        width: 340,
      ),
    );
  }

  String get _formattedRefreshTime => formatDateTimeFull(_lastRefreshedAt);

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    final currentMonth = DateTime.now().month;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 8,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                TextButton.icon(
                  onPressed: widget.onBack,
                  icon: const Icon(Icons.arrow_back, size: 15),
                  label: const Text(
                    'Quản lý Merchant',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                merchantText(
                  '/  Chi tiết đối tác  /',
                  size: 12,
                  color: merchantMuted,
                ),
                MerchantBadge(
                  d?.merchantCode ?? 'Đang tải...',
                  color: merchantBlue,
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                merchantText(
                  'Cập nhật hệ thống: ',
                  size: 11,
                  color: merchantMuted,
                ),
                merchantText(
                  _formattedRefreshTime,
                  size: 11,
                  mono: true,
                  weight: FontWeight.w600,
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Làm mới dữ liệu chi tiết',
                  child: InkWell(
                    onTap: () => _fetchDetail(forceRefresh: true),
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: merchantSurfaceColor(context),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: merchantBorderColor(context)),
                      ),
                      child: _isLoading
                          ? const Padding(
                              padding: EdgeInsets.all(6),
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.refresh,
                              size: 15,
                              color: merchantMuted,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (_isLoading && d == null)
          const MerchantPanel(
            padding: EdgeInsets.symmetric(vertical: 72),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_errorMessage != null && d == null)
          MerchantPanel(
            padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
            child: Column(
              children: [
                const Icon(Icons.error_outline, color: merchantRed, size: 40),
                const SizedBox(height: 12),
                merchantText(
                  _errorMessage!,
                  size: 14,
                  color: merchantRed,
                  weight: FontWeight.w600,
                ),
                const SizedBox(height: 16),
                MerchantButton(
                  'Thử lại',
                  icon: Icons.refresh,
                  primary: true,
                  onPressed: () => _fetchDetail(forceRefresh: true),
                ),
              ],
            ),
          )
        else if (d != null) ...[
          _overviewHeader(d),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              MerchantPanel(
                padding: const EdgeInsets.all(6),
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _buildTabButton(
                      index: 0,
                      icon: Icons.receipt_long_outlined,
                      label: 'Tổng quan',
                    ),
                    _buildTabButton(
                      index: 1,
                      icon: Icons.key_outlined,
                      label: 'API Credentials',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: widget.tab == 1
                              ? Colors.white.withValues(alpha: .2)
                              : merchantBlue.withValues(alpha: .1),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: merchantText(
                          'v2.1',
                          size: 9,
                          mono: true,
                          color: widget.tab == 1 ? Colors.white : merchantBlue,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _buildTabButton(
                      index: 2,
                      icon: Icons.history,
                      label: 'Lịch sử quản trị',
                      trailing: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: widget.tab == 2
                              ? Colors.white
                              : merchantMuted.withValues(alpha: .5),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    MerchantButton(
                      'Số dư ví: ${formatVndCurrency(d.balance)}',
                      icon: Icons.account_balance_wallet_outlined,
                      color: merchantNavy,
                    ),
                  ],
                ),
              ),
              MerchantPanel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    merchantText(
                      'Sản lượng tháng $currentMonth:',
                      size: 11,
                      color: merchantMuted,
                    ),
                    merchantText(
                      formatVndCurrency(d.metrics.currentMonthVolume),
                      size: 12,
                      mono: true,
                      color: merchantNavy,
                      weight: FontWeight.w700,
                    ),
                    Container(
                      width: 1,
                      height: 14,
                      color: merchantBorderColor(context),
                    ),
                    MerchantBadge(
                      '${d.metrics.momGrowthPercent >= 0 ? '+' : ''}${d.metrics.momGrowthPercent.toStringAsFixed(1)}% MoM',
                      color: d.metrics.momGrowthPercent >= 0
                          ? merchantGreen
                          : merchantAmber,
                      dot: false,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (widget.tab == 0) _overview(d),
          if (widget.tab == 1)
            MerchantCredentialsView(
              detail: d,
              apiService: _apiService,
              onChanged: () => _fetchDetail(forceRefresh: true),
            ),
          if (widget.tab == 2)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminChangeHistoryPanel(
                  panelKey: const ValueKey('merchant_change_history_section'),
                  entityId: d.id,
                  refreshTick: _historyRefreshTick,
                  fetchPage: (page, limit, forceRefresh) =>
                      _apiService.getMerchantHistory(
                        merchantId: d.id,
                        page: page,
                        limit: limit,
                        forceRefresh: forceRefresh,
                      ),
                ),
                const SizedBox(height: 24),
                MerchantCredentialHistory(
                  key: ValueKey(d.id),
                  merchantId: d.id,
                  apiService: _apiService,
                ),
              ],
            ),
          const SizedBox(height: 24),
        ],
      ],
    );
  }

  Widget _buildTabButton({
    required int index,
    required IconData icon,
    required String label,
    Widget? trailing,
  }) {
    final active = widget.tab == index;
    return TextButton(
      onPressed: () => widget.onTabChanged(index),
      style: TextButton.styleFrom(
        backgroundColor: active ? merchantBlue : merchantSurfaceColor(context),
        foregroundColor: active ? Colors.white : merchantMuted,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: active ? Colors.white : merchantMuted),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? Colors.white : merchantMuted,
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 7), trailing],
        ],
      ),
    );
  }

  Widget _overviewHeader(MerchantDetailModel d) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: Stack(
      children: [
        MerchantPanel(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 24,
            runSpacing: 20,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 560,
                child: Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 82,
                          height: 86,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [merchantNavy, merchantBlue],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: merchantSurfaceColor(context),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.shopping_bag_outlined,
                                  size: 32,
                                  color: Theme.of(context).brightness == Brightness.dark
                                      ? const Color(0xFF93C5FD)
                                      : merchantNavy,
                                ),
                                const SizedBox(height: 6),
                                merchantText(
                                  d.initials,
                                  size: 10,
                                  color: merchantNavy,
                                  weight: FontWeight.w700,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: d.approvalStatus == 'APPROVED'
                                  ? merchantGreen
                                  : merchantAmber,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Icon(
                              d.approvalStatus == 'APPROVED'
                                  ? Icons.verified
                                  : Icons.schedule,
                              size: 13,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 22),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 4,
                            children: [
                              merchantText(
                                d.storeName,
                                size: 22,
                                weight: FontWeight.w700,
                              ),
                              merchantText(
                                '(Chủ sở hữu: ${d.owner.fullName})',
                                size: 12,
                                color: merchantMuted,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: merchantTintColor(context),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: merchantBorderColor(context),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    merchantText(
                                      'MÃ ĐỐI TÁC: ',
                                      size: 10,
                                      color: merchantMuted,
                                      weight: FontWeight.w600,
                                    ),
                                    merchantText(
                                      d.merchantCode,
                                      size: 11,
                                      mono: true,
                                      color: merchantNavy,
                                      weight: FontWeight.w700,
                                    ),
                                  ],
                                ),
                              ),
                              MerchantBadge(
                                d.approvalBadgeText,
                                color: d.approvalStatus == 'APPROVED'
                                    ? merchantGreen
                                    : d.approvalStatus == 'REJECTED'
                                    ? merchantRed
                                    : merchantAmber,
                              ),
                              MerchantBadge(
                                d.operationalBadgeText,
                                color: d.operationalStatus == 'ACTIVE'
                                    ? merchantGreen
                                    : d.operationalStatus == 'SUSPENDED'
                                    ? merchantRed
                                    : merchantMuted,
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 13,
                                    color: merchantMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  merchantText(
                                    'Tham gia: ${formatDateOnly(d.createdAt)}',
                                    size: 11,
                                    color: merchantMuted,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  MerchantButton(
                    'Chỉnh sửa thông tin',
                    icon: Icons.edit_note,
                    onPressed: _changingStatus ? null : _editMerchantProfile,
                  ),
                  MerchantButton(
                    d.rawUserStatus == 'BLOCKED'
                        ? 'Mở khóa hoạt động'
                        : 'Tạm khóa hoạt động',
                    icon: d.rawUserStatus == 'BLOCKED'
                        ? Icons.lock_open_outlined
                        : Icons.lock_outline,
                    color: d.rawUserStatus == 'BLOCKED'
                        ? merchantGreen
                        : merchantRed,
                    onPressed: d.canChangeStatus && !_changingStatus
                        ? _changeMerchantStatus
                        : null,
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: merchantTintColor(context),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: merchantBorderColor(context)),
                    ),
                    child: PopupMenuButton<String>(
                      key: const ValueKey('merchant_detail_more_menu'),
                      tooltip: 'Tác vụ nhanh',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 220,
                        maxWidth: 320,
                      ),
                      onSelected: (action) {
                        if (action == 'refresh') {
                          _fetchDetail(forceRefresh: true);
                        } else if (action == 'copy_code') {
                          _copyText(d.merchantCode, 'Mã Merchant');
                        } else if (action == 'copy_uuid') {
                          _copyText(d.id, 'UUID Merchant');
                        } else if (action == 'credentials') {
                          widget.onTabChanged(1);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'refresh',
                          child: Row(
                            children: [
                              Icon(Icons.refresh, size: 16),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Làm mới dữ liệu',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'copy_code',
                          child: Row(
                            children: [
                              const Icon(Icons.copy_outlined, size: 16),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Sao chép mã (${d.merchantCode})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'copy_uuid',
                          child: Row(
                            children: [
                              Icon(Icons.fingerprint, size: 16),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Sao chép UUID đối tác',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'credentials',
                          child: Row(
                            children: [
                              Icon(Icons.key_outlined, size: 16),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Chuyển tab API Credentials',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      child: const SizedBox(
                        width: 38,
                        height: 38,
                        child: Center(
                          child: Icon(
                            Icons.more_vert,
                            size: 18,
                            color: merchantMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          right: 16,
          bottom: -18,
          child: IgnorePointer(
            child: Text(
              d.initials,
              style: TextStyle(
                fontSize: 96,
                fontWeight: FontWeight.w800,
                color: merchantNavy.withValues(alpha: .03),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _overview(MerchantDetailModel d) {
    final reviewedByName =
        d.reviewDecision.reviewedBy?.fullName ?? 'Hệ thống Quản trị Ví Điện Tử';
    final reviewedByInitials = d.reviewDecision.reviewedBy?.initials ?? 'AD';
    final reviewedByRole = d.reviewDecision.reviewedBy?.role ?? 'Super Admin';
    final reviewedAtText = d.reviewDecision.reviewedAt != null
        ? formatDateTimeFull(d.reviewDecision.reviewedAt!)
        : formatDateTimeFull(d.createdAt);
    final reviewReason =
        d.reviewDecision.reason ??
        'Hồ sơ giấy phép kinh doanh và định danh đối tác đầy đủ, đủ điều kiện tích hợp ví điện tử và mở cổng kết nối API v2.';

    final lastApiCallValue = d.integration.lastApiCallAt != null
        ? '${formatDateTimeFull(d.integration.lastApiCallAt!)}\n${d.integration.lastPaymentReference ?? ''}'
        : 'Chưa phát sinh yêu cầu thanh toán';

    final webhookStatusLabel = d.integration.lastWebhookStatus != null
        ? '${d.integration.lastWebhookStatus} OK'
        : (d.integration.webhookConfigured ? 'Đã cấu hình' : 'Chưa cấu hình');

    return MerchantColumns(
      leftFlex: 7,
      rightFlex: 5,
      left: Column(
        children: [
          MerchantPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MerchantSectionTitle(
                  'Hồ sơ Doanh nghiệp & Điểm bán',
                  subtitle:
                      'Dữ liệu pháp lý được đồng bộ từ Cơ sở dữ liệu ĐKKD & eKYC',
                  icon: Icons.business_outlined,
                  trailing: MerchantBadge(
                    d.approvalStatus == 'APPROVED'
                        ? 'Đã xác thực eKYC'
                        : d.approvalStatus == 'REJECTED'
                        ? 'Đã từ chối'
                        : 'Chờ xác thực eKYC',
                    color: d.approvalStatus == 'APPROVED'
                        ? merchantGreen
                        : d.approvalStatus == 'REJECTED'
                        ? merchantRed
                        : merchantAmber,
                  ),
                ),
                const SizedBox(height: 24),
                MerchantGrid(
                  minWidth: 175,
                  children: [
                    MerchantField(
                      'MÃ MERCHANT',
                      d.merchantCode,
                      filled: true,
                      mono: true,
                      color: merchantNavy,
                      trailingIcon: Icons.content_copy,
                      onTrailingTap: () =>
                          _copyText(d.merchantCode, 'Mã Merchant'),
                    ),
                    MerchantField(
                      'TÊN HIỂN THỊ THANH TOÁN',
                      d.storeName,
                      filled: true,
                      leadingIcon: Icons.storefront_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                MerchantField('Tên đăng ký kinh doanh (ĐKKD)', d.storeName),
                const SizedBox(height: 24),
                MerchantGrid(
                  minWidth: 175,
                  children: [
                    MerchantField('Loại hình kinh doanh', d.businessType),
                    MerchantField(
                      'Mã số thuế / Số ĐKKD',
                      d.taxCode ?? 'Chưa cập nhật',
                      mono: true,
                      trailingIcon: d.taxCode != null
                          ? Icons.check_circle
                          : Icons.info_outline,
                      trailingIconColor: d.taxCode != null
                          ? merchantGreen
                          : merchantAmber,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                MerchantField(
                  'Địa chỉ trụ sở / Điểm kinh doanh',
                  d.address ?? 'Chưa cập nhật địa chỉ trụ sở',
                  leadingIcon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 24),
                MerchantGrid(
                  minWidth: 175,
                  children: [
                    MerchantField(
                      'Email tiếp nhận đối soát',
                      d.email ?? 'Chưa cập nhật',
                      mono: true,
                      color: merchantNavy,
                      leadingIcon: Icons.mail_outline,
                    ),
                    MerchantField(
                      'Điện thoại liên hệ',
                      d.phone,
                      mono: true,
                      leadingIcon: Icons.call_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                MerchantField(
                  'Thời điểm đăng ký hồ sơ',
                  '${formatDateTimeFull(d.createdAt)} (Từ cổng Merchant Online)',
                  filled: true,
                  mono: true,
                  leadingIcon: Icons.schedule,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          MerchantPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MerchantSectionTitle(
                  'Đại diện Pháp luật & Chủ sở hữu',
                  subtitle: 'Tài khoản liên kết với hồ sơ doanh nghiệp',
                  icon: Icons.badge_outlined,
                  trailing: MerchantBadge(
                    d.owner.kycVerified
                        ? 'KYC Cấp 2 Hoàn tất'
                        : 'Chờ hoàn tất KYC',
                    color: d.owner.kycVerified ? merchantGreen : merchantAmber,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: merchantTintColor(context),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 14,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: merchantNavy,
                        child: Text(
                          d.owner.initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              merchantText(
                                d.owner.fullName,
                                size: 16,
                                weight: FontWeight.w600,
                              ),
                              const MerchantBadge(
                                'Chủ doanh nghiệp',
                                color: merchantBlue,
                                dot: false,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 10,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              merchantText(
                                'Mã tài khoản ví: ${d.owner.userCode}',
                                size: 11,
                                mono: true,
                                color: merchantNavy,
                              ),
                              MerchantBadge(
                                d.owner.status == 'ACTIVE'
                                    ? 'Đang hoạt động'
                                    : 'Tạm khóa',
                                color: d.owner.status == 'ACTIVE'
                                    ? merchantGreen
                                    : merchantRed,
                              ),
                            ],
                          ),
                        ],
                      ),
                      MerchantButton(
                        'Sao chép ID (${d.owner.userCode})',
                        icon: Icons.copy_outlined,
                        onPressed: () =>
                            _copyText(d.owner.userId, 'UUID Chủ sở hữu'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                MerchantGrid(
                  minWidth: 175,
                  children: [
                    MerchantField(
                      'Mã định danh / Mã số thuế',
                      d.taxCode ?? 'Chưa cập nhật',
                      filled: true,
                      mono: true,
                      trailingIcon: Icons.verified_user_outlined,
                      trailingIconColor: merchantGreen,
                    ),
                    MerchantField(
                      'Số điện thoại chính chủ',
                      d.owner.phone,
                      filled: true,
                      mono: true,
                      trailingBadge: const MerchantBadge(
                        'OTP Đã xác thực',
                        dot: false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                MerchantField(
                  'Email cá nhân đăng ký',
                  d.owner.email ?? 'Chưa cập nhật',
                  mono: true,
                  trailingBadge: MerchantBadge(
                    d.totpEnabled
                        ? 'Xác thực 2 bước: Bật (Google Authenticator)'
                        : 'Xác thực 2 bước: Chưa bật',
                    color: d.totpEnabled ? merchantGreen : merchantMuted,
                    dot: false,
                  ),
                ),
                if (d.owner.linkedBanks.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Divider(color: merchantBorderColor(context)),
                  const SizedBox(height: 12),
                  merchantText(
                    'TÀI KHOẢN NGÂN HÀNG LIÊN KẾT (${d.owner.linkedBanks.length})',
                    size: 11,
                    color: merchantNavy,
                    weight: FontWeight.w600,
                  ),
                  const SizedBox(height: 10),
                  for (final bank in d.owner.linkedBanks)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: merchantTintColor(context),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: merchantBorderColor(context)),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.account_balance_outlined,
                                size: 16,
                                color: merchantBlue,
                              ),
                              const SizedBox(width: 8),
                              merchantText(
                                '${bank.bankName} (${bank.bankCode})  •  ${bank.accountNumber}',
                                size: 12,
                                mono: true,
                                weight: FontWeight.w600,
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              merchantText(
                                bank.accountHolderName,
                                size: 11,
                                color: merchantMuted,
                              ),
                              if (bank.isDefault)
                                const MerchantBadge(
                                  'Mặc định',
                                  color: merchantBlue,
                                  dot: false,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          MerchantPanel(
            key: const ValueKey('merchant_kyc_gallery_card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const MerchantSectionTitle(
                  'Ảnh định danh eKYC & Khuôn mặt',
                  subtitle: 'Chế độ chỉ đọc đối soát hồ sơ định danh chủ doanh nghiệp',
                  icon: Icons.badge_outlined,
                ),
                const SizedBox(height: 16),
                KycImageGallery(
                  entityId: d.id,
                  frontImageUrl: d.kycDocuments.frontImageUrl,
                  backImageUrl: d.kycDocuments.backImageUrl,
                  faceImageUrl: d.kycDocuments.faceImageUrl,
                  faceMatchScore: d.kycDocuments.faceMatchScore,
                  fetchImageBytes: (side, rawUrl) =>
                      _apiService.fetchMerchantKycImage(
                        merchantId: d.id,
                        side: side,
                        rawUrl: rawUrl,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
      right: Column(
        children: [
          MerchantPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const MerchantSectionTitle(
                  'Quyết định Quản trị & Thẩm định',
                  subtitle: 'Biên bản kiểm toán hồ sơ định danh & vận hành',
                  icon: Icons.gavel_outlined,
                  trailing: Icon(
                    Icons.policy_outlined,
                    color: merchantMuted,
                    size: 20,
                  ),
                ),
                const SizedBox(height: 24),
                MerchantPanel(
                  color: merchantTint,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MerchantField(
                        'Trạng thái eKYC',
                        d.approvalStatus == 'APPROVED'
                            ? 'Đã xác thực eKYC'
                            : d.approvalStatus == 'REJECTED'
                            ? 'Đã từ chối hồ sơ'
                            : 'Chờ xác thực eKYC',
                        color: d.approvalStatus == 'APPROVED'
                            ? merchantGreen
                            : d.approvalStatus == 'REJECTED'
                            ? merchantRed
                            : merchantAmber,
                      ),
                      const SizedBox(height: 16),
                      MerchantField(
                        'Trạng thái vận hành',
                        d.operationalStatus == 'ACTIVE'
                            ? 'Đang hoạt động (Cổng mở)'
                            : d.operationalStatus == 'SUSPENDED'
                            ? 'Tạm khóa hoạt động'
                            : d.operationalBadgeText,
                        color: d.operationalStatus == 'ACTIVE'
                            ? merchantGreen
                            : d.operationalStatus == 'SUSPENDED'
                            ? merchantRed
                            : merchantAmber,
                      ),
                      const SizedBox(height: 16),
                      MerchantField(
                        'Thời điểm cập nhật gần nhất',
                        reviewedAtText,
                        mono: true,
                      ),
                      const SizedBox(height: 16),
                      merchantText(
                        'Cán bộ thẩm định',
                        size: 11,
                        color: merchantMuted,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 11,
                            backgroundColor: merchantNavy,
                            child: Text(
                              reviewedByInitials,
                              style: const TextStyle(
                                fontSize: 9,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          merchantText(
                            reviewedByName,
                            size: 13,
                            weight: FontWeight.w600,
                          ),
                          MerchantBadge(
                            reviewedByRole,
                            color: merchantBlue,
                            dot: false,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? merchantBlue.withValues(alpha: 0.16)
                        : const Color(0xFFE8EFFF),
                    border: const Border(
                      left: BorderSide(color: merchantBlue, width: 3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      merchantText(
                        'Ghi chú thẩm định hồ sơ:',
                        size: 12,
                        weight: FontWeight.w600,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '“$reviewReason”',
                        style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF94A3B8)
                              : merchantMuted,
                          height: 1.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          MerchantPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MerchantSectionTitle(
                  'Tình trạng Tích hợp & Cổng API',
                  subtitle: 'Giám sát sức khỏe kết nối',
                  icon: Icons.terminal,
                  trailing: MerchantBadge(
                    d.integration.apiStatus,
                    color: d.integration.apiStatus == 'LINKED'
                        ? merchantGreen
                        : d.integration.apiStatus == 'LOCKED'
                        ? merchantRed
                        : merchantAmber,
                  ),
                ),
                const SizedBox(height: 24),
                MerchantGrid(
                  minWidth: 130,
                  gap: 12,
                  children: [
                    MerchantField(
                      'BỘ KHÓA ĐANG CHẠY',
                      d.integration.hasApiKey
                          ? '01 bộ khóa (v2.0)'
                          : 'Chưa cấp khóa',
                      filled: true,
                      color: merchantNavy,
                    ),
                    MerchantField(
                      'TỶ LỆ THÀNH CÔNG',
                      d.integration.successRate != null
                          ? '${formatAdaptivePercentValue(d.integration.successRate)} (${d.integration.successRequests}/${d.integration.totalRequests})'
                          : 'Chưa phát sinh (${d.integration.totalRequests})',
                      filled: true,
                      mono: true,
                      color: merchantGreen,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                MerchantField(
                  'Khóa API (Đã che bảo mật)',
                  d.integration.apiKeyMasked ?? 'Chưa cấp phát API Key',
                  mono: true,
                ),
                const SizedBox(height: 20),
                MerchantField(
                  'Lần gọi API gần nhất',
                  lastApiCallValue,
                  filled: true,
                  mono: true,
                  trailingBadge: MerchantBadge(
                    '${d.integration.totalRequests} requests',
                    dot: false,
                  ),
                ),
                const SizedBox(height: 14),
                merchantText(
                  'Callback URL: ${d.integration.callBackUrl ?? 'Chưa cấu hình'}',
                  size: 11,
                  color: merchantMuted,
                  mono: true,
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: merchantTintColor(context),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: merchantBorderColor(context)),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.dns_outlined,
                            size: 16,
                            color: merchantBlue,
                          ),
                          const SizedBox(width: 8),
                          merchantText(
                            'Webhook Endpoint',
                            size: 11,
                            weight: FontWeight.w500,
                          ),
                        ],
                      ),
                      MerchantBadge(
                        webhookStatusLabel,
                        color: d.integration.webhookConfigured
                            ? merchantGreen
                            : merchantAmber,
                        dot: false,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                MerchantButton(
                  'Quản lý API Credentials & Webhooks',
                  icon: Icons.arrow_forward,
                  onPressed: () => widget.onTabChanged(1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildFeeConfigSummaryPanel(),
        ],
      ),
    );
  }

  Widget _buildFeeConfigSummaryPanel() {
    final summary = _feeConfig;
    final tiersRaw = summary?.effectiveConfig['tiers'];
    final tiers = tiersRaw is List ? tiersRaw : const [];
    final pricingMode =
        summary?.effectiveConfig['pricing_mode']?.toString() ?? 'TIERED_BPS';
    final flatFee = summary?.effectiveConfig['flat_fee'];

    return MerchantPanel(
      key: const ValueKey('merchant_fee_config_summary_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MerchantSectionTitle(
            'Biểu phí hiệu lực & Hạn mức rút tiền',
            subtitle: 'Đồng bộ từ cấu hình mặc định hệ thống & hạn mức tháng',
            icon: Icons.payments_outlined,
            trailing: _feeConfigLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : summary != null
                ? MerchantBadge(
                    'Theo giao dịch',
                    color: merchantBlue,
                    dot: false,
                  )
                : null,
          ),
          const SizedBox(height: 18),
          if (summary == null)
            merchantText(
              _feeConfigLoading
                  ? 'Đang tải cấu hình biểu phí...'
                  : 'Chưa có dữ liệu biểu phí hiệu lực.',
              size: 12,
              color: merchantMuted,
            )
          else ...[
            MerchantGrid(
              minWidth: 140,
              gap: 12,
              children: [
                MerchantField(
                  'GÓI PHÍ ĐANG ÁP DỤNG',
                  summary.feePlan,
                  filled: true,
                  mono: true,
                  color: merchantNavy,
                ),
                MerchantField(
                  'HẠN MỨC RÚT MIỄN PHÍ (${summary.withdrawQuota.monthKey.isEmpty ? 'THÁNG' : summary.withdrawQuota.monthKey})',
                  'Còn ${formatVndCurrency(summary.withdrawQuota.remainingFreeQuota)} / ${formatVndCurrency(summary.withdrawQuota.quotaPerMonth)}',
                  filled: true,
                  mono: true,
                  color: merchantGreen,
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (pricingMode == 'FLAT' && flatFee != null)
              merchantText(
                'Phí cố định thanh toán: ${formatVndCurrency(num.tryParse(flatFee.toString()) ?? 0)}',
                size: 12,
                weight: FontWeight.w600,
              )
            else if (tiers.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final t in tiers.whereType<Map>())
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: merchantText(
                        'Từ ${formatVndCurrency(num.tryParse(t['from_amount']?.toString() ?? '') ?? 0)}: ${((num.tryParse(t['rate_bps']?.toString() ?? '') ?? 0) / 100).toStringAsFixed(2)}%',
                        size: 12,
                        mono: true,
                      ),
                    ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
