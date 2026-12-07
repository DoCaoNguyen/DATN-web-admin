import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../system_configs/presentation/widgets/system_config_form_helpers.dart';

/// Shared surface card wrapper matching the Fee & Config design system.
class FeeSurfaceCard extends StatelessWidget {
  const FeeSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(color: AppColors.getBorder(context)),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x060F172A),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: child,
    );
  }
}

class _SectionIconBadge extends StatelessWidget {
  const _SectionIconBadge({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
  });

  final IconData icon;
  final Color iconColor;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 19, color: iconColor),
    );
  }
}

/// Primary left-hand configuration card containing QR/P2P tiers or flat rate
/// and Bank Cash-out limits.
class FeePrimaryConfigCard extends StatelessWidget {
  const FeePrimaryConfigCard({
    super.key,
    required this.selectedRole,
    required this.useFlatRate,
    required this.busy,
    required this.tiers,
    required this.flatRateController,
    required this.withdrawRateController,
    required this.withdrawFreeQuotaController,
    required this.onModeChanged,
    required this.onAddTier,
    required this.onRemoveTier,
    required this.onEdited,
    required this.integerValidator,
    required this.percentValidator,
  });

  final String selectedRole;
  final bool useFlatRate;
  final bool busy;
  final List<(TextEditingController, TextEditingController)> tiers;
  final TextEditingController flatRateController;
  final TextEditingController withdrawRateController;
  final TextEditingController withdrawFreeQuotaController;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback onAddTier;
  final ValueChanged<int> onRemoveTier;
  final ValueChanged<String> onEdited;
  final String? Function(String?, {bool optional, int? max}) integerValidator;
  final String? Function(String?) percentValidator;

