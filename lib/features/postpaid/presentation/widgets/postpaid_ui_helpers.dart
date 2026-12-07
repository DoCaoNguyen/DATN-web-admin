import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../models/postpaid_admin_models.dart';

final NumberFormat _vndFmt = NumberFormat('#,##0', 'vi_VN');

String formatPostpaidVnd(int amount) => '${_vndFmt.format(amount)}đ';

String formatPostpaidCycle(String? cycleMonth) {
  if (cycleMonth == null || cycleMonth.trim().isEmpty) return '--';
  final m = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(cycleMonth.trim());
  return m == null ? cycleMonth : '${m.group(2)}/${m.group(1)}';
}

String postpaidWalletStatusLabel(String status) {
  switch (status.toUpperCase()) {
    case 'ACTIVE':
      return 'Đang hoạt động';
    case 'PAST_DUE':
      return 'Quá hạn thanh toán';
    case 'FROZEN':
      return 'Đang khóa';
    case 'INACTIVE':
      return 'Chưa kích hoạt';
    default:
      return status;
  }
}

String? postpaidLockReasonLabel(String? reason) {
  switch ((reason ?? '').toUpperCase()) {
    case 'OVERDUE_REPEAT':
      return 'Quá hạn lặp lại (>= 2 lần)';
    case 'ADMIN_FREEZE':
      return 'Admin tạm khóa';
    case 'USER_FREEZE':
      return 'Người dùng tự khóa';
    default:
      return null;
  }
}

String postpaidEntryActionLabel(String action) {
  switch (action.toUpperCase()) {
    case 'PURCHASE':
      return 'Thanh toán QR';
    case 'REPAY_PRINCIPAL':
      return 'Trả gốc dư nợ';
    case 'REPAY_SERVICE_FEE':
      return 'Trả phí dịch vụ';
    case 'REPAY_LATE_FEE':
      return 'Trả phí chậm trả';
    case 'SERVICE_FEE':
      return 'Phí dịch vụ tháng';
    case 'LATE_FEE':
      return 'Phí chậm trả';
    case 'REFUND':
      return 'Hoàn tiền';
    case 'STATEMENT_CLOSE':
      return 'Chốt sao kê';
    case 'LIMIT_ADJUST':
      return 'Điều chỉnh hạn mức';
    default:
      return action;
  }
}

String postpaidAdminAuditLabel(String action) {
  switch (action.toUpperCase()) {
    case 'POSTPAID_WALLET_FROZEN':
      return 'Admin khóa ví';
    case 'POSTPAID_WALLET_UNFROZEN':
      return 'Admin mở khóa ví';
    case 'POSTPAID_LIMIT_ADJUSTED':
      return 'Admin chỉnh hạn mức';
    case 'POSTPAID_UNLOCK_APPROVED':
      return 'Duyệt mở khóa';
    case 'POSTPAID_UNLOCK_REJECTED':
      return 'Từ chối mở khóa';
    default:
      return action;
  }
}

String buildPostpaidShortCode(String userId) {
  final clean = userId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
  if (clean.isEmpty) return 'VTS-0000';
  final tail = clean.length >= 4 ? clean.substring(clean.length - 4) : clean.padLeft(4, '0');
  return 'VTS-$tail';
}

String? formatPostpaidActivatedDate(String? activatedAt) {
  final dt = tryParseLocalDateTime(activatedAt);
  if (dt == null) return null;
  return formatDateOnly(dt);
}

Widget buildPostpaidStatusChip(
  BuildContext context,
  String status, {
  String? lockReason,
  int maxLines = 2,
}) {
  final upper = status.toUpperCase();
  Color bg;
  Color border;
  Color fg;
  Color dotColor;
  IconData? lockIcon;
  if (upper == 'ACTIVE') {
    bg = AppColors.getSuccessBg(context);
    border = AppColors.getSuccessBorder(context);
    fg = AppColors.getSuccessText(context);
    dotColor = AppColors.success;
  } else if (upper == 'PAST_DUE') {
    bg = AppColors.getDangerBg(context);
    border = AppColors.getDangerBorder(context);
    fg = AppColors.getDangerText(context);
    dotColor = AppColors.danger;
  } else if (upper == 'FROZEN') {
    bg = AppColors.getWarningBg(context);
    border = AppColors.getWarningBorder(context);
    fg = AppColors.getWarningText(context);
    dotColor = AppColors.warning;
    lockIcon = Icons.lock_outline_rounded;
  } else {
    bg = AppColors.getSurfaceMuted(context);
    border = AppColors.getBorder(context);
    fg = AppColors.getTextSecondary(context);
    dotColor = AppColors.getTextMuted(context);
  }

  final lockLabel = postpaidLockReasonLabel(lockReason);
  final label = lockLabel == null
      ? postpaidWalletStatusLabel(upper)
      : '${postpaidWalletStatusLabel(upper)} · $lockLabel';

  final chip = Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (lockIcon != null) ...[
          Icon(lockIcon, size: 13, color: fg),
          const SizedBox(width: 5),
        ] else ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: maxLines,
            softWrap: maxLines > 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall(color: fg).copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  return maxLines == 1 ? Tooltip(message: label, child: chip) : chip;
}

Future<String?> showPostpaidReasonDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String confirmLabel,
  bool isDanger = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _PostpaidReasonDialog(
      title: title,
      subtitle: subtitle,
      confirmLabel: confirmLabel,
      isDanger: isDanger,
    ),
  );
}

