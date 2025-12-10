import 'package:flutter/foundation.dart'; // kIsWeb 사용을 위해
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Google로 로그인 (웹 리다이렉트 방식)
  Future<bool> signInWithGoogle() async {
    try {
      // 1. 웹인지 모바일인지에 따라 리다이렉트 주소 설정
      // 웹: 설정 안 함 (기본값), 모바일: 딥링크 사용
      final String? redirectUrl = kIsWeb ? null : 'viraen://login-callback';

      // 2. 로그인 요청
      await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectUrl,
        authScreenLaunchMode: LaunchMode.externalApplication, // 외부 브라우저(크롬 등)로 열기
      );

      // 주의: 이 방식은 로그인 성공 여부를 여기서 바로 리턴받지 않습니다.
      // 앱이 다시 켜질 때 main.dart의 AuthGate가 감지합니다.
      return true;
      
    } on AuthException {
      rethrow;
    } catch (error) {
      rethrow;
    }
  }

  // 로그아웃
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // 현재 사용자 정보 가져오기
  User? get currentUser => _supabase.auth.currentUser;

  // 인증 상태 변경 감지 스트림
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;
}