  @override
  Widget build(BuildContext context) {
    final isUser = selectedRole == 'USER';
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final borderColor = AppColors.getBorder(context);
    final accentColor = AppColors.getPrimaryText(context);

    final quotaPreviewInt = tryParseStrictInt(withdrawFreeQuotaController.text);

    return FeeSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionIconBadge(
                icon: isUser
                    ? Icons.person_outline_rounded
                    : Icons.show_chart_rounded,
                iconColor: accentColor,
                bgColor: AppColors.getPrimaryContainer(context),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isUser
                          ? 'Biểu phí ví người dùng cá nhân'
                          : 'Biểu phí bậc thang theo hóa đơn',
                      style: AppTypography.titleSmall(color: textPrimary)
                          .copyWith(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isUser
                          ? 'Chính sách phí giao dịch P2P chuyển tiền nội bộ & thanh toán dịch vụ tiện ích.'
                          : 'Cấu hình mức giá trị khởi điểm và tỷ lệ chiết khấu (%) tương ứng cho đối tác.',
                      style: AppTypography.bodySmall(color: textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Mode toggle + Add tier row
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.isDark(context)
                      ? AppColors.darkBackground
                      : AppColors.slate100,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ModeToggleSegment(
                      key: const ValueKey('fee_mode_tiered'),
                      label: 'Theo bậc',
                      selected: !useFlatRate,
                      disabled: busy,
                      onTap: () => onModeChanged(false),
                    ),
                    const SizedBox(width: 2),
                    _ModeToggleSegment(
                      key: const ValueKey('fee_mode_flat'),
                      label: 'Phẳng (%)',
                      selected: useFlatRate,
                      disabled: busy,
                      onTap: () => onModeChanged(true),
                    ),
                  ],
                ),
              ),
              if (!useFlatRate)
                FilledButton.icon(
                  onPressed: busy ? null : onAddTier,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.getActiveSegmentBg(context),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusMd,
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text(
                    'Thêm bậc',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          if (useFlatRate)
            FeeLabeledInputField(
              fieldKey: const ValueKey('fee_flat_rate_field'),
              icon: Icons.percent_rounded,
              iconColor: accentColor,
              label: 'Tỷ lệ phí phẳng cố định (%)',
              helperText:
                  'Áp dụng đồng nhất một mức % cho mọi giá trị giao dịch QR (tiers = []).',
              controller: flatRateController,
              suffixText: '%',
              busy: busy,
              onChanged: onEdited,
              validator: percentValidator,
            )
          else
            for (int i = 0; i < tiers.length; i++)
              _TierItemCard(
                index: i,
                fromController: tiers[i].$1,
                rateController: tiers[i].$2,
                busy: busy,
                canDelete: !busy && tiers.length > 1,
                onChanged: onEdited,
                onDelete: () => onRemoveTier(i),
                integerValidator: (v) => integerValidator(v),
                percentValidator: percentValidator,
              ),

          Divider(height: 28, color: borderColor),

          // Bank Cash-out section
          Container(
            key: const ValueKey('fee_group_withdraw'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _SectionIconBadge(
                      icon: Icons.account_balance_rounded,
                      iconColor: AppColors.warning,
                      bgColor: AppColors.getWarningBg(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hạn mức rút tiền về ngân hàng liên kết',
                            style: AppTypography.titleSmall(color: textPrimary)
                                .copyWith(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Áp dụng khi tổng tiền rút vượt hạn mức miễn phí hàng tháng.',
                            style: AppTypography.bodySmall(
                              color: textSecondary,
                            ).copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final quotaField = FeeLabeledInputField(
                      fieldKey: const ValueKey('fee_withdraw_quota_field'),
                      label: 'Hạn mức rút miễn phí / tháng (VND)',
                      helperText: quotaPreviewInt != null
                          ? 'Quy đổi: ${formatVndAmount(quotaPreviewInt)} (0 = thu phí toàn bộ)'
                          : 'Tổng số tiền rút miễn phí tối đa mỗi tháng.',
                      controller: withdrawFreeQuotaController,
                      suffixText: 'VND',
                      busy: busy,
                      onChanged: onEdited,
                      validator: (v) => integerValidator(v),
                    );
                    final rateField = FeeLabeledInputField(
                      fieldKey: const ValueKey('fee_withdraw_rate_field'),
                      label: 'Tỷ lệ phí vượt hạn mức (%)',
                      helperText:
                          'Tính % trên phần tiền vượt hạn mức miễn phí tháng.',
                      controller: withdrawRateController,
                      suffixText: '%',
                      busy: busy,
                      onChanged: onEdited,
                      validator: percentValidator,
                    );

                    if (constraints.maxWidth >= 500) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: quotaField),
                          const SizedBox(width: 14),
                          Expanded(child: rateField),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        quotaField,
                        const SizedBox(height: 12),
                        rateField,
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dedicated standalone card for Transfer fee configuration (`fee_group_transfer`).
class FeeTransferConfigCard extends StatelessWidget {
  const FeeTransferConfigCard({
    super.key,
    required this.busy,
    required this.transferRateController,
    required this.transferMinController,
    required this.transferMaxController,
    required this.onEdited,
    required this.integerValidator,
    required this.percentValidator,
  });

  final bool busy;
  final TextEditingController transferRateController;
  final TextEditingController transferMinController;
  final TextEditingController transferMaxController;
  final ValueChanged<String> onEdited;
  final String? Function(String?, {bool optional, int? max}) integerValidator;
  final String? Function(String?) percentValidator;

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final accentColor = AppColors.getPrimaryText(context);

    return FeeSurfaceCard(
      key: const ValueKey('fee_group_transfer'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _SectionIconBadge(
                icon: Icons.swap_horiz_rounded,
                iconColor: accentColor,
                bgColor: AppColors.getPrimaryContainer(context),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Phí chuyển tiền',
                      style: AppTypography.titleSmall(color: textPrimary)
                          .copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Cấu hình tỷ lệ phần trăm, sàn tối thiểu và trần tối đa cho luồng chuyển khoản.',
                      style: AppTypography.bodySmall(color: textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final rateField = FeeLabeledInputField(
                fieldKey: const ValueKey('fee_transfer_rate_field'),
                icon: Icons.percent_rounded,
                iconColor: accentColor,
                label: 'Tỷ lệ phí chuyển tiền (%)',
                helperText: 'Quy đổi bps: tỷ lệ % × 100.',
                controller: transferRateController,
                suffixText: '%',
                busy: busy,
                onChanged: onEdited,
                validator: percentValidator,
              );
              final minField = FeeLabeledInputField(
                fieldKey: const ValueKey('fee_transfer_min_field'),
                icon: Icons.vertical_align_bottom_rounded,
                iconColor: textSecondary,
                label: 'Phí chuyển tối thiểu (VND)',
                helperText: 'Sàn tối thiểu áp dụng mỗi lần chuyển.',
                controller: transferMinController,
                suffixText: 'VND',
                busy: busy,
                onChanged: onEdited,
                validator: (v) => integerValidator(v),
              );
              final maxField = FeeLabeledInputField(
                fieldKey: const ValueKey('fee_transfer_max_field'),
                icon: Icons.vertical_align_top_rounded,
                iconColor: textSecondary,
                label: 'Phí chuyển tối đa (trống = không trần)',
                hintText: 'Không giới hạn trần',
                helperText: 'Để trống nếu không giới hạn trần.',
                controller: transferMaxController,
                suffixText: 'VND',
                busy: busy,
                onChanged: onEdited,
                validator: (v) => integerValidator(v, optional: true),
              );

              if (constraints.maxWidth >= 700) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: rateField),
                    const SizedBox(width: 14),
                    Expanded(child: minField),
                    const SizedBox(width: 14),
                    Expanded(child: maxField),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  rateField,
                  const SizedBox(height: 12),
                  minField,
                  const SizedBox(height: 12),
                  maxField,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Right-hand thresholds & standard scope panel (`Giới hạn & Ngưỡng miễn phí`).
class FeeThresholdsPanel extends StatelessWidget {
  const FeeThresholdsPanel({
    super.key,
    required this.selectedRole,
    required this.busy,
    required this.minController,
    required this.maxController,
    required this.freeController,
    required this.onEdited,
    required this.integerValidator,
  });

  final String selectedRole;
  final bool busy;
  final TextEditingController minController;
  final TextEditingController maxController;
  final TextEditingController freeController;
  final ValueChanged<String> onEdited;
  final String? Function(String?, {bool optional, int? max}) integerValidator;

  @override
  Widget build(BuildContext context) {
    final isUser = selectedRole == 'USER';
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final accentColor = AppColors.getPrimaryText(context);

    return FeeSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionIconBadge(
                icon: Icons.tune_rounded,
                iconColor: accentColor,
                bgColor: AppColors.getPrimaryContainer(context),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Giới hạn & Ngưỡng miễn phí (${isUser ? 'Người dùng' : 'Đối tác'})',
                      style: AppTypography.titleSmall(color: textPrimary)
                          .copyWith(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isUser
                          ? 'Thiết lập sàn tối thiểu, trần tối đa áp dụng cho người dùng ví cá nhân.'
                          : 'Thiết lập sàn tối thiểu, trần tối đa và mức miễn phí cho mỗi hóa đơn.',
                      style: AppTypography.bodySmall(color: textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FeeLabeledInputField(
            icon: Icons.vertical_align_bottom_rounded,
            iconColor: textSecondary,
            label: 'Phí tối thiểu (VND)',
            helperText: 'Áp dụng khi phí tính theo % nhỏ hơn mức này.',
            controller: minController,
            suffixText: 'VND',
            busy: busy,
            onChanged: onEdited,
            validator: (v) => integerValidator(v),
          ),
          const SizedBox(height: 18),
          FeeLabeledInputField(
            icon: Icons.vertical_align_top_rounded,
            iconColor: textSecondary,
            label: 'Phí tối đa (trống = không trần)',
            hintText: 'Không giới hạn trần',
            helperText: 'Để trống nếu không giới hạn mức phí thu tối đa.',
            controller: maxController,
            suffixText: 'VND',
            busy: busy,
            onChanged: onEdited,
            validator: (v) => integerValidator(v, optional: true),
          ),
          const SizedBox(height: 18),
          FeeLabeledInputField(
            icon: Icons.do_not_disturb_on_outlined,
            iconColor: AppColors.danger,
            label: 'Miễn phí dưới (VND, 0 = tắt)',
            helperText:
                'Miễn phí hoàn toàn nếu tổng giá trị giao dịch thấp hơn ngưỡng này.',
            controller: freeController,
            suffixText: 'VND',
            busy: busy,
            onChanged: onEdited,
            validator: (v) => integerValidator(v),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.getInfoSurface(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.getInfoBorder(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: accentColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Phạm vi áp dụng tiêu chuẩn',
                        style: AppTypography.labelMedium(
                          color: accentColor,
                        ).copyWith(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  isUser
                      ? 'Áp dụng cho luồng Người dùng (chuyển tiền P2P, thanh toán hóa đơn điện/nước/viễn thông & rút tiền về ngân hàng liên kết).'
                      : 'Áp dụng cho tất cả giao dịch thanh toán (PAYMENT và TRANSFER) qua cổng Merchant tiêu chuẩn. QR đang chờ giữ phí đã chốt.',
                  style: AppTypography.bodySmall(
                    color: AppColors.isDark(context)
                        ? const Color(0xFFBFDBFE)
                        : AppColors.slate700,
                  ).copyWith(fontSize: 12, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Action bar card with `Tải lại`, `Xem trước`, and `Lưu cấu hình`.
class FeeActionBarCard extends StatelessWidget {
  const FeeActionBarCard({
    super.key,
    required this.hasPreview,
    required this.busy,
    required this.onReload,
    required this.onPreview,
    required this.onSave,
  });

  final bool hasPreview;
  final bool busy;
  final VoidCallback onReload;
  final VoidCallback onPreview;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);
    final borderColor = AppColors.getBorder(context);
    final accentColor = AppColors.getPrimaryText(context);

    return FeeSurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, barConstraints) {
              final hintBlock = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hasPreview
                        ? Icons.check_circle_outline_rounded
                        : Icons.touch_app_outlined,
                    size: 18,
                    color: hasPreview ? AppColors.success : textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        style: AppTypography.bodySmall(
                          color: textSecondary,
                        ).copyWith(fontSize: 12.5),
                        children: hasPreview
                            ? [
                                TextSpan(
                                  text:
                                      'Đã kiểm tra công thức — sẵn sàng lưu cấu hình.',
                                  style: TextStyle(
                                    color: AppColors.getSuccessText(context),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ]
                            : [
                                const TextSpan(
                                  text: 'Chỉnh sửa thông số rồi bấm ',
                                ),
                                TextSpan(
                                  text: '"Xem trước"',
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const TextSpan(text: ' để mở khóa nút '),
                                TextSpan(
                                  text: '"Lưu cấu hình"',
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const TextSpan(text: '.'),
                              ],
                      ),
                    ),
                  ),
                ],
              );

              final actionsBlock = Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: busy ? null : onReload,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(color: borderColor),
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
                      'Tải lại',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : onPreview,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.getInfoSurface(context),
                      foregroundColor: accentColor,
                      side: BorderSide(
                        color: isDark
                            ? AppColors.primary
                            : AppColors.secondary.withValues(alpha: 0.45),
                      ),
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppDimensions.borderRadiusMd,
                      ),
                    ),
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    label: const Text(
                      'Xem trước',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: busy || !hasPreview ? null : onSave,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.getActiveSegmentBg(context),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: isDark
                          ? AppColors.darkSurfaceHover
                          : AppColors.slate200,
                      disabledForegroundColor: textMuted,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppDimensions.borderRadiusMd,
                      ),
                    ),
                    icon: const Icon(Icons.save_outlined, size: 17),
                    label: const Text(
                      'Lưu cấu hình',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              );

              if (barConstraints.maxWidth >= 760) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: hintBlock),
                    const SizedBox(width: 16),
                    actionsBlock,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  hintBlock,
                  const SizedBox(height: 12),
                  actionsBlock,
                ],
              );
            },
          ),
          if (busy) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: const LinearProgressIndicator(minHeight: 3),
            ),
          ],
        ],
      ),
    );
  }
}

/// Shared labeled numeric field used across Fee Config panels.
class FeeLabeledInputField extends StatelessWidget {
  const FeeLabeledInputField({
    super.key,
    this.fieldKey,
    this.icon,
    this.iconColor,
    required this.label,
    required this.helperText,
    required this.controller,
    required this.busy,
    required this.onChanged,
    required this.validator,
    this.hintText,
    this.suffixText = 'VND',
  });

  final Key? fieldKey;
  final IconData? icon;
  final Color? iconColor;
  final String label;
  final String helperText;
  final TextEditingController controller;
  final bool busy;
  final ValueChanged<String> onChanged;
  final String? Function(String?) validator;
  final String? hintText;
  final String suffixText;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);
    final borderColor = AppColors.getBorder(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: iconColor ?? textSecondary),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                label,
                style: AppTypography.labelMedium(
                  color: textPrimary,
                ).copyWith(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        TextFormField(
          key: fieldKey,
          controller: controller,
          enabled: !busy,
          onChanged: onChanged,
          style: AppTypography.monoCode(
            color: textPrimary,
            fontSize: 13.5,
          ).copyWith(fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTypography.bodySmall(
              color: textSecondary,
            ).copyWith(fontWeight: FontWeight.w500),
            suffixText: suffixText,
            suffixStyle: AppTypography.labelSmall(
              color: textMuted,
            ).copyWith(fontWeight: FontWeight.w600),
            fillColor: isDark ? AppColors.darkBackground : AppColors.slate100,
            filled: true,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusMd,
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusMd,
              borderSide: BorderSide(color: borderColor),
            ),
          ),
          validator: validator,
        ),
        const SizedBox(height: 5),
        Text(
          helperText,
          style: AppTypography.labelSmall(
            color: textSecondary,
          ).copyWith(fontSize: 11.5),
        ),
      ],
    );
  }
}

class _ModeToggleSegment extends StatelessWidget {
  const _ModeToggleSegment({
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
    final textSecondary = AppColors.getTextSecondary(context);
    final activeBg = AppColors.getActiveSegmentBg(context);

    return Material(
      color: selected ? activeBg : Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: AppTypography.labelMedium(
                  color: selected ? Colors.white : textSecondary,
                ).copyWith(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TierItemCard extends StatelessWidget {
  const _TierItemCard({
    required this.index,
    required this.fromController,
    required this.rateController,
    required this.busy,
    required this.canDelete,
    required this.onChanged,
    required this.onDelete,
    required this.integerValidator,
    required this.percentValidator,
  });

  final int index;
  final TextEditingController fromController;
  final TextEditingController rateController;
  final bool busy;
  final bool canDelete;
  final ValueChanged<String> onChanged;
  final VoidCallback onDelete;
  final String? Function(String?) integerValidator;
  final String? Function(String?) percentValidator;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final borderColor = AppColors.getBorder(context);
    final mutedBg = isDark ? AppColors.darkBackground : AppColors.slate50;
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final textMuted = AppColors.getTextMuted(context);

    final fromField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bậc ${index + 1} — từ (VND)',
          style: AppTypography.labelSmall(
            color: textSecondary,
          ).copyWith(fontSize: 11.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: ValueKey('fee-from-$index'),
          controller: fromController,
          enabled: !busy,
          onChanged: onChanged,
          style: AppTypography.monoCode(
            color: textPrimary,
            fontSize: 13.5,
          ).copyWith(fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            suffixText: 'VND',
            suffixStyle: AppTypography.labelSmall(
              color: textMuted,
            ).copyWith(fontWeight: FontWeight.w600),
            fillColor: AppColors.getSurface(context),
            filled: true,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusMd,
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusMd,
              borderSide: BorderSide(color: borderColor),
            ),
          ),
          validator: integerValidator,
        ),
      ],
    );

    final rateField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tỷ lệ (%)',
          style: AppTypography.labelSmall(
            color: textSecondary,
          ).copyWith(fontSize: 11.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: ValueKey('fee-rate-$index'),
          controller: rateController,
          enabled: !busy,
          onChanged: onChanged,
          style: AppTypography.monoCode(
            color: textPrimary,
            fontSize: 13.5,
          ).copyWith(fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            suffixText: '%',
            suffixStyle: AppTypography.labelSmall(
              color: textMuted,
            ).copyWith(fontWeight: FontWeight.w600),
            fillColor: AppColors.getSurface(context),
            filled: true,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusMd,
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusMd,
              borderSide: BorderSide(color: borderColor),
            ),
          ),
          validator: percentValidator,
        ),
      ],
    );

    final tierBadge = Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.getPrimaryContainer(context),
        shape: BoxShape.circle,
      ),
      child: Text(
        '${index + 1}',
        style: AppTypography.labelMedium(
          color: AppColors.getPrimaryText(context),
        ).copyWith(fontWeight: FontWeight.w700),
      ),
    );

    final deleteButton = Tooltip(
      message: 'Xóa bậc',
      child: IconButton(
        tooltip: 'Xóa bậc',
        onPressed: !canDelete ? null : onDelete,
        style: IconButton.styleFrom(
          foregroundColor: canDelete ? AppColors.danger : textMuted,
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusMd,
          ),
        ),
        icon: const Icon(Icons.delete_outline, size: 19),
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: mutedBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 460) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [tierBadge, deleteButton],
                ),
                const SizedBox(height: 10),
                fromField,
                const SizedBox(height: 10),
                rateField,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              tierBadge,
              const SizedBox(width: 14),
              Expanded(flex: 3, child: fromField),
              const SizedBox(width: 14),
              Expanded(flex: 2, child: rateField),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: deleteButton,
              ),
            ],
          );
        },
      ),
    );
  }
}