class _PostpaidReasonDialog extends StatefulWidget {
  const _PostpaidReasonDialog({
    required this.title,
    required this.subtitle,
    required this.confirmLabel,
    required this.isDanger,
  });

  final String title;
  final String subtitle;
  final String confirmLabel;
  final bool isDanger;

  @override
  State<_PostpaidReasonDialog> createState() => _PostpaidReasonDialogState();
}

class _PostpaidReasonDialogState extends State<_PostpaidReasonDialog> {
  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _ctrl.text.trim();
    if (trimmed.length < 5 || trimmed.length > 500) {
      setState(() => _error = 'Lý do thao tác phải từ 5 đến 500 ký tự');
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('dialog-postpaid-reason'),
      title: Text(widget.title),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.subtitle,
              style: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('input-postpaid-reason'),
              controller: _ctrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Lý do thực hiện (5–500 ký tự)',
                hintText: 'Nhập lý do chi tiết để lưu lịch sử kiểm toán...',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          key: const Key('btn-postpaid-reason-confirm'),
          style: widget.isDanger
              ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
              : null,
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

Future<({int creditLimit, String reason})?> showPostpaidLimitAdjustDialog(
  BuildContext context, {
  required PostpaidWalletItem wallet,
}) {
  return showDialog<({int creditLimit, String reason})>(
    context: context,
    builder: (dialogContext) => _PostpaidLimitAdjustDialog(wallet: wallet),
  );
}

class _PostpaidLimitAdjustDialog extends StatefulWidget {
  const _PostpaidLimitAdjustDialog({required this.wallet});

  final PostpaidWalletItem wallet;

  @override
  State<_PostpaidLimitAdjustDialog> createState() =>
      _PostpaidLimitAdjustDialogState();
}

class _PostpaidLimitAdjustDialogState
    extends State<_PostpaidLimitAdjustDialog> {
  late final int _minAllowed;
  late final TextEditingController _limitCtrl;
  final TextEditingController _reasonCtrl = TextEditingController();
  String? _limitError;
  String? _reasonError;

  @override
  void initState() {
    super.initState();
    _minAllowed = widget.wallet.usedAmount > 2000000
        ? widget.wallet.usedAmount
        : 2000000;
    final initial = widget.wallet.creditLimit >= _minAllowed
        ? widget.wallet.creditLimit
        : _minAllowed;
    _limitCtrl = TextEditingController(text: '$initial');
  }

  @override
  void dispose() {
    _limitCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final parsedLimit = int.tryParse(_limitCtrl.text.trim());
    final trimmedReason = _reasonCtrl.text.trim();
    String? limErr;
    String? rsnErr;

    if (parsedLimit == null) {
      limErr = 'Hạn mức phải là số nguyên hợp lệ';
    } else if (parsedLimit < 2000000) {
      limErr = 'Hạn mức do Quản trị viên điều chỉnh phải tối thiểu 2.000.000đ';
    } else if (parsedLimit < widget.wallet.usedAmount) {
      limErr =
          'Hạn mức mới không được nhỏ hơn dư nợ đang dùng (${formatPostpaidVnd(widget.wallet.usedAmount)})';
    } else if (parsedLimit == widget.wallet.creditLimit) {
      limErr = 'Hạn mức mới trùng với hạn mức hiện tại';
    }

    if (trimmedReason.length < 5 || trimmedReason.length > 500) {
      rsnErr = 'Lý do điều chỉnh phải từ 5 đến 500 ký tự';
    }

    if (limErr != null || rsnErr != null) {
      setState(() {
        _limitError = limErr;
        _reasonError = rsnErr;
      });
      return;
    }

    Navigator.of(context).pop((
      creditLimit: parsedLimit!,
      reason: trimmedReason,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = AppColors.getTextSecondary(context);
    final previewVal = int.tryParse(_limitCtrl.text.trim());

    return AlertDialog(
      key: const Key('dialog-postpaid-limit-adjust'),
      title: const Text('Khôi phục / Nâng hạn mức Ví trả sau'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.getSurfaceMuted(context),
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: AppColors.getBorder(context)),
              ),
              child: Text(
                'Hạn mức hiện tại: ${formatPostpaidVnd(widget.wallet.creditLimit)}\n'
                'Dư nợ đang dùng: ${formatPostpaidVnd(widget.wallet.usedAmount)}\n'
                'Sàn tối thiểu hợp lệ: ${formatPostpaidVnd(_minAllowed)}',
                style: AppTypography.bodySmall(color: textSecondary),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('input-postpaid-limit'),
              controller: _limitCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() => _limitError = null),
              decoration: InputDecoration(
                labelText: 'Hạn mức mới (VND)',
                suffixText: 'đ',
                helperText: previewVal != null ? formatPostpaidVnd(previewVal) : null,
                errorText: _limitError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    _limitCtrl.text = '$_minAllowed';
                    _limitError = null;
                  });
                },
                icon: const Icon(Icons.restore, size: 16),
                label: Text('Đặt về sàn ${formatPostpaidVnd(_minAllowed)}'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('input-postpaid-limit-reason'),
              controller: _reasonCtrl,
              maxLines: 3,
              onChanged: (_) => setState(() => _reasonError = null),
              decoration: InputDecoration(
                labelText: 'Lý do khôi phục / nâng hạn mức (5–500 ký tự)',
                errorText: _reasonError,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          key: const Key('btn-postpaid-limit-confirm'),
          onPressed: _submit,
          child: const Text('Lưu hạn mức mới'),
        ),
      ],
    );
  }
}
