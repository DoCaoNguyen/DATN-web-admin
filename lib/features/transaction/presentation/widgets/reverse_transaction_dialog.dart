import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/transaction_api_service.dart';
import '../../models/transaction_model.dart';

class ReverseTransactionDialog extends StatefulWidget {
  final TransactionModel transaction;
  final TransactionApiService apiService;

  const ReverseTransactionDialog({
    super.key,
    required this.transaction,
    required this.apiService,
  });

  @override
  State<ReverseTransactionDialog> createState() =>
      _ReverseTransactionDialogState();
}

class _ReverseTransactionDialogState extends State<ReverseTransactionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isPasswordObscured = true;
  bool _isSubmitting = false;
  bool _isNetworkRetryPending = false;
  String? _submitError;
  String? _idempotencyKey;

  @override
  void dispose() {
    _reasonController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _formatVnd(num value) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return '${formatter.format(value.round())} đ';
  }

  String _generateUuidV4() {
    final rng = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
        '${hex(bytes[4])}${hex(bytes[5])}-'
        '${hex(bytes[6])}${hex(bytes[7])}-'
        '${hex(bytes[8])}${hex(bytes[9])}-'
        '${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}${hex(bytes[14])}${hex(bytes[15])}';
  }

  void _onReasonChanged(String _) {
    if (_idempotencyKey != null || _isNetworkRetryPending || _submitError != null) {
      setState(() {
        _idempotencyKey = null;
        _isNetworkRetryPending = false;
        _submitError = null;
      });
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    _idempotencyKey ??= _generateUuidV4();
    final activeKey = _idempotencyKey!;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final result = await widget.apiService.reverseTransaction(
        transactionId: widget.transaction.id,
        reason: _reasonController.text.trim(),
        adminPassword: _passwordController.text,
        idempotencyKey: activeKey,
      );

      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on TransactionApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        if (e.statusCode == 0) {
          // Lỗi kết nối mạng -> giữ nguyên Idempotency-Key để thử lại an toàn
          _isNetworkRetryPending = true;
          _submitError =
              '${e.message} Hệ thống đang giữ nguyên mã chống trùng lặp để bạn thử lại an toàn mà không hoàn tiền hai lần.';
        } else if (e.statusCode == 400 ||
            e.statusCode == 401 ||
            e.statusCode == 403 ||
            e.statusCode == 404 ||
            e.statusCode == 409 ||
            e.statusCode == 422) {
          // Lỗi nghiệp vụ / xác thực xác định -> cấp Idempotency-Key mới cho lần gửi kế tiếp
          _idempotencyKey = null;
          _isNetworkRetryPending = false;
          _submitError = e.message;
        } else {
          _isNetworkRetryPending = true;
          _submitError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _isNetworkRetryPending = true;
        _submitError =
            'Đã xảy ra lỗi kết nối không xác định. Bạn có thể bấm thử lại với cùng mã Idempotency-Key.';
      });
    }
  }

  Widget _buildReadOnlyRow(
    String label,
    String value, {
    bool isMono = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 175,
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
              style: (isMono
                      ? AppTypography.monoCode(
                          color: valueColor ?? AppColors.getTextPrimary(context),
                          fontSize: 12.5,
                        )
                      : AppTypography.bodySmall(
                          color: valueColor ?? AppColors.getTextPrimary(context),
                        ))
                  .copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.transaction;
    final fundingSource = tx.fundingSource;
    final debitedName = tx.destinationUser?.fullName ?? tx.receiverName;
    final debitedPhone = tx.destinationUser?.phone ?? tx.receiverPhone;
    final refundedName = fundingSource == 'POSTPAID'
        ? (tx.postpaidRefund?.buyerName ??
            tx.sourceUser?.fullName ??
            tx.senderName)
        : (tx.sourceUser?.fullName ?? tx.senderName);
    final refundedPhone = fundingSource == 'POSTPAID'
        ? (tx.postpaidRefund?.buyerPhone ??
            tx.sourceUser?.phone ??
            tx.senderPhone)
        : (tx.sourceUser?.phone ?? tx.senderPhone);

    final debitedDisplay = debitedPhone.isNotEmpty
        ? '$debitedName ($debitedPhone)'
        : debitedName;
    final refundedDisplay = refundedPhone.isNotEmpty
        ? '$refundedName ($refundedPhone)'
        : refundedName;

    final fundingSourceLabel = switch (fundingSource) {
      'POSTPAID' => 'Ví trả sau',
      'BANK' => 'Ngân hàng liên kết (Hoàn về Ví chính Mio)',
      _ => 'Ví chính Mio',
    };
    final refundChannelLabel = switch (fundingSource) {
      'POSTPAID' => 'Thu hồi dư nợ Ví trả sau (dư vào Ví chính)',
      _ => 'Cộng trực tiếp vào Ví chính Mio',
    };
    final effectiveRefundAmount = tx.effectiveRefundAmount;

    return AlertDialog(
      backgroundColor: AppColors.getSurface(context),
      shape: RoundedRectangleBorder(
        borderRadius: AppDimensions.borderRadiusMd,
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.getDangerBg(context),
              borderRadius: AppDimensions.borderRadiusSm,
            ),
            child: const Icon(
              Icons.currency_exchange_rounded,
              color: AppColors.danger,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Xác nhận hoàn tiền thanh toán Merchant',
              style: AppTypography.titleMedium(
                color: AppColors.getTextPrimary(context),
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.getBackground(context),
                    borderRadius: AppDimensions.borderRadiusSm,
                    border: Border.all(color: AppColors.getBorder(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildReadOnlyRow(
                        'Mã giao dịch gốc',
                        tx.id,
                        isMono: true,
                        valueColor: AppColors.isDark(context)
                            ? const Color(0xFF60A5FA)
                            : AppColors.primary,
                      ),
                      _buildReadOnlyRow('Nguồn thanh toán gốc', fundingSourceLabel),
                      Divider(height: 12, color: AppColors.getBorder(context)),
                      _buildReadOnlyRow('Cửa hàng Merchant bị trừ', debitedDisplay),
                      _buildReadOnlyRow('Khách hàng nhận hoàn', refundedDisplay),
                      _buildReadOnlyRow('Hình thức hoàn tiền', refundChannelLabel),
                      Divider(height: 12, color: AppColors.getBorder(context)),
                      _buildReadOnlyRow(
                        'Số tiền hoàn (100%)',
                        _formatVnd(effectiveRefundAmount),
                        isMono: true,
                        valueColor: AppColors.getDangerText(context),
                      ),
                      _buildReadOnlyRow(
                        'Phí hoàn tiền',
                        '0 đ',
                        isMono: true,
                        valueColor: AppColors.getSuccessText(context),
                      ),
                      if (tx.merchantFee > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Lưu ý: Hoàn đủ 100% giá trị giao dịch cho khách hàng từ ví Merchant; phí chiết khấu sàn ban đầu (${_formatVnd(tx.merchantFee)}) không được hoàn lại.',
                          style: AppTypography.bodySmall(
                            color: AppColors.getWarningText(context),
                          ).copyWith(fontSize: 12),
                        ),
                      ] else if (tx.fee > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Lưu ý: Chính sách chỉ hoàn phần tiền gốc; phí ban đầu (${_formatVnd(tx.fee)}) không được hoàn lại.',
                          style: AppTypography.bodySmall(
                            color: AppColors.getWarningText(context),
                          ).copyWith(fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_submitError != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: _isNetworkRetryPending
                          ? AppColors.getWarningBg(context)
                          : AppColors.getDangerBg(context),
                      borderRadius: AppDimensions.borderRadiusSm,
                      border: Border.all(
                        color: _isNetworkRetryPending
                            ? AppColors.getWarningBorder(context)
                            : AppColors.getDangerBorder(context),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _isNetworkRetryPending
                              ? Icons.wifi_tethering_error_rounded
                              : Icons.error_outline,
                          size: 18,
                          color: _isNetworkRetryPending
                              ? AppColors.getWarningText(context)
                              : AppColors.danger,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _submitError!,
                            style: AppTypography.bodySmall(
                              color: _isNetworkRetryPending
                                  ? AppColors.getWarningText(context)
                                  : AppColors.getDangerText(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Text(
                  'Lý do hoàn tiền *',
                  style: AppTypography.bodySmall(
                    color: AppColors.getTextPrimary(context),
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  key: const ValueKey('reverse_reason_field'),
                  controller: _reasonController,
                  enabled: !_isSubmitting,
                  maxLines: 3,
                  maxLength: 500,
                  onChanged: _onReasonChanged,
                  decoration: InputDecoration(
                    hintText:
                        'Nhập lý do hoàn tiền xác minh sự cố (5 - 500 ký tự)',
                    border: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusSm,
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                  validator: (val) {
                    final clean = val?.trim() ?? '';
                    if (clean.length < 5) {
                      return 'Lý do hoàn tiền bắt buộc từ 5 đến 500 ký tự';
                    }
                    if (clean.length > 500) {
                      return 'Lý do hoàn tiền tối đa 500 ký tự';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'Mật khẩu xác nhận Admin *',
                  style: AppTypography.bodySmall(
                    color: AppColors.getTextPrimary(context),
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  key: const ValueKey('reverse_password_field'),
                  controller: _passwordController,
                  enabled: !_isSubmitting,
                  obscureText: _isPasswordObscured,
                  decoration: InputDecoration(
                    hintText: 'Nhập lại mật khẩu Admin để xác thực',
                    border: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusSm,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          _isPasswordObscured = !_isPasswordObscured;
                        });
                      },
                      icon: Icon(
                        _isPasswordObscured
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                      ),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return 'Vui lòng nhập mật khẩu Quản trị viên';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      actions: [
        OutlinedButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        ElevatedButton.icon(
          key: const ValueKey('reverse_submit_button'),
          onPressed: _isSubmitting ? null : _submit,
          icon: _isSubmitting
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_circle_outline, size: 16),
          label: Text(
            _isSubmitting
                ? 'Đang xử lý hoàn tiền...'
                : (_isNetworkRetryPending
                    ? 'Thử lại hoàn tiền'
                    : 'Xác nhận hoàn tiền'),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}
