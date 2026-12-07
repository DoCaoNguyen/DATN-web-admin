import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';

/// Top page header (title, live status badge, subtitle, 3 metadata cards)
/// and segmented role bar with admin permission indicator.
class FeeConfigHeader extends StatelessWidget {
  const FeeConfigHeader({
    super.key,
    required this.selectedRole,
    required this.busy,
    required this.versionLabel,
    required this.updatedText,
    required this.onSelectRole,
  });

  final String selectedRole;
  final bool busy;
  final String versionLabel;
  final String updatedText;
  final ValueChanged<String> onSelectRole;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final titleBlock = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Cấu hình phí & chiết khấu',
                      style: AppTypography.headlineMedium(color: textPrimary)
                          .copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.getSuccessBg(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.getSuccessBorder(context),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Hệ thống trực tuyến',
                            style: AppTypography.labelSmall(
                              color: AppColors.getSuccessText(context),
                            ).copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Biểu phí chung, cấu hình Ví trả sau, xem trước và lịch sử cập nhật cho hệ thống thanh toán ví điện tử',
                  style: AppTypography.bodySmall(
                    color: textSecondary,
                  ).copyWith(height: 1.45),
                ),
              ],
            );

            final metaCards = ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _HeaderMetaCard(
                    icon: Icons.verified_outlined,
                    iconColor: isDark
                        ? AppColors.getPrimaryText(context)
                        : AppColors.secondary,
                    label: 'Phiên bản hiệu lực',
                    value: versionLabel,
                  ),
                  _HeaderMetaCard(
                    icon: Icons.schedule_rounded,
                    iconColor: textSecondary,
                    label: 'Chu kỳ áp dụng',
                    value: 'Theo thời gian thực',
                    tooltip: 'Cập nhật: $updatedText',
                  ),
                  _HeaderMetaCard(
                    icon: Icons.history_rounded,
                    iconColor: textSecondary,
                    label: 'Cập nhật lúc',
                    value: updatedText,
                  ),
                ],
              ),
            );

            if (constraints.maxWidth >= 1000) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: titleBlock),
                  const SizedBox(width: 24),
                  metaCards,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleBlock,
                const SizedBox(height: 14),
                metaCards,
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        FeeRoleSegmentedBar(
          selectedRole: selectedRole,
          busy: busy,
          onSelectRole: onSelectRole,
        ),
      ],
    );
  }
}

/// Segmented role tab bar (`MERCHANT`, `USER`, `POSTPAID`) plus permission badge.
class FeeRoleSegmentedBar extends StatelessWidget {
  const FeeRoleSegmentedBar({
    super.key,
    required this.selectedRole,
    required this.busy,
    required this.onSelectRole,
  });

  final String selectedRole;
  final bool busy;
  final ValueChanged<String> onSelectRole;

  @override
  Widget build(BuildContext context) {
    final textSecondary = AppColors.getTextSecondary(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final tabContainer = Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: AppColors.getSegmentTrackBg(context),
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            border: Border.all(
              color: AppColors.getSegmentTrackBorder(context),
            ),
          ),
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              _RoleTabButton(
                key: const ValueKey('fee_role_merchant'),
                label: 'Đối tác',
                selected: selectedRole == 'MERCHANT',
                disabled: busy,
                onTap: () => onSelectRole('MERCHANT'),
              ),
              _RoleTabButton(
                key: const ValueKey('fee_role_user'),
                label: 'Người dùng',
                selected: selectedRole == 'USER',
                disabled: busy,
                onTap: () => onSelectRole('USER'),
              ),
              _RoleTabButton(
                key: const ValueKey('fee_role_postpaid'),
                label: 'Ví trả sau',
                selected: selectedRole == 'POSTPAID',
                disabled: busy,
                onTap: () => onSelectRole('POSTPAID'),
              ),
            ],
          ),
        );

        final permissionBadge = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.verified_user_outlined,
              size: 16,
              color: textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              'Quyền hạn: Siêu Quản trị viên',
              style: AppTypography.bodySmall(
                color: textSecondary,
              ).copyWith(fontSize: 12.5, fontWeight: FontWeight.w500),
            ),
          ],
        );

        if (constraints.maxWidth >= 880) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(child: tabContainer),
              const SizedBox(width: 16),
              permissionBadge,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tabContainer,
            const SizedBox(height: 10),
            permissionBadge,
          ],
        );
      },
    );
  }
}

class _RoleTabButton extends StatelessWidget {
  const _RoleTabButton({
    super.key,
    required this.label,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.getTextPrimary(context);
    final activeBg = AppColors.getActiveSegmentBg(context);

    return Material(
      color: selected ? activeBg : Colors.transparent,
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      elevation: selected ? 1 : 0,
      shadowColor: const Color(0x220F172A),
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        hoverColor: selected
            ? activeBg
            : AppColors.getSurface(context).withValues(alpha: 0.7),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: AppTypography.bodyMedium(
                  color: selected ? Colors.white : textPrimary,
                ).copyWith(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderMetaCard extends StatelessWidget {
  const _HeaderMetaCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.tooltip,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final borderColor = AppColors.getBorder(context);

    final card = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTypography.labelSmall(
                  color: textSecondary,
                ).copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.35,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: AppTypography.monoCode(
                  color: textPrimary,
                  fontSize: 12.5,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip, child: card);
    }
    return card;
  }
}
