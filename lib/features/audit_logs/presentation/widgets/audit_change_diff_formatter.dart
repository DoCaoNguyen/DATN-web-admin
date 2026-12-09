import 'dart:convert';
import '../../../../core/utils/date_time_utils.dart';
import '../../../system_configs/presentation/widgets/system_config_form_helpers.dart';
import '../../models/audit_logs_models.dart';

class AuditDiffRowData {
  final String fieldKey;
  final String fieldLabel;
  final String oldValue;
  final String newValue;
  final bool changed;
  final bool isMonoValue;

  const AuditDiffRowData({
    required this.fieldKey,
    required this.fieldLabel,
    required this.oldValue,
    required this.newValue,
    required this.changed,
    this.isMonoValue = false,
  });
}

class AuditChangeDiffFormatter {
  AuditChangeDiffFormatter._();

  static const Set<String> _hiddenKeys = {
    'password_hash',
    'pin_hash',
    'secret_key',
    'totp_secret',
    'refresh_token',
    'actor',
  };

  static const Set<String> _envelopeKeys = {'key', 'actor', 'diff'};

  static const Set<String> _monoKeys = {
    'email',
    'phone',
    'tax_code',
    'call_back_url',
    'bank_account',
    'linked_bank_account_id',
    'merchant_id',
    'api_key_masked',
    'transaction_id',
    'original_transaction_id',
    'excess_transaction_id',
    'dispute_id',
    'authorization_reference',
    'destination_user_id',
  };

  static const Map<String, String> _configKeyLabels = {
    'MERCHANT_FEE_CONFIG': 'Biểu phí đối tác mặc định',
    'USER_FEE_CONFIG': 'Biểu phí người dùng mặc định',
    'POSTPAID_CONFIG': 'Cấu hình Ví trả sau',
  };

  static const Map<String, String> _statusValueLabels = {
    'ACTIVE': 'Đang hoạt động',
    'INACTIVE': 'Chưa kích hoạt',
    'BLOCKED': 'Đã khóa',
    'FROZEN': 'Đang tạm khóa',
    'PAST_DUE': 'Quá hạn',
    'PENDING': 'Chờ duyệt',
    'APPROVED': 'Đã duyệt',
    'REJECTED': 'Từ chối',
    'RESOLVED': 'Đã kết luận và đóng',
    'OPEN': 'Đang mở',
    'INVESTIGATING': 'Đang xác minh',
    'IN_PROGRESS': 'Đang xử lý',
    'CLOSED': 'Đã đóng',
    'NONE': 'Chưa mở tra soát',
    'PENDING_KEY': 'Chờ cấp khóa',
    'UNCONFIGURED': 'Chưa cấu hình',
    'REVOKED': 'Đã thu hồi',
    'SUCCESS': 'Thành công',
    'FAILED': 'Thất bại',
    'CANCELLED': 'Đã hủy',
  };

  static const Map<String, String> _disputeTypeLabels = {
    'BALANCE_MISMATCH': 'Sai lệch số dư',
    'MISSING_SNAPSHOT': 'Thiếu ảnh chụp số dư',
    'STUCK_PENDING': 'Giao dịch treo quá hạn',
    'CUSTOMER_COMPLAINT': 'Khách hàng khiếu nại',
    'OTHER': 'Khác',
  };

  static const Map<String, String> _resolutionResultLabels = {
    'VALID_TRANSACTION': 'Giao dịch hợp lệ',
    'CONFIRMED_DISCREPANCY': 'Xác nhận có sai lệch',
    'REJECTED': 'Bác bỏ khiếu nại',
  };

  static const Map<String, String> _fundingSourceLabels = {
    'POSTPAID': 'Ví trả sau',
    'MAIN_WALLET': 'Ví chính',
    'BANK': 'Ngân hàng liên kết',
  };

  static const Map<String, String> _reversalTypeLabels = {
    'FULL': 'Hoàn tiền toàn bộ',
    'PARTIAL': 'Hoàn tiền một phần',
  };

  static const Map<String, String> _transactionTypeLabels = {
    'TRANSFER': 'Chuyển tiền',
    'TOPUP': 'Nạp tiền',
    'WITHDRAW': 'Rút tiền',
    'PAYMENT': 'Thanh toán',
    'REFUND': 'Hoàn tiền',
  };

  static const Map<String, String> _executionModeLabels = {
    'SIMULATED_ADMIN_P2P': 'Quản trị viên chuyển tiền hộ',
    'SIMULATED_ADMIN_TOPUP': 'Quản trị viên nạp tiền hộ',
    'SIMULATED_ADMIN_WITHDRAW': 'Quản trị viên rút tiền hộ',
  };

  static const Map<String, String> _lockReasonLabels = {
    'ADMIN_FREEZE': 'Quản trị viên tạm khóa',
    'OVERDUE_REPEAT': 'Quá hạn lặp lại',
    'PAST_DUE': 'Quá hạn thanh toán',
  };

  static const Map<String, String> _feePlanLabels = {
    'PER_TRANSACTION': 'Theo từng giao dịch',
    'MONTHLY': 'Gói phí theo tháng',
  };

  static const Map<String, String> _roleLabels = {
    'USER': 'Người dùng',
    'MERCHANT': 'Đối tác Merchant',
    'ADMIN': 'Quản trị viên',
  };

