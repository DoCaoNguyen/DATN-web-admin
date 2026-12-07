import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_typography.dart';

class Topbar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? adminName;
  final String? adminEmail;
  final VoidCallback? onLogout;
  final VoidCallback? onToggleTheme;
  final bool isDarkMode;

  const Topbar({
    super.key,
    required this.title,
    this.subtitle,
    this.adminName,
    this.adminEmail,
    this.onLogout,
    this.onToggleTheme,
    this.isDarkMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkMode || Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.surface;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final textPri = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSec = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final buttonBg = isDark ? AppColors.darkSurfaceHover : AppColors.surfaceMuted;

    return Container(
      height: AppDimensions.topbarHeight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      child: Row(
        children: [
          // Breadcrumb / Title
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.headlineMedium(
                    color: textPri,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: AppTypography.bodySmall(
                      color: textSec,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 16),

          // System Status Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF064E3B) : AppColors.successBg,
              borderRadius: AppDimensions.borderRadiusSm,
              border: Border.all(
                color: isDark ? const Color(0xFF047857) : AppColors.successBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Hệ thống trực tuyến',
                  style: AppTypography.labelMedium(
                    color: isDark ? const Color(0xFFA7F3D0) : AppColors.successText,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 16),

          // Theme Toggle Button (Dark/Light mode)
          Tooltip(
            message: isDark ? 'Chuyển sang chế độ sáng' : 'Chuyển sang chế độ tối',
            child: InkWell(
              onTap: onToggleTheme,
              borderRadius: AppDimensions.borderRadiusMd,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: buttonBg,
                  borderRadius: AppDimensions.borderRadiusMd,
                  border: Border.all(color: borderColor),
                ),
                child: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  color: isDark ? const Color(0xFFFBBF24) : textSec,
                  size: 20,
                ),
              ),
            ),
          ),

          const SizedBox(width: 16),

          // Notification Bell
          _buildNotificationBell(
            isDark: isDark,
            surfaceColor: surfaceColor,
            borderColor: borderColor,
            buttonBg: buttonBg,
            textPri: textPri,
            textSec: textSec,
          ),

          const SizedBox(width: 16),

          // Admin User Profile
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: isDark ? const Color(0xFF1E3A8A) : AppColors.primaryContainer,
                child: Text(
                  (adminName != null && adminName!.isNotEmpty)
                      ? adminName!.substring(0, 1).toUpperCase()
                      : 'AD',
                  style: TextStyle(
                    color: isDark ? const Color(0xFF93C5FD) : AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    adminName ?? 'Quản trị viên',
                    style: AppTypography.bodyMedium(
                      color: textPri,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    adminEmail ?? 'admin@ewallet.com',
                    style: AppTypography.bodySmall(
                      color: textSec,
                    ).copyWith(fontSize: 11),
                  ),
                ],
              ),
              if (onLogout != null) ...[
                const SizedBox(width: 12),
                IconButton(
                  icon: const Icon(
                    Icons.logout,
                    size: 18,
                    color: AppColors.danger,
                  ),
                  tooltip: 'Đăng xuất',
                  onPressed: onLogout,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationBell({
    required bool isDark,
    required Color surfaceColor,
    required Color borderColor,
    required Color buttonBg,
    required Color textPri,
    required Color textSec,
  }) {
    return MenuAnchor(
      alignmentOffset: const Offset(-188, 8),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(surfaceColor),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(8),
        shadowColor: const WidgetStatePropertyAll(Color(0x240F172A)),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusMd,
            side: BorderSide(color: borderColor),
          ),
        ),
      ),
      menuChildren: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.primary.withValues(alpha: 0.2)
                      : AppColors.primaryContainer,
                  borderRadius: AppDimensions.borderRadiusMd,
                ),
                child: Icon(
                  Icons.notifications_none,
                  color: isDark ? const Color(0xFF93C5FD) : AppColors.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Tính năng đang phát triển',
                style: AppTypography.bodyMedium(
                  color: textPri,
                ).copyWith(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ],
      builder: (context, controller, child) {
        return Tooltip(
          message: 'Thông báo',
          child: Material(
            color: buttonBg,
            shape: RoundedRectangleBorder(
              borderRadius: AppDimensions.borderRadiusMd,
              side: BorderSide(color: borderColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const ValueKey('topbar_notification_button'),
              onTap: () {
                if (controller.isOpen) {
                  controller.close();
                } else {
                  controller.open();
                }
              },
              borderRadius: AppDimensions.borderRadiusMd,
              child: SizedBox(
                width: 38,
                height: 38,
                child: Icon(
                  Icons.notifications_none,
                  color: textSec,
                  size: 20,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
