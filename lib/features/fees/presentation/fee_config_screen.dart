import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../system_configs/data/system_config_api_service.dart';
import '../../system_configs/presentation/widgets/postpaid_fee_config_panel.dart';
import '../../system_configs/presentation/widgets/system_config_form_helpers.dart';
import '../data/fee_api_service.dart';
import 'widgets/fee_config_header.dart';
import 'widgets/fee_config_panels.dart';
import 'widgets/fee_simulation_and_history.dart';

class FeeConfigScreen extends StatefulWidget {
  final FeeApiService api;
  final SystemConfigApiService? systemConfigApi;
  const FeeConfigScreen({super.key, required this.api, this.systemConfigApi});

  @override
  State<FeeConfigScreen> createState() => _FeeConfigScreenState();
}

class _FeeConfigScreenState extends State<FeeConfigScreen> {
  final _form = GlobalKey<FormState>();
  final _min = TextEditingController(),
      _max = TextEditingController(),
      _free = TextEditingController(),
      _flatRate = TextEditingController(),
      _transferRate = TextEditingController(),
      _transferMin = TextEditingController(),
      _transferMax = TextEditingController(),
      _withdrawRate = TextEditingController(),
      _withdrawFreeQuota = TextEditingController();
  final List<(TextEditingController, TextEditingController)> _tiers = [];
  final Set<String> _expandedHistoryKeys = <String>{};

  String _selectedRole = 'MERCHANT';
  bool _useFlatRate = false;
  Map<String, dynamic>? _loaded, _previewConfig;
  List<dynamic> _simulation = [], _history = [];
  bool _loading = true, _busy = false;
  String? _error, _historyError, _notice;
  int _revision = 0, _offset = 0, _totalHistoryItems = 0;

  String? _postpaidUpdatedAt;
  int? _postpaidHistoryTotal;

