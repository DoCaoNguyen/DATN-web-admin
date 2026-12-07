class PostpaidPoolWallet {
  final String id;
  final String fullName;
  final String phone;
  final String status;
  final int balance;

  const PostpaidPoolWallet({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.status,
    required this.balance,
  });

  factory PostpaidPoolWallet.fromJson(Map<String, dynamic> json) {
    return PostpaidPoolWallet(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? 'SYSTEM_POSTPAID_WALLET').toString(),
      phone: (json['phone'] ?? '').toString(),
      status: (json['status'] ?? 'ACTIVE').toString(),
      balance: (json['balance'] as num?)?.toInt() ?? 0,
    );
  }
}

class PostpaidOverviewModel {
  final PostpaidPoolWallet? poolWallet;
  final int totalWalletsCount;
  final int openWalletsCount;
  final int activeWalletsCount;
  final int pastDueWalletsCount;
  final int frozenWalletsCount;
  final int frozenRepeatWalletsCount;
  final int inactiveWalletsCount;
  final int totalCreditLimit;
  final int totalUsedAmount;
  final int pastDueDebtAmount;
  final int pendingUnlockRequestsCount;

  const PostpaidOverviewModel({
    required this.poolWallet,
    required this.totalWalletsCount,
    required this.openWalletsCount,
    required this.activeWalletsCount,
    required this.pastDueWalletsCount,
    required this.frozenWalletsCount,
    required this.frozenRepeatWalletsCount,
    required this.inactiveWalletsCount,
    required this.totalCreditLimit,
    required this.totalUsedAmount,
    required this.pastDueDebtAmount,
    required this.pendingUnlockRequestsCount,
  });

