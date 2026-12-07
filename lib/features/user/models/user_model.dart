import '../../../core/utils/date_time_utils.dart';

enum KycStatus {
  verified('Đã xác thực'),
  pending('Chờ duyệt'),
  unverified('Chưa định danh');

  final String label;
  const KycStatus(this.label);
}

enum UserStatus {
  active('Đang hoạt động'),
  suspended('Đã khóa');

  final String label;
  const UserStatus(this.label);
}

class UserKycDetail {
  final String? cccdNumber;
  final String? dob;
  final String? gender;
  final String? address;
  final String? frontImageUrl;
  final String? backImageUrl;
  final String? faceImageUrl;
  final num? faceMatchScore;
  final String? status;
  final DateTime? verifiedAt;

  const UserKycDetail({
    this.cccdNumber,
    this.dob,
    this.gender,
    this.address,
    this.frontImageUrl,
    this.backImageUrl,
    this.faceImageUrl,
    this.faceMatchScore,
    this.status,
    this.verifiedAt,
  });

  bool get hasAnyImage =>
      (frontImageUrl != null && frontImageUrl!.trim().isNotEmpty) ||
      (backImageUrl != null && backImageUrl!.trim().isNotEmpty) ||
      (faceImageUrl != null && faceImageUrl!.trim().isNotEmpty);

  factory UserKycDetail.fromJson(Map<String, dynamic> json) {
    return UserKycDetail(
      cccdNumber: json['cccd_number']?.toString(),
      dob: json['dob']?.toString(),
      gender: json['gender']?.toString(),
      address: json['address']?.toString(),
      frontImageUrl: json['front_image_url']?.toString(),
      backImageUrl: json['back_image_url']?.toString(),
      faceImageUrl: json['face_image_url']?.toString(),
      faceMatchScore: num.tryParse(json['face_match_score']?.toString() ?? ''),
      status: json['status']?.toString(),
      verifiedAt: tryParseLocalDateTime(json['verified_at']),
    );
  }
}

class UserAuditLog {
  final DateTime timestamp;
  final String action;
  final String device;
  final String ipAddress;

  const UserAuditLog({
    required this.timestamp,
    required this.action,
    required this.device,
    required this.ipAddress,
  });

  factory UserAuditLog.fromJson(Map<String, dynamic> json) {
    return UserAuditLog(
      timestamp: parseLocalDateTimeOrNow(json['timestamp']),
      action: json['action']?.toString() ?? '',
      device: json['device']?.toString() ?? 'Thiết bị di động',
      ipAddress: json['ip_address']?.toString() ?? '127.0.0.1',
    );
  }
}

class UserStats {
  final int totalUsers;
  final int activeUsers;
  final int suspendedUsers;

  const UserStats({
    required this.totalUsers,
    required this.activeUsers,
    required this.suspendedUsers,
  });

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      totalUsers: int.tryParse(json['total_users']?.toString() ?? '') ?? 0,
      activeUsers: int.tryParse(json['active_users']?.toString() ?? '') ?? 0,
      suspendedUsers: int.tryParse(json['suspended_users']?.toString() ?? '') ?? 0,
    );
  }
}

class UserLoginBucketModel {
  final String bucketKey;
  final String label;
  final String startDate;
  final String endDate;
  final int totalLogins;
  final int uniqueUsers;

  const UserLoginBucketModel({
    required this.bucketKey,
    required this.label,
    required this.startDate,
    required this.endDate,
    required this.totalLogins,
    required this.uniqueUsers,
  });

  factory UserLoginBucketModel.fromJson(Map<String, dynamic> json) {
    return UserLoginBucketModel(
      bucketKey: json['bucket_key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      startDate: json['start_date']?.toString() ?? '',
      endDate: json['end_date']?.toString() ?? '',
      totalLogins: int.tryParse(json['total_logins']?.toString() ?? '') ?? 0,
      uniqueUsers: int.tryParse(json['unique_users']?.toString() ?? '') ?? 0,
    );
  }
}

class UserLoginStatsModel {
  final String startDate;
  final String endDate;
  final String timezone;
  final String groupBy;
  final int totalLogins;
  final int uniqueUsers;
  final List<UserLoginBucketModel> buckets;