  static const Map<String, String> _fieldLabels = {
    'status': 'Trạng thái',
    'full_name': 'Họ và tên',
    'email': 'Email',
    'phone': 'Số điện thoại',
    'role': 'Vai trò',
    'tax_code': 'Mã số thuế',
    'address': 'Địa chỉ',
    'credit_limit': 'Hạn mức tín dụng',
    'default_credit_limit': 'Hạn mức mặc định',
    'used_amount': 'Dư nợ đang dùng',
    'lock_reason': 'Lý do khóa',
    'billing_day': 'Ngày chốt sao kê',
    'due_day': 'Ngày đến hạn thanh toán',
    'due_date': 'Ngày đến hạn',
    'min_account_days': 'Tuổi tài khoản tối thiểu',
    'monthly_service_fee': 'Phí dịch vụ hàng tháng',
    'free_service_fee_tx_count': 'Giao dịch miễn phí ban đầu',
    'late_fee_bps': 'Tỷ lệ phí chậm trả',
    'min_late_fee': 'Phí chậm trả tối thiểu',
    'late_fee_tier1_bps': 'Phí chậm trả 1–4 ngày',
    'late_fee_tier2_bps': 'Phí chậm trả 5–9 ngày',
    'late_fee_tier3_bps': 'Phí chậm trả 10–13 ngày',
    'late_fee_tier4_bps': 'Phí chậm trả từ 14 ngày',
    'enabled': 'Trạng thái kích hoạt',
    'rate_bps': 'Tỷ lệ phí giao dịch',
    'min_fee': 'Phí giao dịch tối thiểu',
    'max_fee': 'Phí giao dịch tối đa',
    'free_threshold_amount': 'Ngưỡng miễn phí giao dịch',
    'transfer_fee_bps': 'Tỷ lệ phí chuyển tiền',
    'transfer_min_fee': 'Phí chuyển tiền tối thiểu',
    'transfer_max_fee': 'Phí chuyển tiền tối đa',
    'withdraw_fee_bps': 'Tỷ lệ phí rút tiền',
    'withdraw_free_quota_per_month': 'Hạn mức rút miễn phí / tháng',
    'tiers': 'Biểu phí bậc thang',
    'fee_plan': 'Gói biểu phí',
    'monthly_plan_enabled': 'Gói phí tháng',
    'monthly_plan_fee': 'Phí gói tháng',
    'monthly_grace_days': 'Số ngày ân hạn gói tháng',
    'effective_from': 'Hiệu lực từ',
    'effective_to': 'Hiệu lực đến',
    'balance_before': 'Số dư trước giao dịch',
    'balance_after': 'Số dư sau giao dịch',
    'credited_to_main_wallet': 'Hoàn về ví chính',
    'credited_to_postpaid': 'Hoàn về Ví trả sau',
    'original_funding_source': 'Nguồn tiền thanh toán gốc',
    'postpaid_status': 'Trạng thái Ví trả sau',
    'reversal_type': 'Hình thức hoàn tiền',
    'transaction_type': 'Loại giao dịch',
    'fee': 'Phí giao dịch',
    'execution_mode': 'Phương thức thực hiện',
    'linked_bank_account_id': 'Mã liên kết ngân hàng',
    'bank_name': 'Ngân hàng liên kết',
    'bank_account': 'Số tài khoản ngân hàng',
    'dispute_status': 'Trạng thái tra soát',
    'dispute_type': 'Loại tra soát',
    'dispute_id': 'Mã hồ sơ tra soát',
    'authorization_reference': 'Mã tham chiếu ủy quyền',
    'resolution_result': 'Kết quả xử lý tra soát',
    'transaction_id': 'Mã giao dịch',
    'original_transaction_id': 'Mã giao dịch gốc',
    'excess_transaction_id': 'Mã giao dịch bù trừ',
    'destination_user_id': 'Mã tài khoản người nhận',
    'amount': 'Số tiền',
    'key': 'Cấu hình áp dụng',
    'call_back_url': 'Đường dẫn nhận thông báo',
    'approval_status': 'Trạng thái phê duyệt',
    'api_status': 'Trạng thái kết nối tích hợp',
    'credentials_status': 'Trạng thái khóa tích hợp',
    'credentials_revoked': 'Thu hồi khóa tích hợp',
    'credentials_revision': 'Phiên bản khóa tích hợp',
    'merchant_id': 'Mã đối tác',
    'state': 'Trạng thái khóa tích hợp',
    'revision': 'Phiên bản khóa tích hợp',
    'api_key_masked': 'Khóa tích hợp (đã che)',
    'must_change_password': 'Yêu cầu đổi mật khẩu',
    'password_initialized': 'Trạng thái mật khẩu',
    'cancelled_payments': 'Đơn thanh toán chờ bị hủy',
    'failed_webhooks': 'Thông báo tự động bị hủy',
    'request_status': 'Trạng thái yêu cầu',
    'pending_request_ids': 'Hồ sơ mở khóa chờ duyệt',
    'overdue_count': 'Số lần quá hạn',
    'admin_note': 'Ghi chú quản trị viên',
    'note': 'Ghi chú',
  };

