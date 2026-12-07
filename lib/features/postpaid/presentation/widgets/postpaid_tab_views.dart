import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/widgets/app_date_range_picker.dart';
import '../../../system_configs/presentation/widgets/system_config_form_helpers.dart';
import '../../data/postpaid_admin_api_service.dart';
import '../../models/postpaid_admin_models.dart';
import 'postpaid_ui_helpers.dart';
import 'unlock_proof_viewer_dialog.dart';

/// Wallets list tab matching the reference card-row layout with toolbar & pagination.
class PostpaidWalletsTabView extends StatelessWidget {
  const PostpaidWalletsTabView({
    super.key,
    required this.searchController,
    required this.statusFilter,
    required this.sortBy,
    required this.wallets,
    required this.totalItems,
    required this.offset,
    required this.pageLimit,
    required this.isLoading,
    required this.error,
    required this.onSearchSubmit,
    required this.onStatusChanged,
    required this.onSortChanged,
    required this.onOpenWallet,
    required this.onPrevPage,
    required this.onNextPage,
  });

  final TextEditingController searchController;
  final String statusFilter;
  final String sortBy;
  final List<PostpaidWalletItem> wallets;
  final int totalItems;
  final int offset;
  final int pageLimit;
  final bool isLoading;
  final String? error;
  final VoidCallback onSearchSubmit;
  final ValueChanged<String> onStatusChanged;
  final ValueChanged<String> onSortChanged;
  final ValueChanged<String> onOpenWallet;
  final VoidCallback? onPrevPage;
  final VoidCallback? onNextPage;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final surface = AppColors.getSurface(context);
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Toolbar Container
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            border: Border.all(color: border),
            boxShadow: isDark ? null : AppDimensions.cardShadow,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final searchField = TextField(
                key: const Key('input-postpaid-wallet-search'),
                controller: searchController,
                onSubmitted: (_) => onSearchSubmit(),
                style: AppTypography.bodyMedium(color: textPrimary),
                decoration: InputDecoration(
                  hintText: 'Tìm tên, SĐT, email, mã ví (VD: VTS-793B)...',
                  hintStyle: AppTypography.bodySmall(color: textSecondary),
                  isDense: true,
                  filled: true,
                  fillColor:
                      isDark ? AppColors.darkBackground : AppColors.slate50,
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: textSecondary,
                  ),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    onPressed: onSearchSubmit,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: AppDimensions.borderRadiusMd,
                    borderSide: BorderSide(color: border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppDimensions.borderRadiusMd,
                    borderSide: BorderSide(color: border),
                  ),
                ),
              );

              final statusDropdown = _StyledDropdownBox<String>(
                child: DropdownButton<String>(
                  key: const Key('filter-postpaid-wallet-status'),
                  value: statusFilter,
                  isDense: true,
                  style: AppTypography.bodySmall(
                    color: textPrimary,
                  ).copyWith(fontWeight: FontWeight.w500),
                  dropdownColor: surface,
                  items: const [
                    DropdownMenuItem(
                      value: 'ALL',
                      child: Text('Tất cả trạng thái'),
                    ),
                    DropdownMenuItem(
                      value: 'ACTIVE',
                      child: Text('Đang hoạt động'),
                    ),
                    DropdownMenuItem(
                      value: 'PAST_DUE',
                      child: Text('Quá hạn'),
                    ),
                    DropdownMenuItem(
                      value: 'FROZEN',
                      child: Text('Đang khóa'),
                    ),
                    DropdownMenuItem(
                      value: 'INACTIVE',
                      child: Text('Chưa kích hoạt'),
                    ),
                  ],
                  onChanged: (next) {
                    if (next != null) onStatusChanged(next);
                  },
                ),
              );

              const validSortValues = {
                'used_amount:desc',
                'due_date:asc',
                'updated_at:desc',
                'activated_at:desc',
                'activated_at:asc',
              };
              final effectiveSortValue = validSortValues.contains(sortBy)
                  ? sortBy
                  : switch (sortBy) {
                      'due_date' => 'due_date:asc',
                      'updated_at' => 'updated_at:desc',
                      'activated_at' => 'activated_at:desc',
                      _ => 'used_amount:desc',
                    };

              final sortDropdown = _StyledDropdownBox<String>(
                child: DropdownButton<String>(
                  key: const Key('filter-postpaid-wallet-sort'),
                  value: effectiveSortValue,
                  isDense: true,
                  style: AppTypography.bodySmall(
                    color: textPrimary,
                  ).copyWith(fontWeight: FontWeight.w500),
                  dropdownColor: surface,
                  items: const [
                    DropdownMenuItem(
                      value: 'used_amount:desc',
                      child: Text('Sắp xếp: Dư nợ cao nhất'),
                    ),
                    DropdownMenuItem(
                      value: 'due_date:asc',
                      child: Text('Sắp xếp: Hạn thanh toán gần nhất'),
                    ),
                    DropdownMenuItem(
                      value: 'updated_at:desc',
                      child: Text('Sắp xếp: Cập nhật gần nhất'),
                    ),
                    DropdownMenuItem(
                      value: 'activated_at:desc',
                      child: Text('Sắp xếp: Ngày kích hoạt mới nhất'),
                    ),
                    DropdownMenuItem(
                      value: 'activated_at:asc',
                      child: Text('Sắp xếp: Ngày kích hoạt cũ nhất'),
                    ),
                  ],
                  onChanged: (next) {
                    if (next != null) onSortChanged(next);
                  },
                ),
              );

              if (constraints.maxWidth >= 800) {
                return Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 12),
                    statusDropdown,
                    const SizedBox(width: 12),
                    sortDropdown,
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  searchField,
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [statusDropdown, sortDropdown],
                  ),
                ],
              );
            },
          ),
        ),

        const SizedBox(height: 14),

        // Wallets List
        if (isLoading && wallets.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 48),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              border: Border.all(color: border),
            ),
            child: const Center(child: CircularProgressIndicator()),
          )
        else if (error != null && wallets.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.getDangerBg(context),
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              border: Border.all(color: AppColors.getDangerBorder(context)),
            ),
            child: Text(
              error!,
              style: AppTypography.bodySmall(
                color: AppColors.getDangerText(context),
              ),
            ),
          )
        else if (wallets.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              border: Border.all(color: border),
            ),
            child: Center(
              child: Text(
                'Không tìm thấy Ví trả sau phù hợp.',
                style: AppTypography.bodySmall(color: textSecondary),
              ),
            ),
          )
        else
          Column(
            children: wallets
                .map(
                  (w) => _WalletRowCard(
                    wallet: w,
                    onTap: () => onOpenWallet(w.userId),
                  ),
                )
                .toList(),
          ),

        const SizedBox(height: 8),

        // Pagination Footer
        _PostpaidPaginationFooter(
          itemCount: wallets.length,
          totalItems: totalItems,
          offset: offset,
          pageLimit: pageLimit,
          itemLabel: 'ví trả sau',
          onPrevPage: onPrevPage,
          onNextPage: onNextPage,
        ),
      ],
    );
  }
}