  const UserLoginStatsModel({
    required this.startDate,
    required this.endDate,
    this.timezone = 'Asia/Ho_Chi_Minh',
    this.groupBy = 'day',
    required this.totalLogins,
    required this.uniqueUsers,
    required this.buckets,
  });

  factory UserLoginStatsModel.fromJson(
    Map<String, dynamic> json, {
    String? fallbackStartDate,
    String? fallbackEndDate,
  }) {
    final defaultRange = currentMonthRangeInVietnam();
    final period = json['period'] as Map<String, dynamic>?;
    final summary = json['summary'] as Map<String, dynamic>?;
    final rawBuckets = json['buckets'] as List<dynamic>? ?? [];
    final buckets = rawBuckets
        .whereType<Map<String, dynamic>>()
        .map(UserLoginBucketModel.fromJson)
        .toList();

    return UserLoginStatsModel(
      startDate: period?['start_date']?.toString() ??
          fallbackStartDate ??
          formatApiDate(defaultRange.start),
      endDate: period?['end_date']?.toString() ??
          fallbackEndDate ??
          formatApiDate(defaultRange.end),
      timezone: period?['timezone']?.toString() ?? 'Asia/Ho_Chi_Minh',
      groupBy: period?['group_by']?.toString() ?? 'day',
      totalLogins:
          int.tryParse(summary?['total_logins']?.toString() ?? '') ??
              buckets.fold<int>(0, (s, b) => s + b.totalLogins),
      uniqueUsers:
          int.tryParse(summary?['unique_users']?.toString() ?? '') ??
              buckets.fold<int>(0, (s, b) => s + b.uniqueUsers),
      buckets: buckets,
    );
  }
}

class UserLinkedBankModel {
  final String id;
  final String bankName;
  final String? bankCode;
  final String? logoUrl;
  final String accountNumber;
  final String? accountHolderName;
  final bool isDefault;
  final String status;

  const UserLinkedBankModel({
    required this.id,
    required this.bankName,
    this.bankCode,
    this.logoUrl,
    required this.accountNumber,
    this.accountHolderName,
    this.isDefault = false,
    this.status = 'ACTIVE',
  });

  factory UserLinkedBankModel.fromJson(Map<String, dynamic> json) {
    return UserLinkedBankModel(
      id: json['id']?.toString() ?? '',
      bankName: json['bank_name']?.toString() ?? 'Ngân hàng liên kết',
      bankCode: json['bank_code']?.toString(),
      logoUrl: json['logo_url']?.toString(),
      accountNumber: json['account_number']?.toString() ?? '',
      accountHolderName: json['account_holder_name']?.toString(),
      isDefault: json['is_default'] == true,
      status: json['status']?.toString().toUpperCase() ?? 'ACTIVE',
    );
  }
}

class UserModel {
  final String id;
  final String name;
  final String phone;
  final String email;
  final KycStatus kycStatus;
  UserStatus status;
  final num balance;
  final String bankName;
  final String bankAccount;
  final List<UserLinkedBankModel> linkedBanks;
  final num dailyLimit;
  final num dailyUsed;
  final num monthlyLimit;
  final num monthlyUsed;
  final DateTime createdAt;
  final List<UserAuditLog> auditLogs;
  String? suspensionReason;
  final UserKycDetail? kycDetail;

  UserModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.kycStatus,
    required this.status,
    required this.balance,
    required this.bankName,
    required this.bankAccount,
    this.linkedBanks = const [],
    required this.dailyLimit,
    required this.dailyUsed,
    required this.monthlyLimit,
    required this.monthlyUsed,
    required this.createdAt,
    required this.auditLogs,
    this.suspensionReason,
    this.kycDetail,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final kycRaw = (json['kyc_status'] ??
            (json['kyc'] is Map ? json['kyc']['status'] : null))
        ?.toString()
        .toUpperCase();
    final isVerified = kycRaw == 'APPROVED' || kycRaw == 'VERIFIED';
    final isPending = kycRaw == 'PENDING';
    final kyc = isVerified
        ? KycStatus.verified
        : (isPending ? KycStatus.pending : KycStatus.unverified);

