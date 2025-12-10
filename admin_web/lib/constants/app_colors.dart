import 'package:flutter/material.dart';

class AppColors {
  // 배경 (Base)
  static const Color background = Color(0xFFF9F9F9); // Off-White - 전체 화면 배경, 넓은 면적
  
  // 텍스트 색상
  static const Color textMain = Color(0xFF494949); // Charcoal - 제목, 본문 내용, 가장 중요한 정보
  static const Color textSub = Color(0xFF757575); // Medium Gray - 날짜, 리스트 부가 설명, 힌트 텍스트
  static const Color textLight = Color(0xFFFFFFFF); // 흰색 텍스트
  
  // 경계선 (Line)
  static const Color line = Color(0xFFBCBAB8); // Light Gray - 카드 테두리, 구분선, 비활성 버튼
  
  // 포인트 (Mood)
  static const Color mood = Color(0xFFDBC4F0); // Lavender - 카드/아이콘 배경, 서브 태그, 장식 요소
  
  // 강조 (Action)
  static const Color primary = Color(0xFF5F428B); // Deep Violet - '구매', '확인' 버튼, 활성 탭
  
  // 상태 색상
  static const Color error = Color(0xFFE53935); // Soft Red - 삭제, 경고 알림, 입력 오류 메시지
  static const Color success = Color(0xFF77BEF0); // Sky Blue - 완료 체크(✔), 성공 토스트 팝업, '인증 완료' 배지
  
  // 하위 호환성을 위한 별칭
  @Deprecated('Use textMain instead')
  static const Color textDark = textMain;
  
  // Dark Theme Specific Colors
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkLine = Color(0xFF3A3A3A);
  static const Color darkTextSub = Color(0xFFB0B0B0);
  static const Color darkSnackBarBackground = Color(0xFF2A2A2A);
}