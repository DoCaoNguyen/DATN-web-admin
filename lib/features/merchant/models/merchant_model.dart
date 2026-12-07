import '../../../core/utils/date_time_utils.dart';

class MerchantStats {
  final int totalMerchants;
  final int linkedMerchants;
  final int pendingMerchants;
  final int unconfiguredMerchants;
  final int suspendedMerchants;

  const MerchantStats({
    this.totalMerchants = 0,
    this.linkedMerchants = 0,
    this.pendingMerchants = 0,
    this.unconfiguredMerchants = 0,
    this.suspendedMerchants = 0,
  });

  double get linkedPercentage {
    if (totalMerchants <= 0) return 0;
    return (linkedMerchants / totalMerchants) * 100;
  }

  factory MerchantStats.fromJson(Map<String, dynamic> json) {
    return MerchantStats(
      totalMerchants:
          int.tryParse(json['total_merchants']?.toString() ?? '') ?? 0,
      linkedMerchants:
          int.tryParse(json['linked_merchants']?.toString() ?? '') ?? 0,
      pendingMerchants:
          int.tryParse(json['pending_merchants']?.toString() ?? '') ?? 0,
      unconfiguredMerchants:
          int.tryParse(json['unconfigured_merchants']?.toString() ?? '') ?? 0,
      suspendedMerchants:
          int.tryParse(json['suspended_merchants']?.toString() ?? '') ?? 0,
    );
  }
}

class MerchantListItem {
  final String id;
  final String merchantCode;
  final String storeName;
  final String ownerName;
  final String initials;
  final String? taxCode;
  final String phone;
  final String? email;
  final String? address;
  final num balance;
  final String approvalStatus;
  final String operationalStatus;
  final String apiStatus;
  final String rawUserStatus;
  final bool hasApiKey;
  final bool hasSecretKey;
  final bool hasCallbackUrl;
  final String? callBackUrl;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const MerchantListItem({
    required this.id,
    required this.merchantCode,
    required this.storeName,
    required this.ownerName,
    required this.initials,
    this.taxCode,
    required this.phone,
    this.email,
    this.address,
    this.balance = 0,
    required this.approvalStatus,
    required this.operationalStatus,
    required this.apiStatus,
    required this.rawUserStatus,
    this.hasApiKey = false,
    this.hasSecretKey = false,
    this.hasCallbackUrl = false,
    this.callBackUrl,
    required this.createdAt,
    this.updatedAt,
  });

  String get approvalLabel {
    switch (approvalStatus.toUpperCase()) {
      case 'APPROVED':
        return 'Đã xác thực eKYC';
      case 'REJECTED':
        return 'Đã từ chối';
      default:
        return 'Chờ xác thực eKYC';
    }
  }

  String get operationalLabel {
    switch (operationalStatus.toUpperCase()) {
      case 'ACTIVE':
        return 'Đang hoạt động';
      case 'SUSPENDED':
        return 'Tạm khóa';
      case 'DISABLED':
        return 'Vô hiệu hóa';
      case 'PENDING_ACTIVATION':
        return 'Chờ kích hoạt';
      default:
        return 'Chưa xác định';
    }
  }

  String get apiStatusLabel {
    switch (apiStatus.toUpperCase()) {
      case 'LINKED':
        return 'Đã liên kết (v2.0)';
      case 'PENDING_KEY':
        return 'Chờ cấp khóa';
      case 'LOCKED':
        return 'Khóa kết nối';
      default:
        return 'Chưa kết nối';
    }
  }

  String get subtitleText {
    if (taxCode != null && taxCode!.trim().isNotEmpty) {
      return 'MST: $taxCode';
    }
    if (address != null && address!.trim().isNotEmpty) {
      return address!;
    }
    return 'Đối tác thanh toán ví điện tử';
  }

  String get formattedCreatedDate => formatDateOnly(createdAt);

