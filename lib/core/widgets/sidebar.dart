import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';

enum AdminNavItem {
  dashboard,
  users,
  transactions,
  merchants,
  postpaid,
  fees,
  reports,
  auditLogs,
}

class Sidebar extends StatelessWidget {
  final AdminNavItem currentItem;
  final ValueChanged<AdminNavItem> onItemSelected;

  const Sidebar({
    super.key,
    required this.currentItem,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final sidebarBg = isDark ? AppColors.darkSidebarBg : AppColors.secondary;
    final dividerBorderColor = isDark ? AppColors.darkBorder : const Color(0x20FFFFFF);
    final groupTitleColor = isDark ? AppColors.darkTextMuted : const Color(0xFF9DB7F5);
    final logoBg = isDark ? AppColors.darkSurface : Colors.white;
    final logoIconColor = isDark ? const Color(0xFF60A5FA) : AppColors.primary;
    final titleColor = isDark ? AppColors.darkTextPrimary : Colors.white;
    final subtitleColor = isDark ? AppColors.darkTextSecondary : const Color(0xFFB2C5FF);
    final inactiveTextColor = isDark ? AppColors.darkTextSecondary : const Color(0xFFD9E2FF);
    final hoverColor = isDark ? AppColors.darkSurfaceHover : const Color(0x15FFFFFF);
    final bottomCardBg = isDark ? AppColors.darkSurface : const Color(0x15FFFFFF);
    final bottomCardBorder = isDark ? AppColors.darkBorder : const Color(0x20FFFFFF);

    return Container(
      width: AppDimensions.sidebarWidth,
      height: double.infinity,
      decoration: BoxDecoration(
        color: sidebarBg,
        border: isDark ? const Border(right: BorderSide(color: AppColors.darkBorder, width: 1)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: AppDimensions.topbarHeight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: dividerBorderColor)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: logoBg,
                    borderRadius: AppDimensions.borderRadiusMd,
                    border: isDark ? Border.all(color: AppColors.darkBorder) : null,
                  ),
                  child: Icon(
                    Icons.account_balance_wallet,
                    color: logoIconColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'E-Wallet Admin',
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Fintech Trust Engine',
                        style: TextStyle(
                          color: subtitleColor,
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 10),
            child: Text(
              'QUẢN TRỊ VẬN HÀNH',
              style: TextStyle(
                color: groupTitleColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
              ),
            ),
          ),
          for (final item in const [
            (AdminNavItem.dashboard, Icons.grid_view_outlined, 'Dashboard'),
            (AdminNavItem.users, Icons.people_outline, 'Quản lý người dùng'),
            (
              AdminNavItem.transactions,
              Icons.receipt_long_outlined,
              'Quản lý giao dịch',
            ),
            (
              AdminNavItem.merchants,
              Icons.storefront_outlined,
              'Quản lý Merchant',
            ),
            (
              AdminNavItem.postpaid,
              Icons.credit_score_outlined,
              'Quản lý Ví trả sau',
            ),
            (AdminNavItem.fees, Icons.percent, 'Cấu hình phí & chiết khấu'),
            (AdminNavItem.reports, Icons.bar_chart, 'Báo cáo & Thống kê'),
            (
              AdminNavItem.auditLogs,
              Icons.fact_check_outlined,
              'Nhật ký quản trị',
            ),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onItemSelected(item.$1),
                  borderRadius: AppDimensions.borderRadiusMd,
                  hoverColor: hoverColor,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: item.$1 == currentItem
                          ? AppColors.primary
                          : Colors.transparent,
                      borderRadius: AppDimensions.borderRadiusMd,
                      boxShadow: item.$1 == currentItem
                          ? const [
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item.$2,
                          size: 20,
                          color: item.$1 == currentItem
                              ? Colors.white
                              : inactiveTextColor,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.$3,
                            style: TextStyle(
                              color: item.$1 == currentItem
                                  ? Colors.white
                                  : inactiveTextColor,
                              fontSize: 14,
                              fontWeight: item.$1 == currentItem
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: bottomCardBg,
              borderRadius: AppDimensions.borderRadiusMd,
              border: Border.all(color: bottomCardBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: Color(0xFF10B981),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Cổng Quản Trị Ví',
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Bản chuẩn v1.0.0',
                        style: TextStyle(
                          color: subtitleColor,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
