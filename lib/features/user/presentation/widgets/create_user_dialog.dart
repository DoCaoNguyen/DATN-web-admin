import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/user_api_service.dart';

class CreateUserDialog extends StatefulWidget {
  final Future<UserCreateResult> Function({
    required String fullName,
    required String phone,
    required String email,
    required String reason,
  })
  onCreate;

  const CreateUserDialog({super.key, required this.onCreate});

  static Future<UserCreateResult?> show(
    BuildContext context, {
    required Future<UserCreateResult> Function({
      required String fullName,
      required String phone,
      required String email,
      required String reason,
    })
    onCreate,
  }) => showDialog<UserCreateResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => CreateUserDialog(onCreate: onCreate),
  );

  @override
  State<CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<CreateUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _reasonController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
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
      final result = await widget.onCreate(
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        reason: _reasonController.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(result);
    } on UserApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Không thể tạo tài khoản người dùng. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560, maxHeight: 740),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
            child: Row(
              children: [
                const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: Color(0xFF0B4FB3),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Thêm người dùng mới',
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
                            'Hệ thống sẽ tự sinh mật khẩu tạm thời 6 chữ số và gửi tới email của người dùng. Khi đăng nhập lần đầu trên ứng dụng di động, người dùng bắt buộc phải đổi sang mật khẩu mới trước khi sử dụng ví.',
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
                    key: const Key('create_user_full_name'),
                    label: 'Họ và tên',
                    controller: _nameController,
                    icon: Icons.person_outline,
                    requiredField: true,
                    maxLength: 50,
                    validator: (value) {
                      final name = value?.trim() ?? '';
                      if (name.runes.length < 2 || name.runes.length > 50) {
                        return 'Họ và tên cần từ 2 đến 50 ký tự.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _field(
                    key: const Key('create_user_phone'),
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
                    key: const Key('create_user_email'),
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
                    key: const Key('create_user_reason'),
                    label: 'Lý do tạo tài khoản',
                    controller: _reasonController,
                    icon: Icons.notes_outlined,
                    requiredField: true,
                    maxLength: 500,
                    maxLines: 3,
                    validator: (value) {
                      final reason = value?.trim() ?? '';
                      if (reason.runes.length < 5 ||
                          reason.runes.length > 500) {
                        return 'Lý do tạo tài khoản cần từ 5 đến 500 ký tự.';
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
                  key: const Key('create_user_submit_button'),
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
                  label: Text(
                    _isSubmitting ? 'Đang tạo...' : 'Tạo người dùng',
                  ),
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
      key: const Key('create_user_error_box'),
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
