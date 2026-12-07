import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../models/audit_logs_models.dart';

Future<void> showAuditChangeDiffDrawer(
  BuildContext context, {
  required AuditChangeLogItem item,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Đóng đối chiếu lịch sử thay đổi',
    barrierColor: Colors.black.withValues(alpha: 0.4),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogCtx, _, _) {
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: Colors.transparent,
          child: AuditChangeDiffDrawer(item: item),
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final offset = Tween<Offset>(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      return SlideTransition(position: offset, child: child);
    },
  );
}

class AuditChangeDiffDrawer extends StatelessWidget {
  final AuditChangeLogItem item;

  const AuditChangeDiffDrawer({super.key, required this.item});

  static const Set<String> _hiddenKeys = {
    'password_hash',
    'pin_hash',
    'secret_key',
    'totp_secret',
    'refresh_token',
  };

  static const Map<String, String> _fieldLabels = {
    'status': 'Trạng thái',
    'full_name': 'Họ và tên',
    'email': 'Email',
    'phone': 'Số điện thoại',
    'role': 'Vai trò',
    'credit_limit': 'Hạn mức tín dụng',
    'default_credit_limit': 'Hạn mức mặc định',
    'used_amount': 'Dư nợ đang dùng',
    'lock_reason': 'Lý do khóa',
    'billing_day': 'Ngày chốt sao kê',
    'due_day': 'Ngày đến hạn',
    'due_date': 'Ngày đến hạn',
    'min_account_days': 'Tuổi tài khoản tối thiểu',
    'monthly_service_fee': 'Phí dịch vụ hàng tháng',
    'free_service_fee_tx_count': 'Số giao dịch miễn phí dịch vụ',
    'late_fee_tier1_bps': 'Phí chậm trả bậc 1 (bps)',
    'late_fee_tier2_bps': 'Phí chậm trả bậc 2 (bps)',
    'late_fee_tier3_bps': 'Phí chậm trả bậc 3 (bps)',
    'late_fee_tier4_bps': 'Phí chậm trả bậc 4 (bps)',
    'enabled': 'Trạng thái kích hoạt',
    'rate_bps': 'Tỷ lệ phí giao dịch (bps)',
    'withdraw_fee_bps': 'Tỷ lệ phí rút tiền (bps)',
    'dispute_status': 'Trạng thái tra soát',
    'dispute_type': 'Loại tra soát',
    'dispute_id': 'Mã hồ sơ tra soát',
    'transaction_id': 'Mã giao dịch',
    'amount': 'Số tiền',
    'key': 'Khóa cấu hình',
    'call_back_url': 'Đường dẫn Callback',
    'credentials_revoked': 'Thu hồi khóa tích hợp',
    'credentials_revision': 'Phiên bản khóa tích hợp',
    'admin_note': 'Ghi chú quản trị viên',
  };

  static Map<String, dynamic> _flattenMap(
    Map<String, dynamic>? source, {
    String prefix = '',
    int depth = 0,
  }) {
    final result = <String, dynamic>{};
    if (source == null) return result;
    for (final entry in source.entries) {
      final rawKey = entry.key.toString();
      if (_hiddenKeys.contains(rawKey.toLowerCase())) continue;
      if (rawKey == 'diff' && depth == 0) continue;
      final fullKey = prefix.isEmpty ? rawKey : '$prefix.$rawKey';
      final value = entry.value;
      if (value is Map && depth < 2) {
        final nested = Map<String, dynamic>.from(value);
        if (nested.isEmpty) {
          result[fullKey] = '{}';
        } else {
          result.addAll(_flattenMap(nested, prefix: fullKey, depth: depth + 1));
        }
      } else {
        result[fullKey] = value;
      }
    }
    return result;
  }

  static String _labelForKey(String fullKey) {
    final parts = fullKey.split('.');
    final last = parts.last;
    if (_fieldLabels.containsKey(last)) {
      return _fieldLabels[last]!;
    }
    return fullKey;
  }

  static String _formatValue(dynamic value) {
    if (value == null) return '—';
    if (value is bool) return value ? 'Bật' : 'Tắt';
    if (value is num) return value.toString();
    if (value is List || value is Map) {
      try {
        return jsonEncode(value);
      } catch (_) {
        return value.toString();
      }
    }
    final text = value.toString().trim();
    return text.isEmpty ? '—' : text;
  }

