import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'product_image.dart';
import 'product_status_badge.dart';

/// 상품 목록에서 사용하는 상품 아이템 위젯
/// home_screen과 my_page_screen에서 공통으로 사용됩니다.
class ProductListItem extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback onTap;
  final bool showDescription;
  final bool isCompact; // true면 ListTile 스타일, false면 Card 스타일

  const ProductListItem({
    super.key,
    required this.product,
    required this.onTap,
    this.showDescription = true,
    this.isCompact = false,
  });

  String _formatPrice(dynamic price) {
    if (price == null || price == 0) {
      return '나눔';
    }
    return '${price.toString()}원';
  }

  @override
  Widget build(BuildContext context) {
    final images = product['images'] as List<dynamic>? ?? [];
    final firstImage = images.isNotEmpty ? images[0] : '';
    final price = product['price'] ?? 0;
    final status = product['status'] ?? 'SALE';
    final title = product['title'] ?? '제목 없음';
    final description = product['description']?.toString() ?? '';

    if (isCompact) {
      // ListTile 스타일 (my_page_screen에서 사용)
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          leading: ProductImage(
            imageUrl: firstImage,
            width: 60,
            height: 60,
          ),
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                _formatPrice(price),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              ProductStatusBadge(
                status: status,
                fontSize: 12,
              ),
            ],
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
    } else {
      // Card 스타일 (home_screen에서 사용)
      return Card(
        margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
        child: InkWell(
          onTap: onTap,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 상품 이미지
              ProductImage(
                imageUrl: firstImage,
                width: 120,
                height: 120,
              ),
              const SizedBox(width: 12),
              // 상품 정보
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatPrice(price),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      if (showDescription && description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSub,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 4),
                      ProductStatusBadge(status: status),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
}