  factory MerchantListItem.fromJson(Map<String, dynamic> json) {
    final storeName = json['store_name']?.toString() ?? 'Merchant';
    return MerchantListItem(
      id: json['id']?.toString() ?? '',
      merchantCode: json['merchant_code']?.toString() ?? 'MER-00000',
      storeName: storeName,
      ownerName: json['owner_name']?.toString() ?? storeName,
      initials: json['initials']?.toString() ?? 'MC',
      taxCode: json['tax_code']?.toString(),
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      balance: num.tryParse(json['balance']?.toString() ?? '') ?? 0,
      approvalStatus:
          json['approval_status']?.toString().toUpperCase() ?? 'PENDING',
      operationalStatus:
          json['operational_status']?.toString().toUpperCase() ?? 'UNKNOWN',
      apiStatus:
          json['api_status']?.toString().toUpperCase() ?? 'NOT_CONNECTED',
      rawUserStatus: json['raw_user_status']?.toString() ?? 'ACTIVE',
      hasApiKey: json['has_api_key'] == true,
      hasSecretKey: json['has_secret_key'] == true,
      hasCallbackUrl: json['has_callback_url'] == true,
      callBackUrl: json['call_back_url']?.toString(),
      createdAt: parseLocalDateTimeOrNow(json['created_at']),
      updatedAt: tryParseLocalDateTime(json['updated_at']),
    );
  }
}

class MerchantPaginatedResult {
  final MerchantStats stats;
  final List<MerchantListItem> items;
  final int totalItems;
  final int totalPages;
  final int currentPage;
  final int limit;

  const MerchantPaginatedResult({
    required this.stats,
    required this.items,
    required this.totalItems,
    required this.totalPages,
    required this.currentPage,
    required this.limit,
  });
}

class MerchantLinkedBank {
  final String id;
  final String bankName;
  final String bankCode;
  final String? logoUrl;
  final String accountNumber;
  final String accountHolderName;
  final bool isDefault;
  final String status;
  final DateTime? createdAt;

  const MerchantLinkedBank({
    required this.id,
    required this.bankName,
    required this.bankCode,
    this.logoUrl,
    required this.accountNumber,
    required this.accountHolderName,
    this.isDefault = false,
    this.status = 'ACTIVE',
    this.createdAt,
  });

  factory MerchantLinkedBank.fromJson(Map<String, dynamic> json) {
    return MerchantLinkedBank(
      id: json['id']?.toString() ?? '',
      bankName: json['bank_name']?.toString() ?? '',
      bankCode: json['bank_code']?.toString() ?? '',
      logoUrl: json['logo_url']?.toString(),
      accountNumber: json['account_number']?.toString() ?? '',
      accountHolderName: json['account_holder_name']?.toString() ?? '',
      isDefault: json['is_default'] == true,
      status: json['status']?.toString() ?? 'ACTIVE',
      createdAt: tryParseLocalDateTime(json['created_at']),
    );
  }
}

class MerchantOwnerInfo {
  final String userId;
  final String userCode;
  final String fullName;
  final String phone;
  final String? email;
  final String status;
  final bool kycVerified;
  final String? dob;
  final String? gender;
  final String? address;
  final List<MerchantLinkedBank> linkedBanks;

  MerchantOwnerInfo copyWith({String? phone, String? email, String? status}) =>
      MerchantOwnerInfo(
        userId: userId,
        userCode: userCode,
        fullName: fullName,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        status: status ?? this.status,
        kycVerified: kycVerified,
        dob: dob,
        gender: gender,
        address: address,
        linkedBanks: linkedBanks,
      );

  const MerchantOwnerInfo({
    required this.userId,
    required this.userCode,
    required this.fullName,
    required this.phone,
    this.email,
    required this.status,
    this.kycVerified = false,
    this.dob,
    this.gender,
    this.address,
    this.linkedBanks = const [],
  });

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'OW';
    if (parts.length == 1) {
      final word = parts.first;
      return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory MerchantOwnerInfo.fromJson(Map<String, dynamic> json) {
    final rawBanks = json['linked_banks'] as List<dynamic>? ?? [];
    return MerchantOwnerInfo(
      userId: json['user_id']?.toString() ?? '',
      userCode: json['user_code']?.toString() ?? 'USR-00000',
      fullName: json['full_name']?.toString() ?? 'Chủ sở hữu',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      status: json['status']?.toString() ?? 'ACTIVE',
      kycVerified: json['kyc_verified'] == true,
      dob: json['dob']?.toString(),
      gender: json['gender']?.toString(),
      address: json['address']?.toString(),
      linkedBanks: rawBanks
          .whereType<Map<String, dynamic>>()
          .map(MerchantLinkedBank.fromJson)
          .toList(),
    );
  }
}

class MerchantReviewedBy {
  final String id;
  final String fullName;
  final String? email;
  final String role;

