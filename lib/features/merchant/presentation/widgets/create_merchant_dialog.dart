import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/merchant_api_service.dart';

class CreateMerchantDialog extends StatefulWidget {
  final Future<MerchantCreateResult> Function({
    required String fullName,
    required String taxCode,
    required String phone,
    required String email,
    String? callBackUrl,
    String? address,
    required String reason,
  })
  onCreate;

  const CreateMerchantDialog({super.key, required this.onCreate});

  static Future<MerchantCreateResult?> show(
    BuildContext context, {
    required Future<MerchantCreateResult> Function({
      required String fullName,
      required String taxCode,
      required String phone,
      required String email,
      String? callBackUrl,
      String? address,
      required String reason,
    })
    onCreate,
  }) => showDialog<MerchantCreateResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => CreateMerchantDialog(onCreate: onCreate),
  );

  @override
  State<CreateMerchantDialog> createState() => _CreateMerchantDialogState();
}

class _CreateMerchantDialogState extends State<CreateMerchantDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _taxCodeController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _callbackController = TextEditingController();
  final _addressController = TextEditingController();
  final _reasonController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _taxCodeController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _callbackController.dispose();
    _addressController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final callback = _callbackController.text.trim();
      final address = _addressController.text.trim();
      final result = await widget.onCreate(
        fullName: _nameController.text.trim(),
        taxCode: _taxCodeController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        callBackUrl: callback.isEmpty ? null : callback,
        address: address.isEmpty ? null : address,
        reason: _reasonController.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(result);
    } on MerchantApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Không thể tạo đối tác Merchant. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620, maxHeight: 820),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
            child: Row(
              children: [
                const Icon(
                  Icons.add_business_outlined,
                  color: Color(0xFF0B4FB3),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Thêm mới đối tác Merchant',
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
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF0052CC).withValues(alpha: 0.16)
                          : const Color(0xFFF0F7FF),
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF0052CC).withValues(alpha: 0.35)
                            : const Color(0xFFBFDBFE),
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 18,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF60A5FA)
                              : const Color(0xFF0052CC),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Hệ thống sẽ tự sinh mật khẩu tạm thời và gửi tới email của Merchant. Khi đăng nhập lần đầu, đối tác bắt buộc phải đổi mật khẩu, đăng nhập lại và tự tạo bộ khóa API Key / Secret Key trên Merchant Dashboard.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFF93C5FD)
                                  : const Color(0xFF1E3A8A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _field(
                    key: const Key('create_merchant_full_name'),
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
                    key: const Key('create_merchant_tax_code'),
                    label: 'Mã số thuế',
                    controller: _taxCodeController,
                    icon: Icons.badge_outlined,
                    requiredField: true,
                    maxLength: 50,
                    validator: (value) {
                      final taxCode = value?.trim() ?? '';
                      if (!RegExp(r'^\d{10}(-\d{3})?$').hasMatch(taxCode)) {
                        return 'Mã số thuế không hợp lệ (10 chữ số hoặc 10 số-3 số).';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _field(
                    key: const Key('create_merchant_phone'),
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
                    key: const Key('create_merchant_email'),
                    label: 'Email',
                    controller: _emailController,
                    icon: Icons.email_outlined,
                    requiredField: true,
                    keyboardType: TextInputType.emailAddress,
                    maxLength: 100,
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      if (email.isEmpty ||
                          email.length > 100 ||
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
                    key: const Key('create_merchant_callback_url'),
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
                  ),
                  const SizedBox(height: 14),
                  _field(
                    key: const Key('create_merchant_address'),
                    label: 'Địa chỉ',
                    controller: _addressController,
                    icon: Icons.location_on_outlined,
                    maxLength: 255,
                    validator: (value) {
                      final addr = value?.trim() ?? '';
                      if (addr.runes.length > 255) {
                        return 'Địa chỉ không được vượt quá 255 ký tự.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _field(
                    key: const Key('create_merchant_reason'),
                    label: 'Lý do tạo Merchant',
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
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 14),
                    _errorBox(_errorMessage!),
                  ],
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
                  key: const Key('create_merchant_submit_button'),
                  onPressed: _isSubmitting ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline, size: 17),
                  label: Text(_isSubmitting ? 'Đang tạo...' : 'Tạo Merchant'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _field({
    Key? key,
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool requiredField = false,
    int? maxLength,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) => TextFormField(
    key: key,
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
      border: const OutlineInputBorder(),
      isDense: true,
      counterText: '',
    ),
  );

  Widget _errorBox(String message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: const Key('create_merchant_error_box'),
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
