import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminActionService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // 1. 제재 집행
  Future<void> executeSanction({
    int? reportId,
    required String targetUserId,
    required String reason,
    required String type,        // 'SUSPENDED', 'BANNED', 'WARNING'
    int? targetProductId,
    int? suspensionDays,         // 1, 3, 7, 30
    String? pushTitle,
    String? pushBody,
  }) async {
    final adminId = _supabase.auth.currentUser?.id;
    if (adminId == null) throw Exception('관리자 권한이 없습니다.');

    try {
      // 1. [DB 처리] RPC 함수 호출 (유저 정지 + 상품 숨김 + 제재 기록 생성을 한 방에)
      // 주의: DB 함수 파라미터 이름과 정확히 맞춰야 합니다.
      await _supabase.rpc('execute_sanction', params: {
        'target_user_id': targetUserId,
        'sanction_type': type,
        'suspension_days': suspensionDays ?? 0, // null이면 0 전송
        'admin_reason': reason,
        'admin_id': adminId,  // 기록용 (함수에 파라미터 추가 필요 시)
        'p_report_id': reportId, // 신고 처리용 (함수에 파라미터 추가 필요 시)
      });

      // 2. 상품 신고인 경우: 해당 상품 상태를 BANNED로 변경
      if (targetProductId != null) {
        await _supabase
            .from('products')
            .update({'status': 'BANNED'})
            .eq('id', targetProductId);
      }

      // 2. [푸시 알림] DB 작업 성공 시에만 발송
      try {
        String title = pushTitle ?? '제재 안내';
        String body = pushBody ?? reason;
        
        await _supabase.functions.invoke(
          'send-push-notification',
          body: {
            'user_id': targetUserId,
            'title': title,
            'body': body,
            'chat_id': null,
          },
        );
      } catch (e) {
        debugPrint('푸시 전송 실패 (제재는 적용됨): $e');
      }

    } catch (e) {
      debugPrint('제재 처리 실패: $e');
      rethrow;
    }
  }

  // 2. 신고 반려
  Future<void> rejectReport({required int reportId, String? relatedImageId}) async {
    try {
      await _supabase
          .from('reports')
          .update({'status': 'REJECTED'})
          .eq('id', reportId);
    } catch (e) {
      debugPrint('신고 반려 실패: $e');
      rethrow;
    }
  }
  
  // 3. 제재 철회
  Future<void> liftSanction(String userId) async {
    try {
      // 1. RPC 호출 (DB 상태 변경)
      await _supabase.rpc('lift_sanction', params: {
        'target_user_id': userId,
      });

      // 2. [추천] 제재 해제 알림 발송 (선택 구현)
      try {
        await _supabase.functions.invoke(
          'send-push-notification',
          body: {
            'user_id': userId,
            'title': '계정 제재 해제 안내',
            'body': '관리자에 의해 계정 제재가 해제되었습니다. 다시 서비스를 이용하실 수 있습니다.',
            'chat_id': null, // 채팅방 이동이 아니므로 null
          },
        );
      } catch (pushError) {
        // 알림 실패는 기능 동작(제재 해제)에 영향을 주면 안 되므로 로그만 남김
        debugPrint('제재 해제 알림 전송 실패: $pushError');
      }

      debugPrint('제재 철회 및 상품 복구 완료: $userId');

    } catch (e) {
      debugPrint('제재 철회 실패: $e');
      rethrow;
    }
  }
}