  const MerchantReviewedBy({
    required this.id,
    required this.fullName,
    this.email,
    required this.role,
  });

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'AD';
    if (parts.length == 1) {
      final word = parts.first;
      return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory MerchantReviewedBy.fromJson(Map<String, dynamic> json) {
    return MerchantReviewedBy(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? 'Quản trị viên',
      email: json['email']?.toString(),
      role: json['role']?.toString() ?? 'ADMIN',
    );
  }
}

class MerchantReviewDecision {
  final String approvalStatus;
  final String operationalStatus;
  final MerchantReviewedBy? reviewedBy;
  final DateTime? reviewedAt;
  final String? action;
  final String? reason;

  const MerchantReviewDecision({
    required this.approvalStatus,
    required this.operationalStatus,
    this.reviewedBy,
    this.reviewedAt,
    this.action,
    this.reason,
  });

  factory MerchantReviewDecision.fromJson(Map<String, dynamic> json) {
    final reviewedByRaw = json['reviewed_by'];
    return MerchantReviewDecision(
      approvalStatus:
          json['approval_status']?.toString().toUpperCase() ?? 'PENDING',
      operationalStatus:
          json['operational_status']?.toString().toUpperCase() ?? 'UNKNOWN',
      reviewedBy: reviewedByRaw is Map<String, dynamic>
          ? MerchantReviewedBy.fromJson(reviewedByRaw)
          : null,
      reviewedAt: tryParseLocalDateTime(json['reviewed_at']),
      action: json['action']?.toString(),
      reason: json['reason']?.toString(),
    );
  }
}

class MerchantIntegrationInfo {
  final String apiStatus;
  final bool hasApiKey;
  final bool hasSecretKey;
  final String? apiKey;
  final String? apiKeyMasked;
  final String? callBackUrl;
  final bool webhookConfigured;
  final int totalRequests;
  final int successRequests;
  final double? successRate;
  final DateTime? lastApiCallAt;
  final String? lastPaymentReference;
  final String? lastTransactionId;
  final int? lastWebhookStatus;

  MerchantIntegrationInfo copyWithProfile({
    required String? callBackUrl,
    required String apiStatus,
  }) => MerchantIntegrationInfo(
    apiStatus: apiStatus,
    hasApiKey: hasApiKey,
    hasSecretKey: hasSecretKey,
    apiKey: apiKey,
    apiKeyMasked: apiKeyMasked,
    callBackUrl: callBackUrl,
    webhookConfigured: callBackUrl?.trim().isNotEmpty ?? false,
    totalRequests: totalRequests,
    successRequests: successRequests,
    successRate: successRate,
    lastApiCallAt: lastApiCallAt,
    lastPaymentReference: lastPaymentReference,
    lastTransactionId: lastTransactionId,
    lastWebhookStatus: lastWebhookStatus,
  );

  const MerchantIntegrationInfo({
    required this.apiStatus,
    this.hasApiKey = false,
    this.hasSecretKey = false,
    this.apiKey,
    this.apiKeyMasked,
    this.callBackUrl,
    this.webhookConfigured = false,
    this.totalRequests = 0,
    this.successRequests = 0,
    this.successRate,
    this.lastApiCallAt,
    this.lastPaymentReference,
    this.lastTransactionId,
    this.lastWebhookStatus,
  });