  static const List<String> _postpaidOrderedKeys = [
    'enabled',
    'default_credit_limit',
    'min_account_days',
    'billing_day',
    'due_day',
    'monthly_service_fee',
    'free_service_fee_tx_count',
    'late_fee_tier1_bps',
    'late_fee_tier2_bps',
    'late_fee_tier3_bps',
    'late_fee_tier4_bps',
    'late_fee_bps',
    'min_late_fee',
  ];

  static const List<String> _feeOrderedKeys = [
    'min_fee',
    'max_fee',
    'free_threshold_amount',
    'transfer_fee_bps',
    'transfer_min_fee',
    'transfer_max_fee',
    'withdraw_fee_bps',
    'withdraw_free_quota_per_month',
    'fee_plan',
    'monthly_plan_enabled',
    'monthly_plan_fee',
    'monthly_grace_days',
    'effective_from',
    'effective_to',
  ];

  static const Map<String, List<String>> _actionFieldOrder = {
    'ADMIN_OP_REVERSAL': [
      'balance_pair',
      'amount',
      'credited_to_main_wallet',
      'credited_to_postpaid',
      'original_funding_source',
      'postpaid_status',
      'reversal_type',
      'original_transaction_id',
      'transaction_id',
      'excess_transaction_id',
      'destination_user_id',
      'dispute_id',
    ],
    'ADMIN_OP_P2P': [
      'balance_pair',
      'transaction_type',
      'amount',
      'fee',
      'execution_mode',
      'transaction_id',
      'destination_user_id',
      'authorization_reference',
    ],
    'ADMIN_OP_TOPUP': [
      'balance_pair',
      'transaction_type',
      'amount',
      'fee',
      'bank_name',
      'bank_account',
      'execution_mode',
      'transaction_id',
      'authorization_reference',
    ],
    'ADMIN_OP_WITHDRAW': [
      'balance_pair',
      'transaction_type',
      'amount',
      'fee',
      'bank_name',
      'bank_account',
      'execution_mode',
      'transaction_id',
      'authorization_reference',
    ],
    'DISPUTE_OPENED': [
      'dispute_status',
      'dispute_type',
      'note',
      'transaction_id',
      'dispute_id',
      'authorization_reference',
      'resolution_result',
    ],
    'DISPUTE_UPDATED': [
      'dispute_status',
      'dispute_type',
      'note',
      'transaction_id',
      'dispute_id',
      'authorization_reference',
      'resolution_result',
    ],
    'DISPUTE_RESOLVED': [
      'dispute_status',
      'resolution_result',
      'dispute_type',
      'note',
      'transaction_id',
      'dispute_id',
      'authorization_reference',
    ],
    'MERCHANT_CREDENTIALS_ISSUED': [
      'state',
      'revision',
      'api_key_masked',
      'cancelled_payments',
      'failed_webhooks',
    ],
    'MERCHANT_CREDENTIALS_ROTATED': [
      'state',
      'revision',
      'api_key_masked',
      'cancelled_payments',
      'failed_webhooks',
    ],
    'MERCHANT_CREDENTIALS_REVOKED': [
      'state',
      'revision',
      'api_key_masked',
      'cancelled_payments',
      'failed_webhooks',
    ],
    'MERCHANT_CREDENTIALS_REISSUED': [
      'state',
      'revision',
      'api_key_masked',
      'cancelled_payments',
      'failed_webhooks',
    ],
    'POSTPAID_WALLET_FROZEN': [
      'status',
      'lock_reason',
      'overdue_count',
      'credit_limit',
      'admin_note',
    ],
    'POSTPAID_WALLET_UNFROZEN': [
      'status',
      'lock_reason',
      'request_status',
      'pending_request_ids',
      'overdue_count',
      'credit_limit',
      'admin_note',
    ],
    'POSTPAID_UNLOCK_APPROVED': [
      'request_status',
      'status',
      'lock_reason',
      'pending_request_ids',
      'credit_limit',
      'overdue_count',
      'admin_note',
    ],
    'POSTPAID_UNLOCK_REJECTED': [
      'request_status',
      'status',
      'lock_reason',
      'pending_request_ids',
      'admin_note',
    ],
    'MERCHANT_CREATED': [
      'full_name',
      'phone',
      'email',
      'tax_code',
      'address',
      'call_back_url',
      'status',
      'approval_status',
      'api_status',
      'credentials_status',
      'credentials_revoked',
      'credentials_revision',
      'must_change_password',
      'password_initialized',
    ],
    'USER_CREATED': [
      'full_name',
      'phone',
      'email',
      'role',
      'status',
      'must_change_password',
    ],
  };

  static const Set<String> _postpaidSignatureKeys = {
    'default_credit_limit',
    'billing_day',
    'due_day',
    'late_fee_tier1_bps',
    'monthly_service_fee',
  };

  static const Set<String> _feeSignatureKeys = {
    'rate_bps',
    'tiers',
    'min_fee',
    'max_fee',
    'free_threshold_amount',
    'transfer_fee_bps',
    'transfer_min_fee',
    'transfer_max_fee',
    'withdraw_fee_bps',
    'withdraw_free_quota_per_month',
  };

