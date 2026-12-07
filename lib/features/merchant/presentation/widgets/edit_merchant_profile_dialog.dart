import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/merchant_api_service.dart';
import '../../models/merchant_model.dart';

class EditMerchantProfileDialog extends StatefulWidget {
  final MerchantDetailModel merchant;
  final Future<MerchantProfileUpdateResult> Function({
    required Map<String, dynamic> profile,
    required String reason,
  })
  onSave;

  const EditMerchantProfileDialog({
    super.key,
    required this.merchant,
    required this.onSave,
  });

  static Future<MerchantProfileUpdateResult?> show(
    BuildContext context, {
    required MerchantDetailModel merchant,
    required Future<MerchantProfileUpdateResult> Function({
      required Map<String, dynamic> profile,
      required String reason,
    })
    onSave,
  }) => showDialog<MerchantProfileUpdateResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        EditMerchantProfileDialog(merchant: merchant, onSave: onSave),
  );

  @override
  State<EditMerchantProfileDialog> createState() =>
      _EditMerchantProfileDialogState();
}

class _EditMerchantProfileDialogState extends State<EditMerchantProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _callbackController;
  final _reasonController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  String get _currentCallback => widget.merchant.integration.callBackUrl ?? '';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.merchant.storeName);
    _phoneController = TextEditingController(text: widget.merchant.phone);
    _emailController = TextEditingController(text: widget.merchant.email ?? '');
    _callbackController = TextEditingController(text: _currentCallback);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _callbackController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _changedProfile() {
    final changed = <String, dynamic>{};
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();
    final callback = _callbackController.text.trim();
    if (name != widget.merchant.storeName.trim()) changed['full_name'] = name;
    if (phone != widget.merchant.phone.trim()) changed['phone'] = phone;
    if (email.toLowerCase() !=
        (widget.merchant.email ?? '').trim().toLowerCase()) {
      changed['email'] = email;
    }
    if (callback != _currentCallback.trim()) {
      changed['call_back_url'] = callback.isEmpty ? null : callback;
    }
    return changed;
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    final changed = _changedProfile();
    if (changed.isEmpty) {
      setState(() => _errorMessage = 'Bạn chưa thay đổi thông tin hồ sơ nào.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.onSave(
        profile: changed,
        reason: _reasonController.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(result);
    } on MerchantApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = error.statusCode == 409
            ? 'Email hoặc số điện thoại đã được tài khoản khác sử dụng. Hãy kiểm tra lại thông tin.'
            : error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Không thể cập nhật hồ sơ. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600, maxHeight: 760),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
            child: Row(
              children: [
                const Icon(Icons.edit_note, color: Color(0xFF0B4FB3)),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Chỉnh sửa thông tin Merchant',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: Form(
              key: _formKey,
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
                children: [
                  Text(
                    '${widget.merchant.merchantCode} · ${widget.merchant.storeName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _field(
                    label: 'Tên Merchant',
                    controller: _nameController,
                    icon: Icons.storefront_outlined,
                    requiredField: true,
                    maxLength: 50,
                    validator: (value) {
                      final name = value?.trim() ?? '';
                      if (name.runes.length < 2 || name.runes.length > 50) {
                        return 'Tên Merchant cần từ 2 đến 50 ký tự.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'Số điện thoại',
                    controller: _phoneController,
                    icon: Icons.phone_outlined,
                    requiredField: true,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) =>
                        RegExp(
                          r'^(03|05|07|08|09)\d{8}$',
                        ).hasMatch(value?.trim() ?? '')
                        ? null
                        : 'Số điện thoại phải gồm 10 số và bắt đầu bằng 03, 05, 07, 08 hoặc 09.',
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'Email liên hệ',
                    controller: _emailController,
                    icon: Icons.email_outlined,
                    requiredField: widget.merchant.email != null,
                    keyboardType: TextInputType.emailAddress,
                    maxLength: 100,
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      if (email.isEmpty && widget.merchant.email == null) {
                        return null;
                      }
                      if (email.length > 100 ||
                          !RegExp(
                            r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                          ).hasMatch(email)) {
                        return 'Địa chỉ email không đúng định dạng.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'Callback URL',
                    controller: _callbackController,
                    icon: Icons.link_outlined,
                    maxLength: 500,
                    keyboardType: TextInputType.url,
                    validator: (value) {
                      final callback = value?.trim() ?? '';
                      if (callback.isEmpty) return null;
                      final uri = Uri.tryParse(callback);
                      if (callback.length > 500 ||
                          uri == null ||
                          !uri.hasAuthority ||
                          !{
                            'http',
                            'https',
                          }.contains(uri.scheme.toLowerCase()) ||
                          uri.userInfo.isNotEmpty) {
                        return 'Callback URL không hợp lệ hoặc dài quá 500 ký tự.';
                      }
                      return null;
                    },
                    suffix: IconButton(
                      tooltip: 'Xóa Callback URL',
                      onPressed: _isSubmitting
                          ? null
                          : _callbackController.clear,
                      icon: const Icon(Icons.clear),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'Lý do chỉnh sửa',
                    controller: _reasonController,
                    icon: Icons.notes_outlined,
                    requiredField: true,
                    maxLength: 500,
                    maxLines: 3,
                    validator: (value) {
                      final reason = value?.trim() ?? '';
                      if (reason.runes.length < 5 ||
                          reason.runes.length > 500) {
                        return 'Lý do cần từ 5 đến 500 ký tự.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  if (_errorMessage != null) _errorBox(_errorMessage!),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pop(context),
                  child: const Text('Hủy'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _isSubmitting ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined, size: 17),
                  label: Text(_isSubmitting ? 'Đang lưu...' : 'Lưu thay đổi'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _field({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool requiredField = false,
    int? maxLength,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    Widget? suffix,
  }) => TextFormField(
    controller: controller,
    enabled: !_isSubmitting,
    maxLength: maxLength,
    maxLines: maxLines,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    validator: validator,
    decoration: InputDecoration(
      labelText: requiredField ? '$label *' : label,
      prefixIcon: Icon(icon, size: 19),
      suffixIcon: suffix,
      border: const OutlineInputBorder(),
      isDense: true,
      counterText: '',
    ),
  );

  Widget _errorBox(String message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFFEF4444).withValues(alpha: 0.16)
            : const Color(0xFFFFF1F0),
        border: Border.all(
          color: isDark
              ? const Color(0xFFEF4444).withValues(alpha: 0.35)
              : const Color(0xFFFECACA),
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline,
            size: 18,
            color: isDark ? const Color(0xFFF87171) : const Color(0xFFB42318),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? const Color(0xFFF87171) : const Color(0xFFB42318),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
