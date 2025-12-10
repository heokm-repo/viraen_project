import 'package:flutter/material.dart';
import '../services/admin_user_query_service.dart';
import '../services/admin_action_service.dart'; // 제재 실행용
import 'package:intl/intl.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final AdminUserQueryService _queryService = AdminUserQueryService();
  final AdminActionService _actionService = AdminActionService();

  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;

  // 페이징 & 검색 상태
  int _currentPage = 1;
  final int _pageSize = 10;
  int _totalCount = 0;
  String? _searchQuery;
  final TextEditingController _searchController = TextEditingController();

  // 제재 다이얼로그용 컨트롤러
  final TextEditingController _pushTitleController = TextEditingController();
  final TextEditingController _pushBodyController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    _pushTitleController.dispose();
    _pushBodyController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    setState(() => _isLoading = true);
    try {
      final result = await _queryService.getUsers(
        page: _currentPage,
        pageSize: _pageSize,
        searchQuery: _searchQuery,
      );

      setState(() {
        _users = result['data'];
        _totalCount = result['count'];
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // 기간 정지 기간 선택 다이얼로그
  void _showSuspensionDaysDialog(Map<String, dynamic> user) {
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
                  _showQuickSanctionDialog(user, 'SUSPENDED', 1);
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('3일 정지'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _showQuickSanctionDialog(user, 'SUSPENDED', 3);
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('7일 정지'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _showQuickSanctionDialog(user, 'SUSPENDED', 7);
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('30일 정지'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _showQuickSanctionDialog(user, 'SUSPENDED', 30);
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
  void _showQuickSanctionDialog(
      Map<String, dynamic> user, String type, int? days) {
    // 1. [보호 로직] 관리자나 시스템은 건드리지 못함
    if (user['role'] == 'ADMIN' || user['role'] == 'SYSTEM') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('관리자나 시스템 계정은 제재할 수 없습니다.'),
          backgroundColor: Theme.of(context).snackBarTheme.backgroundColor,
        ),
      );
      return;
    }

    // 기본값 초기화
    _reasonController.text = '';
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
            '${user['nickname']}님 ${type == 'WARNING' ? '경고' : type == 'BANNED' ? '영구 정지' : '$days일 정지'}',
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
              onPressed: () =>
                  _executeSanction(user['id'], type, days, dialogContext),
              child: const Text('확인'),
            ),
          ],
        );
      },
    );
  }

  // NOTE: _showSanctionDialog (미사용 코드) 제거됨 - unused_element 오류 해결

  Future<void> _executeSanction(
      String userId, String type, int? days, BuildContext dialogContext) async {
    Navigator.pop(dialogContext); // 팝업 닫기

    try {
      // 2. [제재 실행] (알림 발송 포함됨)
      await _actionService.executeSanction(
        reportId: null, // 회원 관리에서 직접 제재 → 관련 신고 없음
        targetUserId: userId,
        reason:
            _reasonController.text.isEmpty ? '관리자 직권 제재' : _reasonController.text,
        type: type,
        suspensionDays: days,
        pushTitle:
            _pushTitleController.text.isEmpty ? null : _pushTitleController.text,
        pushBody:
            _pushBodyController.text.isEmpty ? null : _pushBodyController.text,
      );

      _fetchUsers(); // 목록 새로고침
      
      // FIX: curly_braces_in_flow_control_structures 오류 해결
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('제재가 적용되었습니다.'),
            backgroundColor: Theme.of(context).snackBarTheme.backgroundColor,
          ),
        );
      }
    } catch (e) {
      // FIX: curly_braces_in_flow_control_structures 오류 해결
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('제재 처리 중 오류가 발생했습니다: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  // 정지 해제
  Future<void> _liftSanction(String userId) async {
    await _actionService.liftSanction(userId);
    _fetchUsers();
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = (_totalCount / _pageSize).ceil();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          // 1. 헤더 및 검색창
          Row(
            children: [
              Text(
                '회원 관리',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const Spacer(),
              SizedBox(
                width: 300,
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: '이메일, 닉네임 검색',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () {
                        setState(() {
                          _searchQuery = _searchController.text.trim();
                          _currentPage = 1; // 검색 시 1페이지로
                        });
                        _fetchUsers();
                      },
                    ),
                  ),
                  onSubmitted: (_) {
                    // 엔터 쳐도 검색
                    setState(() {
                      _searchQuery = _searchController.text.trim();
                      _currentPage = 1;
                    });
                    _fetchUsers();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 2. 유저 리스트
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    itemCount: _users.length,
                    separatorBuilder: (c, i) =>
                        Divider(color: Theme.of(context).dividerTheme.color),
                    itemBuilder: (context, index) {
                      final user = _users[index];
                      final isBanned = user['status'] == 'BANNED' ||
                          user['status'] == 'SUSPENDED';

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: user['profile_image'] != null
                              ? NetworkImage(user['profile_image'])
                              : null,
                          child: user['profile_image'] == null
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        title: Text('${user['nickname']} (${user['email']})'),
                        subtitle: Text(
                          '가입일: ${DateFormat('yyyy-MM-dd').format(DateTime.parse(user['created_at']))} / 상태: ${user['status']}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        trailing: user['role'] == 'ADMIN' ||
                                user['role'] == 'SYSTEM'
                            ? null
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: isBanned
                                    ? [
                                        // 정지된 유저: 정지 풀기 버튼만
                                        OutlinedButton.icon(
                                          icon: const Icon(
                                              Icons.check_circle_outline,
                                              size: 18),
                                          label: const Text('정지 풀기'),
                                          onPressed: () =>
                                              _liftSanction(user['id']),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          ),
                                        ),
                                      ]
                                    : [
                                        // 정상 유저: 4가지 제재 버튼
                                        OutlinedButton.icon(
                                          icon: const Icon(
                                              Icons.warning_amber_outlined,
                                              size: 18),
                                          label: const Text('경고'),
                                          onPressed: () =>
                                              _showQuickSanctionDialog(
                                                  user, 'WARNING', null),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: Colors.orange,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        OutlinedButton.icon(
                                          icon: const Icon(Icons.timer_outlined,
                                              size: 18),
                                          label: const Text('기간 정지'),
                                          onPressed: () =>
                                              _showSuspensionDaysDialog(user),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        OutlinedButton.icon(
                                          icon: const Icon(Icons.block,
                                              size: 18),
                                          label: const Text('영구 정지'),
                                          onPressed: () =>
                                              _showQuickSanctionDialog(
                                                  user, 'BANNED', null),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: Theme.of(context)
                                                .colorScheme
                                                .error,
                                          ),
                                        ),
                                      ],
                              ),
                      );
                    },
                  ),
          ),

          // 3. 페이징 컨트롤
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: _currentPage > 1
                    ? () {
                        setState(() => _currentPage--);
                        _fetchUsers();
                      }
                    : null,
              ),
              Text('$_currentPage / ${totalPages == 0 ? 1 : totalPages}'),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: _currentPage < totalPages
                    ? () {
                        setState(() => _currentPage++);
                        _fetchUsers();
                      }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}