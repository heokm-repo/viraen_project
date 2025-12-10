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
    );
  }
  

  
  // Dark Theme
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      
      // Color Scheme
      colorScheme: ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.mood,
        error: AppColors.error,
        surface: AppColors.darkSurface,
        onPrimary: AppColors.textLight,
        onSecondary: AppColors.textLight,
        onError: AppColors.textLight,
        onSurface: AppColors.textLight,
        onSurfaceVariant: AppColors.darkTextSub,
      ),
      
      // Scaffold 배경색
      scaffoldBackgroundColor: AppColors.darkBackground,
      
      // AppBar 테마 (Light Theme와 동기화)
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkSurface,
        foregroundColor: AppColors.textLight,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.textLight),
        scrolledUnderElevation: 0, // 추가됨
        surfaceTintColor: Colors.transparent, // 추가됨
        shape: Border(
          bottom: BorderSide(
            color: AppColors.darkLine, // 다크 모드용 라인 색상
            width: 1,
          ),
        ),
      ),
      
      // Card 테마
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.darkLine, width: 1),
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
        fillColor: AppColors.darkSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.darkLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.darkLine),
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
        labelStyle: const TextStyle(color: AppColors.darkTextSub),
        hintStyle: const TextStyle(color: AppColors.darkTextSub),
      ),
      
      // Divider 테마
      dividerTheme: const DividerThemeData(
        color: AppColors.darkLine,
        thickness: 1,
        space: 1,
      ),
      
      // Icon 테마
      iconTheme: const IconThemeData(
        color: AppColors.textLight,
      ),
      
      // Text 테마
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: AppColors.textLight),
        displayMedium: TextStyle(color: AppColors.textLight),
        displaySmall: TextStyle(color: AppColors.textLight),
        headlineLarge: TextStyle(color: AppColors.textLight),
        headlineMedium: TextStyle(color: AppColors.textLight),
        headlineSmall: TextStyle(color: AppColors.textLight),
        titleLarge: TextStyle(color: AppColors.textLight),
        titleMedium: TextStyle(color: AppColors.textLight),
        titleSmall: TextStyle(color: AppColors.textLight),
        bodyLarge: TextStyle(color: AppColors.textLight),
        bodyMedium: TextStyle(color: AppColors.textLight),
        bodySmall: TextStyle(color: AppColors.darkTextSub),
        labelLarge: TextStyle(color: AppColors.textLight),
        labelMedium: TextStyle(color: AppColors.darkTextSub),
        labelSmall: TextStyle(color: AppColors.darkTextSub),
      ),
      
      // Chip 테마
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.mood.withAlpha((0xFF * 0.3).round()),
        labelStyle: const TextStyle(color: AppColors.textLight),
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
        backgroundColor: AppColors.darkSnackBarBackground, // 혹은 surface 등을 사용
        contentTextStyle: const TextStyle(color: AppColors.textLight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        behavior: SnackBarBehavior.floating,
      ),

      // Bottom Navigation Bar 테마 (추가됨)
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkSurface, // 다크 모드에서는 Surface 색상 사용
        elevation: 1,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.darkTextSub, // 어두운 테마의 보조 텍스트 색상
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),
    );
  }
}

