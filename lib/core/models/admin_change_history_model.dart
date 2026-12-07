import '../utils/date_time_utils.dart';

class AdminChangeHistoryItem {
  final String id;
  final String action;
  final String? roleInOperation;
  final String reason;
  final Map<String, dynamic>? oldValues;
  final Map<String, dynamic>? newValues;
  final String? adminId;
  final String adminName;
  final String adminEmail;
  final DateTime createdAt;

  const AdminChangeHistoryItem({
    required this.id,
    required this.action,
    this.roleInOperation,
    required this.reason,
    this.oldValues,
    this.newValues,
    this.adminId,
    required this.adminName,
    required this.adminEmail,
    required this.createdAt,
  });

  static Map<String, dynamic>? _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  factory AdminChangeHistoryItem.fromJson(Map<String, dynamic> json) {
    final adminRaw = _asMap(json['admin']);
    return AdminChangeHistoryItem(
      id: json['id']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      roleInOperation: json['role_in_operation']?.toString(),
      reason: json['reason']?.toString() ?? '',
      oldValues: _asMap(json['old_values']),
      newValues: _asMap(json['new_values']),
      adminId: adminRaw?['id']?.toString() ?? json['admin_id']?.toString(),
      adminName:
          adminRaw?['name']?.toString() ??
          adminRaw?['full_name']?.toString() ??
          json['admin_name']?.toString() ??
          'Quản trị viên',
      adminEmail: adminRaw?['email']?.toString() ?? '',
      createdAt: parseLocalDateTimeOrNow(json['created_at']),
    );
  }

  String get actionLabel {
    switch (action.toUpperCase()) {
      case 'USER_CREATED':
        return 'Tạo tài khoản User';
      case 'MERCHANT_CREATED':
        return 'Tạo đối tác Merchant';
      case 'USER_PROFILE_UPDATED':
        return 'Cập nhật hồ sơ';
      case 'USER_BLOCKED':
        return 'Khóa tài khoản User';
      case 'USER_UNBLOCKED':
        return 'Mở khóa User';
      case 'MERCHANT_BLOCKED':
        return 'Khóa tài khoản Merchant';
      case 'MERCHANT_UNBLOCKED':
        return 'Mở khóa Merchant';
      case 'ADMIN_OP_P2P':
        return 'Admin chuyển P2P';
      case 'ADMIN_OP_TOPUP':
        return 'Admin nạp tiền';
      case 'ADMIN_OP_WITHDRAW':
        return 'Admin rút tiền';
      case 'ADMIN_OP_REVERSAL':
        return 'Hoàn tiền thanh toán Merchant';
      case 'MERCHANT_CREDENTIALS_ISSUED':
        return 'Cấp API Key lần đầu';
      case 'MERCHANT_CREDENTIALS_ROTATED':
        return 'Cấp lại API Key';
      case 'MERCHANT_CREDENTIALS_REVOKED':
        return 'Thu hồi API Key';
      case 'MERCHANT_CREDENTIALS_REISSUED':
        return 'Cấp lại sau thu hồi';
      case 'MERCHANT_FEE_CONFIG_UPDATED':
        return 'Cập nhật biểu phí riêng Merchant';
      case 'SYSTEM_FEE_CONFIG_UPDATED':
        return 'Cập nhật biểu phí mặc định';
      case 'SYSTEM_CONFIG_UPDATED':
        return 'Cập nhật cấu hình hệ thống';
      case 'DISPUTE_OPENED':
        return 'Mở hồ sơ tra soát giao dịch';
      case 'DISPUTE_UPDATED':
        return 'Cập nhật hồ sơ tra soát';
      case 'DISPUTE_RESOLVED':
        return 'Đóng hồ sơ tra soát';
      case 'POSTPAID_WALLET_FROZEN':
        return 'Khóa thủ công Ví trả sau';
      case 'POSTPAID_WALLET_UNFROZEN':
        return 'Mở khóa thủ công Ví trả sau';
      case 'POSTPAID_LIMIT_ADJUSTED':
        return 'Điều chỉnh hạn mức Ví trả sau';
      case 'POSTPAID_UNLOCK_APPROVED':
        return 'Duyệt yêu cầu mở khóa Ví trả sau';
      case 'POSTPAID_UNLOCK_REJECTED':
        return 'Từ chối yêu cầu mở khóa Ví trả sau';
      default:
        return action.isNotEmpty ? action : 'Thao tác quản trị';
    }
  }

  String get changeSummary {
    if (oldValues != null &&
        oldValues!.containsKey('status') &&
        newValues != null &&
        newValues!.containsKey('status')) {
      return '${oldValues!['status']} -> ${newValues!['status']}';
    }
    if (newValues != null && newValues!.containsKey('amount')) {
      final roleTag = roleInOperation == 'DESTINATION' ? 'Nhận' : 'Chi';
      return '$roleTag • ${newValues!['amount']}đ';
    }
    if (newValues != null && newValues!.isNotEmpty) {
      final changedFields = newValues!.keys
          .where((k) => k != 'password_hash' && k != 'pin_hash')
          .take(3)
          .join(', ');
      if (changedFields.isNotEmpty) return 'Trường: $changedFields';
    }
    return '';
  }
}

class AdminChangeHistoryPage {
  final List<AdminChangeHistoryItem> items;
  final int totalItems;
  final int totalPages;
  final int currentPage;
  final int limit;

  const AdminChangeHistoryPage({
    required this.items,
    required this.totalItems,
    required this.totalPages,
    required this.currentPage,
    required this.limit,
  });

  factory AdminChangeHistoryPage.empty() => const AdminChangeHistoryPage(
        items: [],
        totalItems: 0,
        totalPages: 1,
        currentPage: 1,
        limit: 10,
      );

  static AdminChangeHistoryPage parsePageFromJson(
    dynamic body, {
    int fallbackPage = 1,
    int fallbackLimit = 10,
  }) {
    final data = body is Map<String, dynamic>
        ? (body['data'] as Map<String, dynamic>? ?? body)
        : const <String, dynamic>{};
    final rawItems = data['items'] as List<dynamic>? ?? const [];
    final items = rawItems
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .where((m) => (m['action']?.toString().trim().isNotEmpty ?? false))
        .map(AdminChangeHistoryItem.fromJson)
        .toList();
    final pag = data['pagination'] is Map
        ? Map<String, dynamic>.from(data['pagination'] as Map)
        : const <String, dynamic>{};
    final totalItems =
        int.tryParse(pag['total_items']?.toString() ?? '') ?? items.length;
    final parsedLimit =
        int.tryParse(pag['limit']?.toString() ?? '') ?? fallbackLimit;
    final totalPages =
        int.tryParse(pag['total_pages']?.toString() ?? '') ??
        (totalItems == 0 ? 1 : ((totalItems + parsedLimit - 1) ~/ parsedLimit));
    final currentPage =
        int.tryParse(pag['current_page']?.toString() ?? '') ?? fallbackPage;
    return AdminChangeHistoryPage(
      items: items,
      totalItems: totalItems,
      totalPages: totalPages < 1 ? 1 : totalPages,
      currentPage: currentPage < 1 ? 1 : currentPage,
      limit: parsedLimit < 1 ? fallbackLimit : parsedLimit,
    );
  }
}
