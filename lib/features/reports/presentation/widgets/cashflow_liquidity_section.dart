// cashflow_liquidity_section.dart: Khối Tổng quan số dư & Thanh khoản hiện tại đồng bộ 4 thẻ KPI trên Tab Dòng tiền & Giao dịch.
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../dashboard/presentation/widgets/kpi_card_shell.dart';
import '../../models/report_models.dart';
import 'report_formatters.dart';

class CashflowLiquiditySection extends StatelessWidget {
  final SystemLiquiditySnapshot? snapshot;
  final bool isLoading;

  const CashflowLiquiditySection({
    super.key,
    required this.snapshot,
    this.isLoading = false,
  });

  String? _formatSnapshotTimestamp(String? rawIso) {
    final dt = tryParseLocalDateTime(rawIso);
    if (dt == null) return null;
    return '${formatTimeShort(dt)} ${formatDateOnly(dt)}';
  }

  @override
  Widget build(BuildContext context) {
    final currentSnapshot = snapshot;
    if (currentSnapshot == null && !isLoading) {
      return const SizedBox.shrink();
    }

    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);
    final snapshotTime = _formatSnapshotTimestamp(currentSnapshot?.snapshotAt);

    return Column(
      key: const Key('cashflow-liquidity-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tổng quan số dư & Thanh khoản hiện tại',
                  style: AppTypography.titleSmall(color: textPrimary).copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Số dư thực tế toàn hệ thống tại thời điểm hiện tại (không phụ thuộc bộ lọc kỳ và loại giao dịch)',
                  style: AppTypography.bodySmall(color: textSecondary).copyWith(
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            if (snapshotTime != null)
              Container(
                key: const Key('cashflow-liquidity-timestamp'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.getSurfaceMuted(context),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.getBorder(context)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Số dư tức thời • $snapshotTime',
                      style: AppTypography.labelSmall(
                        color: textSecondary,
                      ).copyWith(fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (currentSnapshot == null)
          _buildResponsiveGrid(
            context,
            List.generate(4, (_) => const _LiquiditySkeletonCard()),
            key: const Key('cashflow-liquidity-skeleton'),
          )
        else
          _buildResponsiveGrid(
            context,
            _buildCards(
              context,
              currentSnapshot,
              textPrimary,
              textSecondary,
              textMuted,
            ),
          ),
      ],
    );
  }

  List<Widget> _buildCards(
    BuildContext context,
    SystemLiquiditySnapshot snap,
    Color textPrimary,
    Color textSecondary,
    Color textMuted,
  ) {
    final iconBg = AppColors.getSurfaceMuted(context);
    final iconColor = AppColors.getPrimaryText(context);

    Widget footerLine(String text, {bool emphasize = false}) {
      return Text(
        text,
        style: AppTypography.bodySmall(
          color: emphasize ? textSecondary : textMuted,
        ).copyWith(
          fontSize: 11.5,
          fontWeight: emphasize ? FontWeight.w600 : FontWeight.w500,
          height: 1.35,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    Widget alignedFooter(Widget child) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 32),
        child: Align(alignment: Alignment.topLeft, child: child),
      );
    }

    return [
      KpiCardShell(
        key: const Key('liquidity-card-user'),
        title: 'Ví Người dùng',
        icon: Icons.person_outline_rounded,
        iconColor: iconColor,
        iconBg: iconBg,
        minHeight: 152,
        valueChild: KpiValueText(
          text: formatReportInt(snap.userBalance),
          color: textPrimary,
          showCurrencySuffix: true,
        ),
        bottomChild: alignedFooter(footerLine('Số dư ví khách hàng cá nhân')),
      ),
      KpiCardShell(
        key: const Key('liquidity-card-merchant'),
        title: 'Ví Merchant',
        icon: Icons.storefront_outlined,
        iconColor: iconColor,
        iconBg: iconBg,
        minHeight: 152,
        valueChild: KpiValueText(
          text: formatReportInt(snap.merchantBalance),
          color: textPrimary,
          showCurrencySuffix: true,
        ),
        bottomChild: alignedFooter(footerLine('Số dư ví đối tác kinh doanh')),
      ),
      KpiCardShell(
        key: const Key('liquidity-card-system'),
        title: 'Ví hệ thống',
        icon: Icons.account_balance_outlined,
        iconColor: iconColor,
        iconBg: iconBg,
        minHeight: 152,
        valueChild: KpiValueText(
          text: formatReportInt(snap.systemTotalBalance),
          color: textPrimary,
          showCurrencySuffix: true,
        ),
        bottomChild: alignedFooter(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              footerLine(
                'Ví phí: ${formatReportVnd(snap.systemFeeBalance)}',
                emphasize: true,
              ),
              footerLine(
                'Quỹ trả sau: ${formatReportVnd(snap.systemPostpaidBalance)}',
              ),
            ],
          ),
        ),
      ),
      KpiCardShell(
        key: const Key('liquidity-card-total'),
        title: 'Tổng số dư toàn hệ thống',
        icon: Icons.account_balance_wallet_outlined,
        iconColor: iconColor,
        iconBg: iconBg,
        minHeight: 152,
        valueChild: KpiValueText(
          text: formatReportInt(snap.totalSystemBalance),
          color: textPrimary,
          showCurrencySuffix: true,
        ),
        bottomChild: alignedFooter(
          footerLine(
            'Khách & Merchant: ${formatReportVnd(snap.customerFloatBalance)}',
            emphasize: true,
          ),
        ),
      ),
    ];
  }

  Widget _buildResponsiveGrid(
    BuildContext context,
    List<Widget> cards, {
    Key? key,
  }) {
    return LayoutBuilder(
      key: key,
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        if (w >= 1020) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < cards.length; i++) ...[
                  Expanded(child: cards[i]),
                  if (i < cards.length - 1) const SizedBox(width: 12),
                ],
              ],
            ),
          );
        }
        if (w >= 560) {
          return Column(
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: 12),
                    Expanded(child: cards[1]),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cards[2]),
                    const SizedBox(width: 12),
                    Expanded(child: cards[3]),
                  ],
                ),
              ),
            ],
          );
        }
        return Column(
          children: [
            for (int i = 0; i < cards.length; i++) ...[
              cards[i],
              if (i < cards.length - 1) const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

class _LiquiditySkeletonCard extends StatelessWidget {
  const _LiquiditySkeletonCard();

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.getSurface(context);
    final border = AppColors.getBorder(context);
    final barColor = AppColors.getSurfaceMuted(context);

    return Container(
      constraints: const BoxConstraints(minHeight: 152),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppDimensions.borderRadiusLg,
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 110,
                height: 14,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),
          Container(
            width: 165,
            height: 24,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 120,
                height: 11,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 145,
                height: 11,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
