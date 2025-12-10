import 'package:flutter/foundation.dart'; // kIsWeb 확인용
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_layout.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;
  final SupabaseClient _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  // 1. 이미 로그인된 상태인지 확인
  Future<void> _checkSession() async {
    final session = _supabase.auth.currentSession;
    if (session != null) {
      await _checkAdminRole(session.user.id);
    }
  }

  // 2. 관리자 권한 확인 (핵심 로직 ⭐)
  Future<void> _checkAdminRole(String userId) async {
    setState(() => _isLoading = true);

    try {
      // users 테이블에서 내 role 조회
      final data = await _supabase
          .from('users')
          .select('role')
          .eq('id', userId)
          .maybeSingle();

      if (data != null && data['role'] == 'ADMIN') {
        // ✅ 관리자 확인됨 -> 대시보드로 이동
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          // MaterialPageRoute(builder: (context) => const DashboardScreen()),
          MaterialPageRoute(builder: (context) => const AdminLayout()),
        );
      } else {
        // ❌ 관리자 아님 (일반 유저가 들어옴) -> 로그아웃 & 경고
        await _supabase.auth.signOut();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(
            content: const Text('접근 권한이 없습니다. 관리자 계정으로 로그인해주세요.'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (e) {
      debugPrint('권한 확인 에러: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('에러 발생: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 3. 구글 로그인 요청
  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      // 웹에서는 리다이렉트 방식 사용
      await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb 
            ? 'http://localhost:3000' // 웹이면 3000번 포트로 돌아와라!
            : 'io.supabase.flutter://login-callback',
      );
      
      // 웹은 리다이렉트되므로 여기 아래 코드는 모바일 앱에서만 실행되거나,
      // 팝업 방식일 때 실행됩니다. 웹 흐름은 onAuthStateChange에서 잡는 게 안전합니다.
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('로그인 실패: $e')),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400), // 웹에서 너무 넓어지지 않게
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.admin_panel_settings, 
                    size: 64, 
                    color: Theme.of(context).colorScheme.primary
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Viraen 관리자',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text('접근을 위해 로그인해주세요', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 32),
                  
                  if (_isLoading)
                    const CircularProgressIndicator()
                  else
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: _signInWithGoogle,
                        icon: Image.asset('assets/images/google_logo.png', height: 24), // 구글 아이콘 이미지 사용
                        label: const Text('Google 계정으로 로그인'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}