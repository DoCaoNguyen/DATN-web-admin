import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../models/system_config_models.dart';
import 'system_config_form_helpers.dart';

/// Displays dry-run preview diff, DB impact simulation, and warnings before saving.
class SystemConfigPreviewCard extends StatelessWidget {
  const SystemConfigPreviewCard({super.key, required this.preview});

  final SystemConfigPreviewResult preview;

  static const Map<String, String> _simulationLabels = {
    'vn_current_date': 'Ngày hiện tại (Việt Nam)',
    'vn_cycle_month': 'Kỳ sao kê hiện tại',
    'open_wallets_count': 'Ví trả sau đang mở',
    'past_due_wallets_count': 'Ví trả sau quá hạn',
    'total_outstanding_debt': 'Tổng dư nợ hiện tại',
    'wallets_differing_from_default': 'Ví khác hạn mức mặc định mới',
    'sample_overdue_debt': 'Nợ quá hạn mẫu mô phỏng',
    'old_sample_late_fee': 'Phí bậc 1 mẫu (cũ)',
    'proposed_sample_late_fee': 'Phí bậc 1 mẫu (mới)',
  };

  static const Set<String> _vndMetricKeys = {
    'total_outstanding_debt',
    'sample_overdue_debt',
    'old_sample_late_fee',
    'proposed_sample_late_fee',
  };

  String _formatMetricValue(String key, dynamic val) {
    if (val is num && _vndMetricKeys.contains(key)) {
      return formatVndAmount(val);
    }
    if (val is List) {
      return val.isEmpty ? 'Không có' : val.join(', ');
    }
    if (val is int) return formatGroupedInt(val);
    return val?.toString() ?? '--';
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final border = AppColors.getBorder(context);
    final surfaceMuted = AppColors.getSurfaceMuted(context);

    final scalarMetrics = preview.simulation.entries
        .where((e) => e.value is! List || e.key == 'tightened_flows')
        .where((e) => e.value is! Map && e.key != 'flows_summary')
        .toList();

    final configMeta = SystemConfigKey.fromApiKey(preview.key);

    return SystemConfigSectionCard(
      key: const Key('preview-result-card'),
      title: 'Kết quả xem trước thay đổi cấu hình ${configMeta.shortTitle}',
      subtitle:
          'Bản xem trước ở chế độ chạy thử (chưa lưu vào cơ sở dữ liệu).',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: preview.hasChanges
              ? AppColors.getSuccessBg(context)
              : AppColors.getSurfaceMuted(context),
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          border: Border.all(
            color: preview.hasChanges
                ? AppColors.getSuccessBorder(context)
                : border,
          ),
        ),
        child: Text(
          preview.hasChanges
              ? '${preview.changedCount} thay đổi sẵn sàng lưu'
              : 'Không có thay đổi so với hiện tại',
          style: AppTypography.labelSmall(
            color: preview.hasChanges
                ? AppColors.getSuccessText(context)
                : textSecondary,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (preview.effectiveScope.isNotEmpty) ...[
            SystemConfigAlertBanner(
              message: preview.effectiveScope,
              icon: Icons.verified_user_outlined,
            ),
            const SizedBox(height: 12),
          ],
          for (final w in preview.warnings) ...[
            SystemConfigAlertBanner(
              message: w,
              icon: Icons.warning_amber_rounded,
              isWarning: true,
            ),
            const SizedBox(height: 8),
          ],
          if (scalarMetrics.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Phân tích tác động hệ thống',
              style: AppTypography.labelMedium(color: textPrimary),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: scalarMetrics.map((entry) {
                final label = _simulationLabels[entry.key] ?? entry.key;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceMuted,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: AppTypography.labelSmall(color: textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatMetricValue(entry.key, entry.value),
                        style: AppTypography.monoCode(
                          color: textPrimary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
          if (preview.simulation['tier_simulations'] is List &&
              (preview.simulation['tier_simulations'] as List).isNotEmpty) ...[
            Text(
              'Mô phỏng biểu phí chậm trả 4 bậc (trên 1.000.000đ quá hạn)',
              style: AppTypography.labelMedium(color: textPrimary),
            ),
            const SizedBox(height: 8),
            Column(
              children: (preview.simulation['tier_simulations'] as List)
                  .whereType<Map>()
                  .map((raw) {
                    final tierMap = Map<String, dynamic>.from(raw);
                    final label = (tierMap['label'] ?? '').toString();
                    final oldBps = (tierMap['old_bps'] as num?)?.toInt() ?? 0;
                    final newBps = (tierMap['proposed_bps'] as num?)?.toInt() ?? 0;
                    final oldFee = (tierMap['old_fee'] as num?)?.toInt() ?? 0;
                    final newFee = (tierMap['proposed_fee'] as num?)?.toInt() ?? 0;
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: surfaceMuted.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              label,
                              style: AppTypography.labelMedium(color: textPrimary),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Cũ: ${(oldBps / 100).toStringAsFixed(2)}% (${formatVndAmount(oldFee)})',
                              style: AppTypography.bodySmall(color: textSecondary),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Mới: ${(newBps / 100).toStringAsFixed(2)}% (${formatVndAmount(newFee)})',
                              style: AppTypography.labelMedium(color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    );
                  })
                  .toList(),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'Chi tiết trường thay đổi',
            style: AppTypography.labelMedium(color: textPrimary),
          ),
          const SizedBox(height: 8),
          if (preview.changes.isEmpty)
            Text(
              'Giá trị đề xuất giống hoàn toàn cấu hình đang áp dụng.',
              style: AppTypography.bodySmall(color: textSecondary),
            )
          else
            Column(
              children: preview.changes.map((diff) {
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: surfaceMuted.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(color: border),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compact = constraints.maxWidth < 600;
                      final fieldLabel = postpaidConfigFieldLabel(diff.path);
                      final oldText = Text(
                        'Hiện tại: ${formatPostpaidFieldValue(diff.path, diff.oldValue)}',
                        style: AppTypography.bodySmall(
                          color: textSecondary,
                        ),
                      );
                      final newText = Text(
                        'Đề xuất: ${formatPostpaidFieldValue(diff.path, diff.newValue)}',
                        style: AppTypography.labelMedium(
                          color: AppColors.primary,
                        ),
                      );

                      if (compact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fieldLabel,
                              style: AppTypography.labelMedium(
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            oldText,
                            const SizedBox(height: 2),
                            newText,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              fieldLabel,
                              style: AppTypography.labelMedium(
                                color: textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: oldText),
                          const SizedBox(width: 12),
                          Expanded(child: newText),
                        ],
                      );
                    },
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
