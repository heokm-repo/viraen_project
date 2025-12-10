import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/login_screen.dart';

/*
flutter run -d chrome --web-port 3000 --web-browser-flag "--user-data-dir=./.chrome_dev"
flutter run -d chrome --web-port 3000
*/

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // .env 로드
  await dotenv.load(fileName: ".env");

  // Supabase 초기화 (환경변수 사용)
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? '',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
  );

  runApp(const AdminApp());
}

class AdminApp extends StatefulWidget {
  const AdminApp({super.key});

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  @override
  void initState() {
    super.initState();
    // [중요] Auth 상태 변경 감지 (로그인 직후 리다이렉트 처리용)
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      // 로그인 성공 시 로직은 LoginScreen 내부의 _checkSession에서 처리되거나
      // 여기서 전역 네비게이션으로 처리할 수도 있습니다.
      // 지금은 LoginScreen이 첫 화면이므로 거기서 처리하게 둡니다.
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Viraen Admin',
      theme: ThemeData(useMaterial3: true),
      // 시작 화면을 로그인 화면으로 설정
      home: const LoginScreen(), 
    );
  }
}