  static List<AuditDiffRowData> buildDiffRows(AuditChangeLogItem item) {
    if (_isFeeConfigItem(item)) {
      return _buildFeeConfigDiffRows(item);
    }
    if (_isPostpaidConfigItem(item)) {
      return _buildPostpaidConfigDiffRows(item);
    }
    return _buildGenericDiffRows(item);
  }

  static String? _resolveConfigKey(AuditChangeLogItem item) {
    final fromNew = item.newValues?['key']?.toString().trim();
    if (fromNew != null && fromNew.isNotEmpty) return fromNew.toUpperCase();
    final fromOld = item.oldValues?['key']?.toString().trim();
    if (fromOld != null && fromOld.isNotEmpty) return fromOld.toUpperCase();
    if (item.target.type.toUpperCase() == 'CONFIG') {
      final fromTarget = item.target.id.trim();
      if (fromTarget.isNotEmpty) return fromTarget.toUpperCase();
    }
    return null;
  }

  static Map<String, dynamic>? _extractConfigSnapshot(
    Map<String, dynamic>? source,
  ) {
    if (source == null) return null;
    final nested = source['config'];
    if (nested is Map) {
      return nested.map((k, v) => MapEntry(k.toString(), v));
    }
    final cleaned = <String, dynamic>{};
    for (final entry in source.entries) {
      final key = entry.key;
      if (_envelopeKeys.contains(key) ||
          _hiddenKeys.contains(key.toLowerCase())) {
        continue;
      }
      cleaned[key] = entry.value;
    }
    return cleaned.isEmpty ? null : cleaned;
  }

  static bool _hasAnyKeyInSnapshots(
    AuditChangeLogItem item,
    Set<String> signatureKeys,
  ) {
    final oldCfg = _extractConfigSnapshot(item.oldValues);
    final newCfg = _extractConfigSnapshot(item.newValues);
    for (final key in signatureKeys) {
      if ((oldCfg?.containsKey(key) ?? false) ||
          (newCfg?.containsKey(key) ?? false)) {
        return true;
      }
    }
    return false;
  }

  static bool _isFeeConfigItem(AuditChangeLogItem item) {
    final action = item.action.toUpperCase();
    if (action == 'SYSTEM_FEE_CONFIG_UPDATED' ||
        action == 'MERCHANT_FEE_CONFIG_UPDATED') {
      return true;
    }
    final key = _resolveConfigKey(item);
    if (key == 'MERCHANT_FEE_CONFIG' || key == 'USER_FEE_CONFIG') {
      return true;
    }
    return action == 'SYSTEM_CONFIG_UPDATED' &&
        _hasAnyKeyInSnapshots(item, _feeSignatureKeys);
  }

  static bool _isPostpaidConfigItem(AuditChangeLogItem item) {
    final key = _resolveConfigKey(item);
    if (key == 'POSTPAID_CONFIG') return true;
    return item.action.toUpperCase() == 'SYSTEM_CONFIG_UPDATED' &&
        _hasAnyKeyInSnapshots(item, _postpaidSignatureKeys);
  }

