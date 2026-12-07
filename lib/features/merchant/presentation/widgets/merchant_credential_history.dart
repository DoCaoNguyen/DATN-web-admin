import 'package:flutter/material.dart';
import '../../data/merchant_api_service.dart';
import '../../../../core/utils/date_time_utils.dart';
import 'merchant_ui.dart';

class MerchantCredentialHistory extends StatefulWidget {
  final String merchantId;
  final MerchantApiService apiService;
  const MerchantCredentialHistory({
    super.key,
    required this.merchantId,
    required this.apiService,
  });
  @override
  State<MerchantCredentialHistory> createState() =>
      _MerchantCredentialHistoryState();
}

class _MerchantCredentialHistoryState extends State<MerchantCredentialHistory> {
  Map<String, dynamic>? _data;
  String? _error, _action;
  bool _loading = true;
  int _page = 1, _generation = 0;
  static const labels = {
    'MERCHANT_CREDENTIALS_ISSUED': 'Cấp lần đầu',
    'MERCHANT_CREDENTIALS_ROTATED': 'Cấp lại khóa',
    'MERCHANT_CREDENTIALS_REVOKED': 'Thu hồi khóa',
    'MERCHANT_CREDENTIALS_REISSUED': 'Cấp lại sau thu hồi',
  };
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.apiService.getCredentialHistory(
        widget.merchantId,
        page: _page,
        action: _action,
        forceRefresh: true,
      );
      if (mounted && generation == _generation) {
        setState(() {
          _data = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = (_data?['items'] as List?) ?? [];
    final pages =
        ((_data?['pagination'] as Map?)?['total_pages'] as num?)?.toInt() ?? 0;
    return MerchantPanel(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Lịch sử API Credentials',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            DropdownButton<String>(
              value: _action ?? '',
              isExpanded: true,
              items: [
                const DropdownMenuItem(value: '', child: Text('Tất cả thao tác')),
                ...labels.entries.map(
                  (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                ),
              ],
              onChanged: _loading
                  ? null
                  : (value) {
                      _action = value == '' ? null : value;
                      _page = 1;
                      _load();
                    },
            ),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: merchantRed)),
              TextButton(onPressed: _load, child: const Text('Thử lại')),
            ],
            if (!_loading && _error == null && rows.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Chưa có lịch sử credentials'),
              ),
            ...rows.whereType<Map>().map((row) {
              final date = tryParseLocalDateTime(row['created_at']);
              final before = row['old_values'] as Map?;
              final after = row['new_values'] as Map?;
              return ExpansionTile(
                tilePadding: EdgeInsets.zero,
                leading: const Icon(Icons.history, color: merchantBlue),
                title: Text(labels[row['action']] ?? row['action'].toString()),
                subtitle: Text(
                  '${row['admin_name'] ?? row['admin_id']} • ${date == null ? '—' : formatDateTimeFull(date)}\n${row['reason'] ?? ''}',
                ),
                children: [
                  ListTile(
                    title: const Text('Thay đổi credentials'),
                    subtitle: Text(
                      '${before?['state'] ?? '—'} / V${before?['revision'] ?? '—'} → ${after?['state'] ?? '—'} / V${after?['revision'] ?? '—'}\nĐơn đã hủy: ${after?['cancelled_payments'] ?? 0}',
                    ),
                  ),
                ],
              );
            }),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Trang $_page / ${pages == 0 ? 1 : pages}'),
                IconButton(
                  tooltip: 'Trang trước',
                  onPressed: _loading || _page <= 1
                      ? null
                      : () {
                          _page--;
                          _load();
                        },
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  tooltip: 'Trang sau',
                  onPressed: _loading || _page >= pages
                      ? null
                      : () {
                          _page++;
                          _load();
                        },
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
