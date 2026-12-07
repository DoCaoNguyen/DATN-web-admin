import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../data/system_config_api_service.dart';
import '../../models/system_config_models.dart';
import 'postpaid_config_editor.dart';
import 'system_config_form_helpers.dart';
import 'system_config_history_card.dart';
import 'system_config_preview_card.dart';

/// Embedded POSTPAID_CONFIG editor, previewer, and audit history panel inside FeeConfigScreen.
class PostpaidFeeConfigPanel extends StatefulWidget {
  const PostpaidFeeConfigPanel({
    super.key,
    required this.api,
    this.onMetadataChanged,
  });

  final SystemConfigApiService api;
  final void Function({String? updatedAt, int? historyTotal})? onMetadataChanged;

  @override
  State<PostpaidFeeConfigPanel> createState() => _PostpaidFeeConfigPanelState();
}

class _PostpaidFeeConfigPanelState extends State<PostpaidFeeConfigPanel> {
  static const int _historyPageSize = 10;
  static const SystemConfigKey _configKey = SystemConfigKey.postpaidConfig;

  SystemConfigItem? _loadedItem;
  Map<String, dynamic> _draftConfig = <String, dynamic>{};
  int _formRevision = 0;

  bool _isLoading = false;
  bool _isPreviewing = false;
  bool _isSaving = false;
  String? _loadError;
  String? _actionError;

  bool _hasValidPreview = false;
  SystemConfigPreviewResult? _previewResult;

  SystemConfigHistoryPage? _historyPage;
  bool _isHistoryLoading = false;
  String? _historyError;
  int _historyOffset = 0;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll({bool forceRefresh = false}) async {
    await Future.wait([
      _loadConfig(forceRefresh: forceRefresh),
      _loadHistory(forceRefresh: forceRefresh),
    ]);
  }