  static List<AuditDiffRowData> _buildFeeConfigDiffRows(
    AuditChangeLogItem item,
  ) {
    final oldCfg = _extractConfigSnapshot(item.oldValues);
    final newCfg = _extractConfigSnapshot(item.newValues);
    if (oldCfg == null && newCfg == null) return const [];

    final rows = <AuditDiffRowData>[];

    final oldHasTiersKey = oldCfg?.containsKey('tiers') ?? false;
    final newHasTiersKey = newCfg?.containsKey('tiers') ?? false;
    final oldTiers = _asTierList(oldCfg?['tiers']);
    final newTiers = _asTierList(newCfg?['tiers']);
    final oldHasTiers = oldTiers.isNotEmpty;
    final newHasTiers = newTiers.isNotEmpty;

    final oldHasRate = oldCfg?.containsKey('rate_bps') ?? false;
    final newHasRate = newCfg?.containsKey('rate_bps') ?? false;

    if (oldHasTiersKey || newHasTiersKey) {
      final oldMode = oldCfg == null
          ? '—'
          : (oldHasTiers ? 'Theo bậc thang' : 'Phí phẳng');
      final newMode = newCfg == null
          ? '—'
          : (newHasTiers ? 'Theo bậc thang' : 'Phí phẳng');
      rows.add(
        AuditDiffRowData(
          fieldKey: 'fee_mode',
          fieldLabel: 'Hình thức tính phí',
          oldValue: oldMode,
          newValue: newMode,
          changed: oldMode != newMode,
        ),
      );
    }

    final maxTierCount = oldTiers.length > newTiers.length
        ? oldTiers.length
        : newTiers.length;

    if (maxTierCount > 0) {
      for (int i = 0; i < maxTierCount; i++) {
        final oldText = i < oldTiers.length
            ? _formatFeeTier(oldTiers[i])
            : '—';
        final newText = i < newTiers.length
            ? _formatFeeTier(newTiers[i])
            : '—';
        rows.add(
          AuditDiffRowData(
            fieldKey: 'tiers.$i',
            fieldLabel: 'Biểu phí bậc ${i + 1}',
            oldValue: oldText,
            newValue: newText,
            changed: oldText != newText,
          ),
        );
      }
    }

    final oldUsesFlat = oldCfg != null && !oldHasTiers && oldHasRate;
    final newUsesFlat = newCfg != null && !newHasTiers && newHasRate;
    final oldRateMatchesTier0 =
        oldHasTiers &&
        _asNum(oldCfg?['rate_bps']) == _tierRateBps(oldTiers.first);
    final newRateMatchesTier0 =
        newHasTiers &&
        _asNum(newCfg?['rate_bps']) == _tierRateBps(newTiers.first);

    final oldRedundantRate =
        oldCfg == null || !oldHasRate || oldRateMatchesTier0;
    final newRedundantRate =
        newCfg == null || !newHasRate || newRateMatchesTier0;

    final showRateRow =
        oldUsesFlat ||
        newUsesFlat ||
        ((oldHasRate || newHasRate) &&
            !(oldRedundantRate && newRedundantRate));

    if (showRateRow) {
      final bothFlat = !oldHasTiers && !newHasTiers;
      final label = bothFlat ? 'Tỷ lệ phí giao dịch' : 'Tỷ lệ phí phẳng';
      final oldVal = oldCfg == null || !oldHasRate
          ? '—'
          : (oldHasTiers && oldRateMatchesTier0
                ? 'Theo bậc thang'
                : _formatBps(oldCfg['rate_bps']));
      final newVal = newCfg == null || !newHasRate
          ? '—'
          : (newHasTiers && newRateMatchesTier0
                ? 'Theo bậc thang'
                : _formatBps(newCfg['rate_bps']));
      rows.add(
        AuditDiffRowData(
          fieldKey: 'rate_bps',
          fieldLabel: label,
          oldValue: oldVal,
          newValue: newVal,
          changed: oldVal != newVal,
        ),
      );
    }

    final handledKeys = <String>{'tiers', 'rate_bps'};
    for (final key in _feeOrderedKeys) {
      if (!(oldCfg?.containsKey(key) ?? false) &&
          !(newCfg?.containsKey(key) ?? false)) {
        continue;
      }
      handledKeys.add(key);
      final oldVal = _formatFeeField(
        key,
        oldCfg,
        hasSnapshot: oldCfg != null,
      );
      final newVal = _formatFeeField(
        key,
        newCfg,
        hasSnapshot: newCfg != null,
      );
      rows.add(
        AuditDiffRowData(
          fieldKey: key,
          fieldLabel: _labelForKey(key, action: item.action),
          oldValue: oldVal,
          newValue: newVal,
          changed: oldVal != newVal,
          isMonoValue: _monoKeys.contains(key),
        ),
      );
    }

    final extraKeys = <String>{
      ...?oldCfg?.keys,
      ...?newCfg?.keys,
    }
        .where(
          (k) =>
              !handledKeys.contains(k) &&
              !_hiddenKeys.contains(k.toLowerCase()) &&
              !_envelopeKeys.contains(k),
        )
        .toList()
      ..sort();

    for (final key in extraKeys) {
      final oldVal = (oldCfg?.containsKey(key) ?? false)
          ? _formatGenericFieldValue(key, oldCfg![key])
          : '—';
      final newVal = (newCfg?.containsKey(key) ?? false)
          ? _formatGenericFieldValue(key, newCfg![key])
          : '—';
      rows.add(
        AuditDiffRowData(
          fieldKey: key,
          fieldLabel: _labelForKey(key, action: item.action),
          oldValue: oldVal,
          newValue: newVal,
          changed: oldVal != newVal,
          isMonoValue: _monoKeys.contains(key),
        ),
      );
    }

    return _prioritizeChanged(rows);
  }

  static List<AuditDiffRowData> _buildPostpaidConfigDiffRows(
    AuditChangeLogItem item,
  ) {
    final oldCfg = _extractConfigSnapshot(item.oldValues);
    final newCfg = _extractConfigSnapshot(item.newValues);
    if (oldCfg == null && newCfg == null) return const [];

    final rows = <AuditDiffRowData>[];
    final seen = <String>{};

    for (final key in _postpaidOrderedKeys) {
      if (!(oldCfg?.containsKey(key) ?? false) &&
          !(newCfg?.containsKey(key) ?? false)) {
        continue;
      }
      seen.add(key);
      final isLegacyBps = key == 'late_fee_bps';
      final isLegacyMin = key == 'min_late_fee';
      final label = isLegacyBps || isLegacyMin
          ? _labelForKey(key, action: item.action)
          : postpaidConfigFieldLabel(key);
      final oldVal = (oldCfg?.containsKey(key) ?? false)
          ? (isLegacyBps
                ? _formatBps(oldCfg![key])
                : isLegacyMin
                    ? _formatVndOrFallback(oldCfg![key])
                    : formatPostpaidFieldValue(key, oldCfg![key]))
          : '—';
      final newVal = (newCfg?.containsKey(key) ?? false)
          ? (isLegacyBps
                ? _formatBps(newCfg![key])
                : isLegacyMin
                    ? _formatVndOrFallback(newCfg![key])
                    : formatPostpaidFieldValue(key, newCfg![key]))
          : '—';
      rows.add(
        AuditDiffRowData(
          fieldKey: key,
          fieldLabel: label,
          oldValue: oldVal,
          newValue: newVal,
          changed: oldVal != newVal,
        ),
      );
    }

    final extraKeys = <String>{
      ...?oldCfg?.keys,
      ...?newCfg?.keys,
    }
        .where(
          (k) =>
              !seen.contains(k) &&
              !_hiddenKeys.contains(k.toLowerCase()) &&
              !_envelopeKeys.contains(k),
        )
        .toList()
      ..sort();

    for (final key in extraKeys) {
      final oldVal = (oldCfg?.containsKey(key) ?? false)
          ? _formatGenericFieldValue(key, oldCfg![key])
          : '—';
      final newVal = (newCfg?.containsKey(key) ?? false)
          ? _formatGenericFieldValue(key, newCfg![key])
          : '—';
      rows.add(
        AuditDiffRowData(
          fieldKey: key,
          fieldLabel: _labelForKey(key, action: item.action),
          oldValue: oldVal,
          newValue: newVal,
          changed: oldVal != newVal,
          isMonoValue: _monoKeys.contains(key),
        ),
      );
    }

    return _prioritizeChanged(rows);
  }

