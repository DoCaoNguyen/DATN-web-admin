import 'package:intl/intl.dart';
import '../../../core/utils/date_time_utils.dart';

String _formatVndRaw(num value) {
  final formatter = NumberFormat('#,###', 'vi_VN');
  return '${formatter.format(value.round())} đ';
}

String _formatPercentFromNum(num value) {
  if (value % 1 == 0) {
    return '${value.toInt()}%';
  }
  final formatted = value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return '${formatted.replaceAll('.', ',')}%';
}

/// Diễn giải nhãn quy tắc/tỷ lệ từ `fee_rate_snapshot` của giao dịch,
/// hỗ trợ cả mô hình hóa đơn `MERCHANT_INVOICE_BOUNDARY_V1` lẫn snapshot cũ.
String? formatFeeRateSnapshotLabel(Map<String, dynamic>? snapshot) {
  if (snapshot == null || snapshot.isEmpty) return null;

  final exemptReason = snapshot['exempt_reason']?.toString();
  if (exemptReason == 'BELOW_FREE_THRESHOLD') {
    final threshold = num.tryParse(snapshot['free_threshold_amount']?.toString() ?? '') ?? 0;
    return 'Miễn phí (GD < ${_formatVndRaw(threshold)})';
  }
  if (exemptReason == 'MONTHLY_PLAN_ACTIVE') {
    return '0 đ (Đang áp dụng gói tháng)';
  }
  if (exemptReason == 'MONTHLY_PLAN_GRACE_PERIOD') {
    return '0 đ (Gói tháng - đang gia hạn)';
  }
  if (exemptReason == 'ADMIN_REVERSAL' ||
      snapshot['operation_type']?.toString() == 'REVERSAL') {
    return 'Miễn phí (Hoàn tiền thanh toán Merchant)';
  }

  final feeType = snapshot['fee_type']?.toString();
  if (feeType == 'WITHDRAW_FEE') {
    final excess = num.tryParse(snapshot['taxable_excess_amount']?.toString() ?? '') ?? 0;
    if (excess > 0) {
      final wdPct = num.tryParse(snapshot['withdraw_fee_percent']?.toString() ?? '') ?? 0;
      return '${_formatPercentFromNum(wdPct)} phần vượt (${_formatVndRaw(excess)})';
    }
    return 'Miễn phí trong hạn mức rút tháng';
  }
  if (feeType == 'MONTHLY_PLAN_FEE') {
    final label = (snapshot['month_label'] ?? snapshot['month_key'] ?? '').toString();
    return 'Phí cố định gói tháng $label'.trim();
  }

  final minFee = num.tryParse(snapshot['min_fee']?.toString() ?? '') ?? 0;
  final maxFee = snapshot['max_fee'] != null
      ? num.tryParse(snapshot['max_fee'].toString())
      : null;
  final maxText = maxFee != null ? _formatVndRaw(maxFee) : 'Không giới hạn';
  final boundsText = 'Min ${_formatVndRaw(minFee)}, Max $maxText';

  if (snapshot['pricing_model'] == 'MERCHANT_INVOICE_BOUNDARY_V1') {
    final selectedBps =
        num.tryParse(snapshot['selected_rate_bps']?.toString() ?? '') ??
        num.tryParse(snapshot['rate_bps']?.toString() ?? '') ??
        0;
    final rateText = _formatPercentFromNum(selectedBps / 100);
    final boundaryFloor = num.tryParse(snapshot['boundary_floor']?.toString() ?? '') ?? 0;
    final rawFee = num.tryParse(snapshot['raw_fee']?.toString() ?? '') ?? 0;
    if (boundaryFloor > 0 && boundaryFloor > rawFee) {
      return '$rateText · Sàn ranh giới ${_formatVndRaw(boundaryFloor)} ($boundsText)';
    }
    return '$rateText ($boundsText)';
  }

  final tierBreakdown = snapshot['tier_breakdown'];
  if (tierBreakdown is List && tierBreakdown.length > 1) {
    final parts = tierBreakdown
        .whereType<Map>()
        .map((t) {
          final pct = num.tryParse(t['rate_percent']?.toString() ?? '') ?? 0;
          final slice = num.tryParse(t['slice_amount']?.toString() ?? '') ?? 0;
          return '${_formatPercentFromNum(pct)} (${_formatVndRaw(slice)})';
        })
        .join(' + ');
    if (parts.isNotEmpty) {
      return 'Lũy tiến $parts · $boundsText';
    }
  }

  if (snapshot['rate_percent'] != null) {
    final ratePct = num.tryParse(snapshot['rate_percent'].toString()) ?? 0;
    return '${_formatPercentFromNum(ratePct)} ($boundsText)';
  }

  return null;
}

enum TransactionType {
  transfer('Chuyển tiền'),
  topup('Nạp tiền'),
  withdraw('Rút tiền'),
  payment('Thanh toán QR');

  final String label;
  const TransactionType(this.label);

  static TransactionType fromString(String? value) {
    switch (value?.toUpperCase()) {
      case 'TRANSFER':
        return TransactionType.transfer;
      case 'TOPUP':
        return TransactionType.topup;
      case 'WITHDRAW':
        return TransactionType.withdraw;
      case 'PAYMENT':
        return TransactionType.payment;
      default:
        return TransactionType.transfer;
    }
  }

