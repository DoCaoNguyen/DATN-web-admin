import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../models/transaction_model.dart';

class TransactionReceiptPreviewDialog extends StatefulWidget {
  final TransactionModel transaction;
  final Future<void> Function() onSaveAsPdf;

  const TransactionReceiptPreviewDialog({
    super.key,
    required this.transaction,
    required this.onSaveAsPdf,
  });

  @override
  State<TransactionReceiptPreviewDialog> createState() =>
      _TransactionReceiptPreviewDialogState();
}

class _TransactionReceiptPreviewDialogState
    extends State<TransactionReceiptPreviewDialog> {
  bool _isSaving = false;
  String? _errorMessage;

  String _formatVnd(num value) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return '${formatter.format(value.round())} đ';
  }

  String _resolveReceiptTypeLabel(TransactionModel tx) {
    if (tx.isRefundTransaction) {
      return tx.isPostpaidTransaction
          ? 'Hoàn tiền thanh toán Merchant (Ví trả sau)'
          : 'Hoàn tiền thanh toán Merchant';
    }
    if (tx.isPostpaidRepay) {
      return 'Trả nợ Ví trả sau';
    }
    if (tx.isPostpaidTransaction && tx.type == TransactionType.payment) {
      return 'Thanh toán QR Merchant (Ví trả sau)';
    }
    return tx.type.label;
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await widget.onSaveAsPdf();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.transaction;
    final formattedTime = '${formatDateTimeFull(tx.createdAt)} (UTC+7)';

    return Dialog(
      key: const ValueKey('tx_receipt_preview_dialog'),
      backgroundColor: AppColors.getSurface(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 740),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 16, 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Xem trước Biên nhận Giao dịch (A4)',
                          style: AppTypography.titleMedium(
                            color: AppColors.getTextPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Bản xem trước chuẩn in từ dữ liệu đối soát · Tải file PDF qua Backend',
                          style: AppTypography.bodySmall(
                            color: AppColors.getTextSecondary(context),
                          ).copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed:
                        _isSaving ? null : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: AppColors.getBorder(context)),

            // Printable sheet body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.getBackground(context),
                    borderRadius: AppDimensions.borderRadiusMd,
                    border: Border.all(color: AppColors.getBorderStrong(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'VÍ ĐIỆN TỬ E-WALLET',
                                  style: AppTypography.labelSmall(
                                    color: AppColors.primary,
                                  ).copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'BIÊN NHẬN XÁC NHẬN GIAO DỊCH',
                                  style: AppTypography.titleMedium(
                                    color: AppColors.getTextPrimary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: tx.status == TransactionStatus.success
                                  ? AppColors.getSuccessBg(context)
                                  : tx.status == TransactionStatus.failed
                                      ? AppColors.getDangerBg(context)
                                      : AppColors.getWarningBg(context),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              tx.status.label.toUpperCase(),
                              style: AppTypography.labelSmall(
                                color: tx.status == TransactionStatus.success
                                    ? AppColors.getSuccessText(context)
                                    : tx.status == TransactionStatus.failed
                                        ? AppColors.getDangerText(context)
                                        : AppColors.getWarningText(context),
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.getSurface(context),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.getBorder(context)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Số tiền giao dịch',
                              style: AppTypography.bodySmall(
                                color: AppColors.getTextSecondary(context),
                              ).copyWith(fontSize: 12),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatVnd(tx.amount),
                              style: AppTypography.headlineMedium(
                                color: tx.status == TransactionStatus.failed
                                    ? AppColors.getTextMuted(context)
                                    : AppColors.getTextPrimary(context),
                              ).copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildPreviewRow(context, 'Mã giao dịch', tx.id,
                          mono: true),
                      _buildPreviewRow(
                        context,
                        'Loại giao dịch',
                        _resolveReceiptTypeLabel(tx),
                      ),
                      _buildPreviewRow(context, 'Thời gian', formattedTime),
                      _buildPreviewRow(
                          context, 'Kênh / Phương thức', tx.paymentMethod),
                      Divider(height: 20, color: AppColors.getBorder(context)),
                      if (tx.isPostpaidPurchase &&
                          (tx.postpaidBuyerName?.isNotEmpty == true)) ...[
                        _buildPreviewRow(
                          context,
                          'Bên gửi / Nguồn',
                          (tx.postpaidBuyerPhone?.isNotEmpty == true)
                              ? '${tx.postpaidBuyerName} (${tx.postpaidBuyerPhone}) — Ví trả sau'
                              : '${tx.postpaidBuyerName} — Ví trả sau',
                        ),
                        _buildPreviewRow(
                          context,
                          'Ví hạch toán nguồn',
                          '${tx.senderName.isNotEmpty ? tx.senderName : 'SYSTEM_POSTPAID_WALLET'} (${tx.senderPhone.isNotEmpty ? tx.senderPhone : 'SYS_BNPL_1'})',
                        ),
                      ] else
                        _buildPreviewRow(
                          context,
                          'Bên gửi / Nguồn',
                          tx.senderPhone.isNotEmpty
                              ? '${tx.senderName} (${tx.senderPhone})'
                              : tx.senderName,
                        ),
                      if (tx.isPostpaidDebtRestorationRefund &&
                          (tx.postpaidBuyerName?.isNotEmpty == true)) ...[
                        _buildPreviewRow(
                          context,
                          'Bên nhận / Đích',
                          (tx.postpaidBuyerPhone?.isNotEmpty == true)
                              ? '${tx.postpaidBuyerName} (${tx.postpaidBuyerPhone}) — Hoàn giảm nợ Ví trả sau'
                              : '${tx.postpaidBuyerName} — Hoàn giảm nợ Ví trả sau',
                        ),
                        _buildPreviewRow(
                          context,
                          'Ví hạch toán đích',
                          '${tx.receiverName.isNotEmpty ? tx.receiverName : 'SYSTEM_POSTPAID_WALLET'} (${tx.receiverPhone.isNotEmpty ? tx.receiverPhone : 'SYS_BNPL_1'})',
                        ),
                      ] else
                        _buildPreviewRow(
                          context,
                          'Bên nhận / Đích',
                          tx.receiverPhone.isNotEmpty
                              ? '${tx.receiverName} (${tx.receiverPhone})'
                              : tx.receiverName,
                        ),
                      if (tx.description.isNotEmpty)
                        _buildPreviewRow(context, 'Nội dung', tx.description),
                      Divider(height: 20, color: AppColors.getBorder(context)),
                      _buildPreviewRow(
                          context, 'Phí giao dịch', _formatVnd(tx.fee)),
                      if (tx.hasMerchantFee)
                        _buildPreviewRow(
                            context, 'Phí Merchant', _formatVnd(tx.merchantFee)),
                      _buildPreviewRow(
                        context,
                        'Thực nhận bên đích',
                        _formatVnd(tx.effectiveNetAmount),
                        boldValue: true,
                      ),
                      if (tx.feeRateLabel != null)
                        _buildPreviewRow(
                          context,
                          'Quy tắc phí',
                          tx.feeRateLabel!,
                        ),
                      _buildPreviewRow(
                        context,
                        'Khởi tạo bởi',
                        tx.initiatedBy.role == 'ADMIN'
                            ? 'Admin (${tx.initiatedBy.adminName ?? 'Quản trị viên'})'
                            : tx.initiatedBy.role,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.getDangerBg(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.getDangerBorder(context)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline,
                          color: AppColors.danger, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Không thể tải PDF: $_errorMessage',
                          style: AppTypography.bodySmall(
                            color: AppColors.getDangerText(context),
                          ).copyWith(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            Divider(height: 1, color: AppColors.getBorder(context)),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _isSaving ? null : () => Navigator.of(context).pop(false),
                    child: const Text('Đóng'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    key: const ValueKey('save_receipt_pdf_button'),
                    onPressed: _isSaving ? null : _handleSave,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.download_rounded, size: 16),
                    label: Text(_isSaving ? 'Đang tải PDF...' : 'Save as PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppDimensions.borderRadiusSm,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewRow(
    BuildContext context,
    String label,
    String value, {
    bool mono = false,
    bool boldValue = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(
              label,
              style: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ).copyWith(fontSize: 12.5),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: (mono
                      ? AppTypography.monoCode(
                          color: AppColors.getTextPrimary(context),
                          fontSize: 12,
                        )
                      : AppTypography.bodySmall(
                          color: AppColors.getTextPrimary(context),
                        ))
                  .copyWith(
                fontWeight: boldValue ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
