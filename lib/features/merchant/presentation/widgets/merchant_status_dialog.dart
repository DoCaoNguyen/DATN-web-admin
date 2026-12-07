import 'package:flutter/material.dart';
import '../../data/merchant_api_service.dart';
import '../../models/merchant_model.dart';
import 'merchant_ui.dart';

typedef SaveMerchantStatus =
    Future<MerchantStatusUpdateResult> Function({
      required String status,
      required String expectedStatus,
      required String reason,
    });

class MerchantStatusDialog extends StatefulWidget {
  final MerchantDetailModel merchant;
  final SaveMerchantStatus onSave;
  final Future<MerchantDetailModel> Function() onReload;

  const MerchantStatusDialog({
    super.key,
    required this.merchant,
    required this.onSave,
    required this.onReload,
  });

  static Future<MerchantStatusUpdateResult?> show(
    BuildContext context, {
    required MerchantDetailModel merchant,
    required SaveMerchantStatus onSave,
    required Future<MerchantDetailModel> Function() onReload,
  }) => showDialog<MerchantStatusUpdateResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => MerchantStatusDialog(
      merchant: merchant,
      onSave: onSave,
      onReload: onReload,
    ),
  );

  @override
  State<MerchantStatusDialog> createState() => _MerchantStatusDialogState();
}

class _MerchantStatusDialogState extends State<MerchantStatusDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  late MerchantDetailModel _merchant = widget.merchant;
  // Keep the requested action fixed after a conflict; never silently invert it.
  late final String _target = widget.merchant.rawUserStatus == 'BLOCKED'
      ? 'ACTIVE'
      : 'BLOCKED';
  bool _busy = false;
  bool _needsReload = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final current = await widget.onReload();
      if (!mounted) return;
      setState(() {
        _merchant = current;
        _needsReload = false;
        _notice = current.rawUserStatus == _target
            ? 'Merchant đã ở trạng thái yêu cầu. Không cần gửi lại thao tác.'
            : 'Đã tải trạng thái mới. Hãy kiểm tra và xác nhận lại thao tác.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Chưa tải lại được trạng thái. Vui lòng thử tải lại.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _submit() async {
    if (_busy ||
        _needsReload ||
        !_merchant.canChangeStatus ||
        _merchant.rawUserStatus == _target ||
        !_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final result = await widget.onSave(
        status: _target,
        expectedStatus: _merchant.rawUserStatus,
        reason: _reason.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
      });
      Navigator.of(context).pop(result);
    } on MerchantApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.statusCode == 409
            ? 'Trạng thái Merchant đã thay đổi. Hãy tải lại trước khi xác nhận tiếp.'
            : error.message;
        // Unknown outcomes (network/server/malformed success) also require a read.
        _needsReload =
            error.statusCode == 409 ||
            error.statusCode == 0 ||
            error.statusCode == null ||
            error.statusCode! >= 500 ||
            (error.statusCode! >= 200 && error.statusCode! < 300);
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'Chưa xác định được kết quả. Hãy tải lại trạng thái để kiểm tra.';
        _needsReload = true;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final blocking = _target == 'BLOCKED';
    final color = blocking ? merchantRed : merchantGreen;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        backgroundColor: merchantSurfaceColor(context),
        title: Row(
          children: [
            Icon(
              blocking ? Icons.lock_outline : Icons.lock_open_outlined,
              color: color,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(blocking ? 'Tạm khóa Merchant' : 'Mở khóa Merchant'),
            ),
          ],
        ),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _merchant.storeName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(_merchant.merchantCode),
                  const SizedBox(height: 16),
                  Text(
                    'Trạng thái hiện tại: ${_merchant.operationalBadgeText}',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    blocking
                        ? 'Merchant sẽ bị chặn đăng nhập và gửi yêu cầu thanh toán mới. Phiên đăng nhập hiện tại bị thu hồi.'
                        : 'Merchant được phép hoạt động trở lại. Merchant cần đăng nhập lại; cấu hình kết nối hiện có được giữ nguyên.',
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _reason,
                    enabled: !_busy,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Lý do (bắt buộc)',
                      hintText: 'Nhập lý do từ 5 đến 500 ký tự',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final length = (value ?? '').trim().runes.length;
                      return length < 5 || length > 500
                          ? 'Lý do phải có từ 5 đến 500 ký tự.'
                          : null;
                    },
                  ),
                  if (!_merchant.canChangeStatus) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Trạng thái hiện tại không hỗ trợ khóa/mở khóa.',
                    ),
                  ],
                  if (_error != null || _notice != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error ?? _notice!,
                      style: TextStyle(
                        color: _error != null ? merchantRed : merchantBlue,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Đóng'),
          ),
          if (_needsReload)
            FilledButton(
              onPressed: _busy ? null : _reload,
              child: Text(_busy ? 'Đang tải...' : 'Tải lại trạng thái'),
            )
          else
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: color),
              onPressed:
                  _busy ||
                      !_merchant.canChangeStatus ||
                      _merchant.rawUserStatus == _target
                  ? null
                  : _submit,
              child: Text(
                _busy
                    ? 'Đang xử lý...'
                    : blocking
                    ? 'Xác nhận tạm khóa'
                    : 'Xác nhận mở khóa',
              ),
            ),
        ],
      ),
    );
  }
}