    final statusRaw = json['status']?.toString().toUpperCase();
    final userStatus = (statusRaw == 'BLOCKED' || statusRaw == 'SUSPENDED')
        ? UserStatus.suspended
        : UserStatus.active;

    final linkedBanks = <UserLinkedBankModel>[];
    if (json['linked_banks'] is List) {
      for (final item in json['linked_banks'] as List) {
        if (item is Map<String, dynamic>) {
          linkedBanks.add(UserLinkedBankModel.fromJson(item));
        }
      }
    }

    String bankName = json['bank_name']?.toString() ?? '';
    String bankAccount = json['bank_account']?.toString() ?? '';
    if (linkedBanks.isNotEmpty) {
      final defaultBank =
          linkedBanks.firstWhere((b) => b.isDefault, orElse: () => linkedBanks.first);
      if (bankName.isEmpty) {
        bankName = defaultBank.bankName;
      }
      if (bankAccount.isEmpty) {
        bankAccount = defaultBank.accountNumber;
      }
    }
    if (bankName.isEmpty) bankName = 'Chưa liên kết';

    final logs = <UserAuditLog>[];
    if (json['audit_logs'] is List) {
      for (final item in json['audit_logs'] as List) {
        if (item is Map<String, dynamic>) {
          logs.add(UserAuditLog.fromJson(item));
        }
      }
    }

    UserKycDetail? kycDetail;
    if (json['kyc'] is Map<String, dynamic>) {
      kycDetail = UserKycDetail.fromJson(json['kyc'] as Map<String, dynamic>);
    }

    return UserModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['full_name']?.toString() ?? 'Chưa cập nhật',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      kycStatus: kyc,
      status: userStatus,
      balance: num.tryParse(json['balance']?.toString() ?? '') ?? 0,
      bankName: bankName,
      bankAccount: bankAccount,
      linkedBanks: linkedBanks,
      dailyLimit: num.tryParse(json['daily_limit']?.toString() ?? '') ?? 50000000,
      dailyUsed: num.tryParse(json['daily_used']?.toString() ?? '') ?? 0,
      monthlyLimit: num.tryParse(json['monthly_limit']?.toString() ?? '') ?? 200000000,
      monthlyUsed: num.tryParse(json['monthly_used']?.toString() ?? '') ?? 0,
      createdAt: parseLocalDateTimeOrNow(json['created_at']),
      auditLogs: logs,
      suspensionReason: json['suspension_reason']?.toString(),
      kycDetail: kycDetail,
    );
  }

  UserModel copyWith({
    String? name,
    String? phone,
    String? email,
    UserStatus? status,
    num? balance,
    String? bankName,
    String? bankAccount,
    List<UserLinkedBankModel>? linkedBanks,
    num? dailyLimit,
    num? dailyUsed,
    String? suspensionReason,
    UserKycDetail? kycDetail,
  }) {
    return UserModel(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      kycStatus: kycStatus,
      status: status ?? this.status,
      balance: balance ?? this.balance,
      bankName: bankName ?? this.bankName,
      bankAccount: bankAccount ?? this.bankAccount,
      linkedBanks: linkedBanks ?? this.linkedBanks,
      dailyLimit: dailyLimit ?? this.dailyLimit,
      dailyUsed: dailyUsed ?? this.dailyUsed,
      monthlyLimit: monthlyLimit,
      monthlyUsed: monthlyUsed,
      createdAt: createdAt,
      auditLogs: auditLogs,
      suspensionReason: suspensionReason ?? this.suspensionReason,
      kycDetail: kycDetail ?? this.kycDetail,
    );
  }
}
