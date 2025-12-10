import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// 데이터가 없을 때 표시하는 빈 상태 위젯
class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String message;
  final double? iconSize;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.message,
    this.iconSize = 64,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: iconSize, color: AppColors.textSub),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: AppColors.textSub),
          ),
        ],
      ),
    );
  }
}

