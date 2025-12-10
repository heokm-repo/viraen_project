import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';

/// Supabase Storage 이미지 업로드 서비스
/// 
/// Supabase Storage를 사용하여 이미지를 업로드합니다.
class SupabaseStorageService {
  final SupabaseClient _supabase = Supabase.instance.client;
  
  /// 단일 이미지 업로드
  Future<String> uploadImage(File imageFile, {String? folder}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('로그인이 필요합니다.');
      }

      // 파일명 생성 (타임스탬프 + 원본 파일명)
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = imageFile.path.split('/').last.split('\\').last;
      final uniqueFileName = '${timestamp}_$fileName';
      
      // 업로드 경로 설정
      final uploadPath = folder != null 
          ? '$folder/$uniqueFileName'
          : 'products/$uniqueFileName';

      // 파일 읽기
      final fileBytes = await imageFile.readAsBytes();
      
      // Supabase Storage에 업로드
      await _supabase.storage
          .from('product-images')
          .uploadBinary(
            uploadPath,
            fileBytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );

      // 공개 URL 가져오기
      final publicUrl = _supabase.storage
          .from('product-images')
          .getPublicUrl(uploadPath);

      return publicUrl;
    } catch (e) {
      throw Exception('이미지 업로드 실패: $e');
    }
  }
  
  /// 여러 이미지 업로드
  Future<List<String>> uploadImages(
    List<File> imageFiles, {
    String? folder,
    Function(int current, int total)? onProgress,
  }) async {
    List<String> imageUrls = [];
    
    for (int i = 0; i < imageFiles.length; i++) {
      try {
        if (onProgress != null) {
          onProgress(i + 1, imageFiles.length);
        }
        
        final url = await uploadImage(imageFiles[i], folder: folder);
        imageUrls.add(url);
      } catch (e) {
        // 하나라도 실패하면 전체 업로드 중단
        throw Exception('이미지 업로드 실패 [${i + 1}/${imageFiles.length}]: $e');
      }
    }
    
    return imageUrls;
  }
}


