import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/user_api_service.dart';
import '../../models/user_model.dart';

/// Chế độ thao tác của hộp thoại Nạp / Rút tiền do Quản trị viên thực hiện
enum AdminBankOpMode {
  topup,
  withdraw,
}

/// Hộp thoại thực thi nghiệp vụ Nạp tiền / Rút tiền do Quản trị viên can thiệp
class AdminTopupWithdrawDialog extends StatefulWidget {
  final UserModel user;
  final AdminBankOpMode mode;
  final UserApiService? apiService;

  const AdminTopupWithdrawDialog({
    super.key,
    required this.user,
    required this.mode,
    this.apiService,
  });

  /// Mở hộp thoại ở chế độ Nạp tiền
  static Future<AdminBankOpResult?> showTopup(
    BuildContext context, {
    required UserModel user,
    UserApiService? apiService,
  }) {
    return show(
      context,
      user: user,
      mode: AdminBankOpMode.topup,
      apiService: apiService,
    );
  }

  /// Mở hộp thoại ở chế độ Rút tiền
  static Future<AdminBankOpResult?> showWithdraw(
    BuildContext context, {
    required UserModel user,
    UserApiService? apiService,
  }) {
    return show(
      context,
      user: user,
      mode: AdminBankOpMode.withdraw,
      apiService: apiService,
    );
  }

  /// Phương thức tiện ích hiển thị Dialog
  static Future<AdminBankOpResult?> show(
    BuildContext context, {
    required UserModel user,
    required AdminBankOpMode mode,
    UserApiService? apiService,
  }) {
    return showDialog<AdminBankOpResult>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0x7F0F172A),
      builder: (ctx) => AdminTopupWithdrawDialog(
        user: user,
        mode: mode,
        apiService: apiService,
      ),
    );
  }

  @override
  State<AdminTopupWithdrawDialog> createState() =>
      _AdminTopupWithdrawDialogState();
}

class _AdminTopupWithdrawDialogState extends State<AdminTopupWithdrawDialog> {
  static const String _otherReasonOption = 'Lý do nghiệp vụ khác...';
  static const List<int> _quickAmounts = [
    100000,
    200000,
    500000,
    1000000,
    2000000,
    5000000,
  ];

  late final UserApiService _apiService;
  late final TextEditingController _amountController;
  late final TextEditingController _customReasonController;
  late final TextEditingController _descController;
  late final TextEditingController _adminPasswordController;

  late final List<String> _reasonOptions;
  late final List<UserLinkedBankModel> _activeBanks;
  String? _selectedBankAccountId;
  late String _selectedReason;
  int? _selectedQuickAmount;
  bool _obscurePassword = true;

  bool _isSubmitting = false;
  bool _hasUnknownOutcome = false;
  String? _validationErrorMessage;
  String? _submitErrorMessage;
  String? _pendingIdempotencyKey;

  bool get _isTopup => widget.mode == AdminBankOpMode.topup;

  Color get _accentColor =>
      _isTopup ? const Color(0xFF059669) : const Color(0xFFD97706);

  Color get _accentBgColor => _isTopup
      ? AppColors.getSuccessBg(context)
      : AppColors.getWarningBg(context);

  Color get _accentBorderColor => _isTopup
      ? AppColors.getSuccessBorder(context)
      : AppColors.getWarningBorder(context);

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? UserApiService();
    _amountController = TextEditingController();
    _customReasonController = TextEditingController();
    _descController = TextEditingController();
    _adminPasswordController = TextEditingController();

    _reasonOptions = _isTopup
        ? const [
            'Hỗ trợ khách hàng nạp tiền theo yêu cầu',
            'Khắc phục sự cố giao dịch nạp tiền trên ứng dụng',
            'Đối soát bổ sung số dư theo phiếu yêu cầu',
            _otherReasonOption,
          ]
        : const [
            'Hỗ trợ khách hàng rút tiền theo yêu cầu',
            'Khắc phục sự cố giao dịch rút tiền trên ứng dụng',
            'Thu hồi số dư theo biên bản đối soát kỹ thuật',
            _otherReasonOption,
          ];
    _selectedReason = _reasonOptions.first;

    final rawBanks = widget.user.linkedBanks
        .where((b) => b.status == 'ACTIVE')
        .toList();