class _WalletRowCard extends StatelessWidget {
  const _WalletRowCard({required this.wallet, required this.onTap});

  final PostpaidWalletItem wallet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final surface = AppColors.getSurface(context);
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);

    final upperStatus = wallet.status.toUpperCase();
    final Color iconBg;
    final Color iconColor;
    if (upperStatus == 'PAST_DUE') {
      iconBg = AppColors.getDangerBg(context);
      iconColor = AppColors.danger;
    } else if (upperStatus == 'FROZEN') {
      iconBg = AppColors.getWarningBg(context);
      iconColor = AppColors.warning;
    } else {
      iconBg = AppColors.getInfoSurface(context);
      iconColor = AppColors.getPrimaryText(context);
    }

    final shortCode = buildPostpaidShortCode(wallet.userId);
    final activatedDate = formatPostpaidActivatedDate(wallet.activatedAt);
    final fallbackEmail = (wallet.email ?? '').trim();
    final secondaryMeta = activatedDate != null
        ? 'Kích hoạt: $activatedDate'
        : (fallbackEmail.isNotEmpty ? fallbackEmail : null);
    final ratio = wallet.creditLimit > 0
        ? (wallet.usedAmount / wallet.creditLimit).clamp(0.0, 1.0)
        : 0.0;
    final debtColor = upperStatus == 'PAST_DUE'
        ? AppColors.danger
        : (wallet.usedAmount > 0
              ? (upperStatus == 'FROZEN' ? AppColors.warning : AppColors.danger)
              : textPrimary);

    final identityBlock = Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.account_balance_wallet_outlined,
            size: 20,
            color: iconColor,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    wallet.fullName ?? '--',
                    style: AppTypography.bodyMedium(
                      color: textPrimary,
                    ).copyWith(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '(${wallet.phone ?? '--'})',
                    style: AppTypography.monoCode(
                      color: textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isDark ? AppColors.darkBackground : AppColors.slate100,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: border),
                    ),
                    child: Text(
                      'Mã ví: $shortCode',
                      style: AppTypography.monoCode(
                        color: textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  if (secondaryMeta != null)
                    Text(
                      '• $secondaryMeta',
                      style: AppTypography.bodySmall(
                        color: textSecondary,
                      ).copyWith(fontSize: 11.5),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    Widget metricColumn({
      required String label,
      required String value,
      Color? valueColor,
      Widget? bottomExtra,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall(color: textMuted).copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.35,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: AppTypography.monoCode(
              color: valueColor ?? textPrimary,
              fontSize: 13,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
          if (bottomExtra != null) ...[
            const SizedBox(height: 5),
            bottomExtra,
          ],
        ],
      );
    }

    final utilizationBar = SizedBox(
      width: 72,
      height: 4,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          value: ratio,
          backgroundColor:
              isDark ? AppColors.darkSurfaceHover : AppColors.slate200,
          valueColor: AlwaysStoppedAnimation<Color>(
            wallet.usedAmount > 0 ? debtColor : AppColors.primary,
          ),
        ),
      ),
    );

    final dueDateLabel = wallet.dueDate ?? '—';
    final dueColor = wallet.daysOverdue > 0 ? AppColors.danger : textPrimary;

    final metricsBlock = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: metricColumn(
            label: 'HẠN MỨC',
            value: formatPostpaidVnd(wallet.creditLimit),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: metricColumn(
            label: 'ĐANG NỢ',
            value: formatPostpaidVnd(wallet.usedAmount),
            valueColor: debtColor,
            bottomExtra: utilizationBar,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: metricColumn(
            label: 'HẠN TRẢ',
            value: dueDateLabel,
            valueColor: dueColor,
            bottomExtra: wallet.daysOverdue > 0
                ? Text(
                    'Quá ${wallet.daysOverdue} ngày',
                    style: AppTypography.labelSmall(
                      color: AppColors.danger,
                    ).copyWith(fontSize: 10.5, fontWeight: FontWeight.w600),
                  )
                : null,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: metricColumn(
            label: 'QUÁ HẠN',
            value: '${wallet.overdueCount} lần',
            valueColor: wallet.overdueCount > 0
                ? AppColors.warning
                : AppColors.getSuccessText(context),
          ),
        ),
      ],
    );

    final statusChip = KeyedSubtree(
      key: Key('wallet-status-chip-${wallet.userId}'),
      child: buildPostpaidStatusChip(
        context,
        wallet.status,
        lockReason: wallet.lockReason,
        maxLines: 1,
      ),
    );

    final desktopStatusColumn = SizedBox(
      width: 268,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: statusChip,
            ),
          ),
          const SizedBox(width: 10),
          Icon(Icons.chevron_right_rounded, size: 18, color: textMuted),
        ],
      ),
    );

    final compactStatusAndArrow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: statusChip),
        const SizedBox(width: 10),
        Icon(Icons.chevron_right_rounded, size: 18, color: textMuted),
      ],
    );

    return Container(
      key: Key('wallet-row-${wallet.userId}'),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(color: border),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 880) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 4, child: identityBlock),
                      const SizedBox(width: 16),
                      Expanded(flex: 5, child: metricsBlock),
                      const SizedBox(width: 16),
                      desktopStatusColumn,
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: identityBlock),
                        const SizedBox(width: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 236),
                          child: compactStatusAndArrow,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: border),
                    const SizedBox(height: 12),
                    metricsBlock,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Unlock requests queue tab styled consistently with the Postpaid dashboard.