  factory PostpaidOverviewModel.fromJson(Map<String, dynamic> json) {
    final poolMap = json['pool_wallet'] is Map
        ? Map<String, dynamic>.from(json['pool_wallet'] as Map)
        : null;
    final kpis = json['kpis'] is Map
        ? Map<String, dynamic>.from(json['kpis'] as Map)
        : const <String, dynamic>{};

    return PostpaidOverviewModel(
      poolWallet: poolMap == null ? null : PostpaidPoolWallet.fromJson(poolMap),
      totalWalletsCount: (kpis['total_wallets_count'] as num?)?.toInt() ?? 0,
      openWalletsCount: (kpis['open_wallets_count'] as num?)?.toInt() ?? 0,
      activeWalletsCount: (kpis['active_wallets_count'] as num?)?.toInt() ?? 0,
      pastDueWalletsCount: (kpis['past_due_wallets_count'] as num?)?.toInt() ?? 0,
      frozenWalletsCount: (kpis['frozen_wallets_count'] as num?)?.toInt() ?? 0,
      frozenRepeatWalletsCount:
          (kpis['frozen_repeat_wallets_count'] as num?)?.toInt() ?? 0,
      inactiveWalletsCount: (kpis['inactive_wallets_count'] as num?)?.toInt() ?? 0,
      totalCreditLimit: (kpis['total_credit_limit'] as num?)?.toInt() ?? 0,
      totalUsedAmount: (kpis['total_used_amount'] as num?)?.toInt() ?? 0,
      pastDueDebtAmount: (kpis['past_due_debt_amount'] as num?)?.toInt() ?? 0,
      pendingUnlockRequestsCount:
          (kpis['pending_unlock_requests_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class PostpaidWalletItem {
  final String userId;
  final String? fullName;
  final String? phone;
  final String? email;
  final String? userStatus;
  final String status;
  final String? lockReason;
  final int overdueCount;
  final int daysOverdue;
  final int creditLimit;
  final int usedAmount;
  final int availableLimit;
  final int billedAmount;
  final int serviceFeeAmount;
  final int lateFeeAmount;
  final int unbilledAmount;
  final String? currentCycleMonth;
  final String? dueDate;
  final int overdueCyclePrincipal;
  final String? activatedAt;
  final String? updatedAt;

  const PostpaidWalletItem({
    required this.userId,
    this.fullName,
    this.phone,
    this.email,
    this.userStatus,
    required this.status,
    this.lockReason,
    required this.overdueCount,
    required this.daysOverdue,
    required this.creditLimit,
    required this.usedAmount,
    required this.availableLimit,
    required this.billedAmount,
    required this.serviceFeeAmount,
    required this.lateFeeAmount,
    required this.unbilledAmount,
    this.currentCycleMonth,
    this.dueDate,
    required this.overdueCyclePrincipal,
    this.activatedAt,
    this.updatedAt,
  });

  factory PostpaidWalletItem.fromJson(Map<String, dynamic> json) {
    return PostpaidWalletItem(
      userId: (json['user_id'] ?? '').toString(),
      fullName: json['full_name']?.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      userStatus: json['user_status']?.toString(),
      status: (json['status'] ?? 'INACTIVE').toString(),
      lockReason: json['lock_reason']?.toString(),
      overdueCount: (json['overdue_count'] as num?)?.toInt() ?? 0,
      daysOverdue: (json['days_overdue'] as num?)?.toInt() ?? 0,
      creditLimit: (json['credit_limit'] as num?)?.toInt() ?? 0,
      usedAmount: (json['used_amount'] as num?)?.toInt() ?? 0,
      availableLimit: (json['available_limit'] as num?)?.toInt() ?? 0,
      billedAmount: (json['billed_amount'] as num?)?.toInt() ?? 0,
      serviceFeeAmount: (json['service_fee_amount'] as num?)?.toInt() ?? 0,
      lateFeeAmount: (json['late_fee_amount'] as num?)?.toInt() ?? 0,
      unbilledAmount: (json['unbilled_amount'] as num?)?.toInt() ?? 0,
      currentCycleMonth: json['current_cycle_month']?.toString(),
      dueDate: json['due_date']?.toString(),
      overdueCyclePrincipal:
          (json['overdue_cycle_principal'] as num?)?.toInt() ?? 0,
      activatedAt: json['activated_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }
}

class PostpaidEntryItem {
  final String id;
  final String userId;
  final String? fullName;
  final String? phone;
  final String? txId;
  final String? refTxId;
  final String action;
  final int amount;
  final int deltaUsed;
  final int usedBefore;
  final int usedAfter;
  final String? cycleMonth;
  final int? lateFeeTier;
  final String? note;
  final String? createdAt;

  const PostpaidEntryItem({
    required this.id,
    required this.userId,
    this.fullName,
    this.phone,
    this.txId,
    this.refTxId,
    required this.action,
    required this.amount,
    required this.deltaUsed,
    required this.usedBefore,
    required this.usedAfter,
    this.cycleMonth,
    this.lateFeeTier,
    this.note,
    this.createdAt,
  });

  factory PostpaidEntryItem.fromJson(Map<String, dynamic> json) {
    return PostpaidEntryItem(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      fullName: json['full_name']?.toString(),
      phone: json['phone']?.toString(),
      txId: json['tx_id']?.toString(),
      refTxId: json['ref_tx_id']?.toString(),
      action: (json['action'] ?? '').toString(),
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      deltaUsed: (json['delta_used'] as num?)?.toInt() ?? 0,
      usedBefore: (json['used_before'] as num?)?.toInt() ?? 0,
      usedAfter: (json['used_after'] as num?)?.toInt() ?? 0,
      cycleMonth: json['cycle_month']?.toString(),
      lateFeeTier: (json['late_fee_tier'] as num?)?.toInt(),
      note: json['note']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class PostpaidUnlockRequestItem {
  final String id;
  final String userId;
  final String? fullName;
  final String? phone;
  final String? email;
  final String? walletStatus;
  final String? walletLockReason;
  final String status;
  final String? userNote;
  final int proofCount;
  final List<int> proofIndexes;
  final int overdueCountSnapshot;
  final int creditLimitSnapshot;
  final int? currentCreditLimit;
  final String? reviewerName;
  final String? adminNote;
  final String? reviewedAt;
  final String? createdAt;

  const PostpaidUnlockRequestItem({
    required this.id,
    required this.userId,
    this.fullName,
    this.phone,
    this.email,
    this.walletStatus,
    this.walletLockReason,
    required this.status,
    this.userNote,
    required this.proofCount,
    required this.proofIndexes,
    required this.overdueCountSnapshot,
    required this.creditLimitSnapshot,
    this.currentCreditLimit,
    this.reviewerName,
    this.adminNote,
    this.reviewedAt,
    this.createdAt,
  });

  factory PostpaidUnlockRequestItem.fromJson(Map<String, dynamic> json) {
    final rawIndexes = json['proof_indexes'] is List
        ? json['proof_indexes'] as List
        : const [];
    return PostpaidUnlockRequestItem(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      fullName: json['full_name']?.toString(),
      phone: json['phone']?.toString(),
      email: json['email']?.toString(),
      walletStatus: json['wallet_status']?.toString(),
      walletLockReason: json['wallet_lock_reason']?.toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      userNote: json['user_note']?.toString(),
      proofCount: (json['proof_count'] as num?)?.toInt() ?? 0,
      proofIndexes: rawIndexes
          .map((e) => (e as num?)?.toInt())
          .whereType<int>()
          .toList(),
      overdueCountSnapshot:
          (json['overdue_count_snapshot'] as num?)?.toInt() ?? 0,
      creditLimitSnapshot:
          (json['credit_limit_snapshot'] as num?)?.toInt() ?? 0,
      currentCreditLimit: (json['current_credit_limit'] as num?)?.toInt(),
      reviewerName: json['reviewer_name']?.toString(),
      adminNote: json['admin_note']?.toString(),
      reviewedAt: json['reviewed_at']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class PostpaidAdminAuditItem {
  final String id;
  final String action;
  final String reason;
  final String? adminName;
  final Map<String, dynamic>? oldValues;
  final Map<String, dynamic>? newValues;
  final String? createdAt;

  const PostpaidAdminAuditItem({
    required this.id,
    required this.action,
    required this.reason,
    this.adminName,
    this.oldValues,
    this.newValues,
    this.createdAt,
  });

  factory PostpaidAdminAuditItem.fromJson(Map<String, dynamic> json) {
    return PostpaidAdminAuditItem(
      id: (json['id'] ?? '').toString(),
      action: (json['action'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      adminName: json['admin_name']?.toString(),
      oldValues: json['old_values'] is Map
          ? Map<String, dynamic>.from(json['old_values'] as Map)
          : null,
      newValues: json['new_values'] is Map
          ? Map<String, dynamic>.from(json['new_values'] as Map)
          : null,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class PostpaidWalletDetailModel {
  final PostpaidWalletItem wallet;
  final List<PostpaidEntryItem> entries;
  final List<PostpaidUnlockRequestItem> unlockRequests;
  final List<PostpaidAdminAuditItem> auditHistory;

  const PostpaidWalletDetailModel({
    required this.wallet,
    required this.entries,
    required this.unlockRequests,
    required this.auditHistory,
  });

  factory PostpaidWalletDetailModel.fromJson(Map<String, dynamic> json) {
    final walletMap = json['wallet'] is Map
        ? Map<String, dynamic>.from(json['wallet'] as Map)
        : const <String, dynamic>{};
    final rawEntries = json['entries'] is List ? json['entries'] as List : const [];
    final rawRequests = json['unlock_requests'] is List
        ? json['unlock_requests'] as List
        : const [];
    final rawAudits = json['audit_history'] is List
        ? json['audit_history'] as List
        : const [];

    return PostpaidWalletDetailModel(
      wallet: PostpaidWalletItem.fromJson(walletMap),
      entries: rawEntries
          .whereType<Map>()
          .map((e) => PostpaidEntryItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      unlockRequests: rawRequests
          .whereType<Map>()
          .map(
            (e) => PostpaidUnlockRequestItem.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
      auditHistory: rawAudits
          .whereType<Map>()
          .map(
            (e) => PostpaidAdminAuditItem.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}

class PostpaidPaginatedList<T> {
  final List<T> items;
  final int limit;
  final int offset;
  final int totalItems;
  final bool hasMore;
  final int? usageCount;

  const PostpaidPaginatedList({
    required this.items,
    required this.limit,
    required this.offset,
    required this.totalItems,
    required this.hasMore,
    this.usageCount,
  });
}
