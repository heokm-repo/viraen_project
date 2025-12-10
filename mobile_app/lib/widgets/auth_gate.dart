import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/fcm_service.dart';
import '../screens/login_screen.dart';
import '../screens/main_screen.dart';
import '../screens/region_auth_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final session = snapshot.data?.session;

        // 1. 비로그인 상태 -> 로그인 화면
        if (session == null) {
          return const LoginScreen();
        }

        // 2. 로그인 상태 -> DB에서 유저 상태 확인 (순차 조회)
        // DB 조회가 완료될 때까지 절대 Home 화면을 보여주지 않도록 강제 대기
        return FutureBuilder<Map<String, dynamic>>(
          future: _checkUserStatusAndRegion(session.user.id),
          builder: (context, userSnapshot) {
            // ConnectionState.waiting: DB 조회 중 로딩 표시
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            // hasError: 에러 발생 시 로그아웃 버튼이 있는 에러 화면
            if (userSnapshot.hasError) {
              return _buildErrorScreen(userSnapshot.error);
            }

            // hasData: 상태에 따른 처리
            final userData = userSnapshot.data!;
            final status = userData['status'] as String;

            // status == 'WITHDRAWN': 복구 다이얼로그 표시 (날짜 정보 포함)
            if (status == 'WITHDRAWN') {
              final deleteScheduledAt = userData['delete_scheduled_at'] as String?;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _showRestoreDialog(context, deleteScheduledAt);
              });
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            // status == 'BANNED': 즉시 로그아웃 후 에러 메시지 표시
            if (status == 'BANNED') {
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                await Supabase.instance.client.auth.signOut();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('운영 정책 위반으로 영구 정지된 계정입니다.\n고객센터에 문의해주세요.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              });
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            // status == 'ACTIVE': 동네 등록 여부 확인
            final hasRegion = userData['has_region'] as bool? ?? false;
            
            if (!hasRegion) {
              // 동네가 없으면 동네 인증 화면으로 이동
              return const RegionAuthScreen();
            }

            // 동네가 있으면 Home 화면 리턴
            FcmService.saveFCMToken();
            return const MainScreen();
          },
        );
      },
    );
  }

  /// 에러 화면 (로그아웃 버튼 포함)
  Widget _buildErrorScreen(Object? error) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                '사용자 정보를 불러오는 중 오류가 발생했습니다.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                error?.toString() ?? '알 수 없는 오류',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () async {
                  await Supabase.instance.client.auth.signOut();
                },
                icon: const Icon(Icons.logout),
                label: const Text('로그아웃'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 유저 상태 및 동네 등록 여부 확인 (순차 조회 방식)
  /// Step 1: users 테이블에서 status만 조회
  /// Step 2: status == 'WITHDRAWN'인 경우에만 user_withdrawals에서 날짜 조회
  /// Step 3: status == 'ACTIVE'인 경우 user_regions에서 동네 등록 여부 확인
  Future<Map<String, dynamic>> _checkUserStatusAndRegion(String userId) async {
    // Step 1: users 테이블에서 status만 조회
    final userResponse = await Supabase.instance.client
        .from('users')
        .select('status')
        .eq('id', userId)
        .single();
    
    final status = userResponse['status'] as String;
    final result = <String, dynamic>{'status': status};
    
    // Step 2: status == 'WITHDRAWN'인 경우에만 user_withdrawals에서 날짜 조회
    if (status == 'WITHDRAWN') {
      try {
        final withdrawalResponse = await Supabase.instance.client
            .from('user_withdrawals')
            .select('delete_scheduled_at')
            .eq('user_id', userId)
            .maybeSingle();
        
        if (withdrawalResponse != null && withdrawalResponse['delete_scheduled_at'] != null) {
          result['delete_scheduled_at'] = withdrawalResponse['delete_scheduled_at'];
        }
      } catch (e) {
        // 날짜 조회 실패해도 status는 있으므로 계속 진행
        // 에러는 무시하고 status만 반환
      }
    }
    
    // Step 3: status == 'ACTIVE'인 경우 user_regions에서 동네 등록 여부 확인
    if (status == 'ACTIVE') {
      try {
        final regionResponse = await Supabase.instance.client
            .from('user_regions')
            .select('id')
            .eq('user_id', userId)
            .limit(1);
        
        result['has_region'] = regionResponse.isNotEmpty;
      } catch (e) {
        // 동네 조회 실패 시 기본값으로 false 설정
        result['has_region'] = false;
      }
    }
    
    return result;
  }

  /// 탈퇴한 유저에게 복구 여부를 묻는 다이얼로그
  /// [deleteScheduledAt] 삭제 예정일 (남은 기간 계산용)
  void _showRestoreDialog(BuildContext context, String? deleteScheduledAt) {
    // 남은 기간 계산
    String remainingDaysText = '';
    if (deleteScheduledAt != null) {
      try {
        final deleteDate = DateTime.parse(deleteScheduledAt);
        final now = DateTime.now();
        final difference = deleteDate.difference(now);
        
        if (difference.isNegative) {
          remainingDaysText = '\n(복구 기간이 만료되었습니다)';
        } else {
          final days = difference.inDays;
          remainingDaysText = '\n(복구 가능 기간: ${days}일 남음)';
        }
      } catch (e) {
        // 날짜 파싱 실패 시 기본 메시지
        remainingDaysText = '\n(30일 이내에만 복구 가능)';
      }
    } else {
      remainingDaysText = '\n(30일 이내에만 복구 가능)';
    }
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('계정 복구'),
        content: Text('탈퇴 처리된 계정입니다. 계정을 복구하시겠습니까?$remainingDaysText'),
        actions: [
          // "취소" 버튼
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await Supabase.instance.client.auth.signOut();
            },
            child: const Text('취소'),
          ),
          // "복구" 버튼
          TextButton(
            onPressed: () async {
              final supabase = Supabase.instance.client;
              final currentUser = supabase.auth.currentUser;
              
              if (currentUser == null) {
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                await supabase.auth.signOut();
                return;
              }
              
              try {
                // 복구 RPC 호출 (target_user_id 파라미터 전달)
                await supabase.rpc('restore_user', params: {
                  'target_user_id': currentUser.id,
                });
                
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);

                // 성공 시, AuthGate를 재검증하기 위해 state 변경
                setState(() {});

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('계정이 복구되었습니다.')),
                  );
                }

              } catch (e) {
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('복구에 실패했습니다: ${e.toString()}'),
                      backgroundColor: Theme.of(context).colorScheme.error,
                      duration: const Duration(seconds: 5),
                    ),
                  );
                }
                // 실패 시에도 로그아웃 처리
                await supabase.auth.signOut();
              }
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary,
            ),
            child: const Text('복구'),
          ),
        ],
      ),
    );
  }
}
