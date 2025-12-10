import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FcmService {
  static const _fcmTokenKey = 'fcm_token';

  static Future<void> saveFCMToken() async {
    try {
      // Firebase가 초기화되었는지 확인
      if (Firebase.apps.isEmpty) {
        return;
      }

      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        return;
      }

      // 1. 새 FCM 토큰 가져오기
      final newFcmToken = await FirebaseMessaging.instance.getToken();
      if (newFcmToken == null) {
        return;
      }

      // 2. 로컬에 저장된 토큰 가져오기
      final prefs = await SharedPreferences.getInstance();
      final localFcmToken = prefs.getString(_fcmTokenKey);

      // 3. 토큰이 다르거나 로컬 토큰이 없으면 DB 및 로컬에 업데이트
      if (newFcmToken != localFcmToken) {
        await Supabase.instance.client
            .from('users')
            .update({'fcm_token': newFcmToken})
            .eq('id', user.id);

        await prefs.setString(_fcmTokenKey, newFcmToken);
      }
    } catch (e) {
      // 오류는 무시
    }
  }
}