class PostpaidUnlockRequestsTabView extends StatelessWidget {
  const PostpaidUnlockRequestsTabView({
    super.key,
    required this.apiService,
    required this.searchController,
    required this.statusFilter,
    required this.requests,
    required this.totalItems,
    required this.isLoading,
    required this.error,
    required this.onSearchSubmit,
    required this.onStatusChanged,
    required this.onReviewed,
  });

  final PostpaidAdminApiService apiService;
  final TextEditingController searchController;
  final String statusFilter;
  final List<PostpaidUnlockRequestItem> requests;
  final int totalItems;
  final bool isLoading;
  final String? error;
  final VoidCallback onSearchSubmit;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onReviewed;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final surface = AppColors.getSurface(context);
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(color: border),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final searchField = TextField(
                controller: searchController,
                onSubmitted: (_) => onSearchSubmit(),
                style: AppTypography.bodyMedium(color: textPrimary),
                decoration: InputDecoration(
                  hintText: 'Tìm theo tên, SĐT, email...',
                  hintStyle: AppTypography.bodySmall(color: textSecondary),
                  isDense: true,
                  filled: true,
                  fillColor:
                      isDark ? AppColors.darkBackground : AppColors.slate50,
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: textSecondary,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: AppDimensions.borderRadiusMd,
                    borderSide: BorderSide(color: border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppDimensions.borderRadiusMd,
                    borderSide: BorderSide(color: border),
                  ),
                ),
              );

              final statusDropdown = _StyledDropdownBox<String>(
                child: DropdownButton<String>(
                  key: const Key('filter-postpaid-unlock-status'),
                  value: statusFilter,
                  isDense: true,
                  style: AppTypography.bodySmall(
                    color: textPrimary,
                  ).copyWith(fontWeight: FontWeight.w500),
                  dropdownColor: surface,
                  items: const [
                    DropdownMenuItem(
                      value: 'PENDING',
                      child: Text('Chờ duyệt'),
                    ),
                    DropdownMenuItem(
                      value: 'APPROVED',
                      child: Text('Đã duyệt'),
                    ),
                    DropdownMenuItem(
                      value: 'REJECTED',
                      child: Text('Đã từ chối'),
                    ),
                    DropdownMenuItem(value: 'ALL', child: Text('Tất cả hồ sơ')),
                  ],
                  onChanged: (next) {
                    if (next != null) onStatusChanged(next);
                  },
                ),
              );

