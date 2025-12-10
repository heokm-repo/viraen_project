import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReportService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // 신고 사유 목록 (상수로 관리)
  static const List<String> reportReasons = [
    '부적절한 게시물/채팅',
    '사기 의심',
    '도배 및 스팸',
    '욕설 및 비하 발언',
    '거래 금지 품목',
    '기타 사유',
  ];

  /// 신고 제출 함수
  /// [targetType] 0: 유저, 1: 상품, 2: 채팅
  Future<void> submitReport({
    required int targetType,
    required String targetId,
    required String reason,
    String? description,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('로그인이 필요합니다.');

    try {
      await _supabase.from('reports').insert({
        'reporter_id': user.id,
        'target_type': targetType,
        'target_id': targetId, // DB가 TEXT 타입이므로 문자열로 저장
        'reason': reason,
        'description': description,
        'status': 'PENDING', // 대기 상태로 시작
      });
    } catch (e) {
      debugPrint('신고 제출 실패: $e');
      rethrow;
    }
  }
}