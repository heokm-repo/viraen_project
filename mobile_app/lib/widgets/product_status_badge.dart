import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// 상품 상태를 표시하는 배지 위젯
/// SALE(판매중), SOLD(판매완료), RESERVED(예약중) 상태를 지원합니다.
class ProductStatusBadge extends StatelessWidget {
  final String status;
  final double? fontSize;

  const ProductStatusBadge({
    super.key,
    required this.status,
    this.fontSize = 12,
  });

  String _getStatusText(String status) {
    switch (status) {
      case 'SALE':
        return '판매중';
      case 'SOLD':
        return '판매완료';
      case 'RESERVED':
        return '예약중';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'SALE':
        return AppColors.success;
      case 'SOLD':
        return AppColors.textSub;
      case 'RESERVED':
        return AppColors.mood;
      default:
        return AppColors.textSub;
    }
  }

  Color _getStatusBackgroundColor(String status) {
    switch (status) {
      case 'SALE':
        return AppColors.success.withAlpha((0xFF * 0.1).round());
      case 'SOLD':
        return AppColors.textSub.withAlpha((0xFF * 0.1).round());
      case 'RESERVED':
        return AppColors.mood.withAlpha((0xFF * 0.1).round());
      default:
        return AppColors.textSub.withAlpha((0xFF * 0.1).round());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _getStatusBackgroundColor(status),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        _getStatusText(status),
        style: TextStyle(
          fontSize: fontSize,
          color: _getStatusColor(status),
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