  String toServerString() {
    switch (this) {
      case TransactionType.transfer:
        return 'TRANSFER';
      case TransactionType.topup:
        return 'TOPUP';
      case TransactionType.withdraw:
        return 'WITHDRAW';
      case TransactionType.payment:
        return 'PAYMENT';
    }
  }
}

enum TransactionStatus {
  success('Thành công'),
  pending('Đang xử lý'),
  failed('Thất bại');

  final String label;
  const TransactionStatus(this.label);

  static TransactionStatus fromString(String? value) {
    switch (value?.toUpperCase()) {
      case 'SUCCESS':
        return TransactionStatus.success;
      case 'PENDING':
        return TransactionStatus.pending;
      case 'FAILED':
        return TransactionStatus.failed;
      default:
        return TransactionStatus.success;
    }
  }

  String toServerString() {
    switch (this) {
      case TransactionStatus.success:
        return 'SUCCESS';
      case TransactionStatus.pending:
        return 'PENDING';
      case TransactionStatus.failed:
        return 'FAILED';
    }
  }
}

enum TransactionAnomalyFilter {
  all('Tất cả cảnh báo'),
  balanceMismatch('Sai lệch số dư'),
  missingSnapshot('Thiếu ảnh chụp số dư'),
  stuckPending('Treo quá hạn'),
  highValueTx('Giá trị lớn'),
  activeDispute('Đang tra soát');

  final String label;
  const TransactionAnomalyFilter(this.label);

  static TransactionAnomalyFilter fromString(String? value) {
    switch (value?.toUpperCase()) {
      case 'BALANCE_MISMATCH':
        return TransactionAnomalyFilter.balanceMismatch;
      case 'MISSING_SNAPSHOT':
        return TransactionAnomalyFilter.missingSnapshot;
      case 'STUCK_PENDING':
        return TransactionAnomalyFilter.stuckPending;
      case 'HIGH_VALUE_TX':
        return TransactionAnomalyFilter.highValueTx;
      case 'ACTIVE_DISPUTE':
        return TransactionAnomalyFilter.activeDispute;
      case 'ALL':
      default:
        return TransactionAnomalyFilter.all;
    }
  }

  String toServerString() {
    switch (this) {
      case TransactionAnomalyFilter.all:
        return 'ALL';
      case TransactionAnomalyFilter.balanceMismatch:
        return 'BALANCE_MISMATCH';
      case TransactionAnomalyFilter.missingSnapshot:
        return 'MISSING_SNAPSHOT';
      case TransactionAnomalyFilter.stuckPending:
        return 'STUCK_PENDING';
      case TransactionAnomalyFilter.highValueTx:
        return 'HIGH_VALUE_TX';
      case TransactionAnomalyFilter.activeDispute:
        return 'ACTIVE_DISPUTE';
    }
  }
}

class IntegrityChecksModel {
  final String overallStatus; // 'OK' | 'MISSING_SNAPSHOT' | 'MISMATCH'
  final String sourceSnapshotStatus; // 'VALID' | 'INVALID' | 'MISSING' | 'NOT_APPLICABLE'
  final String destSnapshotStatus; // 'VALID' | 'INVALID' | 'MISSING' | 'NOT_APPLICABLE'
  final DateTime? checkedAt;

  const IntegrityChecksModel({
    required this.overallStatus,
    required this.sourceSnapshotStatus,
    required this.destSnapshotStatus,
    this.checkedAt,
  });

  bool get isOk => overallStatus.toUpperCase() == 'OK';
  bool get isMissingSnapshot => overallStatus.toUpperCase() == 'MISSING_SNAPSHOT';
  bool get isMismatch => overallStatus.toUpperCase() == 'MISMATCH';

  factory IntegrityChecksModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const IntegrityChecksModel(
        overallStatus: 'OK',
        sourceSnapshotStatus: 'NOT_APPLICABLE',
        destSnapshotStatus: 'NOT_APPLICABLE',
      );
    }
    return IntegrityChecksModel(
      overallStatus: json['overall_status'] as String? ?? 'OK',
      sourceSnapshotStatus: json['source_snapshot_status'] as String? ?? 'NOT_APPLICABLE',
      destSnapshotStatus: json['dest_snapshot_status'] as String? ?? 'NOT_APPLICABLE',
      checkedAt: tryParseLocalDateTime(json['checked_at']),
    );
  }
}

class AnomalyModel {
  final String code; // 'BALANCE_MISMATCH' | 'MISSING_SNAPSHOT' | 'STUCK_PENDING' | 'HIGH_VALUE_TX' | 'ACTIVE_DISPUTE'
  final String severity; // 'CRITICAL' | 'WARNING' | 'INFO'
  final String message;

  const AnomalyModel({
    required this.code,
    required this.severity,
    required this.message,
  });

  bool get isCritical => severity.toUpperCase() == 'CRITICAL';
  bool get isWarning => severity.toUpperCase() == 'WARNING';
  bool get isInfo => severity.toUpperCase() == 'INFO';

