import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../services/product_service.dart';
import '../constants/app_colors.dart';
import '../utils/constants.dart';
import '../widgets/product_list_item.dart';
import '../widgets/empty_state_widget.dart';
import 'detail_screen.dart';

class MyPageScreen extends StatefulWidget {
  const MyPageScreen({super.key});

  @override
  State<MyPageScreen> createState() => _MyPageScreenState();
}

class _MyPageScreenState extends State<MyPageScreen> {
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();
  final ProductService _productService = ProductService();
  
  Map<String, dynamic>? _userProfile;
  List<Map<String, dynamic>> _myProducts = [];
  bool _isLoading = true;
  bool _isEditingProfile = false;
  final _nameController = TextEditingController();
  File? _selectedProfileImage;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    try {
      final user = _authService.currentUser;
      if (user == null) return;
      
      final profile = await _userService.getUserProfile();
      final products = await _productService.getMyProducts();

      setState(() {
        _userProfile = profile;
        _myProducts = products;
        if (profile != null) {
          _nameController.text = profile['nickname'] ?? 
                                 profile['google_name'] ?? 
                                 user.email?.split('@')[0] ?? 
                                 '사용자';
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('데이터를 불러오는 중 오류가 발생했습니다: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _pickProfileImage() async {
    try {
      final image = await _userService.pickImage();
      if (image != null) {
        setState(() => _selectedProfileImage = image);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('이미지 선택 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  Future<void> _updateProfile() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('이름을 입력해주세요.')),
      );
      return;
    }

    try {
      // 로딩 표시 (선택 사항)
      setState(() => _isLoading = true);

      await _userService.updateUserProfile(
        name: _nameController.text.trim(),
        image: _selectedProfileImage,
        existingImageUrl: _userProfile?['profile_image'],
      );

      setState(() {
        _isEditingProfile = false;
        _selectedProfileImage = null;
      });

      await _loadUserData(); // 데이터 새로고침

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('프로필이 업데이트되었습니다.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('프로필 업데이트 중 오류가 발생했습니다: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }


  Future<void> _showLogoutDialog() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('로그아웃'),
        content: const Text('정말 로그아웃하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('로그아웃'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _authService.signOut();
      // AuthWrapper나 StreamBuilder에 의해 자동으로 로그인 화면으로 갈 수 있지만,
      // 명시적으로 이동이 필요한 경우 아래 주석 해제
      // if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  // 약관 확인 다이얼로그
  Future<void> _showTermsDialog() async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('약관 확인'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('확인하실 약관을 선택해주세요.'),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.privacy_tip, color: AppColors.primary),
              title: const Text('개인정보 처리방침'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                _launchUrl(AppUrls.privacyPolicy);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.location_on, color: AppColors.primary),
              title: const Text('위치기반 서비스 이용약관'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                _launchUrl(AppUrls.locationTerms);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('약관 페이지를 열 수 없습니다.')),
        );
      }
    }
  }

  // ★ 핵심: 회원 탈퇴 로직
  Future<void> _showWithdrawalDialog() async {
    // 1. 재확인 팝업
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('회원 탈퇴'),
        content: const Text(
          '탈퇴 시 모든 판매 내역이 숨김 처리됩니다.\n30일 이내에 로그인하면 복구 가능하지만,\n그 이후에는 영구 삭제됩니다.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              '탈퇴하기',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // 2. 로딩 다이얼로그 표시
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // 3. 탈퇴 서비스 호출 (RPC) - signOut()은 호출하지 않음
      await _userService.withdrawUser();

      // [성공 시]
      // 먼저 로딩 다이얼로그를 닫고, 그 다음에 signOut() 호출
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(); // 로딩 닫기

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('탈퇴 처리가 완료되었습니다.')),
        );
      }

      // 로그아웃 처리 (signOut()은 로딩 다이얼로그를 닫은 후에 호출)
      await _authService.signOut();

    } catch (e) {
      // [실패 시]
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(); // 로딩 닫기 (★중요)

      String errorMessage = '탈퇴 처리 중 오류가 발생했습니다.';
      final errorString = e.toString().toLowerCase(); // 소문자로 통일해서 검사

      // 에러 메시지 분석
      if (errorString.contains('신고') || errorString.contains('report') || errorString.contains('pending')) {
        errorMessage = '진행 중인 신고 건이 있어 탈퇴할 수 없습니다.';
      } else if (errorString.contains('제재') || errorString.contains('banned')) {
        errorMessage = '운영 정책 위반으로 제재된 계정은 탈퇴할 수 없습니다.';
      } else {
        // 개발용 에러 확인 (배포 시에는 주석 처리하거나 로그로만 남김)
        debugPrint('Withdrawal Error: $e'); 
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('마이페이지')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('마이페이지')),
        body: const Center(child: Text('로그인이 필요합니다.')),
      );
    }

    // 프로필 정보 계산
    final profileImageUrl = _userProfile?['profile_image'] ?? 
                           user.userMetadata?['avatar_url'] ?? 
                           '';
    final displayName = _userProfile?['nickname'] ?? 
                       _userProfile?['google_name'] ?? 
                       user.userMetadata?['full_name'] ?? 
                       user.email?.split('@')[0] ?? 
                       '사용자';
    final email = _userProfile?['email'] ?? user.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('마이페이지'),
        actions: [
          if (_isEditingProfile)
            TextButton(
              onPressed: _updateProfile,
              child: const Text('저장', style: TextStyle(color: AppColors.textLight)),
            )
          else
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                setState(() {
                  _isEditingProfile = true;
                  // 편집 시작 시 현재 이름으로 컨트롤러 초기화
                  _nameController.text = displayName;
                });
              },
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadUserData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. 프로필 섹션
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundImage: _selectedProfileImage != null
                                ? FileImage(_selectedProfileImage!)
                                : (profileImageUrl.isNotEmpty
                                    ? NetworkImage(profileImageUrl) as ImageProvider
                                    : null),
                            child: profileImageUrl.isEmpty && _selectedProfileImage == null
                                ? const Icon(Icons.person, size: 50)
                                : null,
                          ),
                          if (_isEditingProfile)
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: CircleAvatar(
                                radius: 18,
                                backgroundColor: AppColors.primary,
                                child: IconButton(
                                  icon: const Icon(Icons.camera_alt, size: 18, color: AppColors.textLight),
                                  onPressed: _pickProfileImage,
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_isEditingProfile)
                        TextField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: '이름',
                            border: OutlineInputBorder(),
                          ),
                        )
                      else
                        Text(
                          displayName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        email,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSub,
                        ),
                      ),
                      if (_isEditingProfile)
                        Padding(
                          padding: const EdgeInsets.only(top: 16.0),
                          child: TextButton(
                            onPressed: () {
                              setState(() {
                                _isEditingProfile = false;
                                _selectedProfileImage = null;
                                _nameController.text = displayName; // 취소 시 원래 이름으로
                              });
                            },
                            child: const Text('취소', style: TextStyle(color: Colors.grey)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // 2. 약관 확인 섹션
              Card(
                child: ListTile(
                  leading: const Icon(Icons.description, color: AppColors.primary),
                  title: const Text('약관 확인'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showTermsDialog,
                ),
              ),
              const SizedBox(height: 24),
              
              // 3. 내 판매 상품 섹션
              const Text(
                '내 판매 상품',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              
              if (_myProducts.isEmpty)
                const EmptyStateWidget(
                  icon: Icons.inventory_2_outlined,
                  message: '등록한 상품이 없습니다',
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _myProducts.length,
                  separatorBuilder: (context, index) => const Divider(),
                  itemBuilder: (context, index) {
                    final product = _myProducts[index];
                    return ProductListItem(
                      product: product,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DetailScreen(productId: product['id']),
                          ),
                        ).then((_) => _loadUserData()); // 돌아오면 갱신
                      },
                      showDescription: false,
                      isCompact: true,
                    );
                  },
                ),
              
              const SizedBox(height: 32),
              
              // 4. 하단 버튼 (로그아웃 & 탈퇴)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _showLogoutDialog,
                  icon: const Icon(Icons.logout),
                  label: const Text('로그아웃'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 회원 탈퇴 버튼
              InkWell(
                onTap: _showWithdrawalDialog,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  child: const Text(
                    '회원 탈퇴',
                    style: TextStyle(
                      color: Colors.grey, // 너무 강조되지 않게 회색 처리
                      fontSize: 14,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}