    if (rawBanks.isEmpty &&
        widget.user.bankName.isNotEmpty &&
        widget.user.bankName != 'Chưa liên kết' &&
        widget.user.bankAccount.isNotEmpty) {
      _activeBanks = [
        UserLinkedBankModel(
          id: '0196ed40-0000-7000-8000-00000000000c',
          bankName: widget.user.bankName,
          accountNumber: widget.user.bankAccount,
          isDefault: true,
          status: 'ACTIVE',
        ),
      ];
    } else {
      _activeBanks = rawBanks;
    }

    if (_activeBanks.isNotEmpty) {
      final defaultBank = _activeBanks.firstWhere(
        (b) => b.isDefault,
        orElse: () => _activeBanks.first,
      );
      _selectedBankAccountId = defaultBank.id;
    } else {
      _selectedBankAccountId = null;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _customReasonController.dispose();
    _descController.dispose();
    _adminPasswordController.dispose();
    super.dispose();
  }

  String _generateUuidV4() {
    final rng = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
        '${hex(bytes[4])}${hex(bytes[5])}-'
        '${hex(bytes[6])}${hex(bytes[7])}-'
        '${hex(bytes[8])}${hex(bytes[9])}-'
        '${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}${hex(bytes[14])}${hex(bytes[15])}';
  }

  void _invalidateIdempotencyKey() {
    _pendingIdempotencyKey = null;
    _hasUnknownOutcome = false;
    _validationErrorMessage = null;
    _submitErrorMessage = null;
  }