  factory AnomalyModel.fromJson(Map<String, dynamic> json) {
    return AnomalyModel(
      code: json['code'] as String? ?? '',
      severity: json['severity'] as String? ?? 'INFO',
      message: json['message'] as String? ?? '',
    );
  }
}

class TransactionTimelineEventModel {
  final String id;
  final DateTime timestamp;
  final String source;
  final String eventType;
  final String title;
  final String description;
  final Map<String, dynamic> data;

  const TransactionTimelineEventModel({
    required this.id,
    required this.timestamp,
    required this.source,
    required this.eventType,
    required this.title,
    required this.description,
    this.data = const {},
  });

  factory TransactionTimelineEventModel.fromJson(Map<String, dynamic> json) {
    return TransactionTimelineEventModel(
      id: json['id']?.toString() ?? '',
      timestamp: parseLocalDateTimeOrNow(json['timestamp']),
      source: json['source'] as String? ?? '',
      eventType: json['event_type'] as String? ?? '',
      title: json['title'] as String? ?? 'Sự kiện hệ thống',
      description: json['description'] as String? ?? '',
      data: (json['data'] as Map<String, dynamic>?) ?? {},
    );
  }
}

class DisputeEventModel {
  final String id;
  final String disputeId;
  final String action;
  final String disputeStatus;
  final String? disputeType;
  final String? resolutionResult;
  final String? authorizationReference;
  final String reason;
  final String note;
  final String adminName;
  final String adminEmail;
  final DateTime createdAt;

  const DisputeEventModel({
    required this.id,
    required this.disputeId,
    required this.action,
    required this.disputeStatus,
    this.disputeType,
    this.resolutionResult,
    this.authorizationReference,
    required this.reason,
    required this.note,
    required this.adminName,
    required this.adminEmail,
    required this.createdAt,
  });

  factory DisputeEventModel.fromJson(Map<String, dynamic> json) {
    final adminObj = json['admin'] as Map<String, dynamic>?;
    return DisputeEventModel(
      id: json['id']?.toString() ?? '',
      disputeId: json['dispute_id'] as String? ?? '',
      action: json['action'] as String? ?? '',
      disputeStatus: json['dispute_status'] as String? ?? 'OPEN',
      disputeType: json['dispute_type'] as String?,
      resolutionResult: json['resolution_result'] as String?,
      authorizationReference: json['authorization_reference'] as String?,
      reason: json['reason'] as String? ?? '',
      note: json['note'] as String? ?? '',
      adminName: adminObj?['full_name'] as String? ?? 'Quản trị viên',
      adminEmail: adminObj?['email'] as String? ?? '',
      createdAt: parseLocalDateTimeOrNow(json['created_at']),
    );
  }
}

class TransactionDisputeModel {
  final String currentStatus; // 'NONE' | 'OPEN' | 'INVESTIGATING' | 'RESOLVED'
  final String? activeDisputeId;
  final List<DisputeEventModel> history;

  const TransactionDisputeModel({
    required this.currentStatus,
    this.activeDisputeId,
    this.history = const [],
  });

  bool get hasActiveDispute =>
      currentStatus.toUpperCase() == 'OPEN' ||
      currentStatus.toUpperCase() == 'INVESTIGATING';
  bool get isResolved => currentStatus.toUpperCase() == 'RESOLVED';
  bool get isNone => currentStatus.toUpperCase() == 'NONE';

  factory TransactionDisputeModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const TransactionDisputeModel(currentStatus: 'NONE');
    }
    final rawHistory = json['history'] as List<dynamic>? ?? [];
    return TransactionDisputeModel(
      currentStatus: json['current_status'] as String? ?? 'NONE',
      activeDisputeId: json['active_dispute_id'] as String?,
      history: rawHistory
          .whereType<Map<String, dynamic>>()
          .map((item) => DisputeEventModel.fromJson(item))
          .toList(),
    );
  }
}

class TransactionTimelineStep {
  final String title;
  final String description;
  final DateTime timestamp;
  final bool isCompleted;

  const TransactionTimelineStep({
    required this.title,
    required this.description,
    required this.timestamp,
    this.isCompleted = true,
  });
}

class InitiatedByModel {
  final String role; // 'USER' | 'ADMIN'
  final String? action;
  final String? adminName;

  const InitiatedByModel({
    required this.role,
    this.action,
    this.adminName,
  });

  bool get isAdmin => role.toUpperCase() == 'ADMIN';

  factory InitiatedByModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const InitiatedByModel(role: 'USER');
    }
    return InitiatedByModel(
      role: json['role'] as String? ?? 'USER',
      action: json['action'] as String?,
      adminName: json['admin_name'] as String?,
    );
  }
}

class TransactionUserModel {
  final String id;
  final String fullName;
  final String phone;
  final String email;
  final num? balanceBefore;
  final num? balanceAfter;
  final num? difference;

  const TransactionUserModel({
    required this.id,
    required this.fullName,
    required this.phone,
    this.email = '',
    this.balanceBefore,
    this.balanceAfter,
    this.difference,
  });