  Future<void> _loadConfig({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _loadError = null;
      _actionError = null;
    });
    try {
      final item = await widget.api.getConfig(
        _configKey.apiKey,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _loadedItem = item;
        _draftConfig = Map<String, dynamic>.from(item.config);
        _formRevision += 1;
        _hasValidPreview = false;
        _previewResult = null;
        _isLoading = false;
      });
      widget.onMetadataChanged?.call(
        updatedAt: item.updatedAt,
        historyTotal: _historyPage?.totalItems,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = _cleanError(error);
        _isLoading = false;
      });
    }
  }

  Future<void> _loadHistory({bool forceRefresh = false}) async {
    setState(() {
      _isHistoryLoading = true;
      _historyError = null;
    });
    try {
      final page = await widget.api.getHistory(
        key: _configKey.apiKey,
        limit: _historyPageSize,
        offset: _historyOffset,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _historyPage = page;
        _isHistoryLoading = false;
      });
      widget.onMetadataChanged?.call(
        updatedAt: _loadedItem?.updatedAt,
        historyTotal: page.totalItems,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _historyError = _cleanError(error);
        _isHistoryLoading = false;
      });
    }
  }

  String _cleanError(Object error) {
    final text = error.toString();
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }

  void _onEditorChanged(Map<String, dynamic> nextDraft) {
    setState(() {
      _draftConfig = nextDraft;
      _hasValidPreview = false;
      _previewResult = null;
      _actionError = null;
    });
  }

  Future<void> _runPreview() async {
    if (_isPreviewing || _isSaving || _isLoading) return;
    setState(() {
      _isPreviewing = true;
      _actionError = null;
    });
    try {
      final preview = await widget.api.previewConfig(
        _configKey.apiKey,
        _draftConfig,
      );
      if (!mounted) return;
      setState(() {
        _previewResult = preview;
        _hasValidPreview = true;
        _isPreviewing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _hasValidPreview = false;
        _previewResult = null;
        _actionError = _cleanError(error);
        _isPreviewing = false;
      });
    }
  }

  Future<void> _confirmAndSave() async {
    final preview = _previewResult;
    if (!_hasValidPreview || preview == null || _isSaving) return;

    final confirmedReason = await showDialog<String>(
      context: context,
      builder: (dialogContext) =>
          _ConfirmPostpaidConfigDialog(changedCount: preview.changedCount),
    );

    if (confirmedReason == null || !mounted) return;

    setState(() {
      _isSaving = true;
      _actionError = null;
    });
    try {
      await widget.api.updateConfig(
        _configKey.apiKey,
        preview.proposedConfig,
        reason: confirmedReason,
      );
      if (!mounted) return;
      _historyOffset = 0;
      await _loadAll(forceRefresh: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã cập nhật cấu hình Ví trả sau thành công'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _actionError = _cleanError(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String _formatUpdatedTimestamp(String? raw) {
    final dt = tryParseLocalDateTime(raw);
    if (dt == null) return 'Chưa ghi nhận';
    return formatDateTimeFull(dt);
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = AppColors.getTextSecondary(context);
    final canSave =
        _hasValidPreview &&
        _previewResult != null &&
        !_isLoading &&
        !_isPreviewing &&
        !_isSaving;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_loadedItem != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.getInfoSurface(context),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.getInfoBorder(context)),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AppColors.getPrimaryText(context),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _configKey.description,
                        style: AppTypography.bodySmall(
                          color: AppColors.getTextPrimary(context),
                        ).copyWith(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
                Text(
                  'Cập nhật lúc: ${_formatUpdatedTimestamp(_loadedItem!.updatedAt)}'
                  '${_loadedItem!.updatedByName != null ? ' · Bởi ${_loadedItem!.updatedByName}' : ''}',
                  style: AppTypography.labelSmall(color: textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        if (_isLoading && _loadedItem == null)
          const SystemConfigSectionCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (_loadError != null && _loadedItem == null)
          SystemConfigSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SystemConfigAlertBanner(
                  message: _loadError!,
                  icon: Icons.error_outline,
                  isWarning: true,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _loadAll(forceRefresh: true),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Thử lại'),
                ),
              ],
            ),
          )
        else ...[
          PostpaidConfigEditor(
            config: _draftConfig,
            revision: _formRevision,
            onChanged: _onEditorChanged,
          ),
          const SizedBox(height: 14),

          if (_actionError != null) ...[
            SystemConfigAlertBanner(
              message: _actionError!,
              icon: Icons.error_outline,
              isWarning: true,
            ),
            const SizedBox(height: 12),
          ],

          SystemConfigSectionCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      canSave
                          ? Icons.check_circle_outline_rounded
                          : Icons.touch_app_outlined,
                      size: 18,
                      color: canSave ? AppColors.success : textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        canSave
                            ? 'Bản xem trước hợp lệ (${_previewResult!.changedCount} thay đổi). Bạn có thể lưu cấu hình.'
                            : 'Chỉnh sửa thông số rồi bấm "Xem trước" để mở khóa nút "Lưu cấu hình".',
                        style: AppTypography.bodySmall(
                          color: canSave
                              ? AppColors.getSuccessText(context)
                              : textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('btn-refresh-config'),
                      onPressed: (_isLoading || _isSaving)
                          ? null
                          : () => _loadAll(forceRefresh: true),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.getTextPrimary(context),
                        side: BorderSide(color: AppColors.getBorder(context)),
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppDimensions.borderRadiusMd,
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text(
                        'Tải lại',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    OutlinedButton.icon(
                      key: const Key('btn-preview-config'),
                      onPressed: (_isLoading || _isPreviewing || _isSaving)
                          ? null
                          : _runPreview,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.getInfoSurface(context),
                        foregroundColor: AppColors.getPrimaryText(context),
                        side: BorderSide(
                          color: AppColors.isDark(context)
                              ? AppColors.primary
                              : AppColors.secondary.withValues(alpha: 0.45),
                        ),
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppDimensions.borderRadiusMd,
                        ),
                      ),
                      icon: _isPreviewing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.visibility_outlined, size: 17),
                      label: const Text(
                        'Xem trước',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    FilledButton.icon(
                      key: const Key('btn-save-config'),
                      onPressed: canSave ? _confirmAndSave : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.getActiveSegmentBg(context),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppDimensions.borderRadiusMd,
                        ),
                      ),
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 17),
                      label: const Text(
                        'Lưu cấu hình',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (_previewResult != null) ...[
            const SizedBox(height: 16),
            SystemConfigPreviewCard(preview: _previewResult!),
          ],
        ],

        const SizedBox(height: 16),
        SystemConfigHistoryCard(
          activeKey: _configKey,
          historyPage: _historyPage,
          isLoading: _isHistoryLoading,
          offset: _historyOffset,
          pageSize: _historyPageSize,
          errorMessage: _historyError,
          onRefresh: () => _loadHistory(forceRefresh: true),
          onPrevPage: _historyOffset > 0 && !_isHistoryLoading
              ? () {
                  setState(() {
                    _historyOffset = (_historyOffset - _historyPageSize).clamp(
                      0,
                      1 << 30,
                    );
                  });
                  _loadHistory();
                }
              : null,
          onNextPage: (_historyPage?.hasMore == true) && !_isHistoryLoading
              ? () {
                  setState(() {
                    _historyOffset += _historyPageSize;
                  });
                  _loadHistory();
                }
              : null,
        ),
      ],
    );
  }
}

