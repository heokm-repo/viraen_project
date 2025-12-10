import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class AppTheme {
  // Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      
      // Color Scheme
      colorScheme: ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.mood,
        error: AppColors.error,
        surface: AppColors.background,
        onPrimary: AppColors.textLight,
        onSecondary: AppColors.textMain,
        onError: AppColors.textLight,
        onSurface: AppColors.textMain,
        onSurfaceVariant: AppColors.textSub,
      ),
      
      // Scaffold 배경색
      scaffoldBackgroundColor: AppColors.background,
      
      // AppBar 테마
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textMain,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.textMain),
        scrolledUnderElevation: 0, 
        surfaceTintColor: Colors.transparent,
        shape: Border(
          bottom: BorderSide(
            color: AppColors.line, // 우리가 정의한 연한 회색
            width: 1,
          ),
        ),
      ),
      
      // Card 테마
      cardTheme: CardThemeData(
        color: AppColors.textLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.line, width: 1),
        ),
      ),
      
      // Button 테마
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textLight,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      ),
      
      // Input Decoration 테마
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.textLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
        labelStyle: const TextStyle(color: AppColors.textSub),
        hintStyle: const TextStyle(color: AppColors.textSub),
      ),
      
      // Divider 테마
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      
      // Icon 테마
      iconTheme: const IconThemeData(
        color: AppColors.textMain,
      ),
      
      // Text 테마
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: AppColors.textMain),
        displayMedium: TextStyle(color: AppColors.textMain),
        displaySmall: TextStyle(color: AppColors.textMain),
        headlineLarge: TextStyle(color: AppColors.textMain),
        headlineMedium: TextStyle(color: AppColors.textMain),
        headlineSmall: TextStyle(color: AppColors.textMain),
        titleLarge: TextStyle(color: AppColors.textMain),
        titleMedium: TextStyle(color: AppColors.textMain),
        titleSmall: TextStyle(color: AppColors.textMain),
        bodyLarge: TextStyle(color: AppColors.textMain),
        bodyMedium: TextStyle(color: AppColors.textMain),
        bodySmall: TextStyle(color: AppColors.textSub),
        labelLarge: TextStyle(color: AppColors.textMain),
        labelMedium: TextStyle(color: AppColors.textSub),
        labelSmall: TextStyle(color: AppColors.textSub),
      ),
      
      // Chip 테마
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.mood,
        labelStyle: const TextStyle(color: AppColors.textMain),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      
      // Progress Indicator 테마
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
      
      // Snackbar 테마
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.textMain,
        contentTextStyle: const TextStyle(color: AppColors.textLight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        behavior: SnackBarBehavior.floating,
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white, // 배경은 깨끗한 흰색
        elevation: 1, // 그림자를 살짝 줘서 본문 위로 떠 있는 느낌 (구분 확실함)
        selectedItemColor: AppColors.primary, // 선택된 아이콘 색상
        unselectedItemColor: AppColors.textSub, // 선택 안 된 아이콘 색상
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),

      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.background,
        indicatorColor: AppColors.mood,
        selectedIconTheme: const IconThemeData(color: AppColors.primary),
        unselectedIconTheme: const IconThemeData(color: AppColors.textMain),
        selectedLabelTextStyle: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
        unselectedLabelTextStyle: const TextStyle(color: AppColors.textMain),
      ),
    );
  }
}

