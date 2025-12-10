import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'services/active_chat_room_manager.dart';
import 'services/local_notification_service.dart';
import 'utils/initialization.dart';
import 'widgets/auth_gate.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // 안전을 위해 추가하는 것이 좋습니다.
  await initializeApp();
  LocalNotificationService.init();

  // Foreground 메시지 처리
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    final chatIdStr = message.data['chat_id'];
    if (chatIdStr != null) {
      final chatId = int.tryParse(chatIdStr);
      // 현재 보고 있는 채팅방이 아니면 알림 띄우기
      if (chatId != null && chatId != ActiveChatRoomManager().activeChatId) {
        LocalNotificationService.showNotification(
          id: chatId,
          title: message.notification?.title ?? '새 메시지',
          body: message.notification?.body ?? '',
        );
      }
    }
  });

  runApp(const MyApp());
}

// StatelessWidget -> StatefulWidget으로 변경
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  
  @override
  void initState() {
    super.initState();
    // 앱이 실행될 때 권한 요청 함수 실행
    _requestPermission();
  }

  Future<void> _requestPermission() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    // Android 13 이상 및 iOS를 위한 권한 요청
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    debugPrint('User granted permission: ${settings.authorizationStatus}');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Viraen',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const AuthGate(),
    );
  }
}