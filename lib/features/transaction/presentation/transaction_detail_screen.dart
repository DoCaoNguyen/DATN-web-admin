import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../core/utils/file_download_helper.dart';
import '../data/transaction_api_service.dart';
import '../models/transaction_model.dart';
import 'widgets/reverse_transaction_dialog.dart';
import 'widgets/transaction_receipt_preview_dialog.dart';

class TransactionDetailScreen extends StatefulWidget {
  final TransactionModel transaction;
  final VoidCallback onBack;
  final TransactionApiService? apiService;
  final VoidCallback? onTransactionMutated;
  final Future<void> Function(String transactionId)? onOpenRelatedTransaction;
  final void Function(List<int> bytes, String fileName)? onDownloadReceipt;

  const TransactionDetailScreen({
    super.key,
    required this.transaction,
    required this.onBack,
    this.apiService,
    this.onTransactionMutated,
    this.onOpenRelatedTransaction,
    this.onDownloadReceipt,
  });

  @override
  State<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  /// Tạm vô hiệu hoá chức năng mở tra soát giao dịch trên giao diện quản trị.
  /// Đổi thành `true` khi cần kích hoạt lại luồng mở hồ sơ tra soát.
  static const bool _isOpenDisputeEnabled = false;

  late final TransactionApiService _apiService;
  late TransactionModel _tx;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tx = widget.transaction;
    _apiService = widget.apiService ?? TransactionApiService();
    _fetchDetailIfNeeded();
  }

  @override
  void didUpdateWidget(covariant TransactionDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transaction.id != widget.transaction.id) {
      _tx = widget.transaction;
      _errorMessage = null;
      _fetchDetailIfNeeded();
    }
  }

  Future<void> _fetchDetailIfNeeded() async {
    // If balance detail is missing and it's a real backend transaction ID, fetch fresh full detail from API
    if (_tx.sourceUser?.balanceBefore == null &&
        _tx.id.isNotEmpty &&
        !_tx.id.startsWith('TXN-')) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        final fullTx = await _apiService.getTransactionDetail(_tx.id);
        if (mounted) {
          setState(() {
            _tx = fullTx;
            _isLoading = false;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _errorMessage = e.toString();
            _isLoading = false;
          });
        }
      }
    }
  }

  Future<void> _refreshTransactionDetail() async {
    if (_tx.id.isEmpty) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final fullTx = await _apiService.getTransactionDetail(
        _tx.id,
        forceRefresh: true,
      );
      if (mounted) {
        setState(() {
          _tx = fullTx;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showReverseTransactionDialog() async {
    final result = await showDialog<AdminReversalResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReverseTransactionDialog(
        transaction: _tx,
        apiService: _apiService,
      ),
    );
    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Hoàn tiền thanh toán Merchant thành công! Đã tạo giao dịch bù trừ ${result.transactionId}',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      widget.onTransactionMutated?.call();
      await _refreshTransactionDetail();
    }
  }

  Future<void> _showReceiptPreviewDialog() async {
    String? downloadedFileName;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => TransactionReceiptPreviewDialog(
        transaction: _tx,
        onSaveAsPdf: () async {
          final res = await _apiService.downloadReceiptPdf(_tx.id);
          downloadedFileName = res.fileName;
          final downloader = widget.onDownloadReceipt;
          if (downloader != null) {
            downloader(res.bytes, res.fileName);
          } else {
            triggerBrowserDownload(
              res.bytes,
              res.fileName,
              mimeType: 'application/pdf',
            );
          }
        },
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã tải xuống biên nhận PDF (${downloadedFileName ?? 'bien-nhan-${_tx.id}.pdf'}).',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          width: 440,
        ),
      );
    }
  }

  Future<void> _handleOpenRelatedTransaction(String relatedTxId) async {
    if (relatedTxId.isEmpty) return;
    if (widget.onOpenRelatedTransaction != null) {
      await widget.onOpenRelatedTransaction!(relatedTxId);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final relatedTx = await _apiService.getTransactionDetail(
        relatedTxId,
        forceRefresh: true,
      );
      if (mounted) {
        setState(() {
          _tx = relatedTx;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleOpenDisputePressed() async {
    if (!_isOpenDisputeEnabled) {
      _showOpenDisputeUnderDevelopmentNotice();
      return;
    }
    await _showOpenDisputeDialog();
  }

  void _showOpenDisputeUnderDevelopmentNotice() {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.white, size: 18),
              SizedBox(width: 10),
              Expanded(
                child: Text('Tính năng đang được phát triển'),
              ),
            ],
          ),
          backgroundColor: AppColors.slate700,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          width: 340,
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusSm,
          ),
        ),
      );
  }

  Future<void> _showOpenDisputeDialog() async {
    final messenger = ScaffoldMessenger.of(context);
    String selectedType = 'BALANCE_MISMATCH';
    final reasonController = TextEditingController();
    final authRefController = TextEditingController();
    final noteController = TextEditingController();
    bool isSubmitting = false;
    String? submitError;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (sbContext, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.getSurface(sbContext),
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusMd,
              ),
              title: Row(
                children: [
                  const Icon(Icons.gavel_outlined, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Mở hồ sơ tra soát giao dịch',
                    style: AppTypography.titleMedium(
                      color: AppColors.getTextPrimary(sbContext),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (submitError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppColors.getDangerBg(sbContext),
                            borderRadius: AppDimensions.borderRadiusSm,
                            border: Border.all(
                              color: AppColors.getDangerBorder(sbContext),
                            ),
                          ),
                          child: Text(
                            submitError!,
                            style: AppTypography.bodySmall(
                              color: AppColors.getDangerText(sbContext),
                            ),
                          ),
                        ),
                      ],
                      Text(
                        'Loại sự cố / yêu cầu tra soát:',
                        style: AppTypography.labelMedium(
                          color: AppColors.getTextSecondary(sbContext),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.getSurface(sbContext),
                          borderRadius: AppDimensions.borderRadiusSm,
                          border: Border.all(
                            color: AppColors.getBorderStrong(sbContext),
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            dropdownColor: AppColors.getSurface(sbContext),
                            value: selectedType,
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => selectedType = val);
                              }
                            },
                            items: const [
                              DropdownMenuItem(value: 'BALANCE_MISMATCH', child: Text('Sai lệch số dư')),
                              DropdownMenuItem(value: 'MISSING_SNAPSHOT', child: Text('Thiếu ảnh chụp số dư')),
                              DropdownMenuItem(value: 'STUCK_PENDING', child: Text('Giao dịch treo quá hạn')),
                              DropdownMenuItem(value: 'CUSTOMER_COMPLAINT', child: Text('Khách hàng khiếu nại')),
                              DropdownMenuItem(value: 'OTHER', child: Text('Khác')),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Lý do mở tra soát (*):',
                        style: AppTypography.labelMedium(
                          color: AppColors.getTextSecondary(sbContext),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: reasonController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          hintText: 'Nhập lý do hoặc nội dung tiếp nhận tra soát...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Mã tham chiếu / Số biên bản ủy quyền (tùy chọn):',
                        style: AppTypography.labelMedium(
                          color: AppColors.getTextSecondary(sbContext),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: authRefController,
                        decoration: const InputDecoration(
                          hintText: 'Ví dụ: DSP-2026-001 hoặc CV-102/NH',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Ghi chú chi tiết:',
                        style: AppTypography.labelMedium(
                          color: AppColors.getTextSecondary(sbContext),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: noteController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          hintText: 'Ghi chú bổ sung phục vụ đối soát...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final reason = reasonController.text.trim();
                          if (reason.isEmpty) {
                            setDialogState(() => submitError = 'Vui lòng nhập lý do mở tra soát');
                            return;
                          }
                          setDialogState(() {
                            isSubmitting = true;
                            submitError = null;
                          });
                          try {
                            await _apiService.openDispute(
                              transactionId: _tx.id,
                              disputeType: selectedType,
                              reason: reason,
                              authorizationReference: authRefController.text.trim().isEmpty ? null : authRefController.text.trim(),
                              note: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
                            );
                            if (dialogCtx.mounted) {
                              Navigator.of(dialogCtx).pop();
                            }
                            await _refreshTransactionDetail();
                            if (mounted) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Mở hồ sơ tra soát thành công.'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() {
                              isSubmitting = false;
                              submitError = e.toString();
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(isSubmitting ? 'Đang lưu...' : 'Mở hồ sơ'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showAppendDisputeEventDialog({required bool isResolve}) async {
    final messenger = ScaffoldMessenger.of(context);
    final activeDisputeId = _tx.dispute?.activeDisputeId;
    if (activeDisputeId == null || activeDisputeId.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Không tìm thấy định danh hồ sơ tra soát đang hoạt động.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    String selectedStatus = 'INVESTIGATING';
    String selectedResolution = 'VALID_TRANSACTION';
    final reasonController = TextEditingController();
    final noteController = TextEditingController();
    bool isSubmitting = false;
    String? submitError;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (sbContext, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.getSurface(sbContext),
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusMd,
              ),
              title: Row(
                children: [
                  Icon(isResolve ? Icons.task_alt : Icons.update,
                      color: isResolve ? AppColors.success : AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    isResolve ? 'Kết luận và đóng hồ sơ tra soát' : 'Cập nhật tiến độ tra soát',
                    style: AppTypography.titleMedium(
                      color: AppColors.getTextPrimary(sbContext),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (submitError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppColors.getDangerBg(sbContext),
                            borderRadius: AppDimensions.borderRadiusSm,
                            border: Border.all(
                              color: AppColors.getDangerBorder(sbContext),
                            ),
                          ),
                          child: Text(
                            submitError!,
                            style: AppTypography.bodySmall(
                              color: AppColors.getDangerText(sbContext),
                            ),
                          ),
                        ),
                      ],
                      if (!isResolve) ...[
                        Text(
                          'Trạng thái cập nhật:',
                          style: AppTypography.labelMedium(
                            color: AppColors.getTextSecondary(sbContext),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.getSurface(sbContext),
                            borderRadius: AppDimensions.borderRadiusSm,
                            border: Border.all(
                              color: AppColors.getBorderStrong(sbContext),
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              dropdownColor: AppColors.getSurface(sbContext),
                              value: selectedStatus,
                              onChanged: (val) {
                                if (val != null) {
                                  setDialogState(() => selectedStatus = val);
                                }
                              },
                              items: const [
                                DropdownMenuItem(value: 'INVESTIGATING', child: Text('Đang xác minh')),
                                DropdownMenuItem(value: 'OPEN', child: Text('Đang mở')),
                              ],
                            ),
                          ),
                        ),
                      ] else ...[
                        Text(
                          'Kết quả kết luận (*):',
                          style: AppTypography.labelMedium(
                            color: AppColors.getTextSecondary(sbContext),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.getSurface(sbContext),
                            borderRadius: AppDimensions.borderRadiusSm,
                            border: Border.all(
                              color: AppColors.getBorderStrong(sbContext),
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              dropdownColor: AppColors.getSurface(sbContext),
                              value: selectedResolution,
                              onChanged: (val) {
                                if (val != null) {
                                  setDialogState(() => selectedResolution = val);
                                }
                              },
                              items: const [
                                DropdownMenuItem(value: 'VALID_TRANSACTION', child: Text('Giao dịch hợp lệ')),
                                DropdownMenuItem(value: 'CONFIRMED_DISCREPANCY', child: Text('Xác nhận có sai lệch')),
                                DropdownMenuItem(value: 'REJECTED', child: Text('Bác bỏ khiếu nại')),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text(
                        isResolve ? 'Nội dung kết luận (*):' : 'Lý do / Tiến độ xác minh (*):',
                        style: AppTypography.labelMedium(
                          color: AppColors.getTextSecondary(sbContext),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: reasonController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: isResolve
                              ? 'Nhập căn cứ và kết quả xử lý...'
                              : 'Nhập ghi chú tiến độ xác minh...',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Ghi chú chi tiết thêm:',
                        style: AppTypography.labelMedium(
                          color: AppColors.getTextSecondary(sbContext),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: noteController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          hintText: 'Ghi chú kỹ thuật bổ sung...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final reason = reasonController.text.trim();
                          if (reason.isEmpty) {
                            setDialogState(() => submitError = 'Vui lòng nhập nội dung xử lý');
                            return;
                          }
                          setDialogState(() {
                            isSubmitting = true;
                            submitError = null;
                          });
                          try {
                            await _apiService.appendDisputeEvent(
                              transactionId: _tx.id,
                              disputeId: activeDisputeId,
                              action: isResolve ? 'DISPUTE_RESOLVED' : 'DISPUTE_UPDATED',
                              disputeStatus: isResolve ? 'RESOLVED' : selectedStatus,
                              resolutionResult: isResolve ? selectedResolution : null,
                              reason: reason,
                              note: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
                            );
                            if (dialogCtx.mounted) {
                              Navigator.of(dialogCtx).pop();
                            }
                            await _refreshTransactionDetail();
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(isResolve
                                      ? 'Đã kết luận và đóng hồ sơ tra soát.'
                                      : 'Đã cập nhật tiến độ tra soát.'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() {
                              isSubmitting = false;
                              submitError = e.toString();
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isResolve ? AppColors.success : AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(isSubmitting ? 'Đang lưu...' : (isResolve ? 'Đóng hồ sơ' : 'Cập nhật')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _formatVnd(num value) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return '${formatter.format(value)} đ';
  }

  String _formatAmountInWords(num amount) {
    final int n = amount.toInt();
    if (n <= 0) return 'Không đồng';

    final units = ['', 'một', 'hai', 'ba', 'bốn', 'năm', 'sáu', 'bảy', 'tám', 'chín'];

    String readThreeDigits(int number, bool hasHigher) {
      int h = number ~/ 100;
      int t = (number % 100) ~/ 10;
      int u = number % 10;
      if (h == 0 && t == 0 && u == 0) return '';

      StringBuffer sb = StringBuffer();
      if (h > 0 || hasHigher) {
        sb.write('${units[h]} trăm ');
      }

      if (t > 1) {
        sb.write('${units[t]} mươi ');
        if (u == 1) {
          sb.write('mốt ');
        } else if (u == 5) {
          sb.write('lăm ');
        } else if (u > 0) {
          sb.write('${units[u]} ');
        }
      } else if (t == 1) {
        sb.write('mười ');
        if (u == 5) {
          sb.write('lăm ');
        } else if (u > 0) {
          sb.write('${units[u]} ');
        }
      } else {
        if (u > 0) {
          if (h > 0 || hasHigher) sb.write('lẻ ');
          sb.write('${units[u]} ');
        }
      }
      return sb.toString().trim();
    }

    final scales = ['', 'nghìn', 'triệu', 'tỷ', 'nghìn tỷ'];
    int temp = n;
    List<int> groups = [];
    while (temp > 0) {
      groups.add(temp % 1000);
      temp ~/= 1000;
    }

    List<String> parts = [];
    for (int i = groups.length - 1; i >= 0; i--) {
      int g = groups[i];
      if (g > 0) {
        String r = readThreeDigits(g, i < groups.length - 1);
        if (r.isNotEmpty) {
          if (scales[i].isNotEmpty) {
            parts.add('$r ${scales[i]}');
          } else {
            parts.add(r);
          }
        }
      }
    }

    String result = parts.join(' ').trim();
    if (result.isEmpty) return 'Không đồng';
    result = '${result[0].toUpperCase()}${result.substring(1)} đồng';
    return result;
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label: $text'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        width: 380,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = formatDateTimeFull(_tx.createdAt);

    final amountStr = _formatVnd(_tx.amount);
    final amountWords = _formatAmountInWords(_tx.amount);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Breadcrumbs & Top Action Buttons
          _buildBreadcrumbAndActions(context),

          const SizedBox(height: 16),

          // 2. Loading linear bar if fetching detail in background
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(
                backgroundColor: AppColors.getSurfaceMuted(context),
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                minHeight: 3,
              ),
            ),

          // 3. Error Banner (if fetch failed)
          if (_errorMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.getDangerBg(context),
                borderRadius: AppDimensions.borderRadiusSm,
                border: Border.all(color: AppColors.getDangerBorder(context)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Lỗi cập nhật chi tiết: $_errorMessage',
                      style: AppTypography.bodySmall(
                        color: AppColors.getDangerText(context),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _fetchDetailIfNeeded,
                    child: const Text('Tải lại'),
                  ),
                ],
              ),
            ),

          // 4. Hero Overview Banner
          _buildHeroBanner(formattedDate, amountStr, amountWords),

          // 4b. Reversal Bi-directional Link Banner (if reversed or is reversal)
          if (_tx.reversalInfo != null) ...[
            const SizedBox(height: 16),
            _buildReversalLinkBanner(_tx.reversalInfo!),
          ],

          // 4c. Postpaid Refund Summary Banner (for PAYMENT paid via Ví trả sau)
          if (_tx.postpaidRefund?.isPostpaidPayment ?? false) ...[
            const SizedBox(height: 16),
            _buildPostpaidRefundCard(_tx.postpaidRefund!),
          ],

          // 5. Thẻ Kiểm tra tính toàn vẹn giao dịch (Integrity & Anomalies)
          const SizedBox(height: 20),
          _buildIntegrityCheckCard(),

          // 6. Admin Intervention Alert Card (if present)
          if (_tx.adminIntervention != null) ...[
            const SizedBox(height: 20),
            _buildAdminInterventionCard(_tx.adminIntervention!),
          ],

          // 7. Khối Hồ sơ tra soát giao dịch (Dispute Management)
          const SizedBox(height: 20),
          _buildDisputeSection(),

          const SizedBox(height: 20),

          // 8. Two-Column Body: Left (Business Details) & Right (Financial Breakdown & Audit)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column (flex: 6)
              Expanded(flex: 6, child: _buildLeftInfoPanel(formattedDate)),

              const SizedBox(width: 20),

              // Right Column (flex: 4)
              Expanded(flex: 4, child: _buildRightAuditPanel(formattedDate)),
            ],
          ),

          const SizedBox(height: 20),

          // 7. Bottom Integrity Audit Bar
          _buildAuditFooterBar(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. Breadcrumbs & Action Buttons
  // ---------------------------------------------------------------------------
  Widget _buildBreadcrumbAndActions(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: widget.onBack,
              borderRadius: AppDimensions.borderRadiusSm,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.arrow_back,
                      size: 16,
                      color: AppColors.getTextSecondary(context),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Danh sách giao dịch',
                      style: AppTypography.bodySmall(
                        color: AppColors.getTextSecondary(context),
                      ).copyWith(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
            Text(
              '  /  ${_tx.id}',
              style: AppTypography.monoCode(
                color: AppColors.getTextMuted(context),
                fontSize: 12,
              ),
            ),
          ],
        ),

        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _buildReversalActionButton(),
            OutlinedButton.icon(
              onPressed: () => _copyToClipboard(_tx.id, 'Mã giao dịch'),
              icon: const Icon(Icons.copy_outlined, size: 14),
              label: const Text('Sao chép mã GD'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.getTextPrimary(context),
                backgroundColor: AppColors.getSurface(context),
                side: BorderSide(color: AppColors.getBorderStrong(context)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusSm,
                ),
                textStyle: AppTypography.bodySmall().copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            ElevatedButton.icon(
              key: const ValueKey('tx_print_receipt_pdf_button'),
              onPressed: _showReceiptPreviewDialog,
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 15),
              label: const Text('In biên nhận (PDF)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusSm,
                ),
                textStyle: AppTypography.bodySmall().copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildReversalActionButton() {
    final eligibility = _tx.reversalEligibility;
    final canReverse = (eligibility?.eligible ?? false) && !_isLoading;
    final tooltipMessage = canReverse
        ? 'Hoàn 100% giá trị giao dịch thanh toán Merchant cho khách hàng'
        : (eligibility?.reason ??
            'Chỉ hỗ trợ hoàn tiền cho giao dịch thanh toán Merchant đủ điều kiện');

    return Tooltip(
      message: tooltipMessage,
      child: OutlinedButton.icon(
        key: const ValueKey('reverse_tx_action_button'),
        onPressed: canReverse ? _showReverseTransactionDialog : null,
        icon: const Icon(Icons.currency_exchange_rounded, size: 15),
        label: const Text('Hoàn tiền giao dịch'),
        style: OutlinedButton.styleFrom(
          foregroundColor: canReverse
              ? AppColors.danger
              : AppColors.getTextMuted(context),
          backgroundColor: canReverse
              ? AppColors.getDangerBg(context)
              : AppColors.getSurfaceMuted(context),
          side: BorderSide(
            color: canReverse
                ? AppColors.getDangerBorder(context)
                : AppColors.getBorder(context),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusSm,
          ),
          textStyle:
              AppTypography.bodySmall().copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildPostpaidRefundCard(PostpaidRefundInfoModel info) {
    return Container(
      key: const ValueKey('postpaid_refund_status_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getWarningBg(context),
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.getWarningBorder(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.credit_card_rounded,
                color: AppColors.warning,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'THANH TOÁN BẰNG VÍ TRẢ SAU · TRẠNG THÁI HOÀN TIỀN',
                style: AppTypography.labelSmall(
                  color: AppColors.getWarningText(context),
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Gốc: ${_formatVnd(info.originalAmount)} · '
            'Đã hoàn: ${_formatVnd(info.refundedAmount)} (${info.refundCount} lần) · '
            'Còn có thể hoàn: ${_formatVnd(info.remainingRefundable)}',
            style: AppTypography.bodySmall(
              color: AppColors.getTextPrimary(context),
            ).copyWith(fontWeight: FontWeight.w600),
          ),
          if ((info.buyerName ?? '').isNotEmpty || (info.buyerPhone ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Khách hàng Ví trả sau: ${info.buyerName ?? 'Khách hàng'}'
              '${(info.buyerPhone ?? '').isNotEmpty ? ' (${info.buyerPhone})' : ''}',
              style: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ).copyWith(fontSize: 12),
            ),
          ],
          if (!info.eligible && (info.reason ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              info.reason!,
              style: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ).copyWith(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReversalLinkBanner(ReversalInfoModel info) {
    final isReversalTx = info.isReversalTransaction;
    final isDark = AppColors.isDark(context);
    final title = isReversalTx
        ? 'GIAO DỊCH BÙ TRỪ HOÀN TIỀN THANH TOÁN MERCHANT'
        : 'GIAO DỊCH MERCHANT ĐÃ ĐƯỢC HOÀN TIỀN TOÀN BỘ';
    final subtitle = isReversalTx
        ? 'Giao dịch này được tạo để hoàn tiền toàn phần cho giao dịch thanh toán Merchant ${info.originalTransactionId}.'
        : 'Đã phát sinh giao dịch bù trừ ${info.reversalTransactionId} khấu trừ ví Merchant để hoàn tiền cho khách hàng.';
    final buttonLabel =
        isReversalTx ? 'Xem giao dịch gốc' : 'Xem giao dịch bù trừ';

    return Container(
      key: const ValueKey('reversal_link_banner'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isReversalTx
            ? (isDark
                ? AppColors.primary.withValues(alpha: 0.16)
                : const Color(0xFFEFF6FF))
            : AppColors.getDangerBg(context),
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(
          color: isReversalTx
              ? (isDark
                  ? AppColors.primary.withValues(alpha: 0.35)
                  : const Color(0xFFBFDBFE))
              : AppColors.getDangerBorder(context),
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isReversalTx
                    ? Icons.swap_horiz_rounded
                    : Icons.history_toggle_off_rounded,
                color: isReversalTx ? AppColors.primary : AppColors.danger,
                size: 22,
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.labelSmall(
                        color: isReversalTx
                            ? (isDark
                                ? const Color(0xFF60A5FA)
                                : AppColors.primaryBlue)
                            : AppColors.getDangerText(context),
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTypography.bodySmall(
                        color: AppColors.getTextPrimary(context),
                      ),
                    ),
                    if (info.reason.isNotEmpty || info.disputeId != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (info.reason.isNotEmpty) 'Lý do: ${info.reason}',
                          if (info.disputeId != null)
                            'Tra soát: ${info.disputeId}',
                        ].join(' · '),
                        style: AppTypography.bodySmall(
                          color: AppColors.getTextSecondary(context),
                        ).copyWith(fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          OutlinedButton.icon(
            key: const ValueKey('reversal_navigate_related_button'),
            onPressed: info.relatedTransactionId.isEmpty
                ? null
                : () => _handleOpenRelatedTransaction(info.relatedTransactionId),
            icon: const Icon(Icons.open_in_new, size: 14),
            label: Text('$buttonLabel (${info.relatedTransactionId})'),
            style: OutlinedButton.styleFrom(
              foregroundColor: isReversalTx
                  ? (isDark ? const Color(0xFF60A5FA) : AppColors.primary)
                  : AppColors.getDangerText(context),
              backgroundColor: AppColors.getSurface(context),
              side: BorderSide(
                color: isReversalTx
                    ? const Color(0xFF93C5FD)
                    : AppColors.getDangerBorder(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Hero Overview Banner
  // ---------------------------------------------------------------------------
  Widget _buildHeroBanner(
    String formattedDate,
    String amountStr,
    String amountWords,
  ) {
    final isDark = AppColors.isDark(context);
    Color statusBg;
    Color statusBorder;
    Color statusText;
    Color statusDot;

    switch (_tx.status) {
      case TransactionStatus.success:
        statusBg = AppColors.getSuccessBg(context);
        statusBorder = AppColors.getSuccessBorder(context);
        statusText = AppColors.getSuccessText(context);
        statusDot = AppColors.success;
        break;
      case TransactionStatus.pending:
        statusBg = AppColors.getWarningBg(context);
        statusBorder = AppColors.getWarningBorder(context);
        statusText = AppColors.getWarningText(context);
        statusDot = const Color(0xFFF59E0B);
        break;
      case TransactionStatus.failed:
        statusBg = AppColors.getDangerBg(context);
        statusBorder = AppColors.getDangerBorder(context);
        statusText = AppColors.getDangerText(context);
        statusDot = AppColors.danger;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.getBorder(context)),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      child: Wrap(
        spacing: 20,
        runSpacing: 16,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Left side: TXN Code, Status badge, Subtitle
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(
                        alpha: isDark ? 0.2 : 0.08,
                      ),
                      borderRadius: AppDimensions.borderRadiusSm,
                    ),
                    child: Text(
                      'GIAO DỊCH',
                      style: AppTypography.monoCode(
                        color: isDark
                            ? const Color(0xFF60A5FA)
                            : AppColors.primary,
                        fontSize: 11,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    _tx.id,
                    style: AppTypography.monoCode(
                      color: isDark
                          ? const Color(0xFF60A5FA)
                          : AppColors.primary,
                      fontSize: 20,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  // Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: AppDimensions.borderRadiusSm,
                      border: Border.all(color: statusBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: statusDot,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _tx.status.label,
                          style: AppTypography.labelMedium(
                            color: statusText,
                          ).copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.swap_horiz,
                        size: 16,
                        color: AppColors.getTextSecondary(context),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Loại giao dịch: ${_tx.displayTypeLabel}',
                        style: AppTypography.bodySmall(
                          color: AppColors.getTextSecondary(context),
                        ),
                      ),
                      if (_tx.isPostpaidTransaction) ...[
                        const SizedBox(width: 8),
                        Container(
                          key: const ValueKey('tx_detail_postpaid_tag'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.getWarningBg(context),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: AppColors.getWarningBorder(context),
                            ),
                          ),
                          child: Text(
                            'Ví trả sau',
                            style: AppTypography.labelSmall(
                              color: AppColors.getWarningText(context),
                            ).copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    '•',
                    style: TextStyle(color: AppColors.getTextMuted(context)),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 15,
                        color: AppColors.getTextSecondary(context),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formattedDate,
                        style: AppTypography.bodySmall(
                          color: AppColors.getTextSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Right side: SỐ TIỀN THANH TOÁN
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'SỐ TIỀN GIAO DỊCH',
                style: AppTypography.labelMedium(
                  color: AppColors.getTextSecondary(context),
                ).copyWith(letterSpacing: 0.5),
              ),
              const SizedBox(height: 4),
              Text(
                amountStr,
                key: const ValueKey('tx_detail_hero_amount'),
                style: AppTypography.currencyKpi(
                  color: _tx.status == TransactionStatus.failed
                      ? AppColors.getTextMuted(context)
                      : AppColors.getTextPrimary(context),
                ).copyWith(fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                amountWords,
                style: AppTypography.bodySmall(
                  color: AppColors.getTextSecondary(context),
                ).copyWith(fontStyle: FontStyle.italic, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Admin Intervention Alert Card
  // ---------------------------------------------------------------------------
  Widget _buildAdminInterventionCard(AdminInterventionModel intervention) {
    final isDark = AppColors.isDark(context);
    final labelColor = AppColors.getWarningText(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getWarningBg(context),
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.getWarningBorder(context)),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFFD97706).withValues(alpha: 0.25)
                      : const Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.admin_panel_settings_rounded,
                  size: 20,
                  color: labelColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'BẰNG CHỨNG CAN THIỆP CỦA QUẢN TRỊ VIÊN',
                  style: AppTypography.titleSmall(color: labelColor)
                      .copyWith(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFFD97706).withValues(alpha: 0.25)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.getWarningBorder(context)),
                ),
                child: Text(
                  intervention.action,
                  style: AppTypography.monoCode(
                    color: labelColor,
                    fontSize: 11,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: AppColors.getWarningBorder(context), height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'QUẢN TRỊ VIÊN THỰC HIỆN',
                      style: AppTypography.labelSmall(color: labelColor),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${intervention.adminName} (${intervention.adminEmail})',
                      style: AppTypography.bodySmall(
                        color: AppColors.getTextPrimary(context),
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      intervention.action == 'ADMIN_OP_REVERSAL'
                          ? 'GIAO DỊCH GỐC / TRA SOÁT LIÊN KẾT'
                          : 'MÃ PHIẾU / QUYẾT ĐỊNH ỦY QUYỀN',
                      style: AppTypography.labelSmall(color: labelColor),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      intervention.action == 'ADMIN_OP_REVERSAL'
                          ? [
                              'Gốc: ${intervention.originalTransactionId ?? "N/A"}',
                              if (intervention.disputeId != null)
                                'Tra soát: ${intervention.disputeId}',
                            ].join(' · ')
                          : (intervention.authorizationReference ??
                              'Không có số ủy quyền'),
                      style: AppTypography.monoCode(
                        color: isDark
                            ? const Color(0xFF60A5FA)
                            : AppColors.primary,
                        fontSize: 12,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LÝ DO GIẢI TRÌNH NGHIỆP VỤ',
                style: AppTypography.labelSmall(color: labelColor),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.getSurface(context),
                  borderRadius: AppDimensions.borderRadiusSm,
                  border: Border.all(color: AppColors.getWarningBorder(context)),
                ),
                child: Text(
                  intervention.reason?.isNotEmpty == true
                      ? intervention.reason!
                      : 'Không có lý do giải trình đi kèm.',
                  style: AppTypography.bodySmall(
                    color: AppColors.getTextPrimary(context),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Left Column Panel: Business Details (Source & Destination)
  // ---------------------------------------------------------------------------
  Widget _buildLeftInfoPanel(String formattedDate) {
    final isDark = AppColors.isDark(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.getBorder(context)),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Block 1: Thông tin giao dịch hệ thống
          Row(
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Thông tin giao dịch hệ thống',
                  style: AppTypography.titleSmall(
                    color: AppColors.getTextPrimary(context),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1D4ED8).withValues(alpha: 0.25)
                      : const Color(0xFFEFF6FF),
                  borderRadius: AppDimensions.borderRadiusSm,
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF3B82F6).withValues(alpha: 0.45)
                        : const Color(0xFFBFDBFE),
                  ),
                ),
                child: Text(
                  _tx.initiatedBy.isAdmin ? 'Admin can thiệp' : 'Người dùng khởi tạo',
                  style: AppTypography.labelMedium(
                    color: isDark
                        ? const Color(0xFF60A5FA)
                        : const Color(0xFF1D4ED8),
                  ).copyWith(fontSize: 11),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          _buildInfoRow(
            leftLabel: 'MÃ GIAO DỊCH HỆ THỐNG',
            leftValueWidget: _buildCopyableValue(text: _tx.id, isCode: true),
            rightLabel: 'KHÓA CHỐNG TRÙNG',
            rightValueWidget: _buildCopyableValue(
              text: _tx.idempotencyKey ?? 'Không áp dụng',
              isCode: true,
              isBlue: true,
            ),
          ),
          const SizedBox(height: 14),
          _buildInfoRow(
            leftLabel: 'PHƯƠNG THỨC GIAO DỊCH',
            leftValue: _tx.paymentMethod,
            rightLabel: 'THỜI GIAN GHI NHẬN HỆ THỐNG',
            rightValue: formattedDate,
          ),
          const SizedBox(height: 14),
          _buildInfoRow(
            leftLabel: 'NỘI DUNG GIAO DỊCH',
            leftValue: _tx.description.isNotEmpty ? _tx.description : 'Không có lời nhắn',
            rightLabel: 'NGUỒN THỰC HIỆN',
            rightValue: _tx.initiatedBy.isAdmin
                ? 'Quản trị viên (${_tx.initiatedBy.adminName ?? "Admin"})'
                : 'Người dùng tự thực hiện',
          ),

          const SizedBox(height: 20),
          Divider(color: AppColors.getBorder(context), height: 1),
          const SizedBox(height: 20),

          Row(
            children: [
              const Icon(Icons.people_alt_outlined, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'THÔNG TIN CÁC BÊN THAM GIA',
                  style: AppTypography.titleSmall(
                    color: AppColors.getTextPrimary(context),
                  ).copyWith(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Block 2: Bên gửi / Nguồn tiền
          _buildSourcePanelBlock(),

          const SizedBox(height: 20),
          Divider(color: AppColors.getBorder(context), height: 1),
          const SizedBox(height: 20),

          // Block 3: Bên nhận / Đích đến
          _buildDestinationPanelBlock(),
        ],
      ),
    );
  }

  Widget _buildSourcePanelBlock() {
    final isDark = AppColors.isDark(context);
    final accentBlue = isDark ? const Color(0xFF60A5FA) : AppColors.primary;
    switch (_tx.type) {
      case TransactionType.topup:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance_outlined, size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'Nguồn tiền (Ngân hàng liên kết)',
                  style: AppTypography.titleSmall(
                    color: AppColors.getTextPrimary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _buildInfoRow(
              leftLabel: 'TÊN NGÂN HÀNG',
              leftValue: _tx.bankInfo?.bankName ?? 'Ngân hàng liên kết',
              leftIsBold: true,
              rightLabel: 'MÃ NGÂN HÀNG',
              rightValueWidget: Text(
                _tx.bankInfo?.bankCode ?? 'N/A',
                style: AppTypography.monoCode(color: accentBlue, fontSize: 13)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 14),
            _buildInfoRow(
              leftLabel: 'SỐ TÀI KHOẢN NGUỒN',
              leftValueWidget: Text(
                _tx.bankInfo?.accountNumber ?? 'N/A',
                style: AppTypography.monoCode(
                  color: AppColors.getTextPrimary(context),
                  fontSize: 13,
                ),
              ),
              rightLabel: 'LOẠI NGUỒN TIỀN',
              rightValue: 'Tài khoản thanh toán nội địa',
            ),
          ],
        );

      case TransactionType.withdraw:
      case TransactionType.transfer:
      case TransactionType.payment:
        final source = _tx.sourceUser;
        final title = _tx.isRefundTransaction
            ? 'Bên hoàn tiền (Merchant)'
            : (_tx.type == TransactionType.payment
                ? 'Khách hàng thanh toán (Ví nguồn)'
                : 'Người gửi (Ví nguồn)');
        final isPostpaidPurchaseSource =
            _tx.type == TransactionType.payment && _tx.isPostpaidPurchase;

        if (isPostpaidPurchaseSource) {
          final buyerName = _tx.postpaidBuyerName ?? 'Chưa cập nhật';
          final buyerPhone = _tx.postpaidBuyerPhone ?? 'Chưa cập nhật';
          final buyerId = _tx.postpaidBuyerId ?? 'N/A';
          final poolName = source?.fullName.isNotEmpty == true
              ? source!.fullName
              : (_tx.senderName.isNotEmpty
                  ? _tx.senderName
                  : 'SYSTEM_POSTPAID_WALLET');
          final poolPhone = source?.phone.isNotEmpty == true
              ? source!.phone
              : (_tx.senderPhone.isNotEmpty ? _tx.senderPhone : 'SYS_BNPL_1');
          final poolId = source?.id.isNotEmpty == true ? source!.id : 'N/A';

          return Column(
            key: const ValueKey('postpaid_source_panel_block'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        style: AppTypography.titleSmall(
                          color: AppColors.getTextPrimary(context),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.getWarningBg(context),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: AppColors.getWarningBorder(context),
                      ),
                    ),
                    child: Text(
                      'Ví trả sau',
                      style: AppTypography.labelSmall(
                        color: AppColors.getWarningText(context),
                      ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _buildInfoRow(
                leftLabel: 'CHỦ VÍ TRẢ SAU',
                leftValue: buyerName,
                leftIsBold: true,
                rightLabel: 'MÃ NGƯỜI DÙNG (UUID)',
                rightValueWidget: _buildCopyableValue(
                  text: buyerId,
                  isCode: true,
                ),
              ),
              const SizedBox(height: 14),
              _buildInfoRow(
                leftLabel: 'SỐ ĐIỆN THOẠI KHÁCH HÀNG',
                leftValue: buyerPhone,
                rightLabel: 'NGUỒN THANH TOÁN',
                rightValue: 'Hạn mức Ví trả sau',
              ),
              const SizedBox(height: 16),
              Container(
                key: const ValueKey('postpaid_accounting_pool_box'),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.getSurfaceMuted(context),
                  borderRadius: AppDimensions.borderRadiusSm,
                  border: Border.all(color: AppColors.getBorder(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 16,
                          color: AppColors.getTextSecondary(context),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Ví hạch toán nguồn (Quỹ chi hộ)',
                          style: AppTypography.labelMedium(
                            color: AppColors.getTextSecondary(context),
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      leftLabel: 'TÊN VÍ QUỸ',
                      leftValue: poolName,
                      leftIsBold: true,
                      rightLabel: 'MÃ ĐỊNH DANH VÍ (UUID)',
                      rightValueWidget: _buildCopyableValue(
                        text: poolId,
                        isCode: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      leftLabel: 'MÃ TÀI KHOẢN QUỸ',
                      leftValue: poolPhone,
                      rightLabel: 'EMAIL TÀI KHOẢN',
                      rightValue: source?.email.isNotEmpty == true
                          ? source!.email
                          : 'Hệ thống nội bộ',
                    ),
                    if (source?.balanceBefore != null) ...[
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        leftLabel: 'SỐ DƯ QUỸ TRƯỚC GD',
                        leftValue: _formatVnd(source!.balanceBefore!),
                        rightLabel: 'SỐ DƯ QUỸ SAU GD',
                        rightValueWidget: Text(
                          _formatVnd(source.balanceAfter ?? 0),
                          style: AppTypography.monoCode(
                            color: accentBlue,
                            fontSize: 13,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.person_outline, size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: AppTypography.titleSmall(
                    color: AppColors.getTextPrimary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _buildInfoRow(
              leftLabel: 'HỌ VÀ TÊN',
              leftValue: source?.fullName.isNotEmpty == true
                  ? source!.fullName
                  : (_tx.senderName.isNotEmpty ? _tx.senderName : 'Chưa cập nhật'),
              leftIsBold: true,
              rightLabel: 'MÃ ĐỊNH DANH VÍ (UUID)',
              rightValueWidget: _buildCopyableValue(
                text: source?.id.isNotEmpty == true ? source!.id : 'N/A',
                isCode: true,
              ),
            ),
            const SizedBox(height: 14),
            _buildInfoRow(
              leftLabel: 'SỐ ĐIỆN THOẠI VÍ',
              leftValue: source?.phone.isNotEmpty == true
                  ? source!.phone
                  : (_tx.senderPhone.isNotEmpty ? _tx.senderPhone : 'Chưa cập nhật'),
              rightLabel: 'EMAIL TÀI KHOẢN',
              rightValue: source?.email.isNotEmpty == true ? source!.email : 'Chưa cập nhật',
            ),
            if (source?.balanceBefore != null) ...[
              const SizedBox(height: 14),
              _buildInfoRow(
                leftLabel: 'SỐ DƯ TRƯỚC GD',
                leftValue: _formatVnd(source!.balanceBefore!),
                rightLabel: 'SỐ DƯ SAU GD',
                rightValueWidget: Text(
                  _formatVnd(source.balanceAfter ?? 0),
                  style: AppTypography.monoCode(color: accentBlue, fontSize: 13)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        );
    }
  }

  Widget _buildDestinationPanelBlock() {
    final isDark = AppColors.isDark(context);
    final accentBlue = isDark ? const Color(0xFF60A5FA) : AppColors.primary;
    switch (_tx.type) {
      case TransactionType.topup:
        final user = _tx.sourceUser;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.wallet_outlined, size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'Ví nhận tiền (Khách hàng)',
                  style: AppTypography.titleSmall(
                    color: AppColors.getTextPrimary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _buildInfoRow(
              leftLabel: 'CHỦ TÀI KHOẢN VÍ',
              leftValue: user?.fullName ?? _tx.receiverName,
              leftIsBold: true,
              rightLabel: 'SỐ ĐIỆN THOẠI VÍ',
              rightValue: user?.phone ?? _tx.receiverPhone,
            ),
            if (user?.balanceBefore != null) ...[
              const SizedBox(height: 14),
              _buildInfoRow(
                leftLabel: 'SỐ DƯ TRƯỚC NẠP',
                leftValue: _formatVnd(user!.balanceBefore!),
                rightLabel: 'SỐ DƯ SAU NẠP',
                rightValueWidget: Text(
                  _formatVnd(user.balanceAfter ?? 0),
                  style: AppTypography.monoCode(color: AppColors.success, fontSize: 13)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        );

      case TransactionType.withdraw:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance_outlined, size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'Tài khoản thụ hưởng (Ngân hàng nhận)',
                  style: AppTypography.titleSmall(
                    color: AppColors.getTextPrimary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _buildInfoRow(
              leftLabel: 'NGÂN HÀNG THỤ HƯỞNG',
              leftValue: _tx.bankInfo?.bankName ?? 'Ngân hàng thụ hưởng',
              leftIsBold: true,
              rightLabel: 'MÃ NGÂN HÀNG',
              rightValueWidget: Text(
                _tx.bankInfo?.bankCode ?? 'N/A',
                style: AppTypography.monoCode(color: accentBlue, fontSize: 13)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 14),
            _buildInfoRow(
              leftLabel: 'SỐ TÀI KHOẢN THỤ HƯỞNG',
              leftValueWidget: Text(
                _tx.bankInfo?.accountNumber ?? 'N/A',
                style: AppTypography.monoCode(
                  color: AppColors.getTextPrimary(context),
                  fontSize: 13,
                ),
              ),
              rightLabel: 'HÌNH THỨC RÚT TIỀN',
              rightValue: 'Chuyển khoản liên ngân hàng',
            ),
          ],
        );

      case TransactionType.transfer:
        final dest = _tx.destinationUser;
        if (_tx.isPostpaidDebtRestorationRefund) {
          final buyerName = _tx.postpaidBuyerName ?? 'Chưa cập nhật';
          final buyerPhone = _tx.postpaidBuyerPhone ?? 'Chưa cập nhật';
          final buyerId = _tx.postpaidBuyerId ?? 'N/A';
          final poolName = dest?.fullName.isNotEmpty == true
              ? dest!.fullName
              : (_tx.receiverName.isNotEmpty
                  ? _tx.receiverName
                  : 'SYSTEM_POSTPAID_WALLET');
          final poolPhone = dest?.phone.isNotEmpty == true
              ? dest!.phone
              : (_tx.receiverPhone.isNotEmpty ? _tx.receiverPhone : 'SYS_BNPL_1');
          final poolId = dest?.id.isNotEmpty == true ? dest!.id : 'N/A';

          return Column(
            key: const ValueKey('postpaid_dest_panel_block'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_pin_outlined,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Khách hàng được hoàn giảm nợ',
                        style: AppTypography.titleSmall(
                          color: AppColors.getTextPrimary(context),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.getWarningBg(context),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: AppColors.getWarningBorder(context),
                      ),
                    ),
                    child: Text(
                      'Ví trả sau',
                      style: AppTypography.labelSmall(
                        color: AppColors.getWarningText(context),
                      ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _buildInfoRow(
                leftLabel: 'CHỦ VÍ TRẢ SAU',
                leftValue: buyerName,
                leftIsBold: true,
                rightLabel: 'MÃ NGƯỜI DÙNG',
                rightValueWidget: _buildCopyableValue(
                  text: buyerId,
                  isCode: true,
                ),
              ),
              const SizedBox(height: 14),
              _buildInfoRow(
                leftLabel: 'SỐ ĐIỆN THOẠI KHÁCH HÀNG',
                leftValue: buyerPhone,
                rightLabel: 'HÌNH THỨC HOÀN TIỀN',
                rightValue: 'Hoàn giảm nợ Ví trả sau',
              ),
              const SizedBox(height: 16),
              Container(
                key: const ValueKey('postpaid_dest_accounting_pool_box'),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.getSurfaceMuted(context),
                  borderRadius: AppDimensions.borderRadiusSm,
                  border: Border.all(color: AppColors.getBorder(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 16,
                          color: AppColors.getTextSecondary(context),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Ví hạch toán đích (Quỹ nhận hoàn nợ)',
                          style: AppTypography.labelMedium(
                            color: AppColors.getTextSecondary(context),
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      leftLabel: 'TÊN VÍ QUỸ',
                      leftValue: poolName,
                      leftIsBold: true,
                      rightLabel: 'MÃ ĐỊNH DANH VÍ',
                      rightValueWidget: _buildCopyableValue(
                        text: poolId,
                        isCode: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      leftLabel: 'MÃ TÀI KHOẢN QUỸ',
                      leftValue: poolPhone,
                      rightLabel: 'EMAIL TÀI KHOẢN',
                      rightValue: dest?.email.isNotEmpty == true
                          ? dest!.email
                          : 'Hệ thống nội bộ',
                    ),
                    if (dest?.balanceBefore != null) ...[
                      const SizedBox(height: 12),
                      _buildInfoRow(
                        leftLabel: 'SỐ DƯ QUỸ TRƯỚC GD',
                        leftValue: _formatVnd(dest!.balanceBefore!),
                        rightLabel: 'SỐ DƯ QUỸ SAU GD',
                        rightValueWidget: Text(
                          _formatVnd(dest.balanceAfter ?? 0),
                          style: AppTypography.monoCode(
                            color: AppColors.success,
                            fontSize: 13,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.person_pin_outlined, size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'Người nhận (Ví đích)',
                  style: AppTypography.titleSmall(
                    color: AppColors.getTextPrimary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _buildInfoRow(
              leftLabel: 'HỌ VÀ TÊN NGƯỜI NHẬN',
              leftValue: dest?.fullName ?? _tx.receiverName,
              leftIsBold: true,
              rightLabel: 'MÃ ĐỊNH DANH VÍ ĐÍCH',
              rightValueWidget: _buildCopyableValue(
                text: dest?.id.isNotEmpty == true ? dest!.id : 'N/A',
                isCode: true,
              ),
            ),
            const SizedBox(height: 14),
            _buildInfoRow(
              leftLabel: 'SỐ ĐIỆN THOẠI VÍ ĐÍCH',
              leftValue: dest?.phone ?? _tx.receiverPhone,
              rightLabel: 'EMAIL NGƯỜI NHẬN',
              rightValue: dest?.email.isNotEmpty == true ? dest!.email : 'Chưa cập nhật',
            ),
            if (dest?.balanceBefore != null) ...[
              const SizedBox(height: 14),
              _buildInfoRow(
                leftLabel: 'SỐ DƯ ĐÍCH TRƯỚC GD',
                leftValue: _formatVnd(dest!.balanceBefore!),
                rightLabel: 'SỐ DƯ ĐÍCH SAU GD',
                rightValueWidget: Text(
                  _formatVnd(dest.balanceAfter ?? 0),
                  style: AppTypography.monoCode(color: AppColors.success, fontSize: 13)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        );

      case TransactionType.payment:
        final merchant = _tx.destinationUser;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.storefront_outlined, size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'Đơn vị thụ hưởng (Merchant)',
                  style: AppTypography.titleSmall(
                    color: AppColors.getTextPrimary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _buildInfoRow(
              leftLabel: 'TÊN ĐƠN VỊ THỤ HƯỞNG',
              leftValue: merchant?.fullName ?? _tx.receiverName,
              leftIsBold: true,
              rightLabel: 'MÃ ĐƠN HÀNG',
              rightValueWidget: Text(
                _tx.paymentRequest?.orderId ?? 'N/A',
                style: AppTypography.monoCode(color: accentBlue, fontSize: 13)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 14),
            _buildInfoRow(
              leftLabel: 'MÃ THAM CHIẾU THANH TOÁN',
              leftValueWidget: _buildCopyableValue(
                text: _tx.paymentRequest?.referenceCode ?? 'N/A',
                isCode: true,
              ),
              rightLabel: 'SỐ ĐIỆN THOẠI MERCHANT',
              rightValue: merchant?.phone ?? _tx.receiverPhone,
            ),
            if (merchant?.balanceBefore != null) ...[
              const SizedBox(height: 14),
              _buildInfoRow(
                leftLabel: 'SỐ DƯ MERCHANT TRƯỚC GD',
                leftValue: _formatVnd(merchant!.balanceBefore!),
                rightLabel: 'SỐ DƯ MERCHANT SAU GD',
                rightValueWidget: Text(
                  _formatVnd(merchant.balanceAfter ?? 0),
                  style: AppTypography.monoCode(color: AppColors.success, fontSize: 13)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        );
    }
  }

  // ---------------------------------------------------------------------------
  // 5. Right Column Panel: Financial Breakdown & Time Audit
  // ---------------------------------------------------------------------------
  Widget _buildRightAuditPanel(String formattedDate) {
    final isDark = AppColors.isDark(context);
    return Column(
      children: [
        // Card 1: Bóc tách tài chính
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.getSurface(context),
            borderRadius: AppDimensions.borderRadiusMd,
            border: Border.all(color: AppColors.getBorder(context)),
            boxShadow: isDark ? null : AppDimensions.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.description_outlined, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Chi tiết giao dịch',
                    style: AppTypography.titleSmall(
                      color: AppColors.getTextPrimary(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildReceiptLine(
                label: 'Giá trị giao dịch gốc:',
                value: _formatVnd(_tx.amount),
              ),
              const SizedBox(height: 10),
              _buildReceiptLine(
                label: 'Phí dịch vụ (Ví nguồn):',
                valueWidget: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    Text(
                      _tx.fee == 0 ? '0 đ' : _formatVnd(_tx.fee),
                      style: AppTypography.monoCode(
                        color: AppColors.getTextPrimary(context),
                        fontSize: 13,
                      ),
                    ),
                    if (_tx.fee == 0 && _tx.merchantFee == 0 && _tx.type != TransactionType.payment)
                      Text(
                        '(Miễn phí)',
                        style: AppTypography.bodySmall(
                          color: AppColors.getSuccessText(context),
                        ).copyWith(fontSize: 12),
                      ),
                  ],
                ),
              ),
              if (_tx.merchantFee > 0 || _tx.type == TransactionType.payment) ...[
                const SizedBox(height: 10),
                _buildReceiptLine(
                  label: 'Phí chiết khấu sàn (Merchant):',
                  value: _formatVnd(_tx.merchantFee),
                  valueColor: _tx.merchantFee > 0
                      ? const Color(0xFFD97706)
                      : AppColors.getTextPrimary(context),
                ),
              ],
              if (_tx.feeRateLabel != null) ...[
                const SizedBox(height: 10),
                _buildReceiptLine(
                  label: 'Biểu phí áp dụng:',
                  valueWidget: Text(
                    _tx.feeRateLabel!,
                    textAlign: TextAlign.right,
                    style: AppTypography.bodySmall(
                      color: AppColors.getTextSecondary(context),
                    ).copyWith(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Divider(color: AppColors.getBorder(context), height: 1),
              const SizedBox(height: 12),
              ..._buildSummaryLines(),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Card 2: Lịch sử Audit Timeline (Dựa trên dữ liệu thực tế)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.getSurface(context),
            borderRadius: AppDimensions.borderRadiusMd,
            border: Border.all(color: AppColors.getBorder(context)),
            boxShadow: isDark ? null : AppDimensions.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.history, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'TIẾN TRÌNH XỬ LÝ',
                      style: AppTypography.titleSmall(
                        color: AppColors.getTextPrimary(context),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.verified_outlined, size: 18, color: AppColors.primary),
                ],
              ),
              const SizedBox(height: 18),

              if (_tx.realTimeline.isNotEmpty) ...[
                ..._tx.realTimeline.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final ev = entry.value;
                  final isLast = idx == _tx.realTimeline.length - 1;
                  final timeStr = formatDateTimeFull(ev.timestamp);
                  return _buildTimelineStep(
                    time: timeStr,
                    code: ev.title,
                    description: ev.description,
                    isCompleted: true,
                    isFirst: idx == 0,
                    isLast: isLast,
                  );
                }),
              ] else ...[
                _buildTimelineStep(
                  time: formatDateTimeFull(_tx.createdAt),
                  code: 'Khởi tạo giao dịch',
                  description: 'Giao dịch ${_tx.type.label} được khởi tạo vào hệ thống',
                  isFirst: true,
                ),

                if (_tx.adminIntervention != null)
                  _buildTimelineStep(
                    time: _tx.adminIntervention?.executedAt != null
                        ? formatDateTimeFull(_tx.adminIntervention!.executedAt!)
                        : 'Nhật ký kiểm toán',
                    code: 'Quản trị viên can thiệp',
                    description:
                        'Admin ${_tx.adminIntervention!.adminName} thực hiện thao tác nghiệp vụ: ${_tx.adminIntervention!.reason ?? ""}',
                  ),

                _buildTimelineStep(
                  time: formatDateTimeFull(_tx.createdAt),
                  code: 'Ghi nhận trạng thái: ${_tx.status.label}',
                  description: 'Giao dịch hoàn tất cập nhật với trạng thái ${_tx.status.label}',
                  isCompleted: true,
                  isLast: true,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 6. Thẻ Kiểm tra tính toàn vẹn giao dịch (Integrity & Anomalies)
  // ---------------------------------------------------------------------------
  Widget _buildIntegrityCheckCard() {
    final isDark = AppColors.isDark(context);
    final integrity = _tx.integrityChecks;
    final anomalies = _tx.anomalies;
    final overall = integrity?.overallStatus.toUpperCase() ??
        (_tx.isBalanceConsistent == true
            ? 'OK'
            : (_tx.isBalanceConsistent == false ? 'MISMATCH' : 'UNKNOWN'));
    final isNotApplicable = integrity != null &&
        integrity.sourceSnapshotStatus.toUpperCase() == 'NOT_APPLICABLE' &&
        integrity.destSnapshotStatus.toUpperCase() == 'NOT_APPLICABLE';

    Color bgColor;
    Color borderColor;
    Color iconColor;
    IconData iconData;
    String title;
    String desc;

    if (overall == 'OK' && !isNotApplicable) {
      bgColor = AppColors.getSuccessBg(context);
      borderColor = AppColors.getSuccessBorder(context);
      iconColor = AppColors.getSuccessText(context);
      iconData = Icons.verified_user_rounded;
      title = 'Tính toàn vẹn số dư: HỢP LỆ (Khớp 100%)';
      desc =
          'Biến động số dư ví trước và sau giao dịch hoàn toàn khớp với số tiền thực hiện và phí dịch vụ.';
    } else if (overall == 'MISSING_SNAPSHOT') {
      bgColor = AppColors.getWarningBg(context);
      borderColor = AppColors.getWarningBorder(context);
      iconColor = AppColors.getWarningText(context);
      iconData = Icons.warning_amber_rounded;
      title = 'Tính toàn vẹn: THIẾU DỮ LIỆU ẢNH CHỤP SỐ DƯ';
      desc =
          'Giao dịch thành công nhưng không có đầy đủ bản ghi số dư ví trước/sau bắt buộc. Cần kiểm tra nhật ký hệ thống.';
    } else if (overall == 'MISMATCH') {
      bgColor = AppColors.getDangerBg(context);
      borderColor = AppColors.getDangerBorder(context);
      iconColor = AppColors.getDangerText(context);
      iconData = Icons.error_outline_rounded;
      title = 'CẢNH BÁO TOÀN VẸN: SAI LỆCH SỐ DƯ VÍ';
      desc =
          'Số dư ví sau giao dịch không bằng số dư trước cộng/trừ số tiền và phí theo quy tắc xử lý.';
    } else {
      bgColor = AppColors.getSurface(context);
      borderColor = AppColors.getBorder(context);
      iconColor = AppColors.getTextSecondary(context);
      iconData = Icons.info_outline;
      title = 'Kiểm tra toàn vẹn số dư: Chưa áp dụng đối soát';
      desc =
          'Giao dịch đang ở trạng thái chưa hoàn tất hoặc không phát sinh biến động số dư ví cần đối soát.';
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(iconData, color: iconColor, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.titleSmall(color: iconColor)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (integrity != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.getSurface(context).withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    'Ví nguồn: ${_snapshotStatusLabel(integrity.sourceSnapshotStatus)} | Ví đích: ${_snapshotStatusLabel(integrity.destSnapshotStatus)}',
                    style: AppTypography.labelMedium(color: iconColor).copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            desc,
            style: AppTypography.bodySmall(
              color: AppColors.getTextPrimary(context),
            ),
          ),
          if (anomalies.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: anomalies.map((a) {
                Color aBg = isDark
                    ? const Color(0xFF1D4ED8).withValues(alpha: 0.22)
                    : const Color(0xFFEFF6FF);
                Color aBorder = isDark
                    ? const Color(0xFF3B82F6).withValues(alpha: 0.4)
                    : const Color(0xFFBFDBFE);
                Color aText = isDark
                    ? const Color(0xFF60A5FA)
                    : const Color(0xFF1D4ED8);
                if (a.isCritical) {
                  aBg = AppColors.getDangerBg(context);
                  aBorder = AppColors.getDangerBorder(context);
                  aText = AppColors.getDangerText(context);
                } else if (a.isWarning) {
                  aBg = AppColors.getWarningBg(context);
                  aBorder = AppColors.getWarningBorder(context);
                  aText = AppColors.getWarningText(context);
                }
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: aBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: aBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        a.isCritical
                            ? Icons.error_rounded
                            : (a.isWarning
                                ? Icons.warning_rounded
                                : Icons.info_rounded),
                        size: 14,
                        color: aText,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${_anomalyCodeLabel(a.code)}: ${_formatAnomalyMessage(a.message)}',
                          style: AppTypography.labelMedium(color: aText)
                              .copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  String _snapshotStatusLabel(String status) {
    switch (status.toUpperCase()) {
      case 'VALID':
      case 'OK':
        return 'Hợp lệ';
      case 'INVALID':
      case 'MISMATCH':
        return 'Sai lệch';
      case 'MISSING':
        return 'Thiếu dữ liệu';
      case 'NOT_APPLICABLE':
        return 'Không áp dụng';
      default:
        return 'Không xác định';
    }
  }

  String _anomalyCodeLabel(String code) {
    switch (code.toUpperCase()) {
      case 'BALANCE_MISMATCH':
        return 'Sai lệch số dư';
      case 'MISSING_SNAPSHOT':
        return 'Thiếu ảnh chụp số dư';
      case 'STUCK_PENDING':
        return 'Treo quá hạn';
      case 'HIGH_VALUE_TX':
        return 'Giao dịch giá trị lớn';
      case 'ACTIVE_DISPUTE':
        return 'Đang tra soát';
      default:
        return code;
    }
  }

  String _formatAnomalyMessage(String message) {
    return message
        .replaceAll(RegExp(r'\bPENDING\b'), 'Đang xử lý')
        .replaceAll(RegExp(r'\bSUCCESS\b'), 'Thành công')
        .replaceAll(RegExp(r'\bFAILED\b'), 'Thất bại')
        .replaceAll(RegExp(r'\s*\(snapshot\)', caseSensitive: false), '')
        .replaceAll(RegExp(r'\bsnapshot\b', caseSensitive: false), 'ảnh chụp số dư');
  }

  String _disputeActionLabel(String action) {
    switch (action.toUpperCase()) {
      case 'DISPUTE_OPENED':
        return 'Mở hồ sơ tra soát';
      case 'DISPUTE_UPDATED':
        return 'Cập nhật tiến độ tra soát';
      case 'DISPUTE_RESOLVED':
        return 'Kết luận hồ sơ tra soát';
      default:
        return action;
    }
  }

  String _disputeStatusLabel(String status) {
    switch (status.toUpperCase()) {
      case 'OPEN':
        return 'Đang mở';
      case 'INVESTIGATING':
        return 'Đang xác minh';
      case 'RESOLVED':
        return 'Đã đóng';
      default:
        return status;
    }
  }

  // ---------------------------------------------------------------------------
  // 7. Khối Hồ sơ tra soát giao dịch (Dispute Management)
  // ---------------------------------------------------------------------------
  Widget _buildDisputeSection() {
    final isDark = AppColors.isDark(context);
    final dispute = _tx.dispute;
    final currentStatus = dispute?.currentStatus.toUpperCase() ?? 'NONE';
    final hasActive = dispute?.hasActiveDispute ?? false;
    final history = dispute?.history ?? [];

    Color badgeBg = isDark ? AppColors.darkBackground : const Color(0xFFF1F5F9);
    Color badgeBorder = AppColors.getBorderStrong(context);
    Color badgeText = AppColors.getTextSecondary(context);
    String statusLabel = 'Chưa mở tra soát';

    if (currentStatus == 'OPEN') {
      badgeBg = isDark
          ? const Color(0xFF1D4ED8).withValues(alpha: 0.22)
          : const Color(0xFFEFF6FF);
      badgeBorder = isDark
          ? const Color(0xFF3B82F6).withValues(alpha: 0.4)
          : const Color(0xFFBFDBFE);
      badgeText = isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);
      statusLabel = 'Đang mở';
    } else if (currentStatus == 'INVESTIGATING') {
      badgeBg = AppColors.getWarningBg(context);
      badgeBorder = AppColors.getWarningBorder(context);
      badgeText = AppColors.getWarningText(context);
      statusLabel = 'Đang xác minh';
    } else if (currentStatus == 'RESOLVED') {
      badgeBg = AppColors.getSuccessBg(context);
      badgeBorder = AppColors.getSuccessBorder(context);
      badgeText = AppColors.getSuccessText(context);
      statusLabel = 'Đã kết luận và đóng';
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.getSurface(context),
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.getBorder(context)),
        boxShadow: isDark ? null : AppDimensions.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.gavel_outlined, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'HỒ SƠ TRA SOÁT & XỬ LÝ SỰ CỐ',
                  style: AppTypography.titleSmall(
                    color: AppColors.getTextPrimary(context),
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: badgeBorder),
                ),
                child: Text(
                  statusLabel,
                  style: AppTypography.monoCode(color: badgeText, fontSize: 11)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              if (!hasActive)
                Tooltip(
                  message: _isOpenDisputeEnabled
                      ? 'Mở hồ sơ tra soát cho giao dịch này'
                      : 'Tính năng đang được phát triển',
                  child: ElevatedButton.icon(
                    key: const ValueKey('open_dispute_button'),
                    onPressed: _handleOpenDisputePressed,
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Mở tra soát mới'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isOpenDisputeEnabled
                          ? AppColors.primary
                          : (isDark
                              ? AppColors.darkSurfaceHover
                              : AppColors.slate200),
                      foregroundColor: _isOpenDisputeEnabled
                          ? Colors.white
                          : AppColors.getTextSecondary(context),
                      elevation: _isOpenDisputeEnabled ? null : 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppDimensions.borderRadiusSm,
                        side: _isOpenDisputeEnabled
                            ? BorderSide.none
                            : BorderSide(
                                color: AppColors.getBorderStrong(context)),
                      ),
                      textStyle: AppTypography.bodySmall()
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                )
              else ...[
                OutlinedButton.icon(
                  onPressed: () =>
                      _showAppendDisputeEventDialog(isResolve: false),
                  icon: const Icon(Icons.update, size: 16),
                  label: const Text('Cập nhật tiến độ'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.getTextPrimary(context),
                    side: BorderSide(color: AppColors.getBorderStrong(context)),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusSm,
                    ),
                    textStyle: AppTypography.bodySmall()
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () =>
                      _showAppendDisputeEventDialog(isResolve: true),
                  icon: const Icon(Icons.task_alt, size: 16),
                  label: const Text('Kết luận tra soát'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusSm,
                    ),
                    textStyle: AppTypography.bodySmall()
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
          if (history.isEmpty) ...[
            const SizedBox(height: 14),
            Text(
              _isOpenDisputeEnabled
                  ? 'Giao dịch hiện tại chưa có hồ sơ tra soát nào. Quản trị viên có thể nhấn "Mở tra soát mới" nếu nhận được khiếu nại hoặc phát hiện sai lệch số dư.'
                  : 'Giao dịch hiện tại chưa có hồ sơ tra soát nào. Chức năng mở tra soát mới hiện đang tạm khoá (Tính năng đang được phát triển).',
              style: AppTypography.bodySmall(
                color: AppColors.getTextSecondary(context),
              ),
            ),
          ] else ...[
            const SizedBox(height: 16),
            Divider(color: AppColors.getBorder(context), height: 1),
            const SizedBox(height: 16),
            ...history.map((ev) {
              final isResolve = ev.action == 'DISPUTE_RESOLVED';
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isResolve
                      ? AppColors.getSuccessBg(context)
                      : AppColors.getBackground(context),
                  borderRadius: AppDimensions.borderRadiusSm,
                  border: Border.all(
                      color: isResolve
                          ? AppColors.getSuccessBorder(context)
                          : AppColors.getBorder(context)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      isResolve ? Icons.check_circle : Icons.chat_bubble_outline,
                      size: 18,
                      color: isResolve ? AppColors.success : AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_disputeActionLabel(ev.action)} · ${_disputeStatusLabel(ev.disputeStatus)}',
                                style: AppTypography.monoCode(
                                  color: isResolve
                                      ? AppColors.success
                                      : (isDark
                                          ? const Color(0xFF60A5FA)
                                          : AppColors.primary),
                                  fontSize: 12,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                formatDateTimeFull(ev.createdAt),
                                style: AppTypography.monoCode(
                                    color: AppColors.getTextSecondary(context),
                                    fontSize: 11),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Admin: ${ev.adminName} (${ev.adminEmail})',
                            style: AppTypography.bodySmall(
                                    color: AppColors.getTextSecondary(context))
                                .copyWith(fontSize: 11),
                          ),
                          if (ev.reason.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Lý do: ${ev.reason}',
                              style: AppTypography.bodySmall(
                                      color: AppColors.getTextPrimary(context))
                                  .copyWith(fontWeight: FontWeight.w500),
                            ),
                          ],
                          if (ev.note.isNotEmpty && ev.note != ev.reason) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Ghi chú: ${ev.note}',
                              style: AppTypography.bodySmall(
                                  color: AppColors.getTextSecondary(context)),
                            ),
                          ],
                          if (ev.resolutionResult != null) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.success.withValues(alpha: 0.25)
                                    : const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Kết luận: ${ev.resolutionResult}',
                                style: AppTypography.monoCode(
                                        color: AppColors.getSuccessText(context),
                                        fontSize: 11)
                                    .copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 6. Bottom Integrity Audit Bar
  // ---------------------------------------------------------------------------
  Widget _buildAuditFooterBar() {
    final isConsistent = _tx.isBalanceConsistent;
    final bool hasData = isConsistent != null;

    final Color bgColor = !hasData
        ? AppColors.getSurface(context)
        : (isConsistent
            ? AppColors.getSuccessBg(context)
            : AppColors.getDangerBg(context));
    final Color borderColor = !hasData
        ? AppColors.getBorder(context)
        : (isConsistent
            ? AppColors.getSuccessBorder(context)
            : AppColors.getDangerBorder(context));
    final Color iconColor = !hasData
        ? AppColors.getTextSecondary(context)
        : (isConsistent ? AppColors.success : AppColors.danger);
    final IconData icon = !hasData
        ? Icons.shield_outlined
        : (isConsistent ? Icons.verified_user_rounded : Icons.warning_amber_rounded);

    final String message = !hasData
        ? 'Hệ thống giám sát giao dịch trực tiếp: Bản ghi giao dịch được lưu trữ và truy vết theo chuẩn kiểm toán.'
        : (isConsistent
            ? 'Dòng tiền toàn vẹn: Số dư trước và sau giao dịch khớp 100% với công thức bảo toàn dòng tiền (Số dư trước +/- Số tiền và Phí = Số dư sau).'
            : 'CẢNH BÁO: Phát hiện sai lệch dòng tiền! Số dư trước và sau giao dịch không khớp với giá trị giao dịch và phí!');

    final String tagLabel = !hasData
        ? 'HỆ THỐNG GIÁM SÁT'
        : (isConsistent ? 'ĐẠT CHUẨN KIỂM TOÁN' : 'CẢNH BÁO SAI LỆCH');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppDimensions.borderRadiusSm,
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySmall(
                color: isConsistent == false
                    ? AppColors.getDangerText(context)
                    : AppColors.getTextPrimary(context),
              ).copyWith(fontWeight: isConsistent == false ? FontWeight.w600 : FontWeight.w400),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isConsistent == false
                  ? AppColors.getDangerBg(context)
                  : AppColors.getBackground(context),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              tagLabel,
              style: AppTypography.monoCode(
                color: isConsistent == false
                    ? AppColors.danger
                    : AppColors.getTextSecondary(context),
                fontSize: 10,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helper UI Widgets
  // ---------------------------------------------------------------------------
  Widget _buildInfoRow({
    required String leftLabel,
    String? leftValue,
    Widget? leftValueWidget,
    bool leftIsBold = false,
    required String rightLabel,
    String? rightValue,
    Widget? rightValueWidget,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                leftLabel,
                style: AppTypography.labelSmall(
                  color: AppColors.getTextSecondary(context),
                ).copyWith(fontSize: 10, letterSpacing: 0.5),
              ),
              const SizedBox(height: 4),
              leftValueWidget ??
                  Text(
                    leftValue ?? '',
                    style: AppTypography.bodySmall(
                      color: AppColors.getTextPrimary(context),
                    ).copyWith(fontWeight: leftIsBold ? FontWeight.w600 : FontWeight.w400),
                  ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                rightLabel,
                style: AppTypography.labelSmall(
                  color: AppColors.getTextSecondary(context),
                ).copyWith(fontSize: 10, letterSpacing: 0.5),
              ),
              const SizedBox(height: 4),
              rightValueWidget ??
                  Text(
                    rightValue ?? '',
                    style: AppTypography.bodySmall(
                      color: AppColors.getTextPrimary(context),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCopyableValue({
    required String text,
    bool isCode = false,
    bool isBlue = false,
  }) {
    final isDark = AppColors.isDark(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            text,
            style: isCode
                ? AppTypography.monoCode(
                    color: isBlue
                        ? (isDark ? const Color(0xFF60A5FA) : AppColors.primary)
                        : AppColors.getTextPrimary(context),
                    fontSize: 12,
                  ).copyWith(fontWeight: FontWeight.w600)
                : AppTypography.bodySmall(
                    color: AppColors.getTextPrimary(context),
                  ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (text.isNotEmpty && text != 'N/A' && text != 'Không áp dụng') ...[
          const SizedBox(width: 6),
          InkWell(
            onTap: () => _copyToClipboard(text, 'mã'),
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(
                Icons.copy_outlined,
                size: 13,
                color: AppColors.getTextSecondary(context),
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _buildSummaryLines() {
    switch (_tx.type) {
      case TransactionType.topup:
        return [
          _buildReceiptLine(
            label: 'Tổng thực nhận vào ví:',
            value: _formatVnd(_tx.amount),
            isBold: true,
            valueColor: const Color(0xFF0D9488),
          ),
        ];

      case TransactionType.withdraw:
        return [
          _buildReceiptLine(
            label: 'Tổng thực trừ ví nguồn:',
            value: _formatVnd(_tx.amount + _tx.fee),
            isBold: true,
          ),
          const SizedBox(height: 10),
          _buildReceiptLine(
            label: 'Thực chuyển về ngân hàng:',
            value: _formatVnd(_tx.amount),
            isBold: true,
            valueColor: const Color(0xFF0D9488),
          ),
        ];

      case TransactionType.transfer:
      case TransactionType.payment:
        return [
          _buildReceiptLine(
            label: 'Tổng thực trừ ví nguồn:',
            value: _formatVnd(_tx.amount + _tx.fee),
            isBold: true,
          ),
          const SizedBox(height: 10),
          _buildReceiptLine(
            label: 'Tổng thực nhận ví đích:',
            value: _formatVnd(_tx.effectiveNetAmount),
            isBold: true,
            valueColor: const Color(0xFF0D9488),
          ),
        ];
    }
  }

  Widget _buildReceiptLine({
    required String label,
    String? value,
    Widget? valueWidget,
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Text(
              label,
              style: AppTypography.bodySmall(
                color: isBold
                    ? AppColors.getTextPrimary(context)
                    : AppColors.getTextSecondary(context),
              ).copyWith(fontWeight: isBold ? FontWeight.w600 : FontWeight.w400),
            ),
          ),
        ),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: valueWidget ??
                Text(
                  value ?? '',
                  textAlign: TextAlign.right,
                  style: AppTypography.monoCode(
                    color: valueColor ?? AppColors.getTextPrimary(context),
                    fontSize: 13,
                  ).copyWith(fontWeight: isBold ? FontWeight.w700 : FontWeight.w500),
                ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineStep({
    required String time,
    required String code,
    required String description,
    bool isCompleted = true,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left timeline dot & line
        Column(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: isCompleted
                    ? AppColors.success
                    : AppColors.getTextMuted(context),
                shape: BoxShape.circle,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 40,
                color: AppColors.getBorder(context),
              ),
          ],
        ),
        const SizedBox(width: 12),
        // Content
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      time,
                      style: AppTypography.monoCode(
                        color: AppColors.getTextSecondary(context),
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        code,
                        style: AppTypography.bodySmall(
                          color: AppColors.getTextPrimary(context),
                        ).copyWith(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: AppTypography.bodySmall(
                    color: AppColors.getTextSecondary(context),
                  ).copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
