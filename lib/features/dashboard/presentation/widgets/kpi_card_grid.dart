import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../models/dashboard_model.dart';
import 'kpi_card.dart';
import 'postpaid_revenue_kpi_card.dart';

class _KpiCardVisualConfig {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final Color? pillBg;
  final Color? pillDarkBg;
  final Color? pillTextColor;
  final Color? pillDarkTextColor;
  final IconData? pillIcon;
  final String? pillTextOverride;

  const _KpiCardVisualConfig({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.pillBg,
    this.pillDarkBg,
    this.pillTextColor,
    this.pillDarkTextColor,
    this.pillIcon,
    this.pillTextOverride,
  });
}

/// Lưới hiển thị các thẻ KPI Dashboard theo bố cục 2 hàng (hàng 1 gồm 4 thẻ, hàng 2 gồm 3 thẻ trên desktop).
class KpiCardGrid extends StatelessWidget {
  final List<KpiItemData> cards;
  final PostpaidRevenueData? postpaidRevenue;
  final bool isPostpaidLoading;
  final bool hasPostpaidError;
  final List<Widget> trailingRow2Cards;
  final bool includePostpaidPlaceholder;

  const KpiCardGrid({
    super.key,
    required this.cards,
    this.postpaidRevenue,
    this.isPostpaidLoading = false,
    this.hasPostpaidError = false,
    this.trailingRow2Cards = const [],
    this.includePostpaidPlaceholder = true,
  });

  static final List<_KpiCardVisualConfig> _cardConfigs = [
    _KpiCardVisualConfig(
      icon: Icons.receipt_long_rounded,
      iconColor: AppColors.primary,
      iconBg: const Color(0xFFEFF6FF),
      pillBg: const Color(0xFFEFF6FF),
      pillDarkBg: const Color(0xFF1E3A8A).withValues(alpha: 0.4),
      pillTextColor: AppColors.primary,
      pillDarkTextColor: const Color(0xFF93C5FD),
    ),
    const _KpiCardVisualConfig(
      icon: Icons.arrow_circle_down_outlined,
      iconColor: Color(0xFF059669),
      iconBg: AppColors.successBg,
      pillBg: AppColors.successBg,
      pillDarkBg: Color(0xFF064E3B),
      pillTextColor: AppColors.successText,
      pillDarkTextColor: Color(0xFFA7F3D0),
      pillIcon: Icons.arrow_downward_rounded,
      pillTextOverride: 'Nạp tiền',
    ),
    _KpiCardVisualConfig(
      icon: Icons.arrow_circle_up_outlined,
      iconColor: const Color(0xFFD97706),
      iconBg: AppColors.warningBg,
      pillBg: AppColors.warningBg,
      pillDarkBg: const Color(0xFF78350F).withValues(alpha: 0.45),
      pillTextColor: AppColors.warningText,
      pillDarkTextColor: const Color(0xFFFDE68A),
      pillIcon: Icons.arrow_upward_rounded,
      pillTextOverride: 'Rút tiền',
    ),
    const _KpiCardVisualConfig(
      icon: Icons.balance_rounded,
      iconColor: Color(0xFF2563EB),
      iconBg: Color(0xFFEFF6FF),
    ),
    _KpiCardVisualConfig(
      icon: Icons.qr_code_2_rounded,
      iconColor: const Color(0xFF4F46E5),
      iconBg: const Color(0xFFEEF2FF),
      pillIcon: Icons.check_circle_outline_rounded,
      pillBg: const Color(0xFFEEF2FF),
      pillDarkBg: const Color(0xFF312E81).withValues(alpha: 0.55),
      pillTextColor: const Color(0xFF4338CA),
      pillDarkTextColor: const Color(0xFFC7D2FE),
    ),
  ];

  KpiCard _buildKpiCard(int index) {
    final config = _cardConfigs[index];
    return KpiCard(
      data: cards[index],
      icon: config.icon,
      iconColor: config.iconColor,
      iconBg: config.iconBg,
      pillBg: config.pillBg,
      pillDarkBg: config.pillDarkBg,
      pillTextColor: config.pillTextColor,
      pillDarkTextColor: config.pillDarkTextColor,
      pillIcon: config.pillIcon,
      pillTextOverride: config.pillTextOverride,
    );
  }

  Widget _buildEqualHeightRow(List<Widget> children) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List.generate(children.length, (index) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: index == children.length - 1 ? 0 : AppDimensions.spaceMd,
              ),
              child: children[index],
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    assert(cards.length == 5, 'Dashboard must have exactly 5 KPI cards');

    final List<Widget> row1Cards = List.generate(4, _buildKpiCard);
    final List<Widget> row2Cards = [
      _buildKpiCard(4),
      if (includePostpaidPlaceholder)
        PostpaidRevenueKpiCard(
          data: postpaidRevenue,
          isLoading: isPostpaidLoading,
          hasError: hasPostpaidError,
        ),
      ...trailingRow2Cards,
    ];
    final List<Widget> allCards = [...row1Cards, ...row2Cards];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          // Desktop & Laptop rộng: Hàng 1 gồm 4 thẻ, Hàng 2 gồm 3 thẻ đồng đều chiều rộng & chiều cao
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildEqualHeightRow(row1Cards),
              const SizedBox(height: AppDimensions.spaceMd),
              _buildEqualHeightRow(row2Cards),
            ],
          );
        }

        if (constraints.maxWidth >= 600) {
          // Tablet / Laptop nhỏ: Chia lưới 2 cột mỗi hàng, giữ chiều cao đồng đều theo từng hàng
          final int rowCount = (allCards.length + 1) ~/ 2;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.generate(rowCount, (rowIndex) {
              final int first = rowIndex * 2;
              final int second = first + 1;
              final List<Widget> pair = [
                allCards[first],
                if (second < allCards.length)
                  allCards[second]
                else
                  const SizedBox.shrink(),
              ];
              return Padding(
                padding: EdgeInsets.only(
                  bottom: rowIndex == rowCount - 1 ? 0 : AppDimensions.spaceMd,
                ),
                child: _buildEqualHeightRow(pair),
              );
            }),
          );
        }

        // Màn hình hẹp / Mobile: Xếp dọc 1 cột
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: List.generate(allCards.length, (index) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == allCards.length - 1 ? 0 : AppDimensions.spaceMd,
              ),
              child: allCards[index],
            );
          }),
        );
      },
    );
  }
}
