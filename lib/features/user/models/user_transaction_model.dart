import '../../../core/utils/date_time_utils.dart';

class UserTransactionModel {
  static const Set<String> _postpaidRepayActions = {
    'REPAY_PRINCIPAL',
    'REPAY_SERVICE_FEE',
    'REPAY_LATE_FEE',
  };

  final String id;
  final String type;
  final String? fundingSource;
  final String? postpaidAction;
  final String? postpaidLeg;
  final String direction; // 'IN' hoặc 'OUT'
  final num amount;
  final num fee;
  final num merchantFee;
  final num? netAmount;
  final num? balanceBefore;
  final num? balanceAfter;
  final String status;
  final String? description;
  final String? counterpartyName;
  final String? counterpartyPhone;
  final String paymentMethod;
  final String? bankName;
  final String? bankAccountNumber;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const UserTransactionModel({
    required this.id,
    required this.type,
    this.fundingSource,
    this.postpaidAction,
    this.postpaidLeg,
    required this.direction,
    required this.amount,
    this.fee = 0,
    this.merchantFee = 0,
    this.netAmount,
    this.balanceBefore,
    this.balanceAfter,
    required this.status,
    this.description,
    this.counterpartyName,
    this.counterpartyPhone,
    required this.paymentMethod,
    this.bankName,
    this.bankAccountNumber,
    required this.createdAt,
    this.updatedAt,
  });

  bool get isIncoming => direction.toUpperCase() == 'IN';
  bool get isFailed => status.toUpperCase() == 'FAILED';
  bool get isPostpaid => fundingSource?.toUpperCase() == 'POSTPAID';
  bool get isPostpaidRepay =>
      postpaidAction != null &&
      _postpaidRepayActions.contains(postpaidAction!.toUpperCase());
  bool get isRefund =>
      type.toUpperCase() == 'REFUND' ||
      postpaidAction?.toUpperCase() == 'REFUND';
  bool get hasMerchantFee => isIncoming && merchantFee > 0;
  num get effectiveNetAmount {
    if (netAmount != null) return netAmount!;
    if (isIncoming) {
      final computed = amount - merchantFee;
      return computed < 0 ? 0 : computed;
    }
    return amount;
  }

  String get typeLabel {
    if (isRefund) return 'Hoàn tiền';
    if (isPostpaidRepay) return 'Trả nợ';
    switch (type.toUpperCase()) {
      case 'TRANSFER':
        return isIncoming ? 'Nhận tiền' : 'Chuyển tiền';
      case 'TOPUP':
      case 'DEPOSIT':
        return 'Nạp tiền';
      case 'WITHDRAW':
        return 'Rút tiền';
      case 'PAYMENT':
        return 'Thanh toán QR';
      case 'REFUND':
        return 'Hoàn tiền';
      default:
        return type;
    }
  }

  String get statusLabel {
    switch (status.toUpperCase()) {
      case 'SUCCESS':
      case 'COMPLETED':
        return 'Thành công';
      case 'PENDING':
        return 'Đang xử lý';
      case 'FAILED':
        return 'Thất bại';
      case 'CANCELLED':
        return 'Đã hủy';
      default:
        return status;
    }
  }

  factory UserTransactionModel.fromJson(Map<String, dynamic> json) {
    final rawFunding = json['funding_source']?.toString().trim().toUpperCase();
    final rawPostpaidAction =
        json['postpaid_action']?.toString().trim().toUpperCase();
    final rawPostpaidLeg = json['postpaid_leg']?.toString().trim().toUpperCase();
    return UserTransactionModel(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString().toUpperCase() ?? 'TRANSFER',
      fundingSource: (rawFunding != null && rawFunding.isNotEmpty)
          ? rawFunding
          : null,
      postpaidAction: (rawPostpaidAction != null && rawPostpaidAction.isNotEmpty)
          ? rawPostpaidAction
          : null,
      postpaidLeg: (rawPostpaidLeg != null && rawPostpaidLeg.isNotEmpty)
          ? rawPostpaidLeg
          : null,
      direction: json['direction']?.toString().toUpperCase() ?? 'OUT',
      amount: num.tryParse(json['amount']?.toString() ?? '') ?? 0,
      fee: num.tryParse(json['fee']?.toString() ?? '') ?? 0,
      merchantFee: num.tryParse(json['merchant_fee']?.toString() ?? '') ?? 0,
      netAmount: json['net_amount'] != null
          ? num.tryParse(json['net_amount'].toString())
          : null,
      balanceBefore: num.tryParse(json['balance_before']?.toString() ?? ''),
      balanceAfter: num.tryParse(json['balance_after']?.toString() ?? ''),
      status: json['status']?.toString().toUpperCase() ?? 'COMPLETED',
      description: json['description']?.toString(),
      counterpartyName: json['counterparty_name']?.toString(),
      counterpartyPhone: json['counterparty_phone']?.toString(),
      paymentMethod: json['payment_method']?.toString().toUpperCase() ?? 'WALLET',
      bankName: json['bank_name']?.toString(),
      bankAccountNumber:
          json['bank_account_number']?.toString() ??
          json['bank_account']?.toString(),
      createdAt: parseLocalDateTimeOrNow(json['created_at']),
      updatedAt: tryParseLocalDateTime(json['updated_at']),
    );
  }
}

class UserTransactionPaginatedResult {
  final List<UserTransactionModel> items;
  final int totalItems;
  final int totalPages;
  final int currentPage;
  final int limit;

  const UserTransactionPaginatedResult({
    required this.items,
    required this.totalItems,
    required this.totalPages,
    required this.currentPage,
    required this.limit,
  });

  factory UserTransactionPaginatedResult.empty() {
    return const UserTransactionPaginatedResult(
      items: [],
      totalItems: 0,
      totalPages: 1,
      currentPage: 1,
      limit: 10,
    );
  }
}
