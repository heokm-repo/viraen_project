import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class AdminReportQueryService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // 1. 신고 목록 가져오기
  Future<Map<String, dynamic>> getReports({
    required int page,
    required int pageSize,
    String? statusFilter,
    String? siDo,
    String? siGunGu,
    String? eupMyeonDong,
  }) async {
    try {
      final from = (page - 1) * pageSize;
      String? paramStatus;
      if (statusFilter == 'PENDING') {
        paramStatus = 'PENDING';
      } else if (statusFilter == 'RESOLVED' || statusFilter == 'COMPLETED') {
        paramStatus = 'COMPLETED';
      } else {
        // null 또는 'ALL' 등: 전체 조회 → 상태 필터 미적용
        paramStatus = null;
      }

      final response = await _supabase.rpc(
        'get_admin_reports',
        params: {
          'p_limit': pageSize,
          'p_offset': from,
          'p_status': paramStatus,
          'p_si_do': siDo,
          'p_si_gun_gu': siGunGu,
          'p_eup_myeon_dong': eupMyeonDong,
        },
      );

      final data = List<Map<String, dynamic>>.from(response);
      
      int totalCount = 0;
      if (data.isNotEmpty) {
        totalCount = data[0]['total_count'] ?? 0;
      }

      return {
        'data': data,
        'count': totalCount,
      };
    } catch (e) {
      throw Exception('신고 목록 로드 실패: $e');
    }
  }

  /// 2. 시/도 목록 가져오기 (지역 필터용)
  Future<List<String>> getSiDoList() async {
    try {
      // 모든 지역의 시/도 데이터를 가져온 후 Dart에서 중복 제거
      final response = await _supabase
          .from('regions')
          .select('si_do');

      final List<String> list = (response as List)
          .map((e) => e['si_do'] as String)
          .toSet() // 중복 제거
          .toList();
      
      list.sort();
      return ['전체', ...list];
    } catch (e) {
      return ['전체'];
    }
  }

  /// 3. 시/군/구 목록 가져오기 (선택된 시/도에 따라)
  Future<List<String>> getSiGunGuList(String siDo) async {
    if (siDo == '전체') return ['전체'];
    try {
      final response = await _supabase
          .from('regions')
          .select('si_gun_gu')
          .eq('si_do', siDo);

      final List<String> list = (response as List)
          .map((e) => e['si_gun_gu'] as String)
          .toSet()
          .toList();
      
      list.sort();
      return ['전체', ...list];
    } catch (e) {
      return ['전체'];
    }
  }

  /// 4. 읍/면/동 목록 가져오기 (선택된 시/군/구에 따라)
  Future<List<String>> getEupMyeonDongList(String siDo, String siGunGu) async {
    if (siGunGu == '전체') return ['전체'];
    try {
      final response = await _supabase
          .from('regions')
          .select('eup_myeon_dong')
          .eq('si_do', siDo)
          .eq('si_gun_gu', siGunGu);

      final List<String> list = (response as List)
          .map((e) => e['eup_myeon_dong'] as String)
          .toSet()
          .toList();
      
      list.sort();
      return ['전체', ...list];
    } catch (e) {
      return ['전체'];
    }
  }

  // 5. 신고 상세 정보 가져오기
  Future<Map<String, dynamic>> getReportDetails(int targetType, String targetId) async {
    try {
      if (targetType == 1) { // 상품 신고
        final productId = int.tryParse(targetId);
        if (productId == null) {
           debugPrint('❌ 잘못된 상품 ID 형식: $targetId');
           return {};
        }

        final product = await _supabase
            .from('products')
            .select('*, seller:users!seller_id(*), region:regions!region_id(*)')
            .eq('id', productId)
            .single();
        return {'product': product, 'seller': product['seller'], 'region': product['region']};
      } 
      else if (targetType == 0) { // 유저 신고
        final user = await _supabase.from('users').select('*').eq('id', targetId).single();
        return {'seller': user};
      }
      return {};
    } catch (e) { return {}; }
  }
}