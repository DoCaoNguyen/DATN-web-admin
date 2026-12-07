import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/utils/percent_formatter.dart';
import '../../../dashboard/presentation/widgets/kpi_card_shell.dart';
import '../../models/postpaid_admin_models.dart';

/// Header row, 4 KPI overview cards, and navigation tabs + action buttons
/// for the Postpaid Wallet Management screen.
class PostpaidOverviewHeader extends StatelessWidget {
  const PostpaidOverviewHeader({
    super.key,
    required this.lastUpdated,
    required this.overview,
    required this.isOverviewLoading,
    required this.overviewError,
    required this.tabIndex,
    required this.walletsTotal,
    required this.pendingCount,
    required this.onSelectTab,
    required this.onRefresh,
  });

  final DateTime lastUpdated;
  final PostpaidOverviewModel? overview;
  final bool isOverviewLoading;
  final String? overviewError;
  final int tabIndex;
  final int walletsTotal;
  final int pendingCount;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Header: Title + Realtime Pill
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Quản lý Ví trả sau',
              style: AppTypography.headlineMedium(color: textPrimary).copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: AppColors.getInfoSurface(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.getInfoBorder(context),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: AppColors.getPrimaryText(context),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Dữ liệu thời gian thực • Cập nhật lúc ${formatTimeShort(lastUpdated)}',
                    style: AppTypography.labelSmall(
                      color: AppColors.getPrimaryText(context),
                    ).copyWith(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // 4 KPI Cards Row
        if (overviewError != null && overview == null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.getDangerBg(context),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(color: AppColors.getDangerBorder(context)),
            ),
            child: Text(
              overviewError!,
              style: AppTypography.bodySmall(
                color: AppColors.getDangerText(context),
              ),
            ),
          )
        else ...[
          if (isOverviewLoading)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(4)),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            ),
          _buildKpiGrid(context, overview, textPrimary, textSecondary),
        ],

        const SizedBox(height: 18),

        // Tabs + Right Action Buttons
        LayoutBuilder(
          builder: (context, constraints) {
            final tabsWrap = Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _PostpaidNavPill(
                  key: const Key('tab-postpaid-wallets'),
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Danh sách ví ($walletsTotal)',
                  selected: tabIndex == 0,
                  onTap: () => onSelectTab(0),
                ),
                _PostpaidNavPill(
                  key: const Key('tab-postpaid-unlocks'),
                  label: 'Yêu cầu mở khóa ($pendingCount chờ duyệt)',
                  selected: tabIndex == 1,
                  onTap: () => onSelectTab(1),
                ),
                _PostpaidNavPill(
                  key: const Key('tab-postpaid-entries'),
                  label: 'Sổ cái toàn hệ thống',
                  selected: tabIndex == 2,
                  onTap: () => onSelectTab(2),
                ),
              ],
            );

            final actionsWrap = Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  key: const Key('btn-postpaid-refresh'),
                  onPressed: onRefresh,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.getSurface(context),
                    foregroundColor: textPrimary,
                    side: BorderSide(color: AppColors.getBorder(context)),
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusMd,
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text(
                    'Làm mới',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            );

            if (constraints.maxWidth >= 920) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: tabsWrap),
                  const SizedBox(width: 14),
                  actionsWrap,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tabsWrap,
                const SizedBox(height: 12),
                actionsWrap,
              ],
            );
          },
        ),
      ],
    );
  }

  static final NumberFormat _viNumFmt = NumberFormat('#,##0', 'vi_VN');

  Widget _buildKpiGrid(
    BuildContext context,
    PostpaidOverviewModel? ov,
    Color textPrimary,
    Color textSecondary,
  ) {
    final poolBalance = ov?.poolWallet?.balance ?? 0;
    final totalUsed = ov?.totalUsedAmount ?? 0;
    final pastDueDebt = ov?.pastDueDebtAmount ?? 0;
    final badDebtRatio =
        totalUsed > 0 ? (pastDueDebt * 100 / totalUsed) : 0.0;
    final badDebtRatioText =
        formatAdaptivePercentFromRatio(pastDueDebt, totalUsed);
    final poolAvailableText = poolBalance > 0
        ? formatAdaptivePercentFromRatio(
            (poolBalance - totalUsed).clamp(0, poolBalance),
            poolBalance,
          )
        : '100%';

    final cards = [
      _KpiCard(
        title: 'Quỹ nguồn Ví trả sau',
        icon: Icons.account_balance_wallet_outlined,
        iconBg: AppColors.getInfoSurface(context),
        iconColor: AppColors.getPrimaryText(context),
        valueText: ov == null ? '...' : _viNumFmt.format(poolBalance),
        valueSuffix: ov == null ? null : ' ₫',
        footer: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _MiniStatusPill(
              text: 'Khả dụng $poolAvailableText',
              bg: AppColors.getSuccessBg(context),
              fg: AppColors.getSuccessText(context),
            ),
          ],
        ),
      ),
      _KpiCard(
        title: 'Tổng ví đã mở',
        icon: Icons.credit_card_outlined,
        iconBg: AppColors.getPrimaryContainer(context),
        iconColor: AppColors.getPrimaryText(context),
        valueText: ov == null ? '...' : _viNumFmt.format(ov.openWalletsCount),
        valueSuffix: ov == null ? null : ' ví',
        footer: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _MiniStatusPill(
              text: 'Hoạt động: ${ov?.activeWalletsCount ?? 0}',
              bg: AppColors.getSuccessBg(context),
              fg: AppColors.getSuccessText(context),
            ),
            _MiniStatusPill(
              text: 'Quá hạn: ${ov?.pastDueWalletsCount ?? 0}',
              bg: AppColors.getWarningBg(context),
              fg: AppColors.getWarningText(context),
            ),
            _MiniStatusPill(
              text: 'Đang khóa: ${ov?.frozenWalletsCount ?? 0}',
              bg: AppColors.getSurfaceMuted(context),
              fg: textSecondary,
              borderColor: AppColors.getBorder(context),
            ),
          ],
        ),
      ),
      _KpiCard(
        title: 'Tổng dư nợ đang dùng',
        icon: Icons.payments_outlined,
        iconBg: AppColors.getWarningBg(context),
        iconColor: AppColors.warning,
        valueText: ov == null ? '...' : _viNumFmt.format(totalUsed),
        valueSuffix: ov == null ? null : ' ₫',
        footer: Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Nợ quá hạn: ${ov == null ? '--' : '${_viNumFmt.format(pastDueDebt)} ₫'}',
              style: AppTypography.bodySmall(
                color: textSecondary,
              ).copyWith(fontSize: 12),
            ),
            _MiniStatusPill(
              text: 'Nợ xấu $badDebtRatioText',
              bg: badDebtRatio > 0
                  ? AppColors.getDangerBg(context)
                  : AppColors.getSuccessBg(context),
              fg: badDebtRatio > 0
                  ? AppColors.getDangerText(context)
                  : AppColors.getSuccessText(context),
            ),
          ],
        ),
      ),
      _KpiCard(
        title: 'Hồ sơ chờ duyệt',
        icon: Icons.history_toggle_off_rounded,
        iconBg: AppColors.getDangerBg(context),
        iconColor: AppColors.danger,
        valueText: ov == null
            ? '...'
            : _viNumFmt.format(ov.pendingUnlockRequestsCount),
        valueSuffix: ov == null ? null : ' hồ sơ',
        highlightValue: (ov?.pendingUnlockRequestsCount ?? 0) > 0,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        if (w >= 1040) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 14),
                  Expanded(child: cards[i]),
                ],
              ],
            ),
          );
        }
        if (w >= 560) {
          final itemW = (w - 14) / 2;
          return Wrap(
            spacing: 14,
            runSpacing: 14,
            children: cards
                .map((c) => SizedBox(width: itemW, child: c))
                .toList(),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              cards[i],
            ],
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.valueText,
    this.valueSuffix,
    this.footer,
    this.highlightValue = false,
  });

  final String title;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String valueText;
  final String? valueSuffix;
  final Widget? footer;
  final bool highlightValue;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final borderColor = AppColors.getBorder(context);
    final effectiveValueColor = highlightValue ? AppColors.warning : textPrimary;

    return Container(
      constraints: const BoxConstraints(minHeight: 144),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(
          color: highlightValue ? AppColors.warning : borderColor,
          width: highlightValue ? 1.5 : 1,
        ),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    title,
                    style: AppTypography.labelMedium(
                      color: textSecondary,
                    ).copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 12),
          KpiValueText(
            text: valueText,
            suffix: valueSuffix,
            color: effectiveValueColor,
            currencySuffixColor: highlightValue
                ? AppColors.warning.withValues(alpha: 0.8)
                : null,
          ),
          if (footer != null) ...[
            const SizedBox(height: 14),
            footer!,
          ],
        ],
      ),
    );
  }
}

class _MiniStatusPill extends StatelessWidget {
  const _MiniStatusPill({
    required this.text,
    required this.bg,
    required this.fg,
    this.borderColor,
  });

  final String text;
  final Color bg;
  final Color fg;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Text(
        text,
        style: AppTypography.labelSmall(color: fg).copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PostpaidNavPill extends StatelessWidget {
  const _PostpaidNavPill({
    super.key,
    this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.getTextPrimary(context);
    final borderColor = AppColors.getBorder(context);

    return Material(
      color: selected ? AppColors.primary : AppColors.getSurface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        side: BorderSide(
          color: selected ? AppColors.primary : borderColor,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 17,
                  color: selected ? Colors.white : textPrimary,
                ),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: AppTypography.bodySmall(
                  color: selected ? Colors.white : textPrimary,
                ).copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
