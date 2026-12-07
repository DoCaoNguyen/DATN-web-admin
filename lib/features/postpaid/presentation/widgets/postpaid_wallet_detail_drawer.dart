import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../data/postpaid_admin_api_service.dart';
import '../../models/postpaid_admin_models.dart';
import 'postpaid_ui_helpers.dart';
import 'unlock_proof_viewer_dialog.dart';

class PostpaidWalletDetailDrawer extends StatefulWidget {
  const PostpaidWalletDetailDrawer({
    super.key,
    required this.userId,
    required this.apiService,
    required this.onMutated,
  });

  final String userId;
  final PostpaidAdminApiService apiService;
  final VoidCallback onMutated;

  @override
  State<PostpaidWalletDetailDrawer> createState() =>
      _PostpaidWalletDetailDrawerState();
}

class _PostpaidWalletDetailDrawerState
    extends State<PostpaidWalletDetailDrawer> {
  PostpaidWalletDetailModel? _detail;
  bool _isLoading = true;
  bool _isMutating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final detail = await widget.apiService.getWalletDetail(
        widget.userId,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _freeze(PostpaidWalletItem wallet) async {
    final reason = await showPostpaidReasonDialog(
      context,
      title: 'Khóa thủ công Ví trả sau',
      subtitle:
          'Ví sẽ chuyển sang trạng thái tạm khóa thủ công, chặn chi tiêu QR nhưng người dùng vẫn trả nợ bình thường.',
      confirmLabel: 'Xác nhận khóa ví',
      isDanger: true,
    );
    if (reason == null || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await widget.apiService.freezeWallet(wallet.userId, reason: reason);
      if (!mounted) return;
      widget.onMutated();
      await _loadDetail(forceRefresh: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _unfreeze(PostpaidWalletItem wallet) async {
    final reason = await showPostpaidReasonDialog(
      context,
      title: 'Mở khóa Ví trả sau thủ công',
      subtitle:
          'Chuyển ví từ FROZEN sang ACTIVE. Chỉ áp dụng cho ví không thuộc diện OVERDUE_REPEAT.',
      confirmLabel: 'Xác nhận mở khóa',
    );
    if (reason == null || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await widget.apiService.unfreezeWallet(wallet.userId, reason: reason);
      if (!mounted) return;
      widget.onMutated();
      await _loadDetail(forceRefresh: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _adjustLimit(PostpaidWalletItem wallet) async {
    final result = await showPostpaidLimitAdjustDialog(context, wallet: wallet);
    if (result == null || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await widget.apiService.adjustCreditLimit(
        wallet.userId,
        creditLimit: result.creditLimit,
        reason: result.reason,
      );
      if (!mounted) return;
      widget.onMutated();
      await _loadDetail(forceRefresh: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  String _initials(String? name) {
    final trimmed = (name ?? '').trim();
    if (trimmed.isEmpty) return 'VP';
    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length == 1) {
      return parts[0].length >= 2
          ? parts[0].substring(0, 2).toUpperCase()
          : parts[0].toUpperCase();
    }
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.getSurface(context);
    final background = AppColors.getBackground(context);
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);
    final shortCode = buildPostpaidShortCode(widget.userId);
    final activatedDate = formatPostpaidActivatedDate(
      _detail?.wallet.activatedAt,
    );

    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: Colors.transparent,
        child: Container(
          key: const Key('drawer-postpaid-wallet-detail'),
          constraints: const BoxConstraints(maxWidth: 640),
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: background,
            boxShadow: AppDimensions.drawerShadow,
            border: Border(left: BorderSide(color: border)),
          ),
          child: Column(
            children: [
              // Sticky Header matching UserDetailDrawer
              Container(
                padding: const EdgeInsets.fromLTRB(24, 18, 16, 16),
                decoration: BoxDecoration(
                  color: surface,
                  border: Border(bottom: BorderSide(color: border)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chi tiết Ví trả sau',
                            style: AppTypography.titleMedium(
                              color: textPrimary,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Tooltip(
                                message: 'Sao chép ID người dùng (UUID)',
                                child: InkWell(
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(text: widget.userId),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Đã sao chép ID người dùng (UUID)',
                                        ),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(4),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        shortCode,
                                        style: AppTypography.monoCode(
                                          color: AppColors.getPrimaryText(
                                            context,
                                          ),
                                          fontSize: 12.5,
                                        ).copyWith(fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.copy_rounded,
                                        size: 13,
                                        color: textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (activatedDate != null)
                                Text(
                                  '• Kích hoạt: $activatedDate',
                                  style: AppTypography.bodySmall(
                                    color: textSecondary,
                                  ).copyWith(fontSize: 12.5),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tải lại',
                      onPressed: _isLoading
                          ? null
                          : () => _loadDetail(forceRefresh: true),
                      icon: Icon(
                        Icons.refresh_rounded,
                        color: textSecondary,
                        size: 20,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng ngăn chi tiết',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close, color: textSecondary, size: 20),
                    ),
                  ],
                ),
              ),

              // Body
              Expanded(
                child: _isLoading && _detail == null
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null && _detail == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 36,
                                color: AppColors.danger,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: AppTypography.bodyMedium(
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: () => _loadDetail(forceRefresh: true),
                                icon: const Icon(Icons.refresh_rounded, size: 17),
                                label: const Text('Thử lại'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _buildBody(context, _detail!),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, PostpaidWalletDetailModel detail) {
    final isDark = AppColors.isDark(context);
    final surface = AppColors.getSurface(context);
    final surfaceMuted = AppColors.getSurfaceMuted(context);
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);

    final w = detail.wallet;
    final canFreeze = w.status == 'ACTIVE' && !_isMutating;
    final canUnfreeze =
        w.status == 'FROZEN' && w.lockReason != 'OVERDUE_REPEAT' && !_isMutating;
    final canAdjustLimit = w.status != 'INACTIVE' && !_isMutating;

    final ratio = w.creditLimit > 0
        ? (w.usedAmount / w.creditLimit).clamp(0.0, 1.0)
        : 0.0;
    final usedPercentText = (ratio * 100).toStringAsFixed(0);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // 1. User Profile Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            border: Border.all(color: border),
            boxShadow: isDark ? null : AppDimensions.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.getActiveSegmentBg(context),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _initials(w.fullName),
                      style: AppTypography.titleSmall(color: Colors.white)
                          .copyWith(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          w.fullName ?? 'Người dùng',
                          style: AppTypography.titleSmall(
                            color: textPrimary,
                          ).copyWith(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.phone_outlined,
                                  size: 14,
                                  color: textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  w.phone ?? '--',
                                  style: AppTypography.monoCode(
                                    color: textSecondary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.email_outlined,
                                  size: 14,
                                  color: textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  w.email ?? '--',
                                  style: AppTypography.bodySmall(
                                    color: textSecondary,
                                  ).copyWith(fontSize: 12.5),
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
              const SizedBox(height: 12),
              Divider(height: 1, color: border),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  buildPostpaidStatusChip(
                    context,
                    w.status,
                    lockReason: w.lockReason,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: w.overdueCount > 0
                          ? AppColors.getWarningBg(context)
                          : (isDark
                                ? AppColors.darkBackground
                                : AppColors.slate100),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: w.overdueCount > 0
                            ? AppColors.getWarningBorder(context)
                            : border,
                      ),
                    ),
                    child: Text(
                      'Số lần quá hạn: ${w.overdueCount}',
                      style: AppTypography.labelSmall(
                        color: w.overdueCount > 0
                            ? AppColors.getWarningText(context)
                            : textSecondary,
                      ).copyWith(fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (w.daysOverdue > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.getDangerBg(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.getDangerBorder(context),
                        ),
                      ),
                      child: Text(
                        'Quá hạn ${w.daysOverdue} ngày',
                        style: AppTypography.labelSmall(
                          color: AppColors.getDangerText(context),
                        ).copyWith(fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        if (w.status == 'FROZEN' && w.lockReason == 'OVERDUE_REPEAT') ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.getWarningBg(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.getWarningBorder(context)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: AppColors.getWarningText(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Ví bị khóa tự động do quá hạn từ lần thứ 2 trở lên. Việc mở khóa bắt buộc đi qua xét duyệt ảnh chứng minh thu nhập.',
                    style: AppTypography.bodySmall(
                      color: AppColors.getWarningText(context),
                    ).copyWith(fontSize: 12.5, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 14),

        // 2. Hero BNPL Credit Limit & Action Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.22),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'HẠN MỨC & DƯ NỢ VÍ TRẢ SAU',
                    style: AppTypography.labelSmall(
                      color: Colors.white.withValues(alpha: 0.85),
                    ).copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Kỳ ${formatPostpaidCycle(w.currentCycleMonth)}',
                      style: AppTypography.monoCode(
                        color: Colors.white,
                        fontSize: 11.5,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Đang sử dụng',
                          style: AppTypography.labelSmall(
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatPostpaidVnd(w.usedAmount),
                            style: AppTypography.currencyDisplay(
                              color: Colors.white,
                            ).copyWith(fontSize: 24, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Còn khả dụng',
                        style: AppTypography.labelSmall(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatPostpaidVnd(w.availableLimit),
                        style: AppTypography.monoCode(
                          color: const Color(0xFFA7F3D0),
                          fontSize: 16,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    ratio >= 0.85
                        ? const Color(0xFFFCA5A5)
                        : const Color(0xFF6EE7B7),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Đã dùng $usedPercentText% hạn mức',
                    style: AppTypography.labelSmall(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  Text(
                    'Tổng hạn mức: ${formatPostpaidVnd(w.creditLimit)}',
                    style: AppTypography.monoCode(
                      color: Colors.white,
                      fontSize: 11.5,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              if (canAdjustLimit || canFreeze || canUnfreeze) ...[
                const SizedBox(height: 14),
                Divider(height: 1, color: Colors.white.withValues(alpha: 0.2)),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (canAdjustLimit)
                      ElevatedButton.icon(
                        key: const Key('btn-drawer-limit-adjust'),
                        onPressed: () => _adjustLimit(w),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.secondary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusMd,
                          ),
                        ),
                        icon: const Icon(Icons.tune_rounded, size: 17),
                        label: const Text(
                          'Khôi phục / Nâng hạn mức',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    if (canFreeze)
                      OutlinedButton.icon(
                        key: const Key('btn-drawer-freeze'),
                        onPressed: () => _freeze(w),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.danger),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusMd,
                          ),
                        ),
                        icon: const Icon(Icons.lock_outline_rounded, size: 17),
                        label: const Text(
                          'Khóa ví thủ công',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    if (canUnfreeze)
                      OutlinedButton.icon(
                        key: const Key('btn-drawer-unfreeze'),
                        onPressed: () => _unfreeze(w),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.success),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusMd,
                          ),
                        ),
                        icon: const Icon(Icons.lock_open_rounded, size: 17),
                        label: const Text(
                          'Mở khóa thủ công',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 3. Detailed Financial Breakdown Card
        _DrawerSectionCard(
          icon: Icons.receipt_long_outlined,
          title: 'Chi tiết nghĩa vụ & Chu kỳ thanh toán',
          child: LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 10.0;
              final itemWidth = (constraints.maxWidth - spacing) / 2;
              final items = [
                ('Hạn mức tối đa', formatPostpaidVnd(w.creditLimit), false),
                ('Đã sử dụng', formatPostpaidVnd(w.usedAmount), false),
                ('Khả dụng', formatPostpaidVnd(w.availableLimit), false),
                ('Nợ gốc sao kê', formatPostpaidVnd(w.billedAmount), false),
                ('Phí dịch vụ', formatPostpaidVnd(w.serviceFeeAmount), false),
                (
                  'Phí chậm trả',
                  formatPostpaidVnd(w.lateFeeAmount),
                  w.lateFeeAmount > 0,
                ),
                ('Chưa chốt kỳ', formatPostpaidVnd(w.unbilledAmount), false),
                (
                  'Gốc kỳ quá hạn',
                  formatPostpaidVnd(w.overdueCyclePrincipal),
                  w.overdueCyclePrincipal > 0,
                ),
                (
                  'Kỳ hiện tại',
                  formatPostpaidCycle(w.currentCycleMonth),
                  false,
                ),
                ('Hạn thanh toán', w.dueDate ?? '--', w.daysOverdue > 0),
              ];

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: items.map((item) {
                  return Container(
                    width: itemWidth,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkBackground
                          : surfaceMuted,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$1,
                          style: AppTypography.labelSmall(
                            color: textSecondary,
                          ).copyWith(fontSize: 11.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.$2,
                          style: AppTypography.monoCode(
                            color: item.$3 ? AppColors.danger : textPrimary,
                            fontSize: 13.5,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ),

        const SizedBox(height: 16),

        // 4. Unlock Requests Section
        _DrawerSectionCard(
          icon: Icons.verified_user_outlined,
          title: 'Hồ sơ xin mở khóa (${detail.unlockRequests.length})',
          child: detail.unlockRequests.isEmpty
              ? Text(
                  'Chưa có hồ sơ xin mở khóa.',
                  style: AppTypography.bodySmall(color: textSecondary),
                )
              : Column(
                  children: detail.unlockRequests.map((req) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkBackground
                            : surfaceMuted,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMd,
                        ),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${req.status} · ${req.proofCount} ảnh chứng minh',
                                  style: AppTypography.labelMedium(
                                    color: textPrimary,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  req.adminNote ?? req.userNote ?? '--',
                                  style: AppTypography.bodySmall(
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            onPressed: () {
                              showDialog<void>(
                                context: context,
                                builder: (_) => UnlockProofViewerDialog(
                                  request: req,
                                  apiService: widget.apiService,
                                  onReviewed: () {
                                    widget.onMutated();
                                    _loadDetail(forceRefresh: true);
                                  },
                                ),
                              );
                            },
                            child: const Text('Xem hồ sơ'),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),

        const SizedBox(height: 16),

        // 5. Recent Ledger Entries Section
        _DrawerSectionCard(
          icon: Icons.swap_vert_rounded,
          title: 'Sổ cái biến động gần đây (${detail.entries.length})',
          child: detail.entries.isEmpty
              ? Text(
                  'Chưa có bút toán nào.',
                  style: AppTypography.bodySmall(color: textSecondary),
                )
              : Column(
                  children: detail.entries.map((entry) {
                    final dt = tryParseLocalDateTime(entry.createdAt);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkBackground
                            : surfaceMuted,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMd,
                        ),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${postpaidEntryActionLabel(entry.action)} · ${formatPostpaidVnd(entry.amount)}',
                                  style: AppTypography.labelMedium(
                                    color: textPrimary,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${dt != null ? formatDateTimeFull(dt) : '--'} · ${entry.note ?? ''}',
                                  style: AppTypography.bodySmall(
                                    color: textSecondary,
                                  ).copyWith(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Nợ: ${formatPostpaidVnd(entry.usedAfter)}',
                            style: AppTypography.monoCode(
                              color: textSecondary,
                              fontSize: 12,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),

        const SizedBox(height: 16),

        // 6. Admin Audit History Section
        _DrawerSectionCard(
          icon: Icons.history_rounded,
          title: 'Lịch sử kiểm toán Admin (${detail.auditHistory.length})',
          child: detail.auditHistory.isEmpty
              ? Text(
                  'Chưa có tác động từ Quản trị viên.',
                  style: AppTypography.bodySmall(color: textSecondary),
                )
              : Column(
                  children: detail.auditHistory.map((audit) {
                    final dt = tryParseLocalDateTime(audit.createdAt);
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkBackground
                            : surfaceMuted,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMd,
                        ),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${postpaidAdminAuditLabel(audit.action)} · ${audit.adminName ?? 'Admin'}',
                            style: AppTypography.labelMedium(
                              color: textPrimary,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${dt != null ? formatDateTimeFull(dt) : '--'} — ${audit.reason}',
                            style: AppTypography.bodySmall(
                              color: textSecondary,
                            ).copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}

class _DrawerSectionCard extends StatelessWidget {
  const _DrawerSectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final surface = AppColors.getSurface(context);
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(color: border),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.getPrimaryText(context)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.titleSmall(
                    color: textPrimary,
                  ).copyWith(fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
