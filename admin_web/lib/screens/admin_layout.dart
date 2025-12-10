import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dashboard_screen.dart';
import 'login_screen.dart';
import 'user_management_screen.dart'; // import 추가
import 'report_management_screen.dart'; // import 추가

class AdminLayout extends StatefulWidget {
  const AdminLayout({super.key});

  @override
  State<AdminLayout> createState() => _AdminLayoutState();
}

class _AdminLayoutState extends State<AdminLayout> {
  int _selectedIndex = 0;

  // 오른쪽 화면에 보여줄 페이지들
  List<Widget> get _pages => [
        const DashboardScreen(), // 0: 대시보드
        const UserManagementScreen(), // 1: 회원 관리 (연결!)
        const ReportManagementScreen(), // 2: 신고 관리 (연결!)
        Center(
          child: Text(
            '상품 관리 화면 (준비중)',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ), // 3
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // 1. 왼쪽 사이드바 (NavigationRail)
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (int index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Icon(Icons.admin_panel_settings, size: 40, color: Theme.of(context).colorScheme.primary),
            ),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: Text('대시보드'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: Text('회원 관리'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.report_gmailerrorred_outlined),
                selectedIcon: Icon(Icons.report),
                label: Text('신고 관리'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: Text('상품 관리'),
              ),
            ],
            // 하단 로그아웃 버튼 (trailing)
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: IconButton(
                    icon: Icon(Icons.logout, color: Theme.of(context).colorScheme.error),
                    onPressed: () async {
                      await Supabase.instance.client.auth.signOut();
                      if (context.mounted) {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (context) => const LoginScreen()),
                        );
                      }
                    },
                    tooltip: '로그아웃',
                  ),
                ),
              ),
            ),
          ),

          // 세로 구분선
          VerticalDivider(thickness: 1, width: 1, color: Theme.of(context).dividerTheme.color),

          // 2. 오른쪽 본문 내용 (Expanded)
          Expanded(
            child: _pages[_selectedIndex],
          ),
        ],
      ),
    );
  }
}