  List<_DiffRowData> _buildDiffRows() {
    final oldFlat = _flattenMap(item.oldValues);
    final newFlat = _flattenMap(item.newValues);
    final allKeys = <String>{...oldFlat.keys, ...newFlat.keys}.toList()
      ..sort();

    final rows = <_DiffRowData>[];
    for (final key in allKeys) {
      final oldFormatted = _formatValue(oldFlat[key]);
      final newFormatted = _formatValue(newFlat[key]);
      rows.add(
        _DiffRowData(
          fieldKey: key,
          fieldLabel: _labelForKey(key),
          oldValue: oldFormatted,
          newValue: newFormatted,
          changed: oldFormatted != newFormatted,
        ),
      );
    }
    // Đưa các dòng có thay đổi lên đầu để quản trị viên quan sát nhanh
    rows.sort((a, b) {
      if (a.changed == b.changed) return a.fieldKey.compareTo(b.fieldKey);
      return a.changed ? -1 : 1;
    });
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final drawerWidth = screenWidth < 680 ? screenWidth * 0.94 : 620.0;
    final diffRows = _buildDiffRows();

    return Container(
      width: drawerWidth,
      height: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        border: Border(
          left: BorderSide(color: AppColors.getBorder(context)),
        ),
        boxShadow: AppDimensions.drawerShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.getBorder(context)),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Đối chiếu lịch sử thay đổi dữ liệu',
                        style: AppTypography.labelMedium(
                          color: AppColors.getTextSecondary(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.actionLabel,
                        style: AppTypography.titleMedium(
                          color: AppColors.getTextPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.getPrimaryContainer(context),
                          borderRadius: AppDimensions.borderRadiusSm,
                        ),
                        child: Text(
                          item.actionGroupLabel,
                          style: AppTypography.labelSmall(
                            color: AppColors.getPrimaryText(context),
                          ).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close,
                    color: AppColors.getTextSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.getBackground(context),
                      borderRadius: AppDimensions.borderRadiusMd,
                      border: Border.all(color: AppColors.getBorder(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'NGỮ CẢNH THAO TÁC',
                          style: AppTypography.labelMedium(
                            color: AppColors.getTextSecondary(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _MetaRow(
                          label: 'Thời điểm',
                          value: formatDateTimeFull(item.createdAt),
                          isMono: true,
                        ),
                        _MetaRow(
                          label: 'Quản trị viên',
                          value: item.adminEmail.isNotEmpty
                              ? '${item.adminName} (${item.adminEmail})'
                              : item.adminName,
                        ),
                        _MetaRow(
                          label: 'Loại đối tượng',
                          value: item.target.typeLabel,
                        ),
                        _MetaRow(
                          label: 'Đối tượng tác động',
                          value: item.target.sublabel.isNotEmpty
                              ? '${item.target.label} (${item.target.sublabel})'
                              : item.target.label,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.getInfoSurface(context),
                            borderRadius: AppDimensions.borderRadiusMd,
                            border: Border.all(
                              color: AppColors.getInfoBorder(context),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Lý do thực hiện',
                                style: AppTypography.labelSmall(
                                  color: AppColors.getPrimaryText(context),
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.reason.isNotEmpty
                                    ? item.reason
                                    : 'Không có lý do ghi nhận',
                                style: AppTypography.bodySmall(
                                  color: AppColors.getTextPrimary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'ĐỐI CHIẾU GIÁ TRỊ CŨ → GIÁ TRỊ MỚI',
                    style: AppTypography.labelMedium(
                      color: AppColors.getTextSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (diffRows.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.getBackground(context),
                        borderRadius: AppDimensions.borderRadiusMd,
                        border: Border.all(color: AppColors.getBorder(context)),
                      ),
                      child: Text(
                        'Bản ghi này không lưu chi tiết so sánh giá trị cũ và mới.',
                        style: AppTypography.bodySmall(
                          color: AppColors.getTextSecondary(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.getSurface(context),
                        borderRadius: AppDimensions.borderRadiusMd,
                        border: Border.all(color: AppColors.getBorder(context)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            color: AppColors.getBackground(context),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'TRƯỜNG THÔNG TIN',
                                    style: AppTypography.labelSmall(
                                      color:
                                          AppColors.getTextSecondary(context),
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'GIÁ TRỊ CŨ',
                                    style: AppTypography.labelSmall(
                                      color:
                                          AppColors.getTextSecondary(context),
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'GIÁ TRỊ MỚI',
                                    style: AppTypography.labelSmall(
                                      color:
                                          AppColors.getTextSecondary(context),
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (int i = 0; i < diffRows.length; i++)
                            _DiffRowWidget(
                              row: diffRows[i],
                              isLast: i == diffRows.length - 1,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiffRowData {
  final String fieldKey;
  final String fieldLabel;
  final String oldValue;
  final String newValue;
  final bool changed;

  const _DiffRowData({
    required this.fieldKey,
    required this.fieldLabel,
    required this.oldValue,
    required this.newValue,
    required this.changed,
  });
}

class _DiffRowWidget extends StatelessWidget {
  final _DiffRowData row;
  final bool isLast;

  const _DiffRowWidget({required this.row, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: row.changed
            ? AppColors.getWarningBg(context).withValues(alpha: 0.45)
            : Colors.transparent,
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(color: AppColors.getBorder(context)),
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              row.fieldLabel,
              style: AppTypography.bodySmall(
                color: AppColors.getTextPrimary(context),
              ).copyWith(
                fontWeight: row.changed ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: SelectableText(
              row.oldValue,
              style: AppTypography.monoCode(
                color: row.changed
                    ? AppColors.getDangerText(context)
                    : AppColors.getTextSecondary(context),
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: SelectableText(
              row.newValue,
              style: AppTypography.monoCode(
                color: row.changed
                    ? AppColors.getSuccessText(context)
                    : AppColors.getTextPrimary(context),
                fontSize: 12,
              ).copyWith(
                fontWeight: row.changed ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isMono;

  const _MetaRow({
    required this.label,
    required this.value,
    this.isMono = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: isMono
                  ? AppTypography.monoCode(
                      color: AppColors.getTextPrimary(context),
                      fontSize: 12,
                    )
                  : AppTypography.bodySmall(
                      color: AppColors.getTextPrimary(context),
                    ).copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