  factory MerchantIntegrationInfo.fromJson(Map<String, dynamic> json) {
    return MerchantIntegrationInfo(
      apiStatus:
          json['api_status']?.toString().toUpperCase() ?? 'NOT_CONNECTED',
      hasApiKey: json['has_api_key'] == true,
      hasSecretKey: json['has_secret_key'] == true,
      apiKey: json['api_key']?.toString(),
      apiKeyMasked: json['api_key_masked']?.toString(),
      callBackUrl: json['call_back_url']?.toString(),
      webhookConfigured: json['webhook_configured'] == true,
      totalRequests:
          int.tryParse(json['total_requests']?.toString() ?? '') ?? 0,
      successRequests:
          int.tryParse(json['success_requests']?.toString() ?? '') ?? 0,
      successRate: json['success_rate'] != null
          ? double.tryParse(json['success_rate'].toString())
          : null,
      lastApiCallAt: tryParseLocalDateTime(json['last_api_call_at']),
      lastPaymentReference: json['last_payment_reference']?.toString(),
      lastTransactionId: json['last_transaction_id']?.toString(),
      lastWebhookStatus: json['last_webhook_status'] != null
          ? int.tryParse(json['last_webhook_status'].toString())
          : null,
    );
  }
}

class MerchantMetrics {
  final num currentMonthVolume;
  final num previousMonthVolume;
  final double momGrowthPercent;

  const MerchantMetrics({
    this.currentMonthVolume = 0,
    this.previousMonthVolume = 0,
    this.momGrowthPercent = 0,
  });

  factory MerchantMetrics.fromJson(Map<String, dynamic> json) {
    return MerchantMetrics(
      currentMonthVolume:
          num.tryParse(json['current_month_volume']?.toString() ?? '') ?? 0,
      previousMonthVolume:
          num.tryParse(json['previous_month_volume']?.toString() ?? '') ?? 0,
      momGrowthPercent:
          double.tryParse(json['mom_growth_percent']?.toString() ?? '') ?? 0,
    );
  }
}

class MerchantKycDocuments {
  final String? frontImageUrl;
  final String? backImageUrl;
  final String? faceImageUrl;
  final num? faceMatchScore;

  const MerchantKycDocuments({
    this.frontImageUrl,
    this.backImageUrl,
    this.faceImageUrl,
    this.faceMatchScore,
  });

  bool get hasAnyImage =>
      (frontImageUrl?.isNotEmpty ?? false) ||
      (backImageUrl?.isNotEmpty ?? false) ||
      (faceImageUrl?.isNotEmpty ?? false);

  factory MerchantKycDocuments.fromJson(Map<String, dynamic> json) {
    final rawScore = json['face_match_score'];
    return MerchantKycDocuments(
      frontImageUrl: json['front_image_url']?.toString(),
      backImageUrl: json['back_image_url']?.toString(),
      faceImageUrl: json['face_image_url']?.toString(),
      faceMatchScore: rawScore != null ? num.tryParse(rawScore.toString()) : null,
    );
  }
}

class MerchantWithdrawQuota {
  final String monthKey;
  final int quotaPerMonth;
  final int alreadyWithdrawn;
  final int remainingFreeQuota;

  const MerchantWithdrawQuota({
    this.monthKey = '',
    this.quotaPerMonth = 0,
    this.alreadyWithdrawn = 0,
    this.remainingFreeQuota = 0,
  });

  factory MerchantWithdrawQuota.fromJson(Map<String, dynamic> json) {
    return MerchantWithdrawQuota(
      monthKey: json['month_key']?.toString() ?? '',
      quotaPerMonth:
          int.tryParse(json['quota_per_month']?.toString() ?? '') ?? 0,
      alreadyWithdrawn:
          int.tryParse(json['already_withdrawn']?.toString() ?? '') ?? 0,
      remainingFreeQuota:
          int.tryParse(json['remaining_free_quota']?.toString() ?? '') ?? 0,
    );
  }
}

class MerchantFeeConfigSummary {
  final String feePlan;
  final bool monthlyPlanEnabled;
  final String monthlyStatus;
  final num overdueAmount;
  final Map<String, dynamic> effectiveConfig;
  final MerchantWithdrawQuota withdrawQuota;

  const MerchantFeeConfigSummary({
    this.feePlan = 'PER_TRANSACTION',
    this.monthlyPlanEnabled = false,
    this.monthlyStatus = 'INACTIVE',
    this.overdueAmount = 0,
    this.effectiveConfig = const {},
    this.withdrawQuota = const MerchantWithdrawQuota(),
  });

