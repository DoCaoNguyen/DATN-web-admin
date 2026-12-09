import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/audit_logs_api_service.dart';
import '../../models/audit_logs_models.dart';

Future<void> showAuditActionDetailDrawer(
  BuildContext context, {
  required AuditActionLogItem initialItem,
  required AuditLogsApiService apiService,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Đóng chi tiết nhật ký truy vấn',
    barrierColor: Colors.black.withValues(alpha: 0.4),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogCtx, _, _) {
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: Colors.transparent,
          child: AuditActionDetailDrawer(
            initialItem: initialItem,
            apiService: apiService,
          ),
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final offset = Tween<Offset>(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      return SlideTransition(position: offset, child: child);
    },
  );
}

class AuditActionDetailDrawer extends StatefulWidget {
  final AuditActionLogItem initialItem;
  final AuditLogsApiService apiService;

  const AuditActionDetailDrawer({
    super.key,
    required this.initialItem,
    required this.apiService,
  });

  @override
  State<AuditActionDetailDrawer> createState() =>
      _AuditActionDetailDrawerState();
}

class _AuditActionDetailDrawerState extends State<AuditActionDetailDrawer> {
  late AuditActionLogItem _item;
  bool _isLoadingDetail = true;
  String? _detailError;

  @override
  void initState() {
    super.initState();
    _item = widget.initialItem;
    _fetchDetail();
  }

  Future<void> _fetchDetail({bool forceRefresh = false}) async {
    setState(() {
      _isLoadingDetail = true;
      _detailError = null;
    });
    try {
      final detail = await widget.apiService.getActionDetail(
        widget.initialItem.id,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _item = detail;
        _isLoadingDetail = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _detailError = e.toString().replaceFirst('Exception: ', '');
        _isLoadingDetail = false;
      });
    }
  }

  Future<void> _copyText(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  BadgeStatus _outcomeBadgeStatus(String outcome) {
    switch (outcome.toUpperCase()) {
      case 'SUCCESS':
        return BadgeStatus.success;
      case 'ABORTED':
        return BadgeStatus.pending;
      default:
        return BadgeStatus.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final drawerWidth =
        screenWidth < 580 ? screenWidth * 0.94 : AppDimensions.drawerWidth + 40;

    return Container(
      width: drawerWidth,
      height: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        border: Border(
          left: BorderSide(color: AppColors.getBorder(context)),
        ),
        boxShadow: AppDimensions.drawerShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.getBorder(context)),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chi tiết nhật ký truy vấn',
                        style: AppTypography.labelMedium(
                          color: AppColors.getTextSecondary(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _item.actionLabel,
                        style: AppTypography.titleMedium(
                          color: AppColors.getTextPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusBadge(
                            label: _item.outcomeLabel,
                            status: _outcomeBadgeStatus(_item.outcome),
                          ),
                          _InfoChip(label: _item.moduleLabel),
                          _InfoChip(label: _item.categoryLabel),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close,
                    color: AppColors.getTextSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isLoadingDetail)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  if (_detailError != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.getDangerBg(context),
                        borderRadius: AppDimensions.borderRadiusMd,
                        border: Border.all(
                          color: AppColors.getDangerBorder(context),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _detailError!,
                              style: AppTypography.bodySmall(
                                color: AppColors.getDangerText(context),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _fetchDetail(forceRefresh: true),
                            child: const Text('Thử lại'),
                          ),
                        ],
                      ),
                    ),
                  _SectionCard(
                    title: 'THÔNG TIN NGHIỆP VỤ',
                    children: [
                      _DetailRow(
                        label: 'Thời điểm ghi nhận',
                        value: formatDateTimeFull(_item.occurredAt),
                        isMono: true,
                      ),
                      _DetailRow(
                        label: 'Quản trị viên',
                        value: _item.adminEmail.isNotEmpty
                            ? '${_item.adminName} (${_item.adminEmail})'
                            : _item.adminName,
                      ),
                      _DetailRow(
                        label: 'Phân hệ',
                        value: _item.moduleLabel,
                      ),
                      _DetailRow(
                        label: 'Loại thao tác',
                        value: _item.categoryLabel,
                      ),
                      _DetailRow(
                        label: 'Thời gian xử lý',
                        value: '${_item.durationMs} ms',
                        isMono: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: 'THÔNG SỐ KỸ THUẬT & TRUY VẾT',
                    children: [
                      _DetailRow(
                        label: 'Địa chỉ IP nguồn',
                        value: _item.ip ?? 'Chưa ghi nhận',
                        isMono: _item.ip != null,
                        onCopy: _item.ip != null
                            ? () => _copyText('địa chỉ IP', _item.ip!)
                            : null,
                      ),
                      _DetailRow(
                        label: 'Đối tượng mục tiêu',
                        value: _item.displayTargetId ?? 'Không có',
                        isMono:
                            _item.targetId != null &&
                            _item.displayTargetId == _item.targetId,
                        onCopy: _item.targetId != null
                            ? () => _copyText('mã đối tượng', _item.targetId!)
                            : null,
                      ),
                      _DetailRow(
                        label: 'Phương thức yêu cầu',
                        value: _item.displayMethodLabel,
                      ),
                      _DetailRow(
                        label: 'Kết quả phản hồi',
                        value: _item.displayStatusCodeLabel,
                      ),
                      _DetailRow(
                        label: 'Đường dẫn chuẩn hóa',
                        value: _item.route.isNotEmpty ? _item.route : '—',
                        isMono: true,
                      ),
                      _DetailRow(
                        label: 'Trình duyệt / Thiết bị',
                        value: _item.userAgent ?? 'Chưa ghi nhận',
                        isMono: _item.userAgent != null,
                      ),
                      if (_item.emailHash != null)
                        _DetailRow(
                          label: 'Mã băm email đăng nhập',
                          value: _item.emailHash!,
                          isMono: true,
                          onCopy: () =>
                              _copyText('mã băm email', _item.emailHash!),
                        ),
                      _DetailRow(
                        label: 'Mã bản ghi',
                        value: _item.id,
                        isMono: true,
                        onCopy: () => _copyText('mã bản ghi', _item.id),
                      ),
                    ],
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

class _InfoChip extends StatelessWidget {
  final String label;
  const _InfoChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.getBackground(context),
        borderRadius: AppDimensions.borderRadiusSm,
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall(
          color: AppColors.getTextSecondary(context),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getBackground(context),
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: AppTypography.labelMedium(
              color: AppColors.getTextSecondary(context),
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isMono;
  final VoidCallback? onCopy;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isMono = false,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 155,
            child: Text(
              label,
              style: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SelectableText(
              value,
              style: isMono
                  ? AppTypography.monoCode(
                      color: AppColors.getTextPrimary(context),
                      fontSize: 12,
                    )
                  : AppTypography.bodySmall(
                      color: AppColors.getTextPrimary(context),
                    ).copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          if (onCopy != null) ...[
            const SizedBox(width: 6),
            IconButton(
              tooltip: 'Sao chép $label',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              onPressed: onCopy,
              icon: Icon(
                Icons.copy_rounded,
                size: 15,
                color: AppColors.getTextSecondary(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
