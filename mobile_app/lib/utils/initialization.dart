import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/widgets.dart';

Future<void> initializeApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Firebase 초기화 (FCM 사용을 위해)
  try {
    // Firebase 앱이 이미 초기화되어 있는지 확인
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    } else {
    }
  } catch (e) {
    // Firebase 초기화 오류는 무시합니다.
  }
  
  // .env 파일 로드
  await dotenv.load(fileName: ".env");
  
  // Supabase 초기화 (.env 파일에서 값 읽어오기)
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? '',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
  );
}
