// lib/theme/theme_manager.dart

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

// 테마 모드를 나타내는 Enum
enum AppThemeMode { light, dark, system } 

class ThemeManager extends ChangeNotifier {
  AppThemeMode _themeMode = AppThemeMode.system;

  // 1. 초기 로드
  ThemeManager() {
    _loadThemeMode();
  }

  AppThemeMode get themeMode => _themeMode;

  // 2. 테마 로드 (저장된 값 가져오기)
  Future<void> _loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final savedMode = prefs.getString('themeMode') ?? 'system';
    
    // 문자열을 Enum으로 변환
    _themeMode = AppThemeMode.values.firstWhere(
      (e) => e.toString().split('.').last == savedMode,
      orElse: () => AppThemeMode.system,
    );
    notifyListeners(); // 상태 변경 알림
  }

  // 3. 테마 저장 및 적용 (사용자가 변경했을 때)
  Future<void> setThemeMode(AppThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    // Enum을 문자열로 변환하여 저장
    await prefs.setString('themeMode', mode.toString().split('.').last);
  }
  
  // 4. Flutter에 실제 적용될 테마를 리턴하는 Getter
  ThemeMode get flutterThemeMode {
    switch (_themeMode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }
}