  static MerchantFeeConfigSummary? tryFromJson(Map<String, dynamic> json) {
    final hasFeeShape =
        json['effective_config'] is Map ||
        json['withdraw_quota'] is Map ||
        json['plan_setting'] is Map;
    if (!hasFeeShape) return null;

    final planRaw = json['plan_setting'] is Map
        ? Map<String, dynamic>.from(json['plan_setting'] as Map)
        : const <String, dynamic>{};
    final effectiveRaw = json['effective_config'] is Map
        ? Map<String, dynamic>.from(json['effective_config'] as Map)
        : const <String, dynamic>{};
    final quotaRaw = json['withdraw_quota'] is Map
        ? Map<String, dynamic>.from(json['withdraw_quota'] as Map)
        : const <String, dynamic>{};

    return MerchantFeeConfigSummary(
      feePlan: planRaw['fee_plan']?.toString() ?? 'PER_TRANSACTION',
      monthlyPlanEnabled: planRaw['monthly_plan_enabled'] == true,
      monthlyStatus: planRaw['monthly_status']?.toString() ?? 'INACTIVE',
      overdueAmount:
          num.tryParse(planRaw['overdue_amount']?.toString() ?? '') ?? 0,
      effectiveConfig: effectiveRaw,
      withdrawQuota: MerchantWithdrawQuota.fromJson(quotaRaw),
    );
  }
}

class MerchantDetailModel {
  final String id;
  final String merchantCode;
  final String storeName;
  final String initials;
  final String? taxCode;
  final String businessType;
  final String phone;
  final String? email;
  final String? address;
  final num balance;
  final String approvalStatus;
  final String operationalStatus;
  final String apiStatus;
  final String rawUserStatus;
  final bool totpEnabled;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final MerchantOwnerInfo owner;
  final MerchantReviewDecision reviewDecision;
  final MerchantIntegrationInfo integration;
  final MerchantMetrics metrics;
  final MerchantKycDocuments kycDocuments;

  bool get canChangeStatus =>
      rawUserStatus == 'ACTIVE' || rawUserStatus == 'BLOCKED';

  MerchantDetailModel copyWithStatus({
    required String status,
    required DateTime updatedAt,
  }) {
    if (status != 'ACTIVE' && status != 'BLOCKED') {
      throw ArgumentError.value(status, 'status');
    }
    final operation = status == 'BLOCKED' ? 'SUSPENDED' : 'ACTIVE';
    final connection = status == 'BLOCKED'
        ? 'LOCKED'
        : !integration.hasApiKey || !integration.hasSecretKey
        ? 'PENDING_KEY'
        : integration.callBackUrl?.trim().isNotEmpty == true
        ? 'LINKED'
        : 'NOT_CONNECTED';
    return MerchantDetailModel(
      id: id,
      merchantCode: merchantCode,
      storeName: storeName,
      initials: initials,
      taxCode: taxCode,
      businessType: businessType,
      phone: phone,
      email: email,
      address: address,
      balance: balance,
      approvalStatus: approvalStatus,
      operationalStatus: operation,
      apiStatus: connection,
      rawUserStatus: status,
      totpEnabled: totpEnabled,
      createdAt: createdAt,
      updatedAt: updatedAt,
      owner: owner.copyWith(status: status),
      reviewDecision: MerchantReviewDecision(
        approvalStatus: reviewDecision.approvalStatus,
        operationalStatus: operation,
        reviewedBy: reviewDecision.reviewedBy,
        reviewedAt: reviewDecision.reviewedAt,
        action: reviewDecision.action,
        reason: reviewDecision.reason,
      ),
      integration: integration.copyWithProfile(
        callBackUrl: integration.callBackUrl,
        apiStatus: connection,
      ),
      metrics: metrics,
      kycDocuments: kycDocuments,
    );
  }

  MerchantDetailModel copyWithProfile({
    required String fullName,
    required String phone,
    required String? email,
    required String? callBackUrl,
    required DateTime? updatedAt,
    required String apiStatus,
  }) => MerchantDetailModel(
    id: id,
    merchantCode: merchantCode,
    storeName: fullName,
    initials: _merchantInitials(fullName),
    taxCode: taxCode,
    businessType: businessType,
    phone: phone,
    email: email,
    address: address,
    balance: balance,
    approvalStatus: approvalStatus,
    operationalStatus: operationalStatus,
    apiStatus: apiStatus,
    rawUserStatus: rawUserStatus,
    totpEnabled: totpEnabled,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    owner: owner.copyWith(phone: phone, email: email),
    reviewDecision: reviewDecision,
    integration: integration.copyWithProfile(
      callBackUrl: callBackUrl,
      apiStatus: apiStatus,
    ),
    metrics: metrics,
    kycDocuments: kycDocuments,
  );

