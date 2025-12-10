import 'package:supabase_flutter/supabase_flutter.dart';

class AdminUserQueryService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // 1. 모든 회원 목록 가져오기 (검색 + 페이징)
  Future<Map<String, dynamic>> getUsers({
    required int page,
    required int pageSize,
    String? searchQuery,
  }) async {
    try {
      var query = _supabase.from('users').select('*');

      // 검색어 필터
      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.or('email.ilike.%$searchQuery%,nickname.ilike.%$searchQuery%');
      }

      // 페이징 범위 계산
      final from = (page - 1) * pageSize;
      final to = from + pageSize - 1;
      
      final response = await query
          .order('created_at', ascending: false)
          .range(from, to)
          .count(CountOption.exact);

      return {
        'data': List<Map<String, dynamic>>.from(response.data),
        // [수정] 불필요한 ?? 0 제거 (v2에서는 count가 null이 아님을 보장하는 경우가 많음)
        'count': response.count,
      };
    } catch (e) {
      throw Exception('유저 목록 로드 실패: $e');
    }
  }

  // 2. 특정 유저의 제재 횟수 조회
  Future<int> getUserSanctionCount(String userId) async {
    try {
      final response = await _supabase
          .from('user_sanctions')
          .select('*') 
          .eq('user_id', userId)
          .count(CountOption.exact);
      
      // [수정] 마찬가지로 불필요한 ?? 0 제거
      return response.count;
    } catch (e) {
      return 0; 
    }
  }
}