  static List<AuditDiffRowData> _buildGenericDiffRows(
    AuditChangeLogItem item,
  ) {
    final action = item.action.toUpperCase();
    final hasConfigEnvelope =
        (item.oldValues?['config'] is Map) ||
        (item.newValues?['config'] is Map);
    final oldSource = hasConfigEnvelope
        ? _extractConfigSnapshot(item.oldValues)
        : item.oldValues;
    final newSource = hasConfigEnvelope
        ? _extractConfigSnapshot(item.newValues)
        : item.newValues;

    final oldFlat = _flattenMap(oldSource);
    final newFlat = _flattenMap(newSource);

    // Ẩn các mã kỹ thuật nội bộ đã có thông tin hiển thị thân thiện bên cạnh
    final hasBankSummary =
        newFlat.containsKey('bank_name') ||
        newFlat.containsKey('bank_account') ||
        oldFlat.containsKey('bank_name') ||
        oldFlat.containsKey('bank_account');
    if (hasBankSummary) {
      oldFlat.remove('linked_bank_account_id');
      newFlat.remove('linked_bank_account_id');
    }

    if (oldFlat['merchant_id'] != null &&
        oldFlat['merchant_id']?.toString() ==
            newFlat['merchant_id']?.toString() &&
        oldFlat['merchant_id']?.toString() == item.target.id) {
      oldFlat.remove('merchant_id');
      newFlat.remove('merchant_id');
    }

    final rowsByKey = <String, AuditDiffRowData>{};

    // Gộp cặp balance_before (old) -> balance_after (new) thành 1 dòng đối chiếu số dư trực quan
    final hasBalancePair =
        oldFlat.containsKey('balance_before') &&
        newFlat.containsKey('balance_after') &&
        !newFlat.containsKey('balance_before') &&
        !oldFlat.containsKey('balance_after');

    if (hasBalancePair) {
      final oldBalance = _formatVndOrFallback(oldFlat.remove('balance_before'));
      final newBalance = _formatVndOrFallback(newFlat.remove('balance_after'));
      rowsByKey['balance_pair'] = AuditDiffRowData(
        fieldKey: 'balance_pair',
        fieldLabel: action == 'ADMIN_OP_REVERSAL'
            ? 'Số dư ví đối tác'
            : 'Số dư ví',
        oldValue: oldBalance,
        newValue: newBalance,
        changed: oldBalance != newBalance,
      );
    }

    final remainingKeys = <String>{...oldFlat.keys, ...newFlat.keys}.toList()
      ..sort();

    for (final key in remainingKeys) {
      final leafKey = key.split('.').last;
      final oldFormatted = oldFlat.containsKey(key)
          ? _formatGenericFieldValue(leafKey, oldFlat[key])
          : (leafKey == 'pending_request_ids' ? 'Không có' : '—');
      final newFormatted = newFlat.containsKey(key)
          ? _formatGenericFieldValue(leafKey, newFlat[key])
          : (leafKey == 'pending_request_ids' ? 'Không có' : '—');
      rowsByKey[key] = AuditDiffRowData(
        fieldKey: key,
        fieldLabel: _labelForKey(key, action: action),
        oldValue: oldFormatted,
        newValue: newFormatted,
        changed: oldFormatted != newFormatted,
        isMonoValue: _monoKeys.contains(leafKey),
      );
    }

    final preferredOrder = _actionFieldOrder[action];
    final orderedRows = <AuditDiffRowData>[];
    final emitted = <String>{};

    if (preferredOrder != null) {
      for (final key in preferredOrder) {
        final row = rowsByKey[key];
        if (row != null) {
          orderedRows.add(row);
          emitted.add(key);
        }
      }
    }

    for (final entry in rowsByKey.entries) {
      if (!emitted.contains(entry.key)) {
        orderedRows.add(entry.value);
      }
    }

    return _prioritizeChanged(orderedRows);
  }

  static List<AuditDiffRowData> _prioritizeChanged(
    List<AuditDiffRowData> rows,
  ) {
    final changed = <AuditDiffRowData>[];
    final unchanged = <AuditDiffRowData>[];
    for (final row in rows) {
      if (row.changed) {
        changed.add(row);
      } else {
        unchanged.add(row);
      }
    }
    return [...changed, ...unchanged];
  }

