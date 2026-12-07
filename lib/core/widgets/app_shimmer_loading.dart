import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';

class AppShimmerLoading extends StatefulWidget {
  final Widget child;
  final bool isLoading;

  const AppShimmerLoading({
    super.key,
    required this.child,
    this.isLoading = true,
  });

  /// Factory helper for creating a rectangular shimmer placeholder box
  static Widget box({
    double? width,
    double height = 16,
    BorderRadius? borderRadius,
  }) {
    return Builder(
      builder: (context) => AppShimmerLoading(
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.isDark(context) ? AppColors.darkSurfaceHover : AppColors.slate200,
            borderRadius: borderRadius ?? AppDimensions.borderRadiusSm,
          ),
        ),
      ),
    );
  }

  /// Factory helper for card skeleton
  static Widget card({
    double? width,
    double height = 120,
    BorderRadius? borderRadius,
  }) {
    return Builder(
      builder: (context) => AppShimmerLoading(
        child: Container(
          width: width,
          height: height,
          padding: const EdgeInsets.all(AppDimensions.spaceMd),
          decoration: BoxDecoration(
            color: AppColors.getSurface(context),
            borderRadius: borderRadius ?? AppDimensions.borderRadiusLg,
            border: Border.all(color: AppColors.getBorder(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              box(width: 100, height: 14),
              box(width: 160, height: 28),
              box(width: 80, height: 12),
            ],
          ),
        ),
      ),
    );
  }

  /// Factory helper for table row skeletons
  static Widget tableRows({int rows = 5}) {
    return Builder(
      builder: (context) => Column(
        children: List.generate(
          rows,
          (index) => Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceMd,
              vertical: AppDimensions.spaceSm + 4,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.getBorder(context), width: 0.5),
              ),
            ),
            child: Row(
              children: [
                box(width: 120, height: 16),
                const SizedBox(width: AppDimensions.spaceMd),
                Expanded(child: box(height: 16)),
                const SizedBox(width: AppDimensions.spaceMd),
                box(width: 100, height: 16),
                const SizedBox(width: AppDimensions.spaceMd),
                box(width: 80, height: 22, borderRadius: AppDimensions.borderRadiusFull),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<AppShimmerLoading> createState() => _AppShimmerLoadingState();
}

class _AppShimmerLoadingState extends State<AppShimmerLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoading) {
      return widget.child;
    }

    final isDark = AppColors.isDark(context);
    final baseColor = isDark ? AppColors.darkSurfaceHover : AppColors.slate200;
    final highlightColor = isDark ? AppColors.darkBorderStrong : AppColors.slate100;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                baseColor,
                highlightColor,
                baseColor,
              ],
              stops: const [0.0, 0.5, 1.0],
              transform: _SlidingGradientTransform(_controller.value),
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  final double percent;
  const _SlidingGradientTransform(this.percent);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * (percent * 2 - 1), 0.0, 0.0);
  }
}

