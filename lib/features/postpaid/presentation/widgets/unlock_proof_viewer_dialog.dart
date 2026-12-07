import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../data/postpaid_admin_api_service.dart';
import '../../models/postpaid_admin_models.dart';
import 'postpaid_ui_helpers.dart';

class UnlockProofViewerDialog extends StatefulWidget {
  const UnlockProofViewerDialog({
    super.key,
    required this.request,
    required this.apiService,
    required this.onReviewed,
  });

  final PostpaidUnlockRequestItem request;
  final PostpaidAdminApiService apiService;
  final VoidCallback onReviewed;

  @override
  State<UnlockProofViewerDialog> createState() =>
      _UnlockProofViewerDialogState();
}

class _UnlockProofViewerDialogState extends State<UnlockProofViewerDialog> {
  final Map<int, Future<Uint8List?>> _imageFutures = {};
  bool _isSubmitting = false;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    for (final idx in widget.request.proofIndexes) {
      _imageFutures[idx] =
          widget.apiService.fetchProofImageBytes(widget.request.id, idx);
    }
  }

  void _retryImage(int idx) {
    setState(() {
      _imageFutures[idx] =
          widget.apiService.fetchProofImageBytes(widget.request.id, idx);
    });
  }

  void _openFullImage(int idx, Uint8List bytes) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: AppColors.getSurface(dialogCtx),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780, maxHeight: 680),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ảnh chứng minh thu nhập #${idx + 1}',
                      style: AppTypography.titleSmall(
                        color: AppColors.getTextPrimary(dialogCtx),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: InteractiveViewer(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Image.memory(bytes, fit: BoxFit.contain),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleDecision({required bool approve}) async {
    if (_isSubmitting) return;
    final reason = await showPostpaidReasonDialog(
      context,
      title: approve
          ? 'Duyệt mở khóa Ví trả sau'
          : 'Từ chối yêu cầu mở khóa',
      subtitle: approve
          ? 'Ví sẽ mở về ACTIVE, giữ nguyên hạn mức đã điều chỉnh (${formatPostpaidVnd(widget.request.currentCreditLimit ?? widget.request.creditLimitSnapshot)}) và giữ bộ đếm quá hạn >= 2.'
          : 'Ví vẫn giữ trạng thái khóa OVERDUE_REPEAT và người dùng có thể nộp hồ sơ bổ sung.',
      confirmLabel: approve ? 'Xác nhận Duyệt' : 'Xác nhận Từ chối',
      isDanger: !approve,
    );
    if (reason == null || !mounted) return;

    setState(() {
      _isSubmitting = true;
      _actionError = null;
    });
    try {
      if (approve) {
        await widget.apiService.approveUnlockRequest(
          widget.request.id,
          reason: reason,
        );
      } else {
        await widget.apiService.rejectUnlockRequest(
          widget.request.id,
          reason: reason,
        );
      }
      if (!mounted) return;
      widget.onReviewed();
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Đã duyệt mở lại chức năng Ví trả sau'
                : 'Đã từ chối hồ sơ mở khóa',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _actionError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request;
    final textPrimary = AppColors.getTextPrimary(context);
    final textSecondary = AppColors.getTextSecondary(context);
    final border = AppColors.getBorder(context);
    final surfaceMuted = AppColors.getSurfaceMuted(context);
    final createdDt = tryParseLocalDateTime(req.createdAt);

    return Dialog(
      key: const Key('dialog-unlock-proof-viewer'),
      backgroundColor: AppColors.getSurface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hồ sơ mở khóa Ví trả sau',
                          style: AppTypography.titleMedium(color: textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${req.fullName ?? '--'} · ${req.phone ?? '--'} · Nộp lúc ${createdDt != null ? formatDateTimeFull(createdDt) : '--'}',
                          style: AppTypography.bodySmall(color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: surfaceMuted,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trạng thái hồ sơ: ${req.status} · Số lần quá hạn: ${req.overdueCountSnapshot} · Hạn mức hiện tại: ${formatPostpaidVnd(req.currentCreditLimit ?? req.creditLimitSnapshot)}',
                      style: AppTypography.labelMedium(color: textPrimary),
                    ),
                    if (req.userNote != null && req.userNote!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Ghi chú của người dùng: ${req.userNote}',
                        style: AppTypography.bodySmall(color: textSecondary),
                      ),
                    ],
                    if (req.adminNote != null && req.adminNote!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Ghi chú xử lý Admin: ${req.adminNote}',
                        style: AppTypography.bodySmall(color: AppColors.primary),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Ảnh chứng minh thu nhập (${req.proofCount} ảnh)',
                style: AppTypography.labelMedium(color: textPrimary),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: req.proofIndexes.isEmpty
                      ? Text(
                          'Không có tệp ảnh đính kèm',
                          style: AppTypography.bodySmall(color: textSecondary),
                        )
                      : Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: req.proofIndexes.map((idx) {
                            return Container(
                              width: 220,
                              height: 180,
                              decoration: BoxDecoration(
                                color: surfaceMuted,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusMd,
                                ),
                                border: Border.all(color: border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: FutureBuilder<Uint8List?>(
                                future: _imageFutures[idx],
                                builder: (context, snap) {
                                  if (snap.connectionState ==
                                      ConnectionState.waiting) {
                                    return const Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    );
                                  }
                                  if (snap.hasError || snap.data == null) {
                                    return Center(
                                      child: TextButton.icon(
                                        onPressed: () => _retryImage(idx),
                                        icon: const Icon(Icons.refresh),
                                        label: const Text('Tải lại'),
                                      ),
                                    );
                                  }
                                  final bytes = snap.data!;
                                  return InkWell(
                                    onTap: () => _openFullImage(idx, bytes),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        Image.memory(bytes, fit: BoxFit.cover),
                                        Positioned(
                                          right: 6,
                                          bottom: 6,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black54,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: const Text(
                                              'Phóng to',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            );
                          }).toList(),
                        ),
                ),
              ),
              if (_actionError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _actionError!,
                  style: AppTypography.bodySmall(color: AppColors.danger),
                ),
              ],
              if (req.status == 'PENDING') ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('btn-unlock-reject'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      onPressed: _isSubmitting
                          ? null
                          : () => _handleDecision(approve: false),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Từ chối'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      key: const Key('btn-unlock-approve'),
                      onPressed: _isSubmitting
                          ? null
                          : () => _handleDecision(approve: true),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Duyệt mở khóa'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
