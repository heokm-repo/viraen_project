import 'package:flutter/material.dart';
import '../services/admin_report_query_service.dart';
import '../services/admin_product_query_service.dart';
import '../services/admin_user_query_service.dart';
import '../services/admin_action_service.dart';

class ReportDetailDialog extends StatefulWidget {
  final int reportId;
  final int targetType;
  final String targetId;
  final String reportReason;
  final Map<String, dynamic>? reporter;
  final String? reportDescription;
  final String? reportStatus; // 신고 상태 추가

  const ReportDetailDialog({
    super.key,
    required this.reportId,
    required this.targetType,
    required this.targetId,
    required this.reportReason,
    this.reporter,
    this.reportDescription,
    this.reportStatus, // 신고 상태 추가
  });

  @override
  State<ReportDetailDialog> createState() => _ReportDetailDialogState();
}

class _ReportDetailDialogState extends State<ReportDetailDialog> {
  final AdminReportQueryService _reportService = AdminReportQueryService();
  final AdminProductQueryService _productService = AdminProductQueryService();
  final AdminUserQueryService _userService = AdminUserQueryService();
  final AdminActionService _actionService = AdminActionService();
  
  bool _isLoading = true;
  bool _isProcessing = false;

  Map<String, dynamic>? _product;
  Map<String, dynamic>? _seller;
  Map<String, dynamic>? _region;
  List<Map<String, dynamic>> _otherProducts = [];
  int _sanctionCount = 0;

  // 제재 다이얼로그용 컨트롤러
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _pushTitleController = TextEditingController();
  final TextEditingController _pushBodyController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    _pushTitleController.dispose();
    _pushBodyController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    final data = await _reportService.getReportDetails(widget.targetType, widget.targetId);
    