  factory TransactionUserModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const TransactionUserModel(
        id: '',
        fullName: 'Chưa cập nhật',
        phone: '',
      );
    }
    return TransactionUserModel(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name'] as String? ?? 'Chưa cập nhật',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String? ?? '',
      balanceBefore: json['balance_before'] as num?,
      balanceAfter: json['balance_after'] as num?,
      difference: json['difference'] as num?,
    );
  }
}

class BankInfoModel {
  final String bankName;
  final String bankCode;
  final String accountNumber;
  final String? logoUrl;

  const BankInfoModel({
    required this.bankName,
    required this.bankCode,
    required this.accountNumber,
    this.logoUrl,
  });

  factory BankInfoModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const BankInfoModel(
        bankName: 'Chưa cập nhật',
        bankCode: '',
        accountNumber: '',
      );
    }
    return BankInfoModel(
      bankName: json['bank_name'] as String? ?? 'Chưa cập nhật',
      bankCode: json['bank_code'] as String? ?? '',
      accountNumber: json['account_number'] as String? ?? '',
      logoUrl: json['logo_url'] as String?,
    );
  }
}

class PaymentRequestInfoModel {
  final String? referenceCode;
  final String? orderId;

  const PaymentRequestInfoModel({
    this.referenceCode,
    this.orderId,
  });

  factory PaymentRequestInfoModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PaymentRequestInfoModel();
    return PaymentRequestInfoModel(
      referenceCode: json['reference_code'] as String?,
      orderId: json['order_id'] as String?,
    );
  }
}

class AdminInterventionModel {
  final bool isAdminOperation;
  final String action;
  final String adminName;
  final String adminEmail;
  final String? reason;
  final String? authorizationReference;
  final String? executionMode;
  final String? originalTransactionId;
  final String? disputeId;
  final DateTime? executedAt;

  const AdminInterventionModel({
    required this.isAdminOperation,
    required this.action,
    required this.adminName,
    required this.adminEmail,
    this.reason,
    this.authorizationReference,
    this.executionMode,
    this.originalTransactionId,
    this.disputeId,
    this.executedAt,
  });

  factory AdminInterventionModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) return null as dynamic;
    final adminObj = json['admin'] as Map<String, dynamic>?;
    return AdminInterventionModel(
      isAdminOperation: json['is_admin_operation'] as bool? ?? true,
      action: json['action'] as String? ?? '',
      adminName: adminObj?['full_name'] as String? ?? 'Quản trị viên',
      adminEmail: adminObj?['email'] as String? ?? '',
      reason: json['reason'] as String?,
      authorizationReference: json['authorization_reference'] as String?,
      executionMode: json['execution_mode'] as String?,
      originalTransactionId: json['original_transaction_id']?.toString(),
      disputeId: json['dispute_id']?.toString(),
      executedAt: tryParseLocalDateTime(json['executed_at']),
    );
  }
}

class ReversalInfoModel {
  final String direction; // 'ORIGINAL_REVERSED' | 'IS_REVERSAL'
  final String relatedTransactionId;
  final String originalTransactionId;
  final String reversalTransactionId;
  final String reason;
  final String? disputeId;
  final DateTime? reversedAt;
  final String adminName;
  final String adminEmail;

  const ReversalInfoModel({
    required this.direction,
    required this.relatedTransactionId,
    required this.originalTransactionId,
    required this.reversalTransactionId,
    this.reason = '',
    this.disputeId,
    this.reversedAt,
    this.adminName = 'Quản trị viên',
    this.adminEmail = '',
  });

  bool get isOriginalReversed => direction == 'ORIGINAL_REVERSED';
  bool get isReversalTransaction => direction == 'IS_REVERSAL';

  factory ReversalInfoModel.fromJson(Map<String, dynamic> json) {
    final adminObj = json['admin'] as Map<String, dynamic>?;
    return ReversalInfoModel(
      direction: json['direction'] as String? ?? '',
      relatedTransactionId: json['related_transaction_id']?.toString() ?? '',
      originalTransactionId: json['original_transaction_id']?.toString() ?? '',
      reversalTransactionId: json['reversal_transaction_id']?.toString() ?? '',
      reason: json['reason'] as String? ?? '',
      disputeId: json['dispute_id']?.toString(),
      reversedAt: tryParseLocalDateTime(json['reversed_at']),
      adminName: adminObj?['full_name'] as String? ?? 'Quản trị viên',
      adminEmail: adminObj?['email'] as String? ?? '',
    );
  }
}

class ReversalEligibilityModel {
  final bool eligible;
  final String? code;
  final String? reason;
  final String? fundingSource;
  final num? refundAmount;

  const ReversalEligibilityModel({
    required this.eligible,
    this.code,
    this.reason,
    this.fundingSource,
    this.refundAmount,
  });

  factory ReversalEligibilityModel.fromJson(Map<String, dynamic> json) {
    return ReversalEligibilityModel(
      eligible: json['eligible'] as bool? ?? false,
      code: json['code'] as String?,
      reason: json['reason'] as String?,
      fundingSource: json['funding_source']?.toString(),
      refundAmount: num.tryParse(json['refund_amount']?.toString() ?? ''),
    );
  }
}