  static Map<String, dynamic> _flattenMap(
    Map<String, dynamic>? source, {
    String prefix = '',
    int depth = 0,
  }) {
    final result = <String, dynamic>{};
    if (source == null) return result;
    for (final entry in source.entries) {
      final rawKey = entry.key.toString();
      if (_hiddenKeys.contains(rawKey.toLowerCase())) continue;
      if (rawKey == 'diff' && depth == 0) continue;
      final fullKey = prefix.isEmpty ? rawKey : '$prefix.$rawKey';
      final value = entry.value;
      if (value is Map && depth < 2) {
        final nested = Map<String, dynamic>.from(value);
        if (nested.isEmpty) {
          result[fullKey] = null;
        } else {
          result.addAll(_flattenMap(nested, prefix: fullKey, depth: depth + 1));
        }
      } else {
        result[fullKey] = value;
      }
    }
    return result;
  }

  static String _labelForKey(String fullKey, {String action = ''}) {
    final parts = fullKey.split('.');
    final last = parts.last;
    final upperAction = action.toUpperCase();

    if (upperAction == 'ADMIN_OP_REVERSAL') {
      if (last == 'amount') return 'Số tiền hoàn';
      if (last == 'transaction_id') return 'Mã giao dịch hoàn tiền';
    }
    if (upperAction.startsWith('DISPUTE_') &&
        last == 'authorization_reference') {
      return 'Mã tham chiếu tra soát';
    }
    if (upperAction == 'MERCHANT_CREATED' && last == 'full_name') {
      return 'Tên đối tác / Cửa hàng';
    }

    if (_fieldLabels.containsKey(last)) {
      return _fieldLabels[last]!;
    }
    return fullKey;
  }

  static String _formatFeeField(
    String key,
    Map<String, dynamic>? cfg, {
    required bool hasSnapshot,
  }) {
    if (!hasSnapshot || cfg == null || !cfg.containsKey(key)) {
      return '—';
    }
    final value = cfg[key];
    switch (key) {
      case 'min_fee':
      case 'transfer_min_fee':
      case 'monthly_plan_fee':
        final n = _asNum(value);
        return n != null ? formatVndAmount(n) : '0 đ';
      case 'max_fee':
      case 'transfer_max_fee':
        if (value == null) return 'Không giới hạn';
        final n = _asNum(value);
        return n != null ? formatVndAmount(n) : _formatFallback(value);
      case 'free_threshold_amount':
        final n = _asNum(value) ?? 0;
        return n > 0
            ? 'Miễn phí dưới ${formatVndAmount(n)}'
            : 'Không áp dụng';
      case 'transfer_fee_bps':
      case 'withdraw_fee_bps':
      case 'rate_bps':
        return _formatBps(value);
      case 'withdraw_free_quota_per_month':
        final n = _asNum(value) ?? 0;
        return n > 0 ? '${formatVndAmount(n)}/tháng' : 'Thu phí toàn bộ';
      case 'fee_plan':
        final raw = value?.toString().trim().toUpperCase() ?? '';
        return _feePlanLabels[raw] ?? _formatFallback(value);
      case 'monthly_plan_enabled':
        if (value is bool) return value ? 'Đang bật' : 'Đang tắt';
        return _formatFallback(value);
      case 'monthly_grace_days':
        final n = _asNum(value);
        return n != null ? '${n.round()} ngày' : _formatFallback(value);
      case 'effective_from':
      case 'effective_to':
        final dt = tryParseLocalDateTime(value);
        return dt != null ? formatDateTimeFull(dt) : _formatFallback(value);
      default:
        return _formatGenericFieldValue(key, value);
    }
  }