  static String _merchantInitials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    final parts = words.toList();
    if (parts.isEmpty) {
      return 'MC';
    }
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length > 1 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  const MerchantDetailModel({
    required this.id,
    required this.merchantCode,
    required this.storeName,
    required this.initials,
    this.taxCode,
    required this.businessType,
    required this.phone,
    this.email,
    this.address,
    this.balance = 0,
    required this.approvalStatus,
    required this.operationalStatus,
    required this.apiStatus,
    required this.rawUserStatus,
    this.totpEnabled = false,
    required this.createdAt,
    this.updatedAt,
    required this.owner,
    required this.reviewDecision,
    required this.integration,
    required this.metrics,
    this.kycDocuments = const MerchantKycDocuments(),
  });

  String get approvalBadgeText {
    switch (approvalStatus.toUpperCase()) {
      case 'APPROVED':
        return 'ĐÃ XÁC THỰC EKYC';
      case 'REJECTED':
        return 'ĐÃ TỪ CHỐI';
      default:
        return 'CHỜ XÁC THỰC EKYC';
    }
  }

  String get operationalBadgeText {
    switch (operationalStatus.toUpperCase()) {
      case 'ACTIVE':
        return 'ĐANG HOẠT ĐỘNG';
      case 'SUSPENDED':
        return 'TẠM KHÓA';
      case 'DISABLED':
        return 'VÔ HIỆU HÓA';
      case 'PENDING_ACTIVATION':
        return 'CHỜ KÍCH HOẠT';
      default:
        return 'Chưa xác định';
    }
  }

  factory MerchantDetailModel.fromJson(Map<String, dynamic> json) {
    final ownerRaw = json['owner'] as Map<String, dynamic>? ?? {};
    final reviewRaw = json['review_decision'] as Map<String, dynamic>? ?? {};
    final integrationRaw = json['integration'] as Map<String, dynamic>? ?? {};
    final metricsRaw = json['metrics'] as Map<String, dynamic>? ?? {};
    final kycRaw = json['kyc_documents'] is Map
        ? Map<String, dynamic>.from(json['kyc_documents'] as Map)
        : const <String, dynamic>{};

    return MerchantDetailModel(
      id: json['id']?.toString() ?? '',
      merchantCode: json['merchant_code']?.toString() ?? 'MER-00000',
      storeName: json['store_name']?.toString() ?? 'Merchant',
      initials: json['initials']?.toString() ?? 'MC',
      taxCode: json['tax_code']?.toString(),
      businessType:
          json['business_type']?.toString() ?? 'Doanh nghiệp / Hộ kinh doanh',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      balance: num.tryParse(json['balance']?.toString() ?? '') ?? 0,
      approvalStatus:
          json['approval_status']?.toString().toUpperCase() ?? 'PENDING',
      operationalStatus:
          json['operational_status']?.toString().toUpperCase() ?? 'UNKNOWN',
      apiStatus:
          json['api_status']?.toString().toUpperCase() ?? 'NOT_CONNECTED',
      rawUserStatus: json['raw_user_status']?.toString() ?? 'UNKNOWN',
      totpEnabled: json['totp_enabled'] == true,
      createdAt: parseLocalDateTimeOrNow(json['created_at']),
      updatedAt: tryParseLocalDateTime(json['updated_at']),
      owner: MerchantOwnerInfo.fromJson(ownerRaw),
      reviewDecision: MerchantReviewDecision.fromJson(reviewRaw),
      integration: MerchantIntegrationInfo.fromJson(integrationRaw),
      metrics: MerchantMetrics.fromJson(metricsRaw),
      kycDocuments: MerchantKycDocuments.fromJson(kycRaw),
    );
  }
}

String formatVndCurrency(num amount) {
  final intVal = amount.round();
  final isNegative = intVal < 0;
  final digits = intVal.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return '${isNegative ? '-' : ''}${buffer.toString()} ₫';
}