  late final SystemConfigApiService _resolvedPostpaidApi =
      widget.systemConfigApi ??
      SystemConfigApiService(
        client: widget.api.client,
        token: widget.api.token,
        cache: widget.api.cache,
      );

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    _free.dispose();
    _flatRate.dispose();
    _transferRate.dispose();
    _transferMin.dispose();
    _transferMax.dispose();
    _withdrawRate.dispose();
    _withdrawFreeQuota.dispose();
    for (final t in _tiers) {
      t.$1.dispose();
      t.$2.dispose();
    }
    super.dispose();
  }

  void _switchRole(String nextRole) {
    if (_selectedRole == nextRole || _busy) return;
    setState(() {
      _selectedRole = nextRole;
      _offset = 0;
      _previewConfig = null;
      _simulation = [];
      _notice = null;
      _error = null;
    });
    if (nextRole != 'POSTPAID') {
      _load();
    }
  }

  Future<void> _load({bool forceRefresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.read(
        role: _selectedRole,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      for (final t in _tiers) {
        t.$1.dispose();
        t.$2.dispose();
      }
      _tiers.clear();
      final config = data['config'] as Map;
      final tiers = (config['tiers'] as List? ?? const []);
      final baseRateBps = (config['rate_bps'] as num? ?? 0);
      _useFlatRate = tiers.isEmpty;
      _flatRate.text = '${baseRateBps / 100}';
      for (final dynamic t
          in tiers.isEmpty
              ? [
                  {'from_amount': 0, 'rate_bps': baseRateBps},
                ]
              : tiers) {
        _tiers.add((
          TextEditingController(text: '${t['from_amount']}'),
          TextEditingController(text: '${(t['rate_bps'] as num) / 100}'),
        ));
      }
      _min.text = '${config['min_fee'] ?? 0}';
      _max.text = config['max_fee']?.toString() ?? '';
      _free.text = '${config['free_threshold_amount'] ?? 0}';
      _transferRate.text =
          '${((config['transfer_fee_bps'] as num?) ?? 0) / 100}';
      _transferMin.text = '${config['transfer_min_fee'] ?? 0}';
      _transferMax.text = config['transfer_max_fee']?.toString() ?? '';
      _withdrawRate.text =
          '${((config['withdraw_fee_bps'] as num?) ?? 0) / 100}';
      _withdrawFreeQuota.text =
          '${config['withdraw_free_quota_per_month'] ?? 0}';
      setState(() {
        _loaded = data;
        _loading = false;
        _previewConfig = null;
        _simulation = [];
      });
      await _loadHistory(forceRefresh: forceRefresh);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadHistory({bool forceRefresh = false}) async {
    try {
      final data = await widget.api.history(
        _offset,
        role: _selectedRole,
        forceRefresh: forceRefresh,
      );
      if (mounted) {
        final items = data['items'] as List? ?? const [];
        final pag = data['pagination'] is Map ? data['pagination'] as Map : null;
        final total =
            (pag?['total_items'] as num?)?.toInt() ??
            (data['total_items'] as num?)?.toInt() ??
            items.length;
        setState(() {
          _history = items;
          _totalHistoryItems = total;
          _historyError = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _historyError = '$e');
    }
  }

  void _edited(String _) {
    setState(() {
      _revision++;
      _previewConfig = null;
      _simulation = [];
      _notice = null;
    });
  }

  String? _integer(String? value, {bool optional = false, int? max}) {
    if (optional && (value ?? '').trim().isEmpty) return null;
    final n = int.tryParse((value ?? '').trim());
    final upper = max ?? 9007199254740991;
    return n == null || n < 0 || n > upper
        ? (max != null
              ? 'Nhập số nguyên từ 0 đến $max'
              : 'Nhập VND nguyên không âm')
        : null;
  }

  String? _percent(String? value) {
    final n = double.tryParse((value ?? '').trim());
    return n == null ||
            !n.isFinite ||
            n < 0 ||
            n > 100 ||
            (n * 100 - (n * 100).round()).abs() > 0.000001
        ? 'Tỷ lệ 0–100%, tối đa 2 số lẻ'
        : null;
  }

  Map<String, dynamic>? _config() {
    if (!_form.currentState!.validate()) return null;
    final List<Map<String, dynamic>> tiers;
    final int primaryRateBps;
    if (_useFlatRate) {
      tiers = <Map<String, dynamic>>[];
      primaryRateBps = (double.parse(_flatRate.text.trim()) * 100).round();
    } else {
      tiers = _tiers
          .map(
            (t) => <String, dynamic>{
              'from_amount': int.parse(t.$1.text.trim()),
              'rate_bps': (double.parse(t.$2.text.trim()) * 100).round(),
            },
          )
          .toList();
      for (int i = 0; i < tiers.length; i++) {
        if ((i == 0 && tiers[i]['from_amount'] != 0) ||
            (i > 0 &&
                (tiers[i]['from_amount'] as int) <=
                    (tiers[i - 1]['from_amount'] as int))) {
          setState(
            () => _error = 'Bậc đầu bắt đầu từ 0, các mốc sau phải tăng dần',
          );
          return null;
        }
      }
      primaryRateBps = tiers.first['rate_bps'] as int;
    }

    final min = int.parse(_min.text.trim()),
        max = int.tryParse(_max.text.trim());
    if (max != null && max < min) {
      setState(() => _error = 'Phí tối đa phải từ phí tối thiểu trở lên');
      return null;
    }

    final transferMin = int.parse(_transferMin.text.trim()),
        transferMax = int.tryParse(_transferMax.text.trim());
    if (transferMax != null && transferMax < transferMin) {
      setState(
        () => _error = 'Phí chuyển tiền tối đa phải từ mức tối thiểu trở lên',
      );
      return null;
    }

    return {
      'rate_bps': primaryRateBps,
      'tiers': tiers,
      'min_fee': min,
      'max_fee': max,
      'free_threshold_amount': int.parse(_free.text.trim()),
      'transfer_fee_bps':
          (double.parse(_transferRate.text.trim()) * 100).round(),
      'transfer_min_fee': transferMin,
      'transfer_max_fee': transferMax,
      'withdraw_fee_bps':
          (double.parse(_withdrawRate.text.trim()) * 100).round(),
      'withdraw_free_quota_per_month': int.parse(_withdrawFreeQuota.text.trim()),
    };
  }

  Future<void> _preview() async {
    final config = _config();
    if (config == null) return;
    final revision = _revision;
    final activeRole = _selectedRole;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await widget.api.preview(config, role: activeRole);
      if (mounted && revision == _revision && activeRole == _selectedRole) {
        setState(() {
          _previewConfig = config;
          _simulation = data['simulation'] as List? ?? const [];
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final config = _previewConfig;
    if (config == null) return;
    String reasonText = '';
    final key = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final textPrimary = AppColors.getTextPrimary(context);
        final textSecondary = AppColors.getTextSecondary(context);
        final borderColor = AppColors.getBorder(context);
        return AlertDialog(
          backgroundColor: AppColors.getSurface(context),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            side: BorderSide(color: borderColor),
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
          contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.getPrimaryContainer(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.price_change_outlined,
                  size: 20,
                  color: AppColors.getPrimaryText(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Xác nhận cập nhật biểu phí',
                  style: AppTypography.titleMedium(color: textPrimary).copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 460,
            child: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.getWarningBg(context),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.getWarningBorder(context),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: AppColors.getWarningText(context),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Phí mới áp dụng ngay cho QR tạo mới và chuyển khoản mới. QR đang chờ giữ phí đã chốt.',
                            style: AppTypography.bodySmall(
                              color: AppColors.getWarningText(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    onChanged: (value) => reasonText = value.trim(),
                    maxLength: 500,
                    maxLines: 3,
                    minLines: 2,
                    style: AppTypography.bodyMedium(color: textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Lý do thay đổi',
                      hintText:
                          'Nhập lý do điều chỉnh biểu phí (tối thiểu 5 ký tự)...',
                      hintStyle: AppTypography.bodySmall(color: textSecondary),
                      alignLabelWithHint: true,
                    ),
                    validator: (v) => (v ?? '').trim().length < 5
                        ? 'Nhập lý do từ 5 đến 500 ký tự'
                        : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              style: TextButton.styleFrom(
                foregroundColor: textSecondary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusMd,
                ),
              ),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                if (key.currentState!.validate()) Navigator.pop(context, true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.getActiveSegmentBg(context),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusMd,
                ),
              ),
              child: const Text('Xác nhận'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.update(config, reasonText, role: _selectedRole);
      if (!mounted) return;
      await _load(forceRefresh: true);
      if (mounted) setState(() => _notice = 'Đã cập nhật biểu phí chung');
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _formatBpsPercent(num? bps) {
    final pct = (bps ?? 0) / 100;
    if (pct == pct.roundToDouble()) return '${pct.round()}%';
    final fixed = pct.toStringAsFixed(2);
    return '${fixed.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')}%';
  }

  String _summary(dynamic values) {
    final c = values is Map ? values['config'] : null;
    if (c is! Map) return 'Không có dữ liệu';
    final rawTiers = c['tiers'] as List? ?? const [];
    final tierSummary = rawTiers.isEmpty
        ? 'Phẳng ${_formatBpsPercent(c['rate_bps'] as num?)}'
        : rawTiers
              .map(
                (dynamic t) =>
                    'Từ ${formatVndAmount(t['from_amount'] as num? ?? 0)}: ${_formatBpsPercent(t['rate_bps'] as num?)}',
              )
              .join('; ');
    final parts = <String>[
      '$tierSummary · Tối thiểu ${formatVndAmount(c['min_fee'] as num? ?? 0)} · Tối đa ${formatVndAmount(c['max_fee'] as num?, nullLabel: 'không giới hạn')}',
    ];
    if (c.containsKey('transfer_fee_bps')) {
      parts.add(
        'Chuyển ${_formatBpsPercent(c['transfer_fee_bps'] as num?)} (sàn ${formatVndAmount(c['transfer_min_fee'] as num? ?? 0)})',
      );
    }
    if (c.containsKey('withdraw_fee_bps')) {
      parts.add(
        'Rút ${_formatBpsPercent(c['withdraw_fee_bps'] as num?)} (miễn ${formatVndAmount(c['withdraw_free_quota_per_month'] as num? ?? 0)}/tháng)',
      );
    }
    return parts.join(' | ');
  }

  List<dynamic> _filteredHistoryItems() {
    final expectedKey =
        _selectedRole == 'USER' ? 'USER_FEE_CONFIG' : 'MERCHANT_FEE_CONFIG';
    return _history.where((dynamic h) {
      if (h is! Map) return false;
      final itemKey = h['new_values']?['key']?.toString().trim();
      return itemKey == null || itemKey.isEmpty || itemKey == expectedKey;
    }).toList();
  }

  ({String versionLabel, String updatedText}) _headerMetadata(
    List<dynamic> historyItems,
  ) {
    if (_selectedRole == 'POSTPAID') {
      final total = _postpaidHistoryTotal ?? 1;
      final dt = tryParseLocalDateTime(_postpaidUpdatedAt);
      return (
        versionLabel: 'v${total > 0 ? total : 1}.0',
        updatedText: dt != null ? formatDateTimeFull(dt) : 'Chưa ghi nhận',
      );
    }
    final resolvedTotal =
        _totalHistoryItems > 0 ? _totalHistoryItems : historyItems.length;
    final dt = tryParseLocalDateTime(_loaded?['updated_at']);
    return (
      versionLabel: 'v${resolvedTotal > 0 ? resolvedTotal : 1}.0',
      updatedText: dt != null ? formatDateTimeFull(dt) : 'Chưa ghi nhận',
    );
  }

  Widget _buildFeedbackBanner({
    required BuildContext context,
    required String message,
    required bool isError,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isError
            ? AppColors.getDangerBg(context)
            : AppColors.getSuccessBg(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isError
              ? AppColors.getDangerBorder(context)
              : AppColors.getSuccessBorder(context),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            size: 18,
            color: isError
                ? AppColors.getDangerText(context)
                : AppColors.getSuccessText(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySmall(
                color: isError
                    ? AppColors.getDangerText(context)
                    : AppColors.getSuccessText(context),
              ).copyWith(fontWeight: isError ? FontWeight.w500 : FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final historyItems = _filteredHistoryItems();
    final meta = _headerMetadata(historyItems);

    if (_selectedRole == 'POSTPAID') {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FeeConfigHeader(
              selectedRole: _selectedRole,
              busy: _busy,
              versionLabel: meta.versionLabel,
              updatedText: meta.updatedText,
              onSelectRole: _switchRole,
            ),
            const SizedBox(height: 18),
            PostpaidFeeConfigPanel(
              api: _resolvedPostpaidApi,
              onMetadataChanged: ({updatedAt, historyTotal}) {
                if (!mounted) return;
                if (updatedAt == _postpaidUpdatedAt &&
                    historyTotal == _postpaidHistoryTotal) {
                  return;
                }
                setState(() {
                  _postpaidUpdatedAt = updatedAt;
                  _postpaidHistoryTotal = historyTotal;
                });
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      );
    }

    if (_loading) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FeeConfigHeader(
              selectedRole: _selectedRole,
              busy: true,
              versionLabel: '...',
              updatedText: 'Đang tải...',
              onSelectRole: _switchRole,
            ),
            const SizedBox(height: 24),
            FeeSurfaceCard(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 14),
                  Text(
                    'Đang tải cấu hình biểu phí...',
                    style: AppTypography.bodySmall(color: textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_loaded == null) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FeeConfigHeader(
              selectedRole: _selectedRole,
              busy: _busy,
              versionLabel: 'v1.0',
              updatedText: 'Chưa ghi nhận',
              onSelectRole: _switchRole,
            ),
            const SizedBox(height: 24),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: FeeSurfaceCard(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.getDangerBg(context),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.cloud_off_rounded,
                          size: 26,
                          color: AppColors.danger,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _error ?? 'Không có cấu hình',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium(
                          color: textPrimary,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => _load(forceRefresh: true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.getActiveSegmentBg(context),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusMd,
                          ),
                        ),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FeeConfigHeader(
              selectedRole: _selectedRole,
              busy: _busy,
              versionLabel: meta.versionLabel,
              updatedText: meta.updatedText,
              onSelectRole: _switchRole,
            ),

            if (_error != null) ...[
              const SizedBox(height: 14),
              _buildFeedbackBanner(
                context: context,
                message: _error!,
                isError: true,
              ),
            ],
            if (_notice != null) ...[
              const SizedBox(height: 14),
              _buildFeedbackBanner(
                context: context,
                message: _notice!,
                isError: false,
              ),
            ],

            const SizedBox(height: 20),

            LayoutBuilder(
              builder: (context, constraints) {
                final primaryCard = FeePrimaryConfigCard(
                  selectedRole: _selectedRole,
                  useFlatRate: _useFlatRate,
                  busy: _busy,
                  tiers: _tiers,
                  flatRateController: _flatRate,
                  withdrawRateController: _withdrawRate,
                  withdrawFreeQuotaController: _withdrawFreeQuota,
                  onModeChanged: (useFlat) {
                    setState(() {
                      _useFlatRate = useFlat;
                      if (useFlat) {
                        if (_flatRate.text.isEmpty && _tiers.isNotEmpty) {
                          _flatRate.text = _tiers.first.$2.text;
                        }
                      } else if (_tiers.isEmpty) {
                        _tiers.add((
                          TextEditingController(text: '0'),
                          TextEditingController(
                            text: _flatRate.text.isNotEmpty
                                ? _flatRate.text
                                : '0',
                          ),
                        ));
                      }
                    });
                    _edited('');
                  },
                  onAddTier: () {
                    _tiers.add((
                      TextEditingController(),
                      TextEditingController(),
                    ));
                    _edited('');
                  },
                  onRemoveTier: (index) {
                    final removed = _tiers.removeAt(index);
                    removed.$1.dispose();
                    removed.$2.dispose();
                    _edited('');
                  },
                  onEdited: _edited,
                  integerValidator: _integer,
                  percentValidator: _percent,
                );

                final thresholdsCard = FeeThresholdsPanel(
                  selectedRole: _selectedRole,
                  busy: _busy,
                  minController: _min,
                  maxController: _max,
                  freeController: _free,
                  onEdited: _edited,
                  integerValidator: _integer,
                );

                if (constraints.maxWidth >= 900) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: primaryCard),
                      const SizedBox(width: 20),
                      Expanded(flex: 5, child: thresholdsCard),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    primaryCard,
                    const SizedBox(height: 16),
                    thresholdsCard,
                  ],
                );
              },
            ),

            const SizedBox(height: 18),

            FeeTransferConfigCard(
              busy: _busy,
              transferRateController: _transferRate,
              transferMinController: _transferMin,
              transferMaxController: _transferMax,
              onEdited: _edited,
              integerValidator: _integer,
              percentValidator: _percent,
            ),

            const SizedBox(height: 18),

            FeeActionBarCard(
              hasPreview: _previewConfig != null,
              busy: _busy,
              onReload: () => _load(forceRefresh: true),
              onPreview: _preview,
              onSave: _save,
            ),

            if (_simulation.isNotEmpty) ...[
              const SizedBox(height: 20),
              FeeSimulationCard(simulation: _simulation),
            ],

            const SizedBox(height: 20),

            FeeHistoryCard(
              selectedRole: _selectedRole,
              historyItems: historyItems,
              rawHistoryLength: _history.length,
              totalHistoryItems: _totalHistoryItems,
              offset: _offset,
              historyError: _historyError,
              expandedKeys: _expandedHistoryKeys,
              busy: _busy,
              onRefresh: () => _loadHistory(forceRefresh: true),
              onToggleRow: (rowKey) {
                setState(() {
                  if (_expandedHistoryKeys.contains(rowKey)) {
                    _expandedHistoryKeys.remove(rowKey);
                  } else {
                    _expandedHistoryKeys.add(rowKey);
                  }
                });
              },
              onPrevPage: _offset == 0
                  ? null
                  : () {
                      _offset -= 50;
                      _loadHistory();
                    },
              onNextPage: () {
                _offset += 50;
                _loadHistory();
              },
              summaryBuilder: _summary,
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