              if (constraints.maxWidth >= 560) {
                return Row(
                  children: [
                    SizedBox(width: 320, child: searchField),
                    const SizedBox(width: 12),
                    statusDropdown,
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  searchField,
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IntrinsicWidth(child: statusDropdown),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Text(
            'Tổng: $totalItems hồ sơ mở khóa',
            style: AppTypography.labelSmall(color: textSecondary),
          ),
          const SizedBox(height: 12),
          if (isLoading && requests.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (error != null && requests.isEmpty)
            Text(error!, style: const TextStyle(color: AppColors.danger))
          else if (requests.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Không có yêu cầu mở khóa nào ở trạng thái này.',
                  style: AppTypography.bodySmall(color: textSecondary),
                ),
              ),
            )
          else
            Column(
              children: requests.map((req) {
                final createdDt = tryParseLocalDateTime(req.createdAt);
                final statusUpper = req.status.toUpperCase();
                final isPending = statusUpper == 'PENDING';
                final (statusLabel, badgeBg, badgeBorder, badgeText) =
                    switch (statusUpper) {
                  'APPROVED' => (
                      'Đã duyệt',
                      AppColors.getSuccessBg(context),
                      AppColors.getSuccessBorder(context),
                      AppColors.getSuccessText(context),
                    ),
                  'REJECTED' => (
                      'Đã từ chối',
                      AppColors.getDangerBg(context),
                      AppColors.getDangerBorder(context),
                      AppColors.getDangerText(context),
                    ),
                  _ => (
                      'Chờ duyệt',
                      AppColors.getWarningBg(context),
                      AppColors.getWarningBorder(context),
                      AppColors.getWarningText(context),
                    ),
                };

                return Container(
                  key: Key('unlock-row-${req.id}'),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isDark ? AppColors.darkBackground : AppColors.slate50,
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
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '${req.fullName ?? '--'} (${req.phone ?? '--'})',
                                  style: AppTypography.bodyMedium(
                                    color: textPrimary,
                                  ).copyWith(fontWeight: FontWeight.w600),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeBg,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: badgeBorder),
                                  ),
                                  child: Text(
                                    statusLabel,
                                    style: AppTypography.labelSmall(
                                      color: badgeText,
                                    ).copyWith(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Quá hạn ${req.overdueCountSnapshot} lần · Hạn mức: ${formatPostpaidVnd(req.currentCreditLimit ?? req.creditLimitSnapshot)} · ${req.proofCount} ảnh · ${createdDt != null ? formatDateTimeFull(createdDt) : '--'}',
                              style: AppTypography.bodySmall(
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        key: Key('btn-view-unlock-${req.id}'),
                        onPressed: () {
                          showDialog<void>(
                            context: context,
                            builder: (_) => UnlockProofViewerDialog(
                              request: req,
                              apiService: apiService,
                              onReviewed: onReviewed,
                            ),
                          );
                        },
                        icon: Icon(
                          isPending
                              ? Icons.photo_library_outlined
                              : Icons.visibility_outlined,
                          size: 16,
                        ),
                        label: Text(
                          isPending ? 'Xem ảnh & Xử lý' : 'Xem hồ sơ',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isPending
                              ? AppColors.primary
                              : AppColors.getPrimaryContainer(context),
                          foregroundColor: isPending
                              ? Colors.white
                              : (isDark
                                  ? const Color(0xFF93C5FD)
                                  : AppColors.primary),
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusMd,
                            side: isPending
                                ? BorderSide.none
                                : BorderSide(
                                    color: AppColors.getInfoBorder(context),
                                  ),
                          ),
                          textStyle: AppTypography.bodySmall().copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

/// Global ledger tab styled consistently with the Postpaid dashboard.
class PostpaidEntriesTabView extends StatelessWidget {
  const PostpaidEntriesTabView({
    super.key,
    required this.searchController,
    required this.startDate,
    required this.endDate,
    required this.actionFilter,
    required this.entries,
    required this.totalItems,
    required this.isLoading,
    required this.error,
    required this.onSearchSubmit,
    required this.onDateRangeChanged,
    required this.onActionChanged,
    this.usageCount = 0,
    this.offset = 0,
    this.pageLimit = 25,
    this.onOpenWallet,
    this.onPrevPage,
    this.onNextPage,
  });

  final TextEditingController searchController;
  final DateTime startDate;
  final DateTime endDate;
  final String actionFilter;
  final List<PostpaidEntryItem> entries;
  final int totalItems;
  final int usageCount;
  final int offset;
  final int pageLimit;
  final bool isLoading;
  final String? error;
  final VoidCallback onSearchSubmit;
  final void Function(DateTime start, DateTime end) onDateRangeChanged;
  final ValueChanged<String> onActionChanged;
  final ValueChanged<String>? onOpenWallet;
  final VoidCallback? onPrevPage;
  final VoidCallback? onNextPage;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final surface = AppColors.getSurface(context);
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Toolbar Card matching PostpaidWalletsTabView
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            border: Border.all(color: border),
            boxShadow: isDark ? null : AppDimensions.cardShadow,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final searchField = ValueListenableBuilder<TextEditingValue>(
                valueListenable: searchController,
                builder: (context, value, _) {
                  return TextField(
                    key: const Key('input-postpaid-entry-search'),
                    controller: searchController,
                    onSubmitted: (_) => onSearchSubmit(),
                    style: AppTypography.bodyMedium(color: textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Tìm tên, SĐT, mã giao dịch, ghi chú...',
                      hintStyle: AppTypography.bodySmall(color: textSecondary),
                      isDense: true,
                      filled: true,
                      fillColor:
                          isDark ? AppColors.darkBackground : AppColors.slate50,
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: textSecondary,
                      ),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (value.text.isNotEmpty)
                            IconButton(
                              tooltip: 'Xóa từ khóa',
                              icon: const Icon(Icons.close_rounded, size: 16),
                              onPressed: () {
                                searchController.clear();
                                onSearchSubmit();
                              },
                            ),
                          IconButton(
                            tooltip: 'Tìm kiếm',
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            onPressed: onSearchSubmit,
                          ),
                        ],
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: AppDimensions.borderRadiusMd,
                        borderSide: BorderSide(color: border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppDimensions.borderRadiusMd,
                        borderSide: BorderSide(color: border),
                      ),
                    ),
                  );
                },
              );

              final dateRangePicker = AppDateRangePicker(
                key: const Key('filter-postpaid-entry-date-range'),
                initialStartDate: startDate,
                initialEndDate: endDate,
                onDateRangeSelected: onDateRangeChanged,
              );

              final actionDropdown = _StyledDropdownBox<String>(
                child: DropdownButton<String>(
                  key: const Key('filter-postpaid-entry-action'),
                  value: actionFilter,
                  isDense: true,
                  style: AppTypography.bodySmall(
                    color: textPrimary,
                  ).copyWith(fontWeight: FontWeight.w500),
                  dropdownColor: surface,
                  items: const [
                    DropdownMenuItem(
                      value: 'ALL',
                      child: Text('Tất cả loại biến động'),
                    ),
                    DropdownMenuItem(
                      value: 'PURCHASE',
                      child: Text('Thanh toán QR'),
                    ),
                    DropdownMenuItem(
                      value: 'REPAY_PRINCIPAL',
                      child: Text('Trả gốc dư nợ'),
                    ),
                    DropdownMenuItem(
                      value: 'REPAY_SERVICE_FEE',
                      child: Text('Trả phí dịch vụ'),
                    ),
                    DropdownMenuItem(
                      value: 'REPAY_LATE_FEE',
                      child: Text('Trả phí chậm trả'),
                    ),
                    DropdownMenuItem(
                      value: 'SERVICE_FEE',
                      child: Text('Phí dịch vụ tháng'),
                    ),
                    DropdownMenuItem(
                      value: 'LATE_FEE',
                      child: Text('Phí chậm trả'),
                    ),
                    DropdownMenuItem(
                      value: 'LIMIT_ADJUST',
                      child: Text('Điều chỉnh hạn mức'),
                    ),
                    DropdownMenuItem(
                      value: 'REFUND',
                      child: Text('Hoàn tiền'),
                    ),
                    DropdownMenuItem(
                      value: 'STATEMENT_CLOSE',
                      child: Text('Chốt sao kê'),
                    ),
                  ],
                  onChanged: (next) {
                    if (next != null) onActionChanged(next);
                  },
                ),
              );

              if (constraints.maxWidth >= 900) {
                return Row(
                  children: [
                    Expanded(child: searchField),
                    const SizedBox(width: 12),
                    dateRangePicker,
                    const SizedBox(width: 12),
                    actionDropdown,
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  searchField,
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [dateRangePicker, actionDropdown],
                  ),
                ],
              );
            },
          ),
        ),

        const SizedBox(height: 14),

        // Ledger Surface Card
        Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            border: Border.all(color: border),
            boxShadow: isDark ? null : AppDimensions.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Section Card Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.getInfoSurface(context),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: AppColors.getInfoBorder(context),
                            ),
                          ),
                          child: Icon(
                            Icons.receipt_long_rounded,
                            size: 18,
                            color: AppColors.getPrimaryText(context),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Sổ cái biến động toàn hệ thống',
                                    style: AppTypography.titleSmall(
                                      color: textPrimary,
                                    ).copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Container(
                                    key: const Key(
                                      'badge-postpaid-entry-total-count',
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.getInfoSurface(context),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.getInfoBorder(context),
                                      ),
                                    ),
                                    child: Text(
                                      '${formatGroupedInt(totalItems)} bút toán',
                                      style: AppTypography.monoCode(
                                        color:
                                            AppColors.getPrimaryText(context),
                                        fontSize: 11,
                                      ).copyWith(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  Container(
                                    key: const Key(
                                      'badge-postpaid-entry-usage-count',
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.getSuccessBg(context),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.getSuccessBorder(
                                          context,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      '${formatGroupedInt(usageCount)} lượt dùng',
                                      style: AppTypography.monoCode(
                                        color:
                                            AppColors.getSuccessText(context),
                                        fontSize: 11,
                                      ).copyWith(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Theo dõi chi tiết lịch sử phát sinh nợ, thanh toán, phí và điều chỉnh hạn mức Ví trả sau',
                                style: AppTypography.bodySmall(
                                  color: textSecondary,
                                ).copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _LedgerLegendPill(
                          dotColor: AppColors.danger,
                          label: 'Tăng dư nợ (+)',
                        ),
                        _LedgerLegendPill(
                          dotColor: AppColors.success,
                          label: 'Giảm dư nợ (-)',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (isLoading && entries.isNotEmpty)
                const LinearProgressIndicator(minHeight: 2),

              if (isLoading && entries.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 52),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (error != null && entries.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.getDangerBg(context),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                      border: Border.all(
                        color: AppColors.getDangerBorder(context),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: AppColors.getDangerText(context),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            error!,
                            style: AppTypography.bodySmall(
                              color: AppColors.getDangerText(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (entries.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 34,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isDark ? AppColors.darkBackground : AppColors.slate50,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusMd,
                      ),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkSurfaceHover
                                : AppColors.slate100,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.receipt_long_outlined,
                            size: 22,
                            color: textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Không có bút toán sổ cái nào',
                          textAlign: TextAlign.center,
                          style: AppTypography.titleSmall(
                            color: textPrimary,
                          ).copyWith(fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Thử thay đổi bộ lọc loại biến động, kỳ sao kê hoặc từ khóa tìm kiếm để xem dữ liệu.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySmall(
                            color: textSecondary,
                          ).copyWith(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 860) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkBackground
                                  : AppColors.slate50,
                              border: Border(
                                top: BorderSide(color: border),
                                bottom: BorderSide(color: border),
                              ),
                            ),
                            child: Row(
                              children: [
                                _ledgerHeaderCell(
                                  context,
                                  'THỜI GIAN & KỲ',
                                  flex: 15,
                                ),
                                _ledgerHeaderCell(
                                  context,
                                  'CHỦ VÍ TRẢ SAU',
                                  flex: 20,
                                ),
                                _ledgerHeaderCell(
                                  context,
                                  'LOẠI BIẾN ĐỘNG',
                                  flex: 17,
                                ),
                                _ledgerHeaderCell(
                                  context,
                                  'DIỄN GIẢI & MÃ GD',
                                  flex: 22,
                                ),
                                _ledgerHeaderCell(
                                  context,
                                  'SỐ TIỀN',
                                  flex: 13,
                                  alignRight: true,
                                ),
                                _ledgerHeaderCell(
                                  context,
                                  'DƯ NỢ (TRƯỚC → SAU)',
                                  flex: 13,
                                  alignRight: true,
                                ),
                              ],
                            ),
                          ),
                          for (int i = 0; i < entries.length; i++)
                            _LedgerDesktopRow(
                              entry: entries[i],
                              isLast: i == entries.length - 1,
                              onOpenWallet: onOpenWallet,
                            ),
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(height: 1, color: border),
                        for (int i = 0; i < entries.length; i++)
                          _LedgerCompactCardRow(
                            entry: entries[i],
                            isLast: i == entries.length - 1,
                            onOpenWallet: onOpenWallet,
                          ),
                      ],
                    );
                  },
                ),

              // Unified Card Footer Pagination
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkBackground : AppColors.slate50,
                  border: Border(top: BorderSide(color: border)),
                ),
                child: _PostpaidPaginationFooter(
                  itemCount: entries.length,
                  totalItems: totalItems,
                  offset: offset,
                  pageLimit: pageLimit,
                  itemLabel: 'bút toán sổ cái',
                  onPrevPage: onPrevPage,
                  onNextPage: onNextPage,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ledgerHeaderCell(
    BuildContext context,
    String title, {
    required int flex,
    bool alignRight = false,
  }) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
          title,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: AppTypography.labelSmall(
            color: AppColors.getTextSecondary(context),
          ).copyWith(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

class _LedgerLegendPill extends StatelessWidget {
  const _LedgerLegendPill({required this.dotColor, required this.label});

  final Color dotColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : AppColors.slate50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelSmall(
              color: AppColors.getTextSecondary(context),
            ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _LedgerDesktopRow extends StatelessWidget {
  const _LedgerDesktopRow({
    required this.entry,
    required this.isLast,
    this.onOpenWallet,
  });

  final PostpaidEntryItem entry;
  final bool isLast;
  final ValueChanged<String>? onOpenWallet;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);

    final dt = tryParseLocalDateTime(entry.createdAt);
    final fullTime = dt != null ? formatDateTimeFull(dt).split(' ') : const [];
    final dateText = fullTime.isNotEmpty ? fullTime.first : '--';
    final timeText = fullTime.length > 1 ? fullTime[1] : '';
    final shortCode = buildPostpaidShortCode(entry.userId);

    return Material(
      key: Key('entry-row-${entry.id}'),
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpenWallet != null && entry.userId.isNotEmpty
            ? () => onOpenWallet!(entry.userId)
            : null,
        hoverColor: AppColors.getSurfaceHover(context).withValues(alpha: 0.65),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            border: isLast ? null : Border(bottom: BorderSide(color: border)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Thời gian & Kỳ
              Expanded(
                flex: 15,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateText,
                        style: AppTypography.bodySmall(
                          color: textPrimary,
                        ).copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      if (timeText.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          timeText,
                          style: AppTypography.monoCode(
                            color: textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 5),
                      _EntryCycleBadge(cycleMonth: entry.cycleMonth),
                    ],
                  ),
                ),
              ),

              // 2. Chủ ví trả sau
              Expanded(
                flex: 20,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.fullName ?? '--',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyMedium(
                          color: textPrimary,
                        ).copyWith(fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            entry.phone ?? '--',
                            style: AppTypography.monoCode(
                              color: textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: onOpenWallet != null
                                  ? AppColors.getInfoSurface(context)
                                  : (isDark
                                        ? AppColors.darkBackground
                                        : AppColors.slate100),
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: onOpenWallet != null
                                    ? AppColors.getInfoBorder(context)
                                    : border,
                              ),
                            ),
                            child: Text(
                              shortCode,
                              style: AppTypography.monoCode(
                                color: onOpenWallet != null
                                    ? AppColors.getPrimaryText(context)
                                    : textSecondary,
                                fontSize: 10.5,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // 3. Loại biến động
              Expanded(
                flex: 17,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PostpaidEntryActionPill(action: entry.action),
                      if (entry.lateFeeTier != null &&
                          entry.lateFeeTier! > 0) ...[
                        const SizedBox(height: 5),
                        Text(
                          'Phí chậm trả bậc ${entry.lateFeeTier}',
                          style: AppTypography.labelSmall(
                            color: AppColors.getDangerText(context),
                          ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // 4. Diễn giải & Mã giao dịch
              Expanded(
                flex: 22,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (entry.note ?? '').trim().isNotEmpty
                            ? entry.note!.trim()
                            : '—',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall(
                          color: (entry.note ?? '').trim().isNotEmpty
                              ? textPrimary
                              : textMuted,
                        ).copyWith(fontSize: 12.5, height: 1.4),
                      ),
                      if ((entry.txId ?? '').trim().isNotEmpty ||
                          (entry.refTxId ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if ((entry.txId ?? '').trim().isNotEmpty)
                              _CopyableTxChip(txId: entry.txId!.trim()),
                            if ((entry.refTxId ?? '').trim().isNotEmpty)
                              Text(
                                'Tham chiếu: ${entry.refTxId!.trim()}',
                                style: AppTypography.monoCode(
                                  color: textMuted,
                                  fontSize: 10.5,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // 5. Số tiền & Biến động dư nợ
              Expanded(
                flex: 13,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _EntryAmountBlock(entry: entry, alignRight: true),
                ),
              ),

              // 6. Dư nợ (Trước -> Sau)
              Expanded(
                flex: 13,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _EntryBalanceTransition(
                    usedBefore: entry.usedBefore,
                    usedAfter: entry.usedAfter,
                    alignRight: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LedgerCompactCardRow extends StatelessWidget {
  const _LedgerCompactCardRow({
    required this.entry,
    required this.isLast,
    this.onOpenWallet,
  });

  final PostpaidEntryItem entry;
  final bool isLast;
  final ValueChanged<String>? onOpenWallet;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final dt = tryParseLocalDateTime(entry.createdAt);
    final shortCode = buildPostpaidShortCode(entry.userId);

    return Material(
      key: Key('entry-row-${entry.id}'),
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpenWallet != null && entry.userId.isNotEmpty
            ? () => onOpenWallet!(entry.userId)
            : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            border: isLast ? null : Border(bottom: BorderSide(color: border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _PostpaidEntryActionPill(action: entry.action),
                        _EntryCycleBadge(cycleMonth: entry.cycleMonth),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _EntryAmountBlock(entry: entry, alignRight: true),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    entry.fullName ?? '--',
                    style: AppTypography.bodyMedium(
                      color: textPrimary,
                    ).copyWith(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '(${entry.phone ?? '--'})',
                    style: AppTypography.monoCode(
                      color: textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    shortCode,
                    style: AppTypography.monoCode(
                      color: onOpenWallet != null
                          ? AppColors.getPrimaryText(context)
                          : textSecondary,
                      fontSize: 11.5,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if ((entry.note ?? '').trim().isNotEmpty)
                          Text(
                            entry.note!.trim(),
                            style: AppTypography.bodySmall(
                              color: textSecondary,
                            ).copyWith(fontSize: 12.5),
                          ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              dt != null ? formatDateTimeFull(dt) : '--',
                              style: AppTypography.monoCode(
                                color: AppColors.getTextMuted(context),
                                fontSize: 11,
                              ),
                            ),
                            if ((entry.txId ?? '').trim().isNotEmpty)
                              _CopyableTxChip(txId: entry.txId!.trim()),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isDark ? AppColors.darkBackground : AppColors.slate50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: border),
                    ),
                    child: _EntryBalanceTransition(
                      usedBefore: entry.usedBefore,
                      usedAfter: entry.usedAfter,
                      alignRight: true,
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
}

class _EntryCycleBadge extends StatelessWidget {
  const _EntryCycleBadge({this.cycleMonth});

  final String? cycleMonth;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : AppColors.slate100,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Text(
        'Kỳ ${formatPostpaidCycle(cycleMonth)}',
        style: AppTypography.monoCode(
          color: AppColors.getTextSecondary(context),
          fontSize: 10.5,
        ).copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _PostpaidEntryActionPill extends StatelessWidget {
  const _PostpaidEntryActionPill({required this.action});

  final String action;

  @override
  Widget build(BuildContext context) {
    final upper = action.toUpperCase();
    final Color bg;
    final Color border;
    final Color fg;
    final IconData icon;

    switch (upper) {
      case 'LATE_FEE':
        bg = AppColors.getDangerBg(context);
        border = AppColors.getDangerBorder(context);
        fg = AppColors.getDangerText(context);
        icon = Icons.warning_amber_rounded;
        break;
      case 'SERVICE_FEE':
        bg = AppColors.getWarningBg(context);
        border = AppColors.getWarningBorder(context);
        fg = AppColors.getWarningText(context);
        icon = Icons.percent_rounded;
        break;
      case 'PURCHASE':
        bg = AppColors.getInfoSurface(context);
        border = AppColors.getInfoBorder(context);
        fg = AppColors.getPrimaryText(context);
        icon = Icons.qr_code_2_rounded;
        break;
      case 'REPAY_PRINCIPAL':
      case 'REPAY_SERVICE_FEE':
      case 'REPAY_LATE_FEE':
      case 'REFUND':
        bg = AppColors.getSuccessBg(context);
        border = AppColors.getSuccessBorder(context);
        fg = AppColors.getSuccessText(context);
        icon = Icons.south_west_rounded;
        break;
      case 'LIMIT_ADJUST':
        bg = AppColors.getSurfaceMuted(context);
        border = AppColors.getBorder(context);
        fg = AppColors.getTextPrimary(context);
        icon = Icons.tune_rounded;
        break;
      default:
        bg = AppColors.getSurfaceMuted(context);
        border = AppColors.getBorder(context);
        fg = AppColors.getTextSecondary(context);
        icon = Icons.event_note_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              postpaidEntryActionLabel(action),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSmall(
                color: fg,
              ).copyWith(fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _CopyableTxChip extends StatelessWidget {
  const _CopyableTxChip({required this.txId});

  final String txId;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Tooltip(
      message: 'Sao chép mã giao dịch',
      child: InkWell(
        onTap: () {
          Clipboard.setData(ClipboardData(text: txId));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã sao chép mã giao dịch vào bộ nhớ tạm'),
              duration: Duration(seconds: 2),
            ),
          );
        },
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkBackground : AppColors.slate100,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: AppColors.getBorder(context)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                txId,
                style: AppTypography.monoCode(
                  color: AppColors.getTextSecondary(context),
                  fontSize: 10.5,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.copy_rounded,
                size: 11,
                color: AppColors.getTextMuted(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryAmountBlock extends StatelessWidget {
  const _EntryAmountBlock({required this.entry, this.alignRight = false});

  final PostpaidEntryItem entry;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.getTextPrimary(context);
    final textMuted = AppColors.getTextMuted(context);
    final delta = entry.deltaUsed;

    final String deltaText;
    final Color deltaColor;
    if (delta > 0) {
      deltaText = '+${formatPostpaidVnd(delta)} nợ';
      deltaColor = AppColors.danger;
    } else if (delta < 0) {
      deltaText = '-${formatPostpaidVnd(delta.abs())} nợ';
      deltaColor = AppColors.getSuccessText(context);
    } else {
      deltaText = 'Không đổi dư nợ';
      deltaColor = textMuted;
    }

    return Column(
      crossAxisAlignment: alignRight
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          formatPostpaidVnd(entry.amount),
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: AppTypography.monoCode(
            color: textPrimary,
            fontSize: 13.5,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        Text(
          deltaText,
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: delta == 0
              ? AppTypography.labelSmall(
                  color: deltaColor,
                ).copyWith(fontSize: 10.5)
              : AppTypography.monoCode(
                  color: deltaColor,
                  fontSize: 11,
                ).copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _EntryBalanceTransition extends StatelessWidget {
  const _EntryBalanceTransition({
    required this.usedBefore,
    required this.usedAfter,
    this.alignRight = false,
  });

  final int usedBefore;
  final int usedAfter;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.getTextPrimary(context);
    final textMuted = AppColors.getTextMuted(context);
    final afterColor = usedAfter > 0
        ? textPrimary
        : AppColors.getSuccessText(context);

    return Column(
      crossAxisAlignment: alignRight
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          '${formatPostpaidVnd(usedBefore)} →',
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: AppTypography.monoCode(
            color: textMuted,
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          formatPostpaidVnd(usedAfter),
          textAlign: alignRight ? TextAlign.right : TextAlign.left,
          style: AppTypography.monoCode(
            color: afterColor,
            fontSize: 13,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _PostpaidPaginationFooter extends StatelessWidget {
  const _PostpaidPaginationFooter({
    required this.itemCount,
    required this.totalItems,
    required this.offset,
    required this.pageLimit,
    required this.itemLabel,
    this.onPrevPage,
    this.onNextPage,
  });

  final int itemCount;
  final int totalItems;
  final int offset;
  final int pageLimit;
  final String itemLabel;
  final VoidCallback? onPrevPage;
  final VoidCallback? onNextPage;

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.getSurface(context);
    final border = AppColors.getBorder(context);
    final textSecondary = AppColors.getTextSecondary(context);

    final int startIndex = itemCount == 0 ? 0 : offset + 1;
    final int endIndex = itemCount == 0 ? 0 : offset + itemCount;
    final int currentPage = (offset ~/ pageLimit) + 1;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        Text(
          'Hiển thị $startIndex - $endIndex trên tổng số $totalItems $itemLabel',
          style: AppTypography.bodySmall(
            color: textSecondary,
          ).copyWith(fontSize: 12.5),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton(
              onPressed: onPrevPage,
              style: OutlinedButton.styleFrom(
                foregroundColor: textSecondary,
                side: BorderSide(color: border),
                backgroundColor: surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusMd,
                ),
              ),
              child: const Text('Trang trước'),
            ),
            const SizedBox(width: 8),
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: AppDimensions.borderRadiusMd,
              ),
              child: Text(
                '$currentPage',
                style: AppTypography.monoCode(
                  color: Colors.white,
                  fontSize: 12.5,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: onNextPage,
              style: OutlinedButton.styleFrom(
                foregroundColor: textSecondary,
                side: BorderSide(color: border),
                backgroundColor: surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusMd,
                ),
              ),
              child: const Text('Trang sau'),
            ),
          ],
        ),
      ],
    );
  }
}

class _StyledDropdownBox<T> extends StatelessWidget {
  const _StyledDropdownBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : AppColors.surface,
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      alignment: Alignment.centerLeft,
      child: DropdownButtonHideUnderline(child: child),
    );
  }
}
