import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_colors.dart'; // AppColors 임포트

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _userCount = 0;
  int _productCount = 0;
  int _reportCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  // 데이터 통계 불러오기 (기존 코드 유지)
  Future<void> _fetchStats() async {
    try {
      final supabase = Supabase.instance.client;

      // 1. 전체 유저 수
      final userRes = await supabase.from('users').select('*').count(CountOption.exact);
      final users = userRes.count;

      // 2. 전체 상품 수
      final productRes = await supabase.from('products').select('*').count(CountOption.exact);
      final products = productRes.count;

      // 3. 신고 건수
      final reportRes = await supabase
          .from('reports')
          .select('*')
          .eq('status', 'PENDING')
          .count(CountOption.exact);
      final reports = reportRes.count;

      if (mounted) {
        setState(() {
          _userCount = users;
          _productCount = products;
          _reportCount = reports;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('통계 로드 에러: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '서비스 현황',
            style: Theme.of(context).textTheme.headlineMedium, // 테마의 headlineMedium 사용
          ),
          const SizedBox(height: 20),
          
          Expanded( 
            child: LayoutBuilder(
              builder: (context, constraints) {
                int crossAxisCount = constraints.maxWidth > 1000 ? 4 : (constraints.maxWidth > 700 ? 3 : 2);
                if (constraints.maxWidth < 500) crossAxisCount = 1;

                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.6, 
                  children: [
                    _buildStatCard(
                      '총 가입자',
                      '$_userCount명',
                      Icons.people_alt,
                      AppColors.success, // AppColors 사용
                    ),
                    _buildStatCard(
                      '등록된 상품',
                      '$_productCount개',
                      Icons.shopping_bag,
                      AppColors.primary, // AppColors 사용
                    ),
                    _buildStatCard(
                      '처리 대기 신고',
                      '$_reportCount건',
                      Icons.warning_amber,
                      AppColors.error, // AppColors 사용
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      // elevation 및 shape는 CardTheme에서 관리하므로 제거
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 40, color: color),
                Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
            const Spacer(),
            Text(title, style: Theme.of(context).textTheme.bodySmall), // 테마의 bodySmall 사용
          ],
        ),
      ),
    );
  }
}