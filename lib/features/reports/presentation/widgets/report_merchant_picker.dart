// report_merchant_picker.dart: Bộ chọn đối tác Merchant theo tên hoặc mã MER-XXXXX (thay thế hoàn toàn nhập UUID thủ công).
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../models/report_models.dart';

class ReportMerchantPicker extends StatelessWidget {
  final String label;
  final MerchantOption? selectedMerchant;
  final Future<List<MerchantOption>> Function(String query) onSearch;
  final ValueChanged<MerchantOption?> onChanged;
  final double minWidth;

  const ReportMerchantPicker({
    super.key,
    this.label = 'Đối tác Merchant',
    required this.selectedMerchant,
    required this.onSearch,
    required this.onChanged,
    this.minWidth = 230,
  });

  Future<void> _openPickerDialog(BuildContext context) async {
    final picked = await showDialog<MerchantOption?>(
      context: context,
      builder: (_) => _MerchantPickerDialog(
        initialSelection: selectedMerchant,
        onSearch: onSearch,
      ),
    );
    if (picked != null) {
      if (picked.id.isEmpty) {
        onChanged(null);
      } else {
        onChanged(picked);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = AppColors.getBorder(context);
    final surfaceColor = AppColors.getSurface(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);

    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: minWidth, maxWidth: 290),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall(color: textSecondary),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: () => _openPickerDialog(context),
            borderRadius: AppDimensions.borderRadiusMd,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: AppDimensions.borderRadiusMd,
                border: Border.all(
                  color: selectedMerchant != null
                      ? AppColors.primary
                      : borderColor,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.storefront_rounded,
                    size: 16,
                    color: selectedMerchant != null
                        ? AppColors.primary
                        : textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      selectedMerchant?.displayLabel ?? 'Tất cả đối tác Merchant',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall(
                        color: selectedMerchant != null
                            ? textPrimary
                            : textSecondary,
                      ).copyWith(
                        fontWeight: selectedMerchant != null
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (selectedMerchant != null)
                    InkWell(
                      onTap: () => onChanged(null),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: textSecondary,
                        ),
                      ),
                    )
                  else
                    Icon(
                      Icons.search_rounded,
                      size: 16,
                      color: textSecondary,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MerchantPickerDialog extends StatefulWidget {
  final MerchantOption? initialSelection;
  final Future<List<MerchantOption>> Function(String query) onSearch;

  const _MerchantPickerDialog({
    required this.initialSelection,
    required this.onSearch,
  });

  @override
  State<_MerchantPickerDialog> createState() => _MerchantPickerDialogState();
}

class _MerchantPickerDialogState extends State<_MerchantPickerDialog> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  bool _loading = true;
  String? _error;
  List<MerchantOption> _options = const [];
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _runSearch('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () {
      _runSearch(value.trim());
    });
  }

  Future<void> _runSearch(String query) async {
    final reqId = ++_seq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await widget.onSearch(query);
      if (!mounted || reqId != _seq) return;
      setState(() {
        _options = results;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || reqId != _seq) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.getSurface(context);
    final border = AppColors.getBorder(context);
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);

    return AlertDialog(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppDimensions.borderRadiusLg,
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 16, 12),
      contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      title: Row(
        children: [
          const Icon(Icons.storefront_rounded, size: 20, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Chọn đối tác Merchant',
              style: AppTypography.titleSmall(color: textPrimary),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close_rounded, size: 20, color: textSecondary),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              onChanged: _onQueryChanged,
              style: AppTypography.bodySmall(color: textPrimary),
              decoration: InputDecoration(
                hintText: 'Tìm theo tên cửa hàng, mã MER-..., số điện thoại...',
                hintStyle: AppTypography.bodySmall(color: textSecondary),
                prefixIcon: Icon(Icons.search_rounded, size: 18, color: textSecondary),
                filled: true,
                fillColor: AppColors.getSurfaceMuted(context),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusMd,
                  borderSide: BorderSide(color: border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusMd,
                  borderSide: BorderSide(color: border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusMd,
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).pop(
                  const MerchantOption(id: '', code: '', name: ''),
                ),
                icon: const Icon(Icons.all_inclusive_rounded, size: 16),
                label: const Text('Tất cả đối tác Merchant'),
              ),
            ),
            const Divider(height: 1),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : _error != null
                      ? Padding(
                          padding: const EdgeInsets.all(16),
                          child: AppEmptyState(
                            icon: Icons.error_outline_rounded,
                            title: 'Không thể tải danh sách Merchant',
                            message: _error,
                            actionLabel: 'Thử lại',
                            onAction: () => _runSearch(_controller.text.trim()),
                          ),
                        )
                      : _options.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: AppEmptyState(
                                icon: Icons.store_mall_directory_outlined,
                                title: 'Không tìm thấy đối tác Merchant',
                                message:
                                    'Thử nhập tên cửa hàng hoặc mã MER- khác.',
                                actionLabel: null,
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: _options.length,
                              separatorBuilder: (_, _) =>
                                  Divider(height: 1, color: border),
                              itemBuilder: (_, index) {
                                final item = _options[index];
                                final isSelected =
                                    widget.initialSelection?.id == item.id;
                                return ListTile(
                                  dense: true,
                                  selected: isSelected,
                                  selectedTileColor:
                                      AppColors.getPrimaryContainer(context)
                                          .withValues(alpha: 0.45),
                                  title: Text(
                                    item.name,
                                    style: AppTypography.bodySmall(
                                      color: textPrimary,
                                    ).copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    item.phone.isNotEmpty
                                        ? '${item.code} • ${item.phone}'
                                        : item.code,
                                    style: AppTypography.monoCode(
                                      color: textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  trailing: isSelected
                                      ? const Icon(
                                          Icons.check_circle_rounded,
                                          size: 18,
                                          color: AppColors.primary,
                                        )
                                      : null,
                                  onTap: () => Navigator.of(context).pop(item),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
