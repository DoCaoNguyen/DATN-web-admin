import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class KycImageSlotSpec {
  final String side;
  final String label;
  final String? url;

  const KycImageSlotSpec({
    required this.side,
    required this.label,
    required this.url,
  });
}

class KycImageGallery extends StatefulWidget {
  final String entityId;
  final String? frontImageUrl;
  final String? backImageUrl;
  final String? faceImageUrl;
  final num? faceMatchScore;
  final Future<Uint8List?> Function(String side, String? rawUrl) fetchImageBytes;
  final bool compact;

  const KycImageGallery({
    super.key,
    required this.entityId,
    required this.frontImageUrl,
    required this.backImageUrl,
    required this.faceImageUrl,
    required this.faceMatchScore,
    required this.fetchImageBytes,
    this.compact = false,
  });

  @override
  State<KycImageGallery> createState() => _KycImageGalleryState();
}

class _KycImageGalleryState extends State<KycImageGallery> {
  final Map<String, Future<Uint8List?>> _futures = {};

  @override
  void didUpdateWidget(covariant KycImageGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entityId != widget.entityId ||
        oldWidget.frontImageUrl != widget.frontImageUrl ||
        oldWidget.backImageUrl != widget.backImageUrl ||
        oldWidget.faceImageUrl != widget.faceImageUrl) {
      _futures.clear();
    }
  }

  Future<Uint8List?> _futureFor(KycImageSlotSpec spec) {
    final key = '${widget.entityId}:${spec.side}:${spec.url ?? ''}';
    return _futures.putIfAbsent(
      key,
      () => widget.fetchImageBytes(spec.side, spec.url),
    );
  }

  void _retry(KycImageSlotSpec spec) {
    final key = '${widget.entityId}:${spec.side}:${spec.url ?? ''}';
    setState(() {
      _futures.remove(key);
    });
  }

  void _openPreview(BuildContext context, String label, Uint8List bytes) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.getSurface(dialogContext),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 620),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      label,
                      style: AppTypography.titleSmall(
                        color: AppColors.getTextPrimary(dialogContext),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: InteractiveViewer(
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

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final slots = [
      KycImageSlotSpec(
        side: 'front',
        label: 'Mặt trước CCCD',
        url: widget.frontImageUrl,
      ),
      KycImageSlotSpec(
        side: 'back',
        label: 'Mặt sau CCCD',
        url: widget.backImageUrl,
      ),
      KycImageSlotSpec(
        side: 'face',
        label: 'Ảnh khuôn mặt',
        url: widget.faceImageUrl,
      ),
    ];

    final score = widget.faceMatchScore;
    final hasScore = score != null;
    final scoreColor = (score ?? 0) >= 80
        ? (isDark ? const Color(0xFF34D399) : AppColors.successText)
        : (isDark ? const Color(0xFFFBBF24) : AppColors.warningText);
    final scoreBg = (score ?? 0) >= 80
        ? AppColors.getSuccessBg(context)
        : AppColors.getWarningBg(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              'HỒ SƠ ẢNH ĐỐI SOÁT EKYC',
              style: AppTypography.labelSmall(
                color: AppColors.getTextSecondary(context),
              ).copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
            if (hasScore)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: scoreBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Khớp khuôn mặt: ${score.toStringAsFixed(1)}%',
                  style: AppTypography.labelSmall(color: scoreColor).copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = widget.compact
                ? ((constraints.maxWidth - 16) / 3).clamp(110.0, 150.0)
                : ((constraints.maxWidth - 24) / 3).clamp(140.0, 220.0);
            return Wrap(
              spacing: 8,
              runSpacing: 10,
              children: slots
                  .map(
                    (slot) => SizedBox(
                      width: itemWidth,
                      child: _buildSlotCard(context, slot),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSlotCard(BuildContext context, KycImageSlotSpec slot) {
    final borderColor = AppColors.getBorder(context);
    final bg = AppColors.getSurfaceMuted(context);
    final hasUrl = slot.url != null && slot.url!.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: widget.compact ? 84 : 112,
            child: !hasUrl
                ? _buildPlaceholder(
                    context,
                    Icons.image_not_supported_outlined,
                    'Chưa có ảnh',
                  )
                : FutureBuilder<Uint8List?>(
                    future: _futureFor(slot),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return InkWell(
                          onTap: () => _retry(slot),
                          child: _buildPlaceholder(
                            context,
                            Icons.refresh,
                            'Lỗi tải ảnh',
                          ),
                        );
                      }
                      final bytes = snapshot.data;
                      if (bytes == null || bytes.isEmpty) {
                        return _buildPlaceholder(
                          context,
                          Icons.broken_image_outlined,
                          'Không tìm thấy',
                        );
                      }
                      return InkWell(
                        onTap: () => _openPreview(context, slot.label, bytes),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(bytes, fit: BoxFit.cover),
                            Positioned(
                              right: 4,
                              bottom: 4,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Icon(
                                  Icons.zoom_in,
                                  size: 13,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Text(
              slot.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.labelSmall(
                color: AppColors.getTextSecondary(context),
              ).copyWith(fontSize: 10.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context, IconData icon, String label) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: AppColors.getTextMuted(context)),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTypography.labelSmall(
              color: AppColors.getTextMuted(context),
            ).copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}