class PostpaidRefundInfoModel {
  final bool isPostpaidPayment;
  final String? buyerUserId;
  final String? buyerName;
  final String? buyerPhone;
  final num originalAmount;
  final num refundedAmount;
  final num remainingRefundable;
  final int refundCount;
  final bool eligible;
  final String? code;
  final String? reason;

  const PostpaidRefundInfoModel({
    required this.isPostpaidPayment,
    this.buyerUserId,
    this.buyerName,
    this.buyerPhone,
    this.originalAmount = 0,
    this.refundedAmount = 0,
    this.remainingRefundable = 0,
    this.refundCount = 0,
    this.eligible = false,
    this.code,
    this.reason,
  });

  factory PostpaidRefundInfoModel.fromJson(Map<String, dynamic> json) {
    return PostpaidRefundInfoModel(
      isPostpaidPayment: json['is_postpaid_payment'] as bool? ?? false,
      buyerUserId: json['buyer_user_id']?.toString(),
      buyerName: json['buyer_name']?.toString(),
      buyerPhone: json['buyer_phone']?.toString(),
      originalAmount: num.tryParse(json['original_amount']?.toString() ?? '') ?? 0,
      refundedAmount: num.tryParse(json['refunded_amount']?.toString() ?? '') ?? 0,
      remainingRefundable:
          num.tryParse(json['remaining_refundable']?.toString() ?? '') ?? 0,
      refundCount: (json['refund_count'] as num?)?.toInt() ?? 0,
      eligible: json['eligible'] as bool? ?? false,
      code: json['code']?.toString(),
      reason: json['reason']?.toString(),
    );
  }
}

class PaginationModel {
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  const PaginationModel({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  factory PaginationModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const PaginationModel(page: 1, limit: 20, total: 0, totalPages: 1);
    }
    return PaginationModel(
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      total: (json['total'] as num?)?.toInt() ?? 0,
      totalPages: (json['total_pages'] as num?)?.toInt() ?? 1,
    );
  }
}

class TransactionModel {
  static const Set<String> _postpaidRepayActions = {
    'REPAY_PRINCIPAL',
    'REPAY_SERVICE_FEE',
    'REPAY_LATE_FEE',
  };

  final String id;
  final TransactionType type;
  final String rawTransactionType;
  final String? apiFundingSource;
  final String? postpaidAction;
  final String? postpaidLeg;
  final String? operationType;
  final TransactionUserModel? postpaidBuyer;
  final TransactionStatus status;
  final num amount;
  final num fee;
  final num merchantFee;
  final num? netAmount;
  final Map<String, dynamic>? feeRateSnapshot;
  final num vat;
  final String senderName;
  final String senderPhone;
  final String receiverName;
  final String receiverPhone;
  final String paymentMethod;
  final String description;
  final DateTime createdAt;
  final List<TransactionTimelineStep> timeline;

  // Rich Detail & Real Backend Fields
  final InitiatedByModel initiatedBy;
  final String? idempotencyKey;
  final bool? isBalanceConsistent;
  final TransactionUserModel? sourceUser;
  final TransactionUserModel? destinationUser;
  final BankInfoModel? bankInfo;
  final PaymentRequestInfoModel? paymentRequest;
  final AdminInterventionModel? adminIntervention;
  final IntegrityChecksModel? integrityChecks;
  final List<AnomalyModel> anomalies;
  final List<TransactionTimelineEventModel> realTimeline;
  final TransactionDisputeModel? dispute;
  final ReversalInfoModel? reversalInfo;
  final ReversalEligibilityModel? reversalEligibility;
  final PostpaidRefundInfoModel? postpaidRefund;

  const TransactionModel({
    required this.id,
    required this.type,
    this.rawTransactionType = '',
    this.apiFundingSource,
    this.postpaidAction,
    this.postpaidLeg,
    this.operationType,
    this.postpaidBuyer,
    required this.status,
    required this.amount,
    required this.fee,
    this.merchantFee = 0,
    this.netAmount,
    this.feeRateSnapshot,
    this.vat = 0,
    required this.senderName,
    required this.senderPhone,
    required this.receiverName,
    required this.receiverPhone,
    required this.paymentMethod,
    required this.description,
    required this.createdAt,
    this.timeline = const [],
    this.initiatedBy = const InitiatedByModel(role: 'USER'),
    this.idempotencyKey,
    this.isBalanceConsistent,
    this.sourceUser,
    this.destinationUser,
    this.bankInfo,
    this.paymentRequest,
    this.adminIntervention,
    this.integrityChecks,
    this.anomalies = const [],
    this.realTimeline = const [],
    this.dispute,
    this.reversalInfo,
    this.reversalEligibility,
    this.postpaidRefund,
  });

  num get totalDeduction => amount + fee + vat;
  num get totalPlatformFee => fee + merchantFee;
  bool get hasMerchantFee => merchantFee > 0;
  String? get feeRateLabel => formatFeeRateSnapshotLabel(feeRateSnapshot);

  String get effectiveRawTransactionType =>
      rawTransactionType.isNotEmpty ? rawTransactionType : type.toServerString();

  bool get isPostpaidRepay =>
      postpaidAction != null && _postpaidRepayActions.contains(postpaidAction);

