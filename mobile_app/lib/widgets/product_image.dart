import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../constants/app_colors.dart';

/// 상품 이미지를 표시하는 위젯
/// CachedNetworkImage를 사용하여 이미지 캐싱 및 성능 최적화를 제공합니다.
class ProductImage extends StatelessWidget {
  final String? imageUrl;
  final double width;
  final double height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final IconData? placeholderIcon;
  final double? placeholderIconSize;

  const ProductImage({
    super.key,
    this.imageUrl,
    required this.width,
    required this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholderIcon = Icons.image_not_supported,
    this.placeholderIconSize,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBorderRadius = borderRadius ?? BorderRadius.circular(8);
    final effectiveIconSize = placeholderIconSize ?? (width * 0.3).clamp(24.0, 64.0);

    Widget imageWidget;

    if (imageUrl == null || imageUrl!.isEmpty) {
      imageWidget = Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.line,
          borderRadius: effectiveBorderRadius,
        ),
        child: Icon(
          placeholderIcon,
          size: effectiveIconSize,
          color: AppColors.textSub,
        ),
      );
    } else {
      imageWidget = ClipRRect(
        borderRadius: effectiveBorderRadius,
        child: CachedNetworkImage(
          imageUrl: imageUrl!,
          width: width,
          height: height,
          fit: fit,
          placeholder: (context, url) => Container(
            width: width,
            height: height,
            color: AppColors.line,
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
          errorWidget: (context, url, error) => Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: AppColors.line,
              borderRadius: effectiveBorderRadius,
            ),
            child: Icon(
              placeholderIcon,
              size: effectiveIconSize,
              color: AppColors.textSub,
            ),
          ),
        ),
      );
    }

    return imageWidget;
  }
}

