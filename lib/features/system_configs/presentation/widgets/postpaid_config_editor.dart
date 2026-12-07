import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import 'system_config_form_helpers.dart';

/// Editor for POSTPAID_CONFIG parameters controlling BNPL lifecycle and fees.
class PostpaidConfigEditor extends StatefulWidget {
  const PostpaidConfigEditor({
    super.key,
    required this.config,
    required this.revision,
    required this.onChanged,
  });

  final Map<String, dynamic> config;
  final int revision;
  final ValueChanged<Map<String, dynamic>> onChanged;

  @override
  State<PostpaidConfigEditor> createState() => _PostpaidConfigEditorState();
}

class _PostpaidConfigEditorState extends State<PostpaidConfigEditor> {
  static const int minDefaultCreditLimit = 2000000;

  static const List<(String key, String label, String suffix)> _operationalFields = [
    ('default_credit_limit', 'Hạn mức mặc định khi kích hoạt (>= 2.000.000đ)', 'đ'),
    ('min_account_days', 'Tuổi tài khoản tối thiểu (>= 0)', 'ngày'),
    ('billing_day', 'Ngày chốt sao kê (1..28)', 'ngày'),
    ('due_day', 'Ngày đến hạn thanh toán (1..28)', 'ngày'),
    ('monthly_service_fee', 'Phí dịch vụ hàng tháng', 'đ'),
    ('free_service_fee_tx_count', 'Số giao dịch miễn phí ban đầu', 'giao dịch'),
  ];

  static const List<(String key, String label, String suffix)> _lateFeeTierFields = [
    ('late_fee_tier1_bps', 'Phí chậm trả 1–4 ngày (bps)', 'bps'),
    ('late_fee_tier2_bps', 'Phí chậm trả 5–9 ngày (bps)', 'bps'),
    ('late_fee_tier3_bps', 'Phí chậm trả 10–13 ngày (bps)', 'bps'),
    ('late_fee_tier4_bps', 'Phí chậm trả từ 14 ngày (bps)', 'bps'),
  ];

  static const List<(String key, String label, String suffix)> _fields = [
    ..._operationalFields,
    ..._lateFeeTierFields,
  ];