  static String _formatGenericFieldValue(String leafKey, dynamic value) {
    if (value == null) {
      return leafKey == 'pending_request_ids' ? 'Không có' : '—';
    }
    if (value is bool) {
      switch (leafKey) {
        case 'must_change_password':
          return value ? 'Có' : 'Không';
        case 'password_initialized':
          return value ? 'Đã thiết lập' : 'Chưa thiết lập';
        case 'credentials_revoked':
          return value ? 'Đã thu hồi' : 'Chưa thu hồi';
        default:
          return value ? 'Bật' : 'Tắt';
      }
    }

    switch (leafKey) {
      case 'key':
        final upper = value.toString().trim().toUpperCase();
        return _configKeyLabels[upper] ?? value.toString().trim();
      case 'status':
      case 'postpaid_status':
      case 'state':
      case 'approval_status':
      case 'api_status':
      case 'credentials_status':
      case 'request_status':
      case 'dispute_status':
        final upper = value.toString().trim().toUpperCase();
        return _statusValueLabels[upper] ?? _formatFallback(value);
      case 'dispute_type':
        final upper = value.toString().trim().toUpperCase();
        return _disputeTypeLabels[upper] ?? _formatFallback(value);
      case 'resolution_result':
        final upper = value.toString().trim().toUpperCase();
        return _resolutionResultLabels[upper] ?? _formatFallback(value);
      case 'original_funding_source':
        final upper = value.toString().trim().toUpperCase();
        return _fundingSourceLabels[upper] ?? _formatFallback(value);
      case 'reversal_type':
        final upper = value.toString().trim().toUpperCase();
        return _reversalTypeLabels[upper] ?? _formatFallback(value);
      case 'transaction_type':
        final upper = value.toString().trim().toUpperCase();
        return _transactionTypeLabels[upper] ?? _formatFallback(value);
      case 'execution_mode':
        final upper = value.toString().trim().toUpperCase();
        return _executionModeLabels[upper] ?? _formatFallback(value);
      case 'lock_reason':
        final upper = value.toString().trim().toUpperCase();
        return _lockReasonLabels[upper] ?? _formatFallback(value);
      case 'role':
        final upper = value.toString().trim().toUpperCase();
        return _roleLabels[upper] ?? _formatFallback(value);
      case 'fee_plan':
        final upper = value.toString().trim().toUpperCase();
        return _feePlanLabels[upper] ?? _formatFallback(value);
      case 'credit_limit':
      case 'default_credit_limit':
      case 'used_amount':
      case 'amount':
      case 'fee':
      case 'balance_before':
      case 'balance_after':
      case 'credited_to_main_wallet':
      case 'credited_to_postpaid':
      case 'monthly_service_fee':
      case 'min_fee':
      case 'transfer_min_fee':
      case 'monthly_plan_fee':
      case 'min_late_fee':
        return _formatVndOrFallback(value);
      case 'max_fee':
      case 'transfer_max_fee':
        final n = _asNum(value);
        return n != null ? formatVndAmount(n) : 'Không giới hạn';
      case 'rate_bps':
      case 'transfer_fee_bps':
      case 'withdraw_fee_bps':
      case 'late_fee_bps':
      case 'late_fee_tier1_bps':
      case 'late_fee_tier2_bps':
      case 'late_fee_tier3_bps':
      case 'late_fee_tier4_bps':
        return _formatBps(value);
      case 'pending_request_ids':
        if (value is List) {
          final ids = value
              .map((e) => e?.toString().trim() ?? '')
              .where((e) => e.isNotEmpty)
              .toList();
          if (ids.isEmpty) return 'Không có';
          return '${ids.length} hồ sơ (${ids.join(', ')})';
        }
        return _formatFallback(value);
      case 'overdue_count':
        final n = _asNum(value);
        return n != null ? '${n.round()} lần' : _formatFallback(value);
      case 'cancelled_payments':
        final n = _asNum(value);
        return n != null ? '${n.round()} đơn' : _formatFallback(value);
      case 'failed_webhooks':
        final n = _asNum(value);
        return n != null ? '${n.round()} lượt' : _formatFallback(value);
      case 'revision':
      case 'credentials_revision':
        final n = _asNum(value);
        return n != null ? 'Phiên bản ${n.round()}' : _formatFallback(value);
      case 'tiers':
        final tiers = _asTierList(value);
        if (tiers.isEmpty) return 'Không áp dụng';
        return tiers
            .asMap()
            .entries
            .map((e) => 'Bậc ${e.key + 1}: ${_formatFeeTier(e.value)}')
            .join('\n');
      default:
        return _formatFallback(value);
    }
  }

  static String _formatVndOrFallback(dynamic value) {
    final n = _asNum(value);
    return n != null ? formatVndAmount(n) : _formatFallback(value);
  }

  static String _formatFallback(dynamic value) {
    if (value == null) return '—';
    if (value is bool) return value ? 'Bật' : 'Tắt';
    if (value is num) return value.toString();
    if (value is List) {
      if (value.isEmpty) return 'Không có';
      final simple = value.every((e) => e is String || e is num || e is bool);
      if (simple) {
        return value.map((e) => e.toString()).join(', ');
      }
      try {
        return jsonEncode(value);
      } catch (_) {
        return value.toString();
      }
    }
    if (value is Map) {
      if (value.isEmpty) return '—';
      try {
        return jsonEncode(value);
      } catch (_) {
        return value.toString();
      }
    }
    final text = value.toString().trim();
    return text.isEmpty ? '—' : text;
  }

  static List<Map<String, dynamic>> _asTierList(dynamic raw) {
    if (raw is! List) return const [];
    final result = <Map<String, dynamic>>[];
    for (final entry in raw) {
      if (entry is Map) {
        result.add(entry.map((k, v) => MapEntry(k.toString(), v)));
      }
    }
    return result;
  }

  static num? _tierRateBps(Map<String, dynamic> tier) {
    final bps = _asNum(tier['rate_bps']);
    if (bps != null) return bps;
    final pct = _asNum(tier['rate_percent']);
    if (pct != null) return (pct * 100).round();
    return null;
  }

  static String _formatFeeTier(Map<String, dynamic> tier) {
    final fromAmt = _asNum(tier['from_amount']) ?? 0;
    final rateBps = _tierRateBps(tier) ?? 0;
    return 'Từ ${formatVndAmount(fromAmt)}: ${formatPostpaidBpsPercent(rateBps)}';
  }

  static String _formatBps(dynamic value) {
    final n = _asNum(value);
    if (n == null) return _formatFallback(value);
    return formatPostpaidBpsPercent(n);
  }

  static num? _asNum(dynamic value) {
    if (value is num) return value;
    if (value is String) return num.tryParse(value.trim());
    return null;
  }
}
