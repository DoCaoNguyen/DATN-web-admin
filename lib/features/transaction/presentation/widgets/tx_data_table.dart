import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/widgets/app_data_table.dart';
import '../../../../core/widgets/financial_text.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../models/transaction_model.dart';

class TxDataTable extends StatelessWidget {
  final List<TransactionModel> transactions;
  final ValueChanged<TransactionModel> onTransactionSelected;
  final String? paginationText;
  final VoidCallback? onPreviousPage;
  final VoidCallback? onNextPage;
  final bool hasPrevious;
  final bool hasNext;
  final Widget? emptyState;
  final String sortBy;
  final String sortDir;
  final void Function(String sortBy, String sortDir)? onSortChanged;

  const TxDataTable({
    super.key,
    required this.transactions,
    required this.onTransactionSelected,
    this.paginationText,
    this.onPreviousPage,
    this.onNextPage,
    this.hasPrevious = false,
    this.hasNext = false,
    this.emptyState,
    this.sortBy = 'created_at',
    this.sortDir = 'desc',
    this.onSortChanged,
  });

  @override
  Widget build(BuildContext context) {
    final columns = [
      const AppTableColumn(
        label: 'Mã giao dịch',
        width: 150,
        sortKey: 'id',
        defaultSortDir: 'asc',
      ),
      const AppTableColumn(
        label: 'Thời gian',
        width: 150,
        sortKey: 'created_at',
        defaultSortDir: 'desc',
      ),
      const AppTableColumn(label: 'Loại GD', width: 155),
      const AppTableColumn(label: 'Nguồn', width: 95),
      const AppTableColumn(label: 'Ví nguồn', width: 165),
      const AppTableColumn(label: 'Ví đích', width: 165),
      const AppTableColumn(label: 'Số tiền', width: 120, textAlign: TextAlign.right, isNumeric: true),
      const AppTableColumn(label: 'Phí / Chiết khấu', width: 145, textAlign: TextAlign.right, isNumeric: true),
      const AppTableColumn(label: 'Trạng thái', width: 105),
      const AppTableColumn(label: '', width: 30, textAlign: TextAlign.center),
    ];

    return AppDataTable(
      columns: columns,
      itemCount: transactions.length,
      onRowTap: (index) => onTransactionSelected(transactions[index]),
      paginationText: paginationText ?? 'Hiển thị ${transactions.length} giao dịch',
      onPreviousPage: onPreviousPage,
      onNextPage: onNextPage,
      hasPrevious: hasPrevious,
      hasNext: hasNext,
      emptyState: emptyState,
      sortBy: sortBy,
      sortDir: sortDir,
      onSortChanged: onSortChanged,
      rowBuilder: (context, index) {
        final tx = transactions[index];
        final formattedDate = formatDateTimeShort(tx.createdAt);

        // Badge Status Mapping
        BadgeStatus badgeStatus;
        switch (tx.status) {
          case TransactionStatus.success:
            badgeStatus = BadgeStatus.success;
            break;
          case TransactionStatus.pending:
            badgeStatus = BadgeStatus.pending;
            break;
          case TransactionStatus.failed:
            badgeStatus = BadgeStatus.danger;
            break;
        }

        // Transaction Type Icon & Color
        IconData typeIcon;
        Color typeColor;
        if (tx.isRefundTransaction) {
          typeIcon = Icons.replay_rounded;
          typeColor = const Color(0xFF0D9488);
        } else if (tx.isPostpaidRepay) {
          typeIcon = Icons.credit_score_rounded;
          typeColor = const Color(0xFFD97706);
        } else {
          switch (tx.type) {
            case TransactionType.transfer:
              typeIcon = Icons.swap_horiz_rounded;
              typeColor = AppColors.primary;
              break;
            case TransactionType.topup:
              typeIcon = Icons.arrow_downward_rounded;
              typeColor = AppColors.success;
              break;
            case TransactionType.withdraw:
              typeIcon = Icons.arrow_upward_rounded;
              typeColor = const Color(0xFFF97316);
              break;
            case TransactionType.payment:
              typeIcon = Icons.qr_code_2_rounded;
              typeColor = const Color(0xFF8B5CF6);
              break;
          }
        }

        final isDark = AppColors.isDark(context);
        final isFailedTx = tx.status == TransactionStatus.failed;
        final showPostpaidBuyerInSource = tx.isPostpaidPurchase &&
            (tx.postpaidBuyerName?.isNotEmpty == true);
        final sourceDisplayName = showPostpaidBuyerInSource
            ? tx.postpaidBuyerName!
            : (tx.senderName.isNotEmpty ? tx.senderName : 'Chưa cập nhật');
        final sourceDisplayPhone = showPostpaidBuyerInSource
            ? (tx.postpaidBuyerPhone ?? '')
            : tx.senderPhone;
        final sourcePoolTooltip =
            'Quỹ chi hộ: ${tx.senderName.isNotEmpty ? tx.senderName : 'SYSTEM_POSTPAID_WALLET'}'
            '${tx.senderPhone.isNotEmpty ? ' (${tx.senderPhone})' : ''}';
        final showPostpaidBuyerInDest = tx.isPostpaidDebtRestorationRefund &&
            (tx.postpaidBuyerName?.isNotEmpty == true);
        final destDisplayName = showPostpaidBuyerInDest
            ? tx.postpaidBuyerName!
            : (tx.receiverName.isNotEmpty ? tx.receiverName : 'Chưa cập nhật');
        final destDisplayPhone = showPostpaidBuyerInDest
            ? (tx.postpaidBuyerPhone ?? '')
            : tx.receiverPhone;
        final destPoolTooltip =
            'Quỹ nhận hoàn nợ: ${tx.receiverName.isNotEmpty ? tx.receiverName : 'SYSTEM_POSTPAID_WALLET'}'
            '${tx.receiverPhone.isNotEmpty ? ' (${tx.receiverPhone})' : ''}';
        final destCellWidget = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              destDisplayName,
              style: AppTypography.bodyMedium(
                color: AppColors.getTextPrimary(context),
              ).copyWith(fontWeight: FontWeight.w500, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (destDisplayPhone.isNotEmpty)
              Text(
                destDisplayPhone,
                style: AppTypography.monoCode(
                  color: AppColors.getTextSecondary(context),
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        );
        final sourceCellWidget = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sourceDisplayName,
              style: AppTypography.bodyMedium(
                color: AppColors.getTextPrimary(context),
              ).copyWith(fontWeight: FontWeight.w500, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (sourceDisplayPhone.isNotEmpty)
              Text(
                sourceDisplayPhone,
                style: AppTypography.monoCode(
                  color: AppColors.getTextSecondary(context),
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        );

        return [
          // 1. TxID Monospace Chip with Copy
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkBackground : AppColors.slate100,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.getBorder(context)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    tx.id,
                    style: AppTypography.monoCode(
                      color: isDark
                          ? const Color(0xFF60A5FA)
                          : AppColors.primaryBlue,
                      fontSize: 11.5,
                    ).copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                Tooltip(
                  message: 'Sao chép mã GD',
                  child: InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: tx.id));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Đã sao chép mã giao dịch vào bộ nhớ tạm'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(2),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 11,
                      color: AppColors.getTextMuted(context),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. Created At
          Text(
            formattedDate,
            style: AppTypography.bodySmall(
              color: AppColors.getTextSecondary(context),
            ),
          ),

          // 3. Type (+ Postpaid tag when funding_source == POSTPAID)
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    typeIcon,
                    size: 15,
                    color: typeColor,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      tx.displayTypeLabel,
                      style: AppTypography.bodySmall(
                        color: AppColors.getTextPrimary(context),
                      ).copyWith(fontWeight: FontWeight.w500, height: 1.2),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (tx.isPostpaidTransaction) ...[
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.getWarningBg(context),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: AppColors.getWarningBorder(context),
                    ),
                  ),
                  child: Text(
                    'Ví trả sau',
                    style: AppTypography.labelSmall(
                      color: AppColors.getWarningText(context),
                    ).copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),

          // 4. Initiated By (Nguồn thực hiện: User vs Admin can thiệp)
          if (tx.initiatedBy.isAdmin)
            Tooltip(
              message: 'Hành động do Admin can thiệp: ${tx.initiatedBy.adminName ?? "Quản trị viên"}',
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFFC2410C).withValues(alpha: 0.2)
                      : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFEA580C).withValues(alpha: 0.4)
                        : const Color(0xFFFED7AA),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 12,
                      color: isDark
                          ? const Color(0xFFFB923C)
                          : const Color(0xFFC2410C),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Admin',
                        style: AppTypography.labelSmall(
                          color: isDark
                              ? const Color(0xFFFB923C)
                              : const Color(0xFFC2410C),
                        ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkBackground : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.getBorder(context)),
              ),
              child: Text(
                'Người dùng',
                style: AppTypography.labelSmall(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : const Color(0xFF475569),
                ).copyWith(fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ),

          // 5. Sender / Source (hiển thị chủ Ví trả sau kèm tooltip quỹ chi hộ cho PURCHASE)
          showPostpaidBuyerInSource
              ? Tooltip(
                  message: sourcePoolTooltip,
                  child: sourceCellWidget,
                )
              : sourceCellWidget,

          // 6. Receiver / Destination (hiển thị khách hàng được giảm nợ kèm tooltip quỹ cho REFUND DEBT_RESTORATION)
          showPostpaidBuyerInDest
              ? Tooltip(
                  message: destPoolTooltip,
                  child: destCellWidget,
                )
              : destCellWidget,

          // 7. Amount (JetBrains Mono Right Aligned; FAILED => neutral grey without +/-)
          FinancialText(
            amount: isFailedTx
                ? tx.amount.abs()
                : (tx.type == TransactionType.topup ? tx.amount : -tx.amount),
            variant: FinancialTextVariant.cell,
            showSign: !isFailedTx,
            customColor: isFailedTx
                ? AppColors.getTextMuted(context)
                : (tx.type == TransactionType.topup
                    ? AppColors.success
                    : AppColors.getTextPrimary(context)),
            textAlign: TextAlign.right,
          ),

          // 8. Fee / Merchant discount
          _buildFeeCell(context, tx),

          // 9. Status Badge
          StatusBadge(
            label: tx.status.label,
            status: badgeStatus,
          ),

          // 10. Navigation chevron icon
          Icon(
            Icons.chevron_right,
            size: 18,
            color: AppColors.getTextSecondary(context),
          ),
        ];
      },
    );
  }

  Widget _buildFeeCell(BuildContext context, TransactionModel tx) {
    final hasTxFee = tx.fee > 0;
    final hasMerchantFee = tx.merchantFee > 0;

    if (!hasTxFee && !hasMerchantFee) {
      return Text(
        '0 ₫',
        textAlign: TextAlign.right,
        style: AppTypography.monoCode(
          color: AppColors.getTextSecondary(context),
          fontSize: 12,
        ),
      );
    }

    if (hasTxFee && hasMerchantFee) {
      final tooltipMsg =
          'Phí GD: ${FinancialText.formatVnd(tx.fee)} · Phí sàn: ${FinancialText.formatVnd(tx.merchantFee)} · Thực nhận: ${FinancialText.formatVnd(tx.effectiveNetAmount)}';
      return Tooltip(
        message: tooltipMsg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'GD: ${FinancialText.formatVnd(tx.fee)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.monoCode(
                color: AppColors.getTextPrimary(context),
                fontSize: 11,
              ),
            ),
            Text(
              'Sàn: ${FinancialText.formatVnd(tx.merchantFee)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.monoCode(color: const Color(0xFFD97706), fontSize: 11),
            ),
          ],
        ),
      );
    }

    if (hasMerchantFee) {
      final feeStr = FinancialText.formatVnd(tx.merchantFee);
      final netStr = FinancialText.formatVnd(tx.effectiveNetAmount);
      return Tooltip(
        message: 'Phí chiết khấu sàn: $feeStr · Thực nhận: $netStr',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              feeStr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.monoCode(color: const Color(0xFFD97706), fontSize: 12)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              'Phí sàn',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ).copyWith(fontSize: 10.5),
            ),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          FinancialText.formatVnd(tx.fee),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.monoCode(
            color: AppColors.getTextPrimary(context),
            fontSize: 12,
          ),
        ),
        Text(
          'Phí GD',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodySmall(
            color: AppColors.getTextSecondary(context),
          ).copyWith(fontSize: 10.5),
        ),
      ],
    );
  }
}
