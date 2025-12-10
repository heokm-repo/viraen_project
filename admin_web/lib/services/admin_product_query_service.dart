import 'package:supabase_flutter/supabase_flutter.dart';

class AdminProductQueryService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // 판매자의 다른 판매 물품 가져오기
  Future<List<Map<String, dynamic>>> getSellerOtherProducts(String sellerId, int currentProductId) async {
    try {
      final response = await _supabase
          .from('products')
          .select()
          .eq('seller_id', sellerId)
          .neq('id', currentProductId)
          .neq('status', 'DELETED')
          .order('created_at', ascending: false)
          .limit(5);
      
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      return [];
    }
  }
}