import 'package:flutter/material.dart';
import '../data/merchant_api_service.dart';
import '../models/merchant_model.dart';
import '../models/merchant_credentials.dart';
import 'widgets/merchant_ui.dart';
import 'widgets/merchant_credential_history.dart';

class MerchantCredentialsView extends StatefulWidget {
  final MerchantDetailModel? detail;
  final MerchantApiService? apiService;
  final Future<void> Function()? onChanged;
  const MerchantCredentialsView({
    super.key,
    this.detail,
    this.apiService,
    this.onChanged,
  });
  @override
  State<MerchantCredentialsView> createState() =>
      _MerchantCredentialsViewState();
}

class _MerchantCredentialsViewState extends State<MerchantCredentialsView> {
  late final _api = widget.apiService ?? MerchantApiService();
  MerchantCredentials? _data;
  String? _error;
  bool _loading = true, _busy = false;
  int _generation = 0, _history = 0;
  DialogRoute<void>? _secretRoute;
  ValueNotifier<String?>? _secret;
  static const labels = {
    'issue': 'Cấp khóa lần đầu',
    'rotate': 'Cấp lại bộ khóa',
    'revoke': 'Thu hồi khóa',
    'reissue': 'Cấp lại sau thu hồi',
  };
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant MerchantCredentialsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.detail?.id != widget.detail?.id) {
      _clearSecret();
      _data = null;
      _load();
    }
  }

  void _clearSecret() {
    final route = _secretRoute, holder = _secret;
    _secretRoute = null;
    _secret = null;
    // Overlay listeners must not be notified during the parent's dispose/build.
    if (route?.navigator != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route?.navigator != null) {
          holder?.value = null;
          route!.navigator!.removeRoute(route);
        }
      });
    }
  }

  @override
  void dispose() {
    _generation++;
    _clearSecret();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation, id = widget.detail?.id;
    if (id == null) {
      setState(() {
        _loading = false;
        _error = 'Chọn Merchant để xem credentials';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getCredentials(id, forceRefresh: true);
      if (mounted && generation == _generation) {
        setState(() {
          _data = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _mutate(String op) async {
    final current = _data;
    if (current == null || _busy) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) =>
          _ReasonDialog(title: labels[op]!, replacement: op != 'revoke'),
    );
    if (reason == null || !mounted || current.merchantId != widget.detail?.id) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await _api.mutateCredentials(
        current.merchantId,
        op,
        revision: current.revision,
        reason: reason,
      );
      if (!mounted || current.merchantId != widget.detail?.id) {
        result.takeSecret();
        return;
      }
      setState(() {
        _data = result.credentials;
        _history++;
      });
      final secret = result.takeSecret();
      if (secret != null) {
        final holder = ValueNotifier<String?>(secret);
        _secret = holder;
        final route = DialogRoute<void>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('Secret Key — chỉ hiển thị lần này'),
            content: SizedBox(
              width: 480,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Lưu và bàn giao khóa qua kênh an toàn. Sau khi đóng, bạn không thể xem lại Secret Key.',
                  ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<String?>(
                    valueListenable: holder,
                    builder: (_, value, child) => SelectableText(
                      value ?? 'Đã đóng',
                      key: const Key('one-time-secret'),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  holder.value = null;
                  Navigator.pop(context);
                },
                child: const Text('Đã lưu, đóng'),
              ),
            ],
          ),
        );
        _secretRoute = route;
        await Navigator.of(context).push(route);
        holder.value = null;
        holder.dispose();
        _secret = null;
        _secretRoute = null;
      }
      if (mounted && current.merchantId == widget.detail?.id) {
        await _load();
        await widget.onChanged?.call();
      }
    } catch (e) {
      if (mounted && current.merchantId == widget.detail?.id) {
        await _load();
        if (!mounted) return;
        setState(() {
          _error = e.toString();
          _history++;
        });
        await widget.onChanged?.call();
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final operations = data == null
        ? <String>[]
        : switch (data.state) {
            'UNCONFIGURED' => <String>[],
            'ACTIVE' => ['rotate', 'revoke'],
            'REVOKED' => ['reissue'],
            _ => <String>[],
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MerchantPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.key, color: merchantBlue),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Quản lý API Credentials',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tải lại credentials',
                    onPressed: _busy ? null : _load,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              if (_loading) const LinearProgressIndicator(),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: merchantRed),
                  ),
                ),
              if (data != null) ...[
                const SizedBox(height: 16),
                MerchantBadge(
                  data.state,
                  color: data.state == 'ACTIVE'
                      ? merchantGreen
                      : data.state == 'REVOKED'
                      ? merchantRed
                      : merchantAmber,
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 32,
                  runSpacing: 16,
                  children: [
                    MerchantField('PHIÊN BẢN KHÓA', 'V${data.revision}'),
                    MerchantField(
                      'API KEY',
                      data.maskedKey ?? 'Chưa cấp phát khóa API',
                    ),
                    const MerchantField('SECRET KEY', 'Không thể xem lại'),
                  ],
                ),
                const SizedBox(height: 24),
                if (data.state == 'UNCONFIGURED')
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: MerchantPanel(
                      color: merchantTint,
                      child: Text(
                        'Merchant chưa tự khởi tạo bộ khóa tích hợp. Sau khi đổi mật khẩu lần đầu và đăng nhập Dashboard, Merchant sẽ tự chọn "Tạo bộ khóa". ADMIN chỉ xoay, thu hồi hoặc cấp lại khóa sau khi thu hồi.',
                      ),
                    ),
                  ),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: operations
                      .map(
                        (op) => FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: op == 'revoke'
                                ? merchantRed
                                : merchantBlue,
                          ),
                          onPressed: _busy || _loading
                              ? null
                              : () => _mutate(op),
                          icon: Icon(
                            op == 'revoke' ? Icons.lock_outline : Icons.key,
                          ),
                          label: Text(labels[op]!),
                        ),
                      )
                      .toList(),
                ),
                if (_busy && _secretRoute == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: LinearProgressIndicator(),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        const MerchantPanel(
          color: merchantTint,
          child: Text(
            'Secret Key được mã hóa khi lưu trữ. ADMIN chỉ xem khóa mới một lần sau thao tác cấp khóa thành công. Không đưa Secret Key vào mã nguồn hoặc chia sẻ qua kênh công khai.',
          ),
        ),
        const SizedBox(height: 20),
        if (widget.detail != null)
          MerchantCredentialHistory(
            key: ValueKey('${widget.detail!.id}:$_history'),
            merchantId: widget.detail!.id,
            apiService: _api,
          ),
      ],
    );
  }
}

class _ReasonDialog extends StatefulWidget {
  final String title;
  final bool replacement;
  const _ReasonDialog({required this.title, required this.replacement});
  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final controller = TextEditingController();
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 440,
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Các đơn đang chờ sẽ bị hủy. Khách cần yêu cầu cửa hàng tạo đơn mới. Đơn đã thanh toán được giữ nguyên.',
            ),
            if (widget.replacement)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Cấp lại bị chặn khi webhook cũ còn chờ xử lý. Liên kết trả về của đơn cũ có thể không còn khả dụng.',
                ),
              ),
            const SizedBox(height: 16),
            TextFormField(
              controller: controller,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Lý do thực hiện',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v?.trim().length ?? 0) < 5
                  ? 'Nhập lý do từ 5 đến 500 ký tự'
                  : null,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, controller.text.trim());
          }
        },
        child: const Text('Xác nhận'),
      ),
    ],
  );
}