    if (mounted) {
      setState(() {
        _product = data['product'];
        _seller = data['seller'];
        _region = data['region'];
      });

      // 상품 신고일 경우 판매자의 다른 물건 로드 (ProductService 사용)
      if (widget.targetType == 1 && _seller != null && _product != null) {
        final others = await _productService.getSellerOtherProducts(_seller!['id'], _product!['id']);
        if (mounted) setState(() => _otherProducts = others);
      }

      // 제재 횟수 조회 (UserService 사용)
      String? targetUserId;
      if (widget.targetType == 0) targetUserId = widget.targetId;
      else if (widget.targetType == 1 && _seller != null) targetUserId = _seller!['id'];

      if (targetUserId != null) {
        final count = await _userService.getUserSanctionCount(targetUserId);
        if (mounted) setState(() => _sanctionCount = count);
      }
      
      setState(() => _isLoading = false);
    }
  }

  Future<void> _processReport(String status) async {
    if (status == 'REJECTED') {
      await _actionService.rejectReport(reportId: widget.reportId);
      _showResult('신고가 반려되었습니다.');
      return;
    }
    
    // 제재 처리: 제재 타입 선택 다이얼로그 표시
    _showSanctionTypeDialog();
  }

  // 제재 타입 선택 다이얼로그
  void _showSanctionTypeDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('제재 타입 선택'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                title: const Text('경고'),
                subtitle: const Text('경고 조치만 기록됩니다'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _showQuickSanctionDialog('WARNING', null);
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.timer_outlined, color: Colors.blue),
                title: const Text('기간 정지'),
                subtitle: const Text('계정을 일정 기간 정지시킵니다'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _showSuspensionDaysDialog();
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.block, color: Colors.red),
                title: const Text('영구 정지'),
                subtitle: const Text('계정을 영구적으로 정지시킵니다'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _showQuickSanctionDialog('BANNED', null);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('취소'),
            ),
          ],
        );
      },
    );
  }

  // 기간 정지 기간 선택 다이얼로그
  void _showSuspensionDaysDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('기간 정지 기간 선택'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('1일 정지'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _showQuickSanctionDialog('SUSPENDED', 1);
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('3일 정지'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _showQuickSanctionDialog('SUSPENDED', 3);
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('7일 정지'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _showQuickSanctionDialog('SUSPENDED', 7);
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('30일 정지'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _showQuickSanctionDialog('SUSPENDED', 30);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('취소'),
            ),
          ],
        );
      },
    );
  }

  // 빠른 제재 다이얼로그 (타입과 기간이 이미 정해진 경우)
  void _showQuickSanctionDialog(String type, int? days) {
    final targetUserId = _seller?['id'] ?? ((widget.targetType == 0) ? widget.targetId : null);
    if (targetUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('대상 유저를 찾을 수 없습니다.')),
      );
      return;
    }

    // 관리자 체크
    final user = _seller ?? (widget.targetType == 0 ? {'role': 'USER'} : null);
    if (user != null && (user['role'] == 'ADMIN' || user['role'] == 'SYSTEM')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('관리자나 시스템 계정은 제재할 수 없습니다.')),
      );
      return;
    }

    // 기본값 초기화
    _reasonController.text = widget.reportReason;
    _pushBodyController.text = '';

    // 타입에 따른 기본 제목 설정
    String defaultTitle = '제재 안내';
    String defaultBody = '';
    if (type == 'WARNING') {
      defaultTitle = '경고 안내';
      defaultBody = '운영 정책 위반으로 경고 조치되었습니다.';
    } else if (type == 'SUSPENDED' && days != null) {
      defaultTitle = '기간 정지 안내';
      defaultBody = '운영 정책 위반으로 계정이 $days일 동안 정지되었습니다.';
    } else if (type == 'BANNED') {
      defaultTitle = '영구 정지 안내';
      defaultBody = '운영 정책 위반으로 계정이 영구 정지되었습니다.\n고객센터에 문의해주세요.';
    }

    _pushTitleController.text = defaultTitle;
    _pushBodyController.text = defaultBody;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            type == 'WARNING' ? '경고' : type == 'BANNED' ? '영구 정지' : '$days일 정지',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _reasonController,
                  decoration: const InputDecoration(
                    labelText: '정지 사유 (DB 및 기록용)',
                    hintText: '예: 허위 매물 반복 등록',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pushTitleController,
                  decoration: const InputDecoration(
                    labelText: '푸시 제목',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pushBodyController,
                  decoration: const InputDecoration(
                    labelText: '푸시 내용',
                  ),
                  maxLines: 4,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () => _executeSanction(targetUserId, type, days, dialogContext),
              child: const Text('확인'),
            ),
          ],
        );
      },
    );
  }

  // 제재 실행
  Future<void> _executeSanction(String userId, String type, int? days, BuildContext dialogContext) async {
    Navigator.pop(dialogContext); // 팝업 닫기
    setState(() => _isProcessing = true);

    try {
      await _actionService.executeSanction(
        reportId: widget.reportId,
        targetUserId: userId,
        reason: _reasonController.text.isEmpty ? widget.reportReason : _reasonController.text,
        type: type,
        suspensionDays: days,
        pushTitle: _pushTitleController.text.isEmpty ? null : _pushTitleController.text,
        pushBody: _pushBodyController.text.isEmpty ? null : _pushBodyController.text,
        targetProductId: widget.targetType == 1 ? int.tryParse(widget.targetId) : null,
      );
      _showResult('제재 처리가 완료되었습니다.');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('처리 실패: $e')));
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showResult(String message) {
    if (mounted) {
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  // 신고가 처리되었는지 확인
  bool get _isProcessed {
    final status = widget.reportStatus;
    return status != null && (status == 'RESOLVED' || status == 'REJECTED' || status == 'COMPLETED');
  }

  @override
  Widget build(BuildContext context) {
    final isUserReport = widget.targetType == 0;

    return Dialog(
      backgroundColor: const Color(0xFFF5F5F7),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 900,
        height: 700,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // 헤더
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    color: const Color(0xFFFFEBEB),
                    child: Row(
                      children: [
                        const Icon(Icons.campaign, color: Colors.red),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '신고 사유: ${widget.reportReason}',
                            style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 본문
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 좌측 상세
                        Expanded(
                          flex: 3,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionHeader(Icons.person_outline, '신고자 정보'),
                                _buildUserInfoCard(widget.reporter),
                                
                                if (widget.reportDescription != null && widget.reportDescription!.isNotEmpty)
                                  _buildDescriptionSection(widget.reportDescription!),

                                const Divider(height: 40),

                                _buildSectionHeader(
                                  isUserReport ? Icons.person_off : Icons.inventory_2_outlined,
                                  isUserReport ? '신고된 사용자 정보' : '신고된 상품 정보',
                                ),
                                if (isUserReport) 
                                  _buildUserInfoCard(_seller, isTarget: true)
                                else 
                                  _buildProductInfoCard(),
                                const Divider(height: 40),

                                if (!isUserReport && _seller != null) ...[
                                  _buildSectionHeader(Icons.storefront, '판매자 정보'),
                                  _buildUserInfoCard(_seller, isTarget: true),
                                ],
                              ],
                            ),
                          ),
                        ),
                        // 우측 사이드바
                        Container(
                          width: 280,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border(left: BorderSide(color: Colors.grey[200]!)),
                          ),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionHeader(Icons.shopping_cart_outlined, '판매자의 최근 다른 상품 (${_otherProducts.length}개)'),
                              const SizedBox(height: 16),
                              Expanded(
                                child: _otherProducts.isEmpty
                                    ? const Center(child: Text('다른 상품이 없습니다.', style: TextStyle(color: Colors.grey)))
                                    : GridView.builder(
                                        itemCount: _otherProducts.length,
                                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 2,
                                          crossAxisSpacing: 12,
                                          mainAxisSpacing: 12,
                                          childAspectRatio: 0.8,
                                        ),
                                        itemBuilder: (context, index) {
                                          final p = _otherProducts[index];
                                          final images = p['images'] as List?;
                                          final imgUrl = (images != null && images.isNotEmpty) ? images[0] : null;
                                          return Container(
                                            decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(8)),
                                            child: Column(
                                              children: [
                                                Expanded(
                                                  child: Container(
                                                    width: double.infinity,
                                                    decoration: BoxDecoration(
                                                      color: Colors.grey[200],
                                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                                                    ),
                                                    child: imgUrl != null
                                                        ? ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(8)), child: Image.network(imgUrl, fit: BoxFit.cover))
                                                        : const Icon(Icons.image, color: Colors.grey),
                                                  ),
                                                ),
                                                Padding(
                                                  padding: const EdgeInsets.all(8.0),
                                                  child: Text(p['title'], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 하단 버튼
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey[200]!))),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(onPressed: _isProcessing ? null : () => Navigator.pop(context), child: const Text('닫기', style: TextStyle(color: Colors.grey))),
                        // 처리된 신고인 경우 반려/제재 버튼 비활성화
                        if (!_isProcessed) ...[
                          const SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: _isProcessing ? null : () => _processReport('REJECTED'),
                            child: const Text('반려'),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: _isProcessing ? null : () => _processReport('RESOLVED'),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
                            child: _isProcessing ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('제재 처리', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ] else ...[
                          // 처리된 신고인 경우 상태 표시
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _getStatusText(widget.reportStatus ?? ''),
                              style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[700]),
          const SizedBox(width: 8),
          Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[800])),
        ],
      ),
    );
  }

  Widget _buildUserInfoCard(Map<String, dynamic>? user, {bool isTarget = false}) {
    if (user == null) return const Text('정보 없음', style: TextStyle(color: Colors.grey));
    final isBanned = user['status'] == 'BANNED';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.grey[100],
            backgroundImage: user['profile_image'] != null ? NetworkImage(user['profile_image']) : null,
            child: user['profile_image'] == null ? const Icon(Icons.person, color: Colors.grey) : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(user['nickname'] ?? '알 수 없음', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    if (_sanctionCount > 0 && isTarget)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(4)),
                        child: Text('제재 $_sanctionCount회', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                Text(user['email'] ?? '', style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
          if (isTarget)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: isBanned ? Colors.red[50] : Colors.green[50], borderRadius: BorderRadius.circular(20)),
              child: Text(isBanned ? '정지됨' : '활동중', style: TextStyle(color: isBanned ? Colors.red : Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
        ],
      ),
    );
  }

  // 신고 상태 텍스트 변환
  String _getStatusText(String status) {
    switch (status) {
      case 'RESOLVED':
        return '처리 완료';
      case 'REJECTED':
        return '반려됨';
      case 'COMPLETED':
        return '완료됨';
      default:
        return '처리됨';
    }
  }

  Widget _buildProductInfoCard() {
    if (_product == null) return const Text('정보 없음', style: TextStyle(color: Colors.grey));
    final images = _product!['images'] as List?;
    final imgUrl = (images != null && images.isNotEmpty) ? images[0] : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_region != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Chip(
                label: Text(_region!['full_name'] ?? '지역 정보 없음'),
                backgroundColor: Colors.grey[100],
                labelStyle: const TextStyle(fontSize: 12),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
                child: imgUrl != null
                    ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(imgUrl, fit: BoxFit.cover))
                    : const Icon(Icons.image_not_supported, color: Colors.grey),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_product!['title'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('${_product!['price']}원', style: const TextStyle(fontSize: 18, color: Colors.deepPurple, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Text(_product!['description'] ?? '', style: const TextStyle(color: Colors.grey), maxLines: 3, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // description에서 이미지 URL 추출 및 표시
  Widget _buildDescriptionSection(String description) {
    // 이미지 URL 추출 (정규식으로 http/https로 시작하는 URL 찾기)
    final urlRegex = RegExp(r'https?://[^\s\n]+');
    final matches = urlRegex.allMatches(description);
    final imageUrls = matches.map((m) => m.group(0)!).toList();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('📝 상세 내용', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 8),
          // 텍스트 내용 표시
          Text(description, style: const TextStyle(fontSize: 14, height: 1.4)),
          // 이미지 URL이 있으면 이미지로 표시
          if (imageUrls.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('🖼️ 감지된 이미지', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: imageUrls.map((url) {
                return GestureDetector(
                  onTap: () {
                    // 이미지 확대 보기
                    showDialog(
                      context: context,
                      builder: (context) => Dialog(
                        child: Stack(
                          children: [
                            InteractiveViewer(
                              child: Image.network(url, fit: BoxFit.contain),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: IconButton(
                                icon: const Icon(Icons.close, color: Colors.white),
                                onPressed: () => Navigator.pop(context),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black54,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Center(
                            child: Icon(Icons.broken_image, color: Colors.grey),
                          );
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          );
                        },
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}