  bool _enabled = true;
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant PostpaidConfigEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) {
      _syncControllers();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrl(String field) =>
      _controllers.putIfAbsent(field, () => TextEditingController());

  void _syncControllers() {
    _enabled = widget.config['enabled'] == true;
    for (final spec in _fields) {
      _ctrl(spec.$1).text = (widget.config[spec.$1] ?? '').toString();
    }
  }

  dynamic _parseOrRaw(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';
    return tryParseStrictInt(trimmed) ?? trimmed;
  }

  void _emitDraft() {
    final next = <String, dynamic>{'enabled': _enabled};
    for (final spec in _fields) {
      next[spec.$1] = _parseOrRaw(_ctrl(spec.$1).text);
    }
    widget.onChanged(next);
  }

  String? _fieldError(String field) {
    final val = tryParseStrictInt(_ctrl(field).text);
    if (val == null || val < 0) return 'Phải là số nguyên >= 0';
    if (field == 'default_credit_limit' && val < minDefaultCreditLimit) {
      return 'Hạn mức mặc định tối thiểu 2.000.000đ';
    }
    if ((field == 'billing_day' || field == 'due_day') &&
        (val < 1 || val > 28)) {
      return 'Phải nằm trong khoảng 1..28';
    }
    if (field.startsWith('late_fee_tier') && val > 10000) {
      return 'Không được vượt quá 10000 bps (100%)';
    }
    if (field == 'late_fee_tier2_bps') {
      final t1 = tryParseStrictInt(_ctrl('late_fee_tier1_bps').text);
      if (t1 != null && val < t1) return 'Phải >= tỷ lệ bậc 1–4 ngày';
    } else if (field == 'late_fee_tier3_bps') {
      final t2 = tryParseStrictInt(_ctrl('late_fee_tier2_bps').text);
      if (t2 != null && val < t2) return 'Phải >= tỷ lệ bậc 5–9 ngày';
    } else if (field == 'late_fee_tier4_bps') {
      final t3 = tryParseStrictInt(_ctrl('late_fee_tier3_bps').text);
      if (t3 != null && val < t3) return 'Phải >= tỷ lệ bậc 10–13 ngày';
    }
    return null;
  }

  String? _fieldHelper(String field) {
    final val = tryParseStrictInt(_ctrl(field).text);
    if (val == null) return null;
    if (field.startsWith('late_fee_tier')) {
      return '${(val / 100).toStringAsFixed(2)}% số dư quá hạn';
    }
    if (field == 'default_credit_limit' || field == 'monthly_service_fee') {
      return formatVndAmount(val);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final border = AppColors.getBorder(context);
    final accentColor = AppColors.getPrimaryText(context);

    final operationalCard = SystemConfigSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.getPrimaryContainer(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.credit_score_outlined,
                  size: 19,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Thông số vận hành Ví trả sau',
                      style: AppTypography.titleSmall(color: textPrimary)
                          .copyWith(fontSize: 15.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Thiết lập trạng thái kích hoạt, hạn mức khởi tạo, lịch chốt sao kê và phí dịch vụ tháng.',
                      style: AppTypography.bodySmall(color: textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Material(
            color: isDark ? AppColors.darkBackground : AppColors.slate50,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: border),
            ),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              key: const Key('field-postpaid-enabled'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      'Bật dịch vụ Ví trả sau',
                      style: AppTypography.labelMedium(
                        color: textPrimary,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _enabled
                          ? AppColors.getSuccessBg(context)
                          : AppColors.getWarningBg(context),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _enabled ? 'Đang bật' : 'Tạm tắt',
                      style: AppTypography.labelSmall(
                        color: _enabled
                            ? AppColors.getSuccessText(context)
                            : AppColors.getWarningText(context),
                      ).copyWith(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  _enabled
                      ? 'Cho phép mở mới và thanh toán qua Ví trả sau.'
                      : 'Tạm khóa mở mới và thanh toán; người dùng vẫn có thể thanh toán dư nợ cũ.',
                  style: AppTypography.bodySmall(color: textSecondary),
                ),
              ),
              value: _enabled,
              onChanged: (nextVal) {
                setState(() => _enabled = nextVal);
                _emitDraft();
              },
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 520 ? 2 : 1;
              const spacing = 14.0;
              final itemWidth = columns == 2
                  ? (constraints.maxWidth - spacing) / 2
                  : constraints.maxWidth;

              return Wrap(
                spacing: spacing,
                runSpacing: 14,
                children: _operationalFields.map((spec) {
                  final keyName = spec.$1;
                  return SizedBox(
                    width: itemWidth,
                    child: SystemConfigIntField(
                      key: Key('field-postpaid-$keyName'),
                      controller: _ctrl(keyName),
                      label: spec.$2,
                      suffixText: spec.$3,
                      errorText: _fieldError(keyName),
                      helperText: _fieldHelper(keyName),
                      onChanged: (_) {
                        setState(() {});
                        _emitDraft();
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );

    final lateFeeCard = SystemConfigSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.getWarningBg(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.schedule_send_outlined,
                  size: 19,
                  color: AppColors.warning,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Biểu phí phạt chậm trả (4 bậc)',
                      style: AppTypography.titleSmall(color: textPrimary)
                          .copyWith(fontSize: 15.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Quy đổi bps (100 bps = 1%) tăng dần theo số ngày quá hạn sao kê.',
                      style: AppTypography.bodySmall(color: textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < _lateFeeTierFields.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkBackground : AppColors.slate50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    margin: const EdgeInsets.only(top: 24),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.getPrimaryContainer(context),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: AppTypography.labelSmall(
                        color: accentColor,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SystemConfigIntField(
                      key: Key('field-postpaid-${_lateFeeTierFields[i].$1}'),
                      controller: _ctrl(_lateFeeTierFields[i].$1),
                      label: _lateFeeTierFields[i].$2,
                      suffixText: _lateFeeTierFields[i].$3,
                      errorText: _fieldError(_lateFeeTierFields[i].$1),
                      helperText: _fieldHelper(_lateFeeTierFields[i].$1),
                      onChanged: (_) {
                        setState(() {});
                        _emitDraft();
                      },
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.getInfoSurface(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.getInfoBorder(context)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.verified_user_outlined, size: 16, color: accentColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Cấu hình Ví trả sau áp dụng cho lượt mở ví mới và các chu kỳ sao kê / tính phí sắp tới theo giờ Việt Nam (UTC+7); không hồi tố các sao kê đã chốt.',
                    style: AppTypography.bodySmall(
                      color: isDark
                          ? const Color(0xFFBFDBFE)
                          : AppColors.slate700,
                    ).copyWith(fontSize: 12, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: operationalCard),
              const SizedBox(width: 20),
              Expanded(flex: 5, child: lateFeeCard),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            operationalCard,
            const SizedBox(height: 16),
            lateFeeCard,
          ],
        );
      },
    );
  }
}
