import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_storage_service.dart';

class UserService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();
  final SupabaseStorageService _storageService = SupabaseStorageService();
  
  User? get currentUser => _supabase.auth.currentUser;

  Future<Map<String, dynamic>?> getUserProfile() async {
    final user = currentUser;
    if (user == null) return null;

    final profileResponse = await _supabase
        .from('users')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (profileResponse == null) {
      await Future.delayed(const Duration(seconds: 1));
      final retryResponse = await _supabase
          .from('users')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      return retryResponse;
    }
    return profileResponse;
  }

  Future<File?> pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      return File(image.path);
    }
    return null;
  }

  Future<void> updateUserProfile({
    required String name,
    File? image,
    String? existingImageUrl,
  }) async {
    final user = currentUser;
    if (user == null) throw Exception("User not logged in.");

    String? newImageUrl = existingImageUrl;
    if (image != null) {
      newImageUrl = await _storageService.uploadImage(image, folder: 'profiles');
    }

    await _supabase.from('users').update({
      'nickname': name.trim(),
      'profile_image': newImageUrl,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', user.id);
  }

  Future<void> withdrawUser() async {
    final user = currentUser;
    if (user == null) throw Exception('User not logged in.');

    await _supabase.rpc(
      'withdraw_user',
      params: {'target_user_id': user.id},
    );
    // signOut()은 호출하지 않음 - UI에서 로딩 다이얼로그를 닫은 후 호출하도록 함
  }
}