class _ConfirmPostpaidConfigDialog extends StatefulWidget {
  const _ConfirmPostpaidConfigDialog({required this.changedCount});

  final int changedCount;

  @override
  State<_ConfirmPostpaidConfigDialog> createState() =>
      _ConfirmPostpaidConfigDialogState();
}

class _ConfirmPostpaidConfigDialogState
    extends State<_ConfirmPostpaidConfigDialog> {
  final TextEditingController _reasonCtrl = TextEditingController();
  String? _dialogError;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final border = AppColors.getBorder(context);

    return AlertDialog(
      key: const Key('dialog-confirm-system-config'),
      backgroundColor: AppColors.getSurface(context),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        side: BorderSide(color: border),
      ),
      title: Text(
        'Xác nhận lưu cấu hình Ví trả sau',
        style: AppTypography.titleMedium(color: textPrimary),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SystemConfigAlertBanner(
                message:
                    'Chỉ áp dụng cho lượt kích hoạt Ví trả sau mới và các kỳ chốt sao kê / tính phí tự động sắp tới theo giờ Việt Nam (UTC+7); không hồi tố các kỳ đã chốt.',
                icon: Icons.warning_amber_rounded,
                isWarning: true,
              ),
              const SizedBox(height: 12),
              Text(
                'Số trường thay đổi: ${widget.changedCount}',
                style: AppTypography.bodySmall(color: textSecondary),
              ),
              const SizedBox(height: 12),
              Text(
                'Lý do thay đổi (5–500 ký tự) *',
                style: AppTypography.labelMedium(color: textPrimary),
              ),
              const SizedBox(height: 6),
              TextField(
                key: const Key('input-save-reason'),
                controller: _reasonCtrl,
                maxLines: 3,
                maxLength: 500,
                style: AppTypography.bodyMedium(color: textPrimary),
                onChanged: (_) {
                  if (_dialogError != null) {
                    setState(() => _dialogError = null);
                  }
                },
                decoration: InputDecoration(
                  hintText:
                      'Ví dụ: Điều chỉnh hạn mức mặc định và tỷ lệ phí trễ hạn Ví trả sau...',
                  errorText: _dialogError,
                  filled: true,
                  fillColor: AppColors.getSurfaceMuted(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    borderSide: BorderSide(color: border),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('btn-cancel-save'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          key: const Key('btn-confirm-save'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            final currentReason = _reasonCtrl.text.trim();
            if (currentReason.length < 5 || currentReason.length > 500) {
              setState(() {
                _dialogError = 'Lý do thay đổi phải từ 5 đến 500 ký tự';
              });
              return;
            }
            Navigator.of(context).pop(currentReason);
          },
          child: const Text('Xác nhận lưu'),
        ),
      ],
    );
  }
}
