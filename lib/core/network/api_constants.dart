class ApiConstants {
  ApiConstants._();

  /// Base URL của Backend API (mặc định localhost:5000)
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:5000/api/v2',
    //defaultValue: 'https://orectic-noctilucent-ronan.ngrok-free.dev/api/v2',
    //defaultValue: 'https://ambition-shrouded-filtrate.ngrok-free.dev/api/v2',
  );

  /// Tùy chọn ghi đè nhãn môi trường hiển thị trên màn hình đăng nhập
  static const String envLabelOverride = String.fromEnvironment(
    'ENV_LABEL',
    defaultValue: '',
  );

  /// Suy luận nhãn môi trường hiển thị từ ENV_LABEL hoặc URL kết nối
  static String resolveEnvironmentLabel([
    String? urlOverride,
    String? customEnvLabel,
  ]) {
    final override = (customEnvLabel ?? envLabelOverride).trim();
    if (override.isNotEmpty) return override;

    final rawUrl = (urlOverride ?? baseUrl).trim().toLowerCase();
    final uri = Uri.tryParse(rawUrl);
    final path = uri?.path ?? rawUrl;
    if (path.contains('/sb/') || path.endsWith('/sb')) {
      return 'Thử nghiệm';
    }

    final host = uri?.host ?? '';
    if (host == 'localhost' || host == '127.0.0.1' || host == '::1') {
      return 'Phát triển cục bộ';
    }

    return 'Sản xuất';
  }

  /// Header mặc định dùng chung cho mọi request của Web Admin.
  /// Kèm theo header `ngrok-skip-browser-warning` để tránh trang cảnh báo trung gian ERR_NGROK_6024.
  static const Map<String, String> defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'ngrok-skip-browser-warning': 'true',
  };

  /// Tạo map Header mặc định kết hợp tùy chọn với Access Token xác thực
  static Map<String, String> headersWithAuth([String? token]) {
    final headers = Map<String, String>.from(defaultHeaders);
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Endpoint đăng nhập và phiên Quản trị viên
  static const String adminLogin = '$baseUrl/admin/auth/login';
  static const String adminRefreshToken = '$baseUrl/admin/auth/refresh-token';
  static const String adminMe = '$baseUrl/admin/auth/me';
  static const String adminLogout = '$baseUrl/admin/auth/logout';

  /// Endpoint thống kê Dashboard Quản trị viên
  static const String dashboardOverview = '$baseUrl/admin/dashboard/overview';
  static const String dashboardCashflow = '$baseUrl/admin/dashboard/cashflow';
  static const String dashboardTransactionVolume =
      '$baseUrl/admin/dashboard/transaction-volume';

  /// Endpoint quản lý người dùng
  static const String adminUserStats = '$baseUrl/admin/user/stats';
  static const String userLoginStats = '$baseUrl/admin/user/login-stats';
  static const String adminUsers = '$baseUrl/admin/user';
  static String adminUserDetail(String id) => '$baseUrl/admin/user/$id';
  static String adminUserStatus(String id) => '$baseUrl/admin/user/$id/status';
  static String adminUserProfile(String id) =>
      '$baseUrl/admin/user/$id/profile';
  static String adminUserTransactions(String id) =>
      '$baseUrl/admin/user/$id/transactions';
  static String adminUserHistory(String id) =>
      '$baseUrl/admin/user/$id/history';
  static String adminUserKycImage(String id, String side) =>
      '$baseUrl/admin/user/$id/kyc/$side';
  static String adminUserP2PTransfer(String id) =>
      '$baseUrl/admin/user/$id/operations/p2p';
  static String adminUserTopup(String id) =>
      '$baseUrl/admin/user/$id/operations/topup';
  static String adminUserWithdraw(String id) =>
      '$baseUrl/admin/user/$id/operations/withdraw';

  /// Endpoint quản lý giao dịch toàn hệ thống
  static const String adminTransactions = '$baseUrl/admin/transactions';
  static const String adminTransactionsExport =
      '$baseUrl/admin/transactions/export';
  static String adminTransactionDetail(String id) =>
      '$baseUrl/admin/transactions/$id';
  static String adminTransactionDisputes(String id) =>
      '$baseUrl/admin/transactions/$id/disputes';
  static String adminTransactionDisputeEvents(String id, String disputeId) =>
      '$baseUrl/admin/transactions/$id/disputes/$disputeId/events';
  static String adminTransactionReceiptPdf(String id) =>
      '$baseUrl/admin/transactions/$id/receipt.pdf';
  static String adminTransactionReverse(String id) =>
      '$baseUrl/admin/transactions/$id/reverse';

  /// Endpoint quản lý đối tác Merchant & Cấu hình phí
  static const String adminMerchants = '$baseUrl/admin/merchants';
  static const String adminMerchantsExport = '$baseUrl/admin/merchants/export';
  static String adminMerchantDetail(String id) =>
      '$baseUrl/admin/merchants/$id';
  static String adminMerchantProfile(String id) =>
      '$baseUrl/admin/merchants/$id/profile';
  static String adminMerchantStatus(String id) =>
      '$baseUrl/admin/merchants/$id/status';
  static String adminMerchantKycImage(String id, String side) =>
      '$baseUrl/admin/merchants/$id/kyc/$side';
  static String adminMerchantFeeConfig(String id) =>
      '$baseUrl/admin/merchants/$id/fee-config';
  static String adminFeeConfigDefault([String role = 'MERCHANT']) =>
      '$baseUrl/admin/merchants/fee-config/default?role=${Uri.encodeQueryComponent(role)}';
  static String adminFeeConfigPreview([String role = 'MERCHANT']) =>
      '$baseUrl/admin/merchants/fee-config/default/preview?role=${Uri.encodeQueryComponent(role)}';
  static const String adminFeeConfigHistory =
      '$baseUrl/admin/merchants/fee-config/history';

  static const String adminSystemConfigs = '$baseUrl/admin/system-configs';
  static String adminSystemConfigItem(String key) =>
      '$baseUrl/admin/system-configs/${Uri.encodeComponent(key)}';
  static String adminSystemConfigPreview(String key) =>
      '$baseUrl/admin/system-configs/${Uri.encodeComponent(key)}/preview';
  static const String adminSystemConfigHistory =
      '$baseUrl/admin/system-configs/history';

  /// Endpoint Quản lý Ví trả sau
  static const String adminPostpaidOverview =
      '$baseUrl/admin/postpaid/overview';
  static const String adminPostpaidWallets = '$baseUrl/admin/postpaid/wallets';
  static String adminPostpaidWalletDetail(String userId) =>
      '$baseUrl/admin/postpaid/wallets/$userId';
  static String adminPostpaidWalletFreeze(String userId) =>
      '$baseUrl/admin/postpaid/wallets/$userId/freeze';
  static String adminPostpaidWalletUnfreeze(String userId) =>
      '$baseUrl/admin/postpaid/wallets/$userId/unfreeze';
  static String adminPostpaidWalletLimitAdjust(String userId) =>
      '$baseUrl/admin/postpaid/wallets/$userId/limit-adjust';
  static const String adminPostpaidEntries = '$baseUrl/admin/postpaid/entries';
  static const String adminPostpaidUnlockRequests =
      '$baseUrl/admin/postpaid/unlock-requests';
  static String adminPostpaidUnlockProof(String id, int index) =>
      '$baseUrl/admin/postpaid/unlock-requests/$id/proof/$index';
  static String adminPostpaidUnlockApprove(String id) =>
      '$baseUrl/admin/postpaid/unlock-requests/$id/approve';
  static String adminPostpaidUnlockReject(String id) =>
      '$baseUrl/admin/postpaid/unlock-requests/$id/reject';

  /// Endpoint Nhật ký quản trị (Admin Audit Logs)
  static const String adminAuditLogActors = '$baseUrl/admin/audit-logs/actors';
  static const String adminAuditLogActions =
      '$baseUrl/admin/audit-logs/actions';
  static const String adminAuditLogActionsSummary =
      '$baseUrl/admin/audit-logs/actions/summary';
  static String adminAuditLogActionDetail(String id) =>
      '$baseUrl/admin/audit-logs/actions/$id';
  static const String adminAuditLogChanges =
      '$baseUrl/admin/audit-logs/changes';
}
