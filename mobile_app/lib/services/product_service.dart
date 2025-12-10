import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart'; // debugPrint용

class ProductService {
  final ImagePicker _picker = ImagePicker();
  final SupabaseClient _supabase = Supabase.instance.client;

  // 1. 이미지 선택
  Future<List<XFile>> pickImages(ImageSource source, {bool multi = false}) async {
    if (multi) {
      return await _picker.pickMultiImage();
    } else {
      final XFile? image = await _picker.pickImage(source: source);
      return image != null ? [image] : [];
    }
  }

  // 2. 이미지 업로드 (내부 함수)
  Future<List<String>> _uploadImages(List<XFile> images, String userId) async {
    try {
      List<String> imageUrls = [];
      
      for (int i = 0; i < images.length; i++) {
        final image = images[i];
        final file = File(image.path);
        
        // 파일 존재 및 크기 체크
        if (!await file.exists()) throw Exception('파일 없음');
        final fileSize = await file.length();
        if (fileSize > 10 * 1024 * 1024) throw Exception('10MB 초과');
        
        final fileName = '${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
        final fileBytes = await file.readAsBytes();
        
        await _supabase.storage.from('product-images').uploadBinary(
          fileName,
          fileBytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: false),
        );
        
        final imageUrl = _supabase.storage.from('product-images').getPublicUrl(fileName);
        imageUrls.add(imageUrl);
      }
      return imageUrls;
    } catch (e) {
      throw Exception('이미지 업로드 실패: $e');
    }
  }

  // 3. 상품 등록 (모든 정보 포함)
  Future<void> submitProduct({
    required String title,
    required String description,
    required int price,
    required List<XFile> images,
    required String sellerId,
    required String category,
    String? regionId,
    String? tradeLocation,
    String? tradeTime,
    bool isPriceNegotiable = false,
    bool isLocationNegotiable = false,
  }) async {
    if (images.isEmpty) throw Exception('최소 1개의 이미지를 선택해주세요.');

    final imageUrls = await _uploadImages(images, sellerId);
    
    final productData = {
      'title': title,
      'description': description,
      'price': price,
      'images': imageUrls,
      'seller_id': sellerId,
      'category': category,
      'status': 'SALE',
      'trade_location': tradeLocation,
      'trade_time': tradeTime,
      'is_price_negotiable': isPriceNegotiable,
      'is_location_negotiable': isLocationNegotiable,
    };

    if (regionId != null) {
      productData['region_id'] = regionId;
    }
    
    await _supabase.from('products').insert(productData);
  }

  // 4. 상품 삭제 (Soft Delete)
  Future<void> deleteProduct(int productId) async {
    try {
      await _supabase
          .from('products')
          .update({'status': 'DELETED'})
          .eq('id', productId);
    } catch (e) {
      debugPrint('상품 삭제 실패: $e');
      rethrow;
    }
  }

  // 5. [핵심 수정] 상품 목록 조회 (RPC 함수 사용)
  // 위치 기반, 검색어, 카테고리, 정렬, 상태 필터, 가격 범위 모두 적용
  Future<List<Map<String, dynamic>>> getProducts({
    required String regionId, // 필수: 현재 활성 동네 ID
    required int page,
    required int pageSize,
    String? keyword,
    String? category,
    String sortOrder = 'date', // date, dist, price_asc, price_desc
    bool onlyActive = false,
    int? minPrice, // 최소 가격
    int? maxPrice, // 최대 가격
  }) async {
    try {
      final offset = page * pageSize;

      // RPC 함수 호출
      final params = <String, dynamic>{
          'p_region_id': regionId,
          'p_limit': pageSize,
          'p_offset': offset,
          'p_keyword': keyword,
          'p_category': category,
          'p_sort_order': sortOrder,
          'p_only_active': onlyActive,
      };
      
      // 가격 범위 파라미터 추가 (null이 아닐 때만)
      if (minPrice != null) {
        params['p_min_price'] = minPrice;
      }
      if (maxPrice != null) {
        params['p_max_price'] = maxPrice;
      }

      final response = await _supabase.rpc(
        'get_nearby_products',
        params: params,
      );
    
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('상품 목록 로드 실패: $e');
      rethrow;
    }
  }

  // 6. 상품 상세 조회
  Future<Map<String, dynamic>> getProductDetail(int productId) async {
    final productResponse = await _supabase
        .from('products')
        .select()
        .eq('id', productId)
        .single();
    
    Map<String, dynamic> result = {'product': productResponse};

    if (productResponse['seller_id'] != null) {
      final sellerResponse = await _supabase
          .from('users')
          .select()
          .eq('id', productResponse['seller_id'])
          .maybeSingle();
      
      if (sellerResponse != null) {
        result['seller'] = sellerResponse;
      }
    }
    return result;
  }
  
  // 7. 내 판매 상품 조회
  Future<List<Map<String, dynamic>>> getMyProducts() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    final response = await _supabase
        .from('products')
        .select()
        .eq('seller_id', user.id)
        .neq('status', 'DELETED')
        .order('created_at', ascending: false);
        
    return List<Map<String, dynamic>>.from(response);
  }

  // 8. 상품 정보 수정
  Future<void> updateProduct({
    required int productId,
    required String title,
    required String description,
    required int price,
    required String category,
    String? tradeLocation,
    String? tradeTime,
    bool isPriceNegotiable = false,
    bool isLocationNegotiable = false,
    List<XFile>? newImages,
    List<String>? existingImageUrls,
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('로그인이 필요합니다.');

      final updateData = <String, dynamic>{
        'title': title,
        'description': description,
        'price': price,
        'category': category,
        'trade_location': tradeLocation,
        'trade_time': tradeTime,
        'is_price_negotiable': isPriceNegotiable,
        'is_location_negotiable': isLocationNegotiable,
      };

      // 이미지 업데이트 처리
      if (newImages != null || existingImageUrls != null) {
        List<String> finalImageUrls = existingImageUrls ?? [];
        
        // 새 이미지 업로드
        if (newImages != null && newImages.isNotEmpty) {
          final uploadedUrls = await _uploadImages(newImages, user.id);
          finalImageUrls.addAll(uploadedUrls);
        }

        // 최소 1개 이미지 필수
        if (finalImageUrls.isEmpty) {
          throw Exception('최소 1개의 이미지가 필요합니다.');
        }

        updateData['images'] = finalImageUrls;
      }

      await _supabase
          .from('products')
          .update(updateData)
          .eq('id', productId);
    } catch (e) {
      debugPrint('상품 수정 실패: $e');
      rethrow;
    }
  }

  // 9. 상품 상태 업데이트 (판매자만 가능)
  Future<void> updateProductStatus({
    required int productId,
    required String status,
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('로그인이 필요합니다.');

      // 판매자 확인
      final product = await _supabase
          .from('products')
          .select('seller_id')
          .eq('id', productId)
          .single();

      if (product['seller_id'] != user.id) {
        throw Exception('판매자만 상품 상태를 변경할 수 있습니다.');
      }

      await _supabase
          .from('products')
          .update({'status': status})
          .eq('id', productId);
    } catch (e) {
      debugPrint('상품 상태 업데이트 실패: $e');
      rethrow;
    }
  }
}