  bool get isRefundTransaction =>
      rawTransactionType == 'REFUND' ||
      operationType == 'REVERSAL' ||
      postpaidAction == 'REFUND' ||
      adminIntervention?.action == 'ADMIN_OP_REVERSAL';

  String get fundingSource {
    if (apiFundingSource != null && apiFundingSource!.isNotEmpty) {
      return apiFundingSource!;
    }
    final fromEligibility = reversalEligibility?.fundingSource?.toUpperCase();
    if (fromEligibility != null && fromEligibility.isNotEmpty) {
      return fromEligibility;
    }
    final snapshotFunding =
        feeRateSnapshot?['funding_source']?.toString().toUpperCase();
    final snapshotOriginalFunding =
        feeRateSnapshot?['original_funding_source']?.toString().toUpperCase();
    final isSystemPostpaidParty =
        sourceUser?.fullName == 'SYSTEM_POSTPAID_WALLET' ||
            sourceUser?.phone == 'SYS_BNPL_1' ||
            destinationUser?.fullName == 'SYSTEM_POSTPAID_WALLET' ||
            destinationUser?.phone == 'SYS_BNPL_1';
    if (postpaidRefund?.isPostpaidPayment == true ||
        postpaidBuyer != null ||
        snapshotFunding == 'POSTPAID' ||
        snapshotOriginalFunding == 'POSTPAID' ||
        isPostpaidRepay ||
        isSystemPostpaidParty) {
      return 'POSTPAID';
    }
    if (bankInfo != null ||
        snapshotFunding == 'BANK' ||
        snapshotOriginalFunding == 'BANK') {
      return 'BANK';
    }
    return 'MAIN_WALLET';
  }

  bool get isPostpaidTransaction => fundingSource == 'POSTPAID';

  bool get isPostpaidPurchase =>
      isPostpaidTransaction &&
      !isPostpaidRepay &&
      !isRefundTransaction &&
      (postpaidAction == 'PURCHASE' ||
          postpaidRefund?.isPostpaidPayment == true ||
          postpaidBuyer != null ||
          type == TransactionType.payment);

  bool get isPostpaidDebtRestorationRefund =>
      isRefundTransaction &&
      isPostpaidTransaction &&
      (postpaidLeg == 'DEBT_RESTORATION' ||
          destinationUser?.fullName == 'SYSTEM_POSTPAID_WALLET' ||
          destinationUser?.phone == 'SYS_BNPL_1');

  String get displayTypeLabel {
    if (isRefundTransaction) return 'Hoàn tiền';
    if (isPostpaidRepay) return 'Trả nợ';
    return type.label;
  }

  String? get postpaidBuyerId {
    final fromRefund = postpaidRefund?.buyerUserId?.trim();
    if (fromRefund != null && fromRefund.isNotEmpty) return fromRefund;
    final fromBuyer = postpaidBuyer?.id.trim();
    if (fromBuyer != null && fromBuyer.isNotEmpty) return fromBuyer;
    return null;
  }

  String? get postpaidBuyerName {
    final fromRefund = postpaidRefund?.buyerName?.trim();
    if (fromRefund != null && fromRefund.isNotEmpty) return fromRefund;
    final fromBuyer = postpaidBuyer?.fullName.trim();
    if (fromBuyer != null &&
        fromBuyer.isNotEmpty &&
        fromBuyer != 'Chưa cập nhật') {
      return fromBuyer;
    }
    return null;
  }

  String? get postpaidBuyerPhone {
    final fromRefund = postpaidRefund?.buyerPhone?.trim();
    if (fromRefund != null && fromRefund.isNotEmpty) return fromRefund;
    final fromBuyer = postpaidBuyer?.phone.trim();
    if (fromBuyer != null && fromBuyer.isNotEmpty) return fromBuyer;
    return null;
  }

  num get effectiveRefundAmount {
    final fromEligibility = reversalEligibility?.refundAmount;
    if (fromEligibility != null && fromEligibility > 0) {
      return fromEligibility;
    }
    if (fundingSource == 'POSTPAID' &&
        (postpaidRefund?.remainingRefundable ?? 0) > 0) {
      return postpaidRefund!.remainingRefundable;
    }
    return amount;
  }

