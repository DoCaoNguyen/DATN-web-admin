import 'package:flutter/material.dart';
import '../models/admin_change_history_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/date_time_utils.dart';

class AdminChangeHistoryPanel extends StatefulWidget {
  final String entityId;
  final String title;
  final String emptyMessage;
  final Key? panelKey;
  final int refreshTick;
  final int limit;
  final Future<AdminChangeHistoryPage> Function(
    int page,
    int limit,
    bool forceRefresh,
  )
  fetchPage;

  const AdminChangeHistoryPanel({
    super.key,
    required this.entityId,
    this.title = 'LỊCH SỬ THAY ĐỔI HỒ SƠ & TRẠNG THÁI',
    this.emptyMessage = 'Chưa có lịch sử thay đổi hồ sơ hoặc trạng thái nào',
    this.panelKey,
    this.refreshTick = 0,
    this.limit = 10,
    required this.fetchPage,
  });

  @override
  State<AdminChangeHistoryPanel> createState() =>
      _AdminChangeHistoryPanelState();
}

class _AdminChangeHistoryPanelState extends State<AdminChangeHistoryPanel> {
  int _currentPage = 1;
  bool _isLoading = false;
  String? _errorMessage;
  AdminChangeHistoryPage? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AdminChangeHistoryPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entityId != widget.entityId) {
      _currentPage = 1;
      _load();
    } else if (oldWidget.refreshTick != widget.refreshTick) {
      _currentPage = 1;
      _load(forceRefresh: true);
    }
  }

  Future<void> _load({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final res = await widget.fetchPage(
        _currentPage,
        widget.limit,
        forceRefresh,
      );
      if (mounted) {
        setState(() {
          _result = res;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      key: widget.panelKey,
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.manage_history_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.title,
                  style: AppTypography.titleSmall(
                    color: AppColors.getTextPrimary(context),
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (_result != null) ...[
                const SizedBox(width: 8),
                Text(
                  '${_result!.totalItems} sự kiện',
                  style: AppTypography.labelSmall(
                    color: isDark
                        ? const Color(0xFF60A5FA)
                        : AppColors.primary,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ),
            )
          else if (_errorMessage != null)
            Center(
              child: Column(
                children: [
                  Text(
                    _errorMessage!,
                    style: AppTypography.bodySmall(color: AppColors.danger),
                    textAlign: TextAlign.center,
                  ),
                  TextButton.icon(
                    onPressed: () => _load(forceRefresh: true),
                    icon: const Icon(Icons.refresh, size: 15),
                    label: const Text('Thử lại'),
                  ),
                ],
              ),
            )
          else if (_result == null || _result!.items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  widget.emptyMessage,
                  style: AppTypography.bodySmall(
                    color: AppColors.getTextSecondary(context),
                  ),
                ),
              ),
            )
          else ...[
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _result!.items.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 18, color: AppColors.getBorder(context)),
              itemBuilder: (context, idx) {
                final item = _result!.items[idx];
                final summary = item.changeSummary;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.actionLabel,
                            style: AppTypography.bodyMedium(
                              color: AppColors.getTextPrimary(context),
                            ).copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatDateTimeShort(item.createdAt),
                          style: AppTypography.monoCode(
                            color: AppColors.getTextMuted(context),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Admin: ${item.adminName}${item.adminEmail.isNotEmpty ? ' (${item.adminEmail})' : ''}',
                      style: AppTypography.bodySmall(
                        color: AppColors.getTextSecondary(context),
                      ).copyWith(fontSize: 12),
                    ),
                    if (item.reason.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        'Lý do: ${item.reason}',
                        style: AppTypography.bodySmall(
                          color: AppColors.getTextPrimary(context),
                        ).copyWith(fontSize: 12.5),
                      ),
                    ],
                    if (summary.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        summary,
                        style: AppTypography.labelSmall(
                          color: AppColors.getTextMuted(context),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
            if (_result!.totalPages > 1) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _currentPage > 1
                        ? () {
                            setState(() => _currentPage--);
                            _load();
                          }
                        : null,
                    child: const Text('Trang trước'),
                  ),
                  Text(
                    'Trang ${_result!.currentPage}/${_result!.totalPages}',
                    style: AppTypography.bodySmall(
                      color: AppColors.getTextSecondary(context),
                    ),
                  ),
                  TextButton(
                    onPressed: _currentPage < _result!.totalPages
                        ? () {
                            setState(() => _currentPage++);
                            _load();
                          }
                        : null,
                    child: const Text('Trang sau'),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