  String _formatCurrency(num value) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return formatter.format(value.abs());
  }

  String _formatUserId(String id) {
    final clean = id.trim().toUpperCase();
    if (clean.isEmpty) return 'USR-00000';
    if (clean.startsWith('USR-')) return clean;
    if (clean.startsWith('USR')) return 'USR-${clean.substring(3)}';
    if (clean.length > 8) {
      return 'USR-${clean.substring(0, 5)}';
    }
    return 'USR-$clean';
  }

  String _formatPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10 || digits.length == 11) {
      return '${digits.substring(0, 4)}.${digits.substring(4, 7)}.${digits.substring(7)}';
    }
    return raw.isNotEmpty ? raw : 'Chưa cập nhật';
  }

  bool get _hasLinkedBank => _activeBanks.isNotEmpty;

  String _formatMaskedAccount(String raw) {
    final clean = raw.trim();
    if (clean.contains('****')) return clean;
    if (clean.length >= 4) {
      return '**** ${clean.substring(clean.length - 4)}';
    }
    return '**** $clean';
  }

  int? get _parsedAmount {
    final raw =
        _amountController.text.replaceAll(RegExp(r'[.,\s]'), '').trim();
    if (raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  String get _effectiveReason {
    if (_selectedReason == _otherReasonOption) {
      return _customReasonController.text.trim();
    }
    return _selectedReason.trim();
  }

  String get _effectiveDescription {
    final custom = _descController.text.trim();
    if (custom.isNotEmpty) {
      return custom.length > 255 ? custom.substring(0, 255) : custom;
    }
    final op = _isTopup ? 'nạp tiền' : 'rút tiền';
    return 'Admin hỗ trợ $op';
  }

  void _handleClose() {
    if (_isSubmitting) return;
    Navigator.of(context).pop();
  }

  void _handleSelectQuickAmount(int amount) {
    setState(() {
      _selectedQuickAmount = amount;
      _amountController.text = _formatCurrency(amount);
      _invalidateIdempotencyKey();
    });
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;

    if (!_hasLinkedBank || _selectedBankAccountId == null) {
      setState(() {
        _validationErrorMessage =
            'Tài khoản người dùng chưa có tài khoản ngân hàng liên kết khả dụng.';
      });
      return;
    }

    final amount = _parsedAmount;
    if (amount == null || amount < 1000 || amount > 50000000) {
      setState(() {
        _validationErrorMessage =
            'Số tiền giao dịch phải là số nguyên từ 1.000đ đến 50.000.000đ.';
      });
      return;
    }

    if (!_isTopup && amount > widget.user.balance) {
      setState(() {
        _validationErrorMessage =
            'Số tiền rút không được vượt quá số dư ví hiện tại (${_formatCurrency(widget.user.balance)}đ).';
      });
      return;
    }

    final reason = _effectiveReason;
    if (reason.length < 5) {
      setState(() {
        _validationErrorMessage =
            'Lý do thực hiện giao dịch bắt buộc và phải có tối thiểu 5 ký tự.';
      });
      return;
    }
    if (reason.length > 500) {
      setState(() {
        _validationErrorMessage = 'Lý do thực hiện giao dịch tối đa 500 ký tự.';
      });
      return;
    }

    final adminPassword = _adminPasswordController.text;
    if (adminPassword.isEmpty) {
      setState(() {
        _validationErrorMessage =
            'Vui lòng nhập mật khẩu Quản trị viên để xác nhận thực hiện giao dịch.';
      });
      return;
    }

    _pendingIdempotencyKey ??= _generateUuidV4();
    final activeKey = _pendingIdempotencyKey!;

    setState(() {
      _isSubmitting = true;
      _validationErrorMessage = null;
      _submitErrorMessage = null;
    });

    try {
      final result = _isTopup
          ? await _apiService.executeAdminTopup(
              userId: widget.user.id,
              linkedBankAccountId: _selectedBankAccountId!,
              amount: amount,
              reason: reason,
              description: _effectiveDescription,
              adminPassword: adminPassword,
              idempotencyKey: activeKey,
            )
          : await _apiService.executeAdminWithdraw(
              userId: widget.user.id,
              linkedBankAccountId: _selectedBankAccountId!,
              amount: amount,
              reason: reason,
              description: _effectiveDescription,
              adminPassword: adminPassword,
              idempotencyKey: activeKey,
            );

      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on UserApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        if (e.statusCode == 0) {
          _hasUnknownOutcome = true;
          _submitErrorMessage =
              '${e.message} Hệ thống đang giữ nguyên mã chống trùng lặp. Bạn có thể bấm "Thử lại yêu cầu" an toàn mà không lo bị thực hiện hai lần.';
        } else if (e.statusCode == 401) {
          _pendingIdempotencyKey = null;
          _hasUnknownOutcome = false;
          _adminPasswordController.clear();
          _submitErrorMessage = e.message.trim().isNotEmpty
              ? e.message
              : 'Mật khẩu Quản trị viên không chính xác. Vui lòng thử lại.';
        } else {
          _pendingIdempotencyKey = null;
          _hasUnknownOutcome = false;
          _submitErrorMessage = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _hasUnknownOutcome = true;
        _submitErrorMessage =
            'Đã xảy ra sự cố kết nối không xác định. Bạn có thể bấm "Thử lại yêu cầu" với cùng mã Idempotency-Key.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        width: 620,
        decoration: BoxDecoration(
          color: AppColors.getSurface(context),
          borderRadius: AppDimensions.borderRadiusMd,
          border: Border.all(color: AppColors.getBorder(context)),
          boxShadow: AppDimensions.dialogShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            Divider(height: 1, color: AppColors.getBorder(context)),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: _buildFormBody(),
              ),
            ),
            Divider(height: 1, color: AppColors.getBorder(context)),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _accentBgColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _accentBorderColor),
            ),
            child: Icon(
              _isTopup
                  ? Icons.add_circle_outline_rounded
                  : Icons.remove_circle_outline_rounded,
              color: _accentColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isTopup
                      ? 'Khởi Tạo Lệnh Nạp Tiền Vào Ví'
                      : 'Khởi Tạo Lệnh Rút Tiền Về Ngân Hàng',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.getTextPrimary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isTopup
                      ? 'Thao tác nạp tiền giả lập qua tài khoản ngân hàng liên kết của người dùng'
                      : 'Thao tác rút tiền giả lập từ ví người dùng về tài khoản ngân hàng liên kết',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.getTextSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.getWarningBg(context),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.getWarningBorder(context)),
            ),
            child: Text(
              'Can thiệp Quản trị',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.getWarningText(context),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _isSubmitting ? null : _handleClose,
            icon: const Icon(Icons.close, size: 20),
            color: AppColors.getTextMuted(context),
            splashRadius: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildFormBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildWalletSummaryCard(),
        const SizedBox(height: 18),
        _buildLinkedBankField(),
        const SizedBox(height: 18),
        _buildAmountSection(),
        const SizedBox(height: 18),
        _buildReasonAndAuthRefSection(),
        if (_selectedReason == _otherReasonOption) ...[
          const SizedBox(height: 14),
          _buildCustomReasonField(),
        ],
        const SizedBox(height: 18),
        _buildDescriptionField(),
        const SizedBox(height: 18),
        _buildAdminPasswordSection(),
        if (_validationErrorMessage != null || _submitErrorMessage != null) ...[
          const SizedBox(height: 16),
          _buildErrorMessageBanner(),
        ],
      ],
    );
  }

  Widget _buildWalletSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _accentBgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _accentBorderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isTopup
                      ? 'VÍ THỤ HƯỞNG (CỘNG TIỀN)'
                      : 'VÍ NGUỒN (TRỪ TIỀN)',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: _accentColor,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: _accentColor.withValues(alpha: 0.15),
                      child: Text(
                        widget.user.name.isNotEmpty
                            ? widget.user.name[0].toUpperCase()
                            : 'U',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.user.name,
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.getTextPrimary(context),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${_formatPhone(widget.user.phone)} • ${_formatUserId(widget.user.id)}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.getTextSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Số dư hiện tại',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.getTextSecondary(context),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    _formatCurrency(widget.user.balance),
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _accentColor,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'đ',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _accentColor,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLinkedBankField() {
    if (!_hasLinkedBank) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.getWarningBg(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.getWarningBorder(context)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: 20,
              color: AppColors.getWarningText(context),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tài khoản người dùng chưa có tài khoản ngân hàng liên kết khả dụng. Vui lòng hướng dẫn người dùng liên kết ngân hàng trước khi thực hiện giao dịch.',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.getWarningText(context),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(
          label: 'Tài khoản ngân hàng liên kết',
          isRequired: true,
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _selectedBankAccountId,
          isExpanded: true,
          dropdownColor: AppColors.getSurface(context),
          items: _activeBanks.map((bank) {
            final masked = _formatMaskedAccount(bank.accountNumber);
            final label =
                '${bank.bankName} $masked${bank.isDefault ? ' (Mặc định)' : ''}';
            return DropdownMenuItem<String>(
              value: bank.id,
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.getTextPrimary(context),
                ),
              ),
            );
          }).toList(),
          onChanged: _isSubmitting
              ? null
              : (val) {
                  if (val != null) {
                    setState(() {
                      _selectedBankAccountId = val;
                      _invalidateIdempotencyKey();
                    });
                  }
                },
          decoration: _inputDecoration(
            hintText: 'Chọn ngân hàng liên kết',
            prefixIcon: const Icon(
              Icons.account_balance_outlined,
              size: 18,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAmountSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: _buildFieldLabel(
                label: _isTopup
                    ? 'Số tiền nạp vào ví (VNĐ)'
                    : 'Số tiền rút từ ví (VNĐ)',
                isRequired: true,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Hạn mức: 1.000đ - 50.000.000đ',
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.getTextSecondary(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _amountController,
          enabled: !_isSubmitting,
          keyboardType: TextInputType.number,
          style: GoogleFonts.jetBrainsMono(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.getTextPrimary(context),
          ),
          onChanged: (_) {
            if (_selectedQuickAmount != null) {
              setState(() => _selectedQuickAmount = null);
            }
            _invalidateIdempotencyKey();
          },
          decoration: _inputDecoration(
            hintText: 'Nhập số tiền giao dịch (VNĐ)...',
            prefixIcon: Icon(
              Icons.payments_outlined,
              size: 18,
              color: AppColors.getTextSecondary(context),
            ),
            suffixText: 'VNĐ',
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _quickAmounts.map((amt) {
            final isSelected = _selectedQuickAmount == amt;
            final prefix = _isTopup ? '+' : '-';
            final label = '$prefix${_formatCurrency(amt)}đ';
            return InkWell(
              onTap: _isSubmitting ? null : () => _handleSelectQuickAmount(amt),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? _accentBgColor
                      : AppColors.getBackground(context),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected ? _accentColor : AppColors.getBorder(context),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  label,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? _accentColor
                        : AppColors.getTextPrimary(context),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildReasonAndAuthRefSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(
          label: 'Lý do can thiệp nghiệp vụ',
          isRequired: true,
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _selectedReason,
          isExpanded: true,
          dropdownColor: AppColors.getSurface(context),
          items: _reasonOptions
              .map(
                (r) => DropdownMenuItem<String>(
                  value: r,
                  child: Text(
                    r,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.getTextPrimary(context),
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: _isSubmitting
              ? null
              : (val) {
                  if (val != null) {
                    setState(() {
                      _selectedReason = val;
                      _invalidateIdempotencyKey();
                    });
                  }
                },
          decoration: _inputDecoration(
            hintText: 'Chọn lý do thực hiện',
          ),
        ),
      ],
    );
  }

  Widget _buildCustomReasonField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(
          label: 'Nhập chi tiết lý do nghiệp vụ khác',
          isRequired: true,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _customReasonController,
          enabled: !_isSubmitting,
          maxLines: 2,
          onChanged: (_) => _invalidateIdempotencyKey(),
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppColors.getTextPrimary(context),
          ),
          decoration: _inputDecoration(
            hintText:
                'Nhập cụ thể lý do Quản trị viên thực hiện giao dịch này...',
          ),
        ),
      ],
    );
  }

  Widget _buildDescriptionField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel(
          label: 'Nội dung giao dịch (Hiển thị trên sao kê)',
          isRequired: false,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _descController,
          enabled: !_isSubmitting,
          onChanged: (_) => _invalidateIdempotencyKey(),
          style: GoogleFonts.inter(
            fontSize: 13.5,
            color: AppColors.getTextPrimary(context),
          ),
          decoration: _inputDecoration(
            hintText: _isTopup
                ? 'VD: Admin hỗ trợ nạp tiền qua ngân hàng liên kết'
                : 'VD: Admin hỗ trợ rút tiền về ngân hàng liên kết',
          ),
        ),
      ],
    );
  }

  Widget _buildAdminPasswordSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.getBackground(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildFieldLabel(
                  label: 'Mật khẩu xác nhận của Quản trị viên',
                  isRequired: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _adminPasswordController,
            enabled: !_isSubmitting,
            obscureText: _obscurePassword,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              color: AppColors.getTextPrimary(context),
            ),
            decoration: _inputDecoration(
              hintText: 'Nhập mật khẩu đăng nhập Admin để xác thực...',
              prefixIcon: Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: AppColors.getTextSecondary(context),
              ),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 18,
                  color: AppColors.getTextSecondary(context),
                ),
                splashRadius: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessageBanner() {
    final message = _validationErrorMessage ?? _submitErrorMessage;
    if (message == null || message.isEmpty) return const SizedBox.shrink();

    final isWarning = _hasUnknownOutcome;
    final bgColor = isWarning
        ? AppColors.getWarningBg(context)
        : AppColors.getDangerBg(context);
    final borderColor = isWarning
        ? AppColors.getWarningBorder(context)
        : AppColors.getDangerBorder(context);
    final textColor = isWarning
        ? AppColors.getWarningText(context)
        : AppColors.getDangerText(context);
    final iconData =
        isWarning ? Icons.warning_amber_rounded : Icons.error_outline_rounded;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(iconData, size: 18, color: textColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    final isConfirmDisabled = _isSubmitting || !_hasLinkedBank;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Icon(
                  Icons.shield_outlined,
                  size: 16,
                  color: AppColors.getTextSecondary(context),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Giao dịch được bảo vệ bằng mã chống trùng lặp',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.getTextSecondary(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: _isSubmitting ? null : _handleClose,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.getTextPrimary(context),
                  side: BorderSide(color: AppColors.getBorderStrong(context)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'Hủy Bỏ',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: isConfirmDisabled ? null : _handleSubmit,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        _hasUnknownOutcome
                            ? Icons.refresh_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                label: Text(
                  _hasUnknownOutcome
                      ? 'Thử Lại Yêu Cầu'
                      : (_isTopup ? 'Xác Nhận Nạp Tiền' : 'Xác Nhận Rút Tiền'),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _hasUnknownOutcome ? const Color(0xFFD97706) : _accentColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel({
    required String label,
    required bool isRequired,
  }) {
    return Text.rich(
      TextSpan(
        text: label,
        style: GoogleFonts.inter(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AppColors.getTextPrimary(context),
        ),
        children: [
          if (isRequired)
            const TextSpan(
              text: ' *',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? suffixText,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.inter(
        fontSize: 13,
        color: AppColors.getTextMuted(context),
      ),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      suffixText: suffixText,
      suffixStyle: GoogleFonts.inter(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: AppColors.getTextSecondary(context),
      ),
      filled: true,
      fillColor: AppColors.getSurface(context),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppColors.getBorder(context)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppColors.getBorder(context)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: _accentColor, width: 1.5),
      ),
    );
  }
}