  /// Số tiền thực nhận ở ví đích (hoặc ngân hàng nhận khi rút tiền).
  num get effectiveNetAmount {
    if (netAmount != null) return netAmount!;
    if (type == TransactionType.payment || type == TransactionType.transfer) {
      final computed = amount - merchantFee;
      return computed < 0 ? 0 : computed;
    }
    return amount;
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final rawTypeStr = (json['transaction_type']?.toString() ?? '').trim().toUpperCase();
    final type = TransactionType.fromString(rawTypeStr);
    final rawTransactionType =
        rawTypeStr.isNotEmpty ? rawTypeStr : type.toServerString();
    final status = TransactionStatus.fromString(json['status'] as String?);
    final amount = num.tryParse(json['amount']?.toString() ?? '') ?? 0;
    final fee = num.tryParse(json['fee']?.toString() ?? '') ?? 0;
    final merchantFee = num.tryParse(json['merchant_fee']?.toString() ?? '') ?? 0;
    final rawNet = json['net_amount'] != null
        ? num.tryParse(json['net_amount'].toString())
        : null;
    final computedNet = rawNet ??
        ((type == TransactionType.payment || type == TransactionType.transfer)
            ? ((amount - merchantFee) < 0 ? 0 : (amount - merchantFee))
            : amount);
    final rawSnapshot = json['fee_rate_snapshot'];
    final feeRateSnapshot = rawSnapshot is Map
        ? Map<String, dynamic>.from(rawSnapshot)
        : null;
    final apiFundingRaw = json['funding_source']?.toString().trim().toUpperCase();
    final apiFundingSource =
        (apiFundingRaw != null && apiFundingRaw.isNotEmpty) ? apiFundingRaw : null;
    final postpaidActionRaw =
        (json['postpaid_action'] ?? feeRateSnapshot?['postpaid_action'])
            ?.toString()
            .trim()
            .toUpperCase();
    final postpaidAction =
        (postpaidActionRaw != null && postpaidActionRaw.isNotEmpty)
            ? postpaidActionRaw
            : null;
    final postpaidLegRaw =
        (json['postpaid_leg'] ?? feeRateSnapshot?['postpaid_leg'])
            ?.toString()
            .trim()
            .toUpperCase();
    final postpaidLeg =
        (postpaidLegRaw != null && postpaidLegRaw.isNotEmpty)
            ? postpaidLegRaw
            : null;
    final operationTypeRaw =
        (json['operation_type'] ?? feeRateSnapshot?['operation_type'])
            ?.toString()
            .trim()
            .toUpperCase();
    final operationType =
        (operationTypeRaw != null && operationTypeRaw.isNotEmpty)
            ? operationTypeRaw
            : null;
    final postpaidBuyerJson = json['postpaid_buyer'] as Map<String, dynamic>?;
    final postpaidBuyer = postpaidBuyerJson != null
        ? TransactionUserModel.fromJson(postpaidBuyerJson)
        : null;
    final description = json['description'] as String? ?? '';
    final createdAt = parseLocalDateTimeOrNow(json['created_at']);

    // Source & Destination resolution (supports both list & detail payloads)
    final sourceJson = (json['source_user'] ??
        json['sender'] ??
        json['payer'] ??
        json['user']) as Map<String, dynamic>?;
    final sourceUser = sourceJson != null ? TransactionUserModel.fromJson(sourceJson) : null;

    final destJson = (json['destination_user'] ??
        json['receiver'] ??
        json['merchant']) as Map<String, dynamic>?;
    final destUser = destJson != null ? TransactionUserModel.fromJson(destJson) : null;

    final bankJson = json['bank'] as Map<String, dynamic>?;
    final bankInfo = bankJson != null ? BankInfoModel.fromJson(bankJson) : null;

    final prJson = json['payment_request'] as Map<String, dynamic>?;
    final paymentRequest = prJson != null ? PaymentRequestInfoModel.fromJson(prJson) : null;

    final interventionJson = json['admin_intervention'] as Map<String, dynamic>?;
    final adminIntervention = interventionJson != null
        ? AdminInterventionModel.fromJson(interventionJson)
        : null;

    final integrityJson = json['integrity_checks'] as Map<String, dynamic>?;
    final integrityChecks =
        integrityJson != null ? IntegrityChecksModel.fromJson(integrityJson) : null;

    final anomaliesRaw = json['anomalies'] as List<dynamic>? ?? [];
    final anomalies = anomaliesRaw
        .whereType<Map<String, dynamic>>()
        .map((a) => AnomalyModel.fromJson(a))
        .toList();

    final timelineRaw = json['timeline'] as List<dynamic>? ?? [];
    final realTimeline = timelineRaw
        .whereType<Map<String, dynamic>>()
        .map((t) => TransactionTimelineEventModel.fromJson(t))
        .toList();

    final disputeJson = json['dispute'] as Map<String, dynamic>?;
    final dispute =
        disputeJson != null ? TransactionDisputeModel.fromJson(disputeJson) : null;

    final reversalInfoJson = json['reversal_info'] as Map<String, dynamic>?;
    final reversalInfo = reversalInfoJson != null
        ? ReversalInfoModel.fromJson(reversalInfoJson)
        : null;

    final reversalEligibilityJson =
        json['reversal_eligibility'] as Map<String, dynamic>?;
    final reversalEligibility = reversalEligibilityJson != null
        ? ReversalEligibilityModel.fromJson(reversalEligibilityJson)
        : null;

    final postpaidRefundJson = json['postpaid_refund'] as Map<String, dynamic>?;
    final postpaidRefund = postpaidRefundJson != null
        ? PostpaidRefundInfoModel.fromJson(postpaidRefundJson)
        : null;

    final initiatedBy = json['initiated_by'] != null
        ? InitiatedByModel.fromJson(json['initiated_by'] as Map<String, dynamic>?)
        : (adminIntervention != null
            ? InitiatedByModel(role: 'ADMIN', adminName: adminIntervention.adminName)
            : const InitiatedByModel(role: 'USER'));

    final isRepay =
        postpaidAction != null && _postpaidRepayActions.contains(postpaidAction);
    final isRefund = rawTransactionType == 'REFUND' ||
        operationType == 'REVERSAL' ||
        postpaidAction == 'REFUND' ||
        adminIntervention?.action == 'ADMIN_OP_REVERSAL';
    final snapshotFunding =
        feeRateSnapshot?['funding_source']?.toString().toUpperCase();
    final snapshotOriginalFunding =
        feeRateSnapshot?['original_funding_source']?.toString().toUpperCase();
    final isSystemPostpaidParty =
        sourceUser?.fullName == 'SYSTEM_POSTPAID_WALLET' ||
            sourceUser?.phone == 'SYS_BNPL_1' ||
            destUser?.fullName == 'SYSTEM_POSTPAID_WALLET' ||
            destUser?.phone == 'SYS_BNPL_1';
    final resolvedFundingSource = apiFundingSource ??
        (reversalEligibility?.fundingSource?.isNotEmpty == true
            ? reversalEligibility!.fundingSource!.toUpperCase()
            : null) ??
        ((postpaidRefund?.isPostpaidPayment == true ||
                postpaidBuyer != null ||
                snapshotFunding == 'POSTPAID' ||
                snapshotOriginalFunding == 'POSTPAID' ||
                isRepay ||
                isSystemPostpaidParty)
            ? 'POSTPAID'
            : (bankInfo != null ||
                    snapshotFunding == 'BANK' ||
                    snapshotOriginalFunding == 'BANK')
                ? 'BANK'
                : 'MAIN_WALLET');
    final isPostpaid = resolvedFundingSource == 'POSTPAID';

    // Compute display names and phones based on transaction type
    String senderName = '';
    String senderPhone = '';
    String receiverName = '';
    String receiverPhone = '';
    String paymentMethod = 'Ví điện tử';

    switch (type) {
      case TransactionType.topup:
        senderName = bankInfo?.bankName.isNotEmpty == true
            ? bankInfo!.bankName
            : 'Ngân hàng liên kết';
        senderPhone = bankInfo?.accountNumber ?? '';
        receiverName = sourceUser?.fullName ?? 'Ví người dùng';
        receiverPhone = sourceUser?.phone ?? '';
        paymentMethod = 'Nạp tiền từ Ngân hàng';
        break;

      case TransactionType.withdraw:
        senderName = sourceUser?.fullName ?? 'Ví người dùng';
        senderPhone = sourceUser?.phone ?? '';
        receiverName = bankInfo?.bankName.isNotEmpty == true
            ? bankInfo!.bankName
            : 'Tài khoản ngân hàng';
        receiverPhone = bankInfo?.accountNumber ?? '';
        paymentMethod = 'Rút về Ngân hàng';
        break;

      case TransactionType.payment:
        senderName = sourceUser?.fullName ?? 'Khách hàng';
        senderPhone = sourceUser?.phone ?? '';
        receiverName = destUser?.fullName ?? 'Điểm thanh toán (Merchant)';
        receiverPhone = destUser?.phone ?? '';
        paymentMethod = isPostpaid
            ? 'Thanh toán QR · Ví trả sau'
            : 'Thanh toán QR VietQR';
        break;

      case TransactionType.transfer:
        senderName = sourceUser?.fullName ?? 'Người gửi';
        senderPhone = sourceUser?.phone ?? '';
        receiverName = destUser?.fullName ?? 'Người nhận';
        receiverPhone = destUser?.phone ?? '';
        paymentMethod = 'Chuyển tiền ví - ví';
        break;
    }

    if (isRefund) {
      paymentMethod = isPostpaid
          ? 'Hoàn tiền · Ví trả sau'
          : 'Hoàn tiền thanh toán Merchant';
    } else if (isRepay) {
      paymentMethod = 'Trả nợ Ví trả sau';
    }

    return TransactionModel(
      id: json['id']?.toString() ?? '',
      type: type,
      rawTransactionType: rawTransactionType,
      apiFundingSource: apiFundingSource,
      postpaidAction: postpaidAction,
      postpaidLeg: postpaidLeg,
      operationType: operationType,
      postpaidBuyer: postpaidBuyer,
      status: status,
      amount: amount,
      fee: fee,
      merchantFee: merchantFee,
      netAmount: computedNet,
      feeRateSnapshot: feeRateSnapshot,
      vat: 0,
      senderName: senderName,
      senderPhone: senderPhone,
      receiverName: receiverName,
      receiverPhone: receiverPhone,
      paymentMethod: paymentMethod,
      description: description,
      createdAt: createdAt,
      initiatedBy: initiatedBy,
      idempotencyKey: json['idempotency_key'] as String?,
      isBalanceConsistent: json['is_balance_consistent'] as bool?,
      sourceUser: sourceUser,
      destinationUser: destUser,
      bankInfo: bankInfo,
      paymentRequest: paymentRequest,
      adminIntervention: adminIntervention,
      integrityChecks: integrityChecks,
      anomalies: anomalies,
      realTimeline: realTimeline,
      dispute: dispute,
      reversalInfo: reversalInfo,
      reversalEligibility: reversalEligibility,
      postpaidRefund: postpaidRefund,
    );
  }
}
