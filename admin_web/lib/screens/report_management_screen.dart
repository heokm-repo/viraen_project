import 'package:flutter/material.dart';
import '../services/admin_report_query_service.dart';
import '../widgets/report_detail_dialog.dart';
import '../constants/app_colors.dart'; // AppColors 임포트

class ReportManagementScreen extends StatefulWidget {
  const ReportManagementScreen({super.key});

  @override
  State<ReportManagementScreen> createState() => _ReportManagementScreenState();
}

class _ReportManagementScreenState extends State<ReportManagementScreen> {
  final AdminReportQueryService _reportService = AdminReportQueryService();
  List<Map<String, dynamic>> _reports = [];
  bool _isLoading = true;
  
  String _filterSiDo = '전체';
  String _filterSiGunGu = '전체';
  String _filterEupMyeonDong = '전체';
  String _statusFilter = 'PENDING'; // 'PENDING', 'RESOLVED', 'ALL'
  List<String> _siDoList = ['전체'];
  List<String> _siGunGuList = ['전체'];
  List<String> _eupMyeonDongList = ['전체'];
  
  int _currentPage = 1;
  final int _pageSize = 20;
  int _totalCount = 0;

  @override
  void initState() {
    super.initState();
    _initializeScreenData(); // 통합 함수 호출
  }

  // [수정] 초기 데이터 로드 통합 함수
  Future<void> _initializeScreenData() async {
    setState(() => _isLoading = true);
    
    // 1. 시/도 리스트 로드 (실패해도 앱이 멈추면 안 됨)
    try {
      final list = await _reportService.getSiDoList();
      if (mounted) {
        setState(() => _siDoList = list);
      }
    } catch (e) {
      debugPrint('시/도 리스트 로드 실패: $e');
      // 실패해도 기본값 ['전체']가 남아있으므로 계속 진행
    }
    
    // 2. 신고 목록 로드
    await _fetchReports();
    
    // [확실하게] 모든 로딩이 끝났음을 표시
    if (mounted) setState(() => _isLoading = false);
  }

  // 시/도 선택 시 시/군/구 리스트 로드
  Future<void> _loadSiGunGuList(String siDo) async {
    if (siDo == '전체') {
      setState(() {
        _siGunGuList = ['전체'];
        _filterSiGunGu = '전체';
        _eupMyeonDongList = ['전체'];
        _filterEupMyeonDong = '전체';
      });
      return;
    }
    
    try {
      final list = await _reportService.getSiGunGuList(siDo);
      if (mounted) {
        setState(() {
          _siGunGuList = list;
          _filterSiGunGu = '전체';
          _eupMyeonDongList = ['전체'];
          _filterEupMyeonDong = '전체';
        });
      }
    } catch (e) {
      debugPrint('시/군/구 리스트 로드 실패: $e');
      if (mounted) {
        setState(() {
          _siGunGuList = ['전체'];
          _filterSiGunGu = '전체';
        });
      }
    }
  }

  // 시/군/구 선택 시 읍/면/동 리스트 로드
  Future<void> _loadEupMyeonDongList(String siDo, String siGunGu) async {
    if (siGunGu == '전체') {
      setState(() {
        _eupMyeonDongList = ['전체'];
        _filterEupMyeonDong = '전체';
      });
      return;
    }
    
    try {
      final list = await _reportService.getEupMyeonDongList(siDo, siGunGu);
      if (mounted) {
        setState(() {
          _eupMyeonDongList = list;
          _filterEupMyeonDong = '전체';
        });
      }
    } catch (e) {
      debugPrint('읍/면/동 리스트 로드 실패: $e');
      if (mounted) {
        setState(() {
          _eupMyeonDongList = ['전체'];
          _filterEupMyeonDong = '전체';
        });
      }
    }
  }

  // [수정] _fetchReports는 이제 로딩 상태를 건드리지 않음 (initializeScreenData가 담당)
  Future<void> _fetchReports() async {
    try {
      // [수정] SQL 쿼리에 맞춰 상태 필터 로직 변경. 'ALL'은 모든 상태를 조회합니다.
      String? statusFilter;
      if (_statusFilter == 'PENDING') {
        statusFilter = 'PENDING';
      } else if (_statusFilter == 'RESOLVED') {
        statusFilter = 'COMPLETED';
      }
      
      final result = await _reportService.getReports(
        page: _currentPage,
        pageSize: _pageSize,
        statusFilter: statusFilter,
        siDo: _filterSiDo == '전체' ? null : _filterSiDo,
        siGunGu: _filterSiGunGu == '전체' ? null : _filterSiGunGu,
        eupMyeonDong: _filterEupMyeonDong == '전체' ? null : _filterEupMyeonDong,
      );
      
      if (mounted) {
        setState(() {
          _reports = List<Map<String, dynamic>>.from(result['data'] ?? []);
          _totalCount = result['count'] ?? 0;
        });
      }
    } catch (e) {
      debugPrint('신고 목록 로드 실패: $e');
      // 에러 메시지 표시
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('신고 목록을 불러오는 중 오류가 발생했습니다: $e'),
            backgroundColor: Theme.of(context).snackBarTheme.backgroundColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 헤더
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 왼쪽: 제목과 지역 필터
              Row(
                children: [
                  Text(
                    '신고 관리',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(width: 16),
                  // 지역 필터 (시/도, 시/군/구, 읍/면/동)
                  Row(
                    children: [
                      _buildRegionDropdown(
                        value: _filterSiDo,
                        items: _siDoList,
                        onChanged: (value) async {
                          setState(() {
                            _filterSiDo = value!;
                            _currentPage = 1;
                          });
                          await _loadSiGunGuList(value!);
                          _fetchReports();
                        },
                        hint: '시/도',
                      ),
                      const SizedBox(width: 8),
                      _buildRegionDropdown(
                        value: _filterSiGunGu,
                        items: _siGunGuList,
                        onChanged: (value) async {
                          setState(() {
                            _filterSiGunGu = value!;
                            _currentPage = 1;
                          });
                          await _loadEupMyeonDongList(_filterSiDo, value!);
                          _fetchReports();
                        },
                        hint: '시/군/구',
                        enabled: _filterSiDo != '전체',
                      ),
                      const SizedBox(width: 8),
                      _buildRegionDropdown(
                        value: _filterEupMyeonDong,
                        items: _eupMyeonDongList,
                        onChanged: (value) {
                          setState(() {
                            _filterEupMyeonDong = value!;
                            _currentPage = 1;
                          });
                          _fetchReports();
                        },
                        hint: '읍/면/동',
                        enabled: _filterSiGunGu != '전체',
                      ),
                    ],
                  ),
                ],
              ),
              // 오른쪽: 상태 필터
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).inputDecorationTheme.enabledBorder?.borderSide.color ?? AppColors.line,
                    width: Theme.of(context).inputDecorationTheme.enabledBorder?.borderSide.width ?? 1,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _statusFilter,
                    items: [
                      DropdownMenuItem(value: 'PENDING', child: Text('대기중', style: Theme.of(context).textTheme.bodyMedium)),
                      DropdownMenuItem(value: 'RESOLVED', child: Text('처리됨', style: Theme.of(context).textTheme.bodyMedium)),
                      DropdownMenuItem(value: 'ALL', child: Text('전체', style: Theme.of(context).textTheme.bodyMedium)),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _statusFilter = value!;
                        _currentPage = 1;
                      });
                      _fetchReports();
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // 2. 리스트
          Expanded(
            child: _reports.isEmpty 
              ? Center(child: Text('접수된 신고가 없습니다.', style: Theme.of(context).textTheme.bodyMedium))
              : Column(
                  children: [
                    // 총 개수 표시
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '총 $_totalCount건',
                            style: Theme.of(context).textTheme.bodySmall, // 테마의 bodySmall 사용
                          ),
                          if (_totalCount > _pageSize)
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.chevron_left),
                                  onPressed: _currentPage > 1
                                      ? () {
                                          setState(() => _currentPage--);
                                          _fetchReports();
                                        }
                                      : null,
                                ),
                                Text('$_currentPage / ${(_totalCount / _pageSize).ceil()}'),
                                IconButton(
                                  icon: const Icon(Icons.chevron_right),
                                  onPressed: _currentPage < (_totalCount / _pageSize).ceil()
                                      ? () {
                                          setState(() => _currentPage++);
                                          _fetchReports();
                                        }
                                      : null,
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Card(
                        // elevation 및 shape는 CardTheme에서 관리하므로 제거
                        child: ListView.separated(
                          itemCount: _reports.length,
                          separatorBuilder: (c, i) => Divider(color: Theme.of(context).dividerTheme.color),
                          itemBuilder: (context, index) {
                            final report = _reports[index];
                            final targetInfo = report['target_info'] ?? {};

                            // [수정] SQL 변경에 따라 API 응답 필드 직접 사용
                            final reporterEmail = report['reporter_email'];
                            final reporterNickname = report['reporter_nickname'];
                            final isAiReport = reporterEmail == null;

                            // [수정] ReportDetailDialog에 전달할 Map 생성
                            final reporterForDialog = isAiReport ? null : {'email': reporterEmail, 'nickname': reporterNickname};

                            IconData icon = Icons.help;
                            final int type = report['target_type'];

                            // 대상 설명 텍스트
                            String targetDesc = 'ID: ${report['target_id']}';
                            if (type == 0) {
                              icon = Icons.person;
                              targetDesc = '[유저] ${targetInfo['name'] ?? '알 수 없음'}';
                            } else if (type == 1) {
                              icon = Icons.shopping_bag;
                              targetDesc = '[상품] ${targetInfo['title'] ?? '알 수 없음'}';
                            } else if (type == 2) {
                              icon = Icons.chat;
                              targetDesc = '[채팅] ID: ${report['target_id']}';
                            }

                            // 신고자 정보 처리 (AI vs 사람)
                            String reporterName;
                            Color reporterColor;
                            if (isAiReport) {
                              reporterName = "🤖 AI 시스템 (자동)";
                              reporterColor = AppColors.primary; // AppColors 사용
                            } else {
                              reporterName = "$reporterNickname ($reporterEmail)";
                              reporterColor = Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textSub;
                            }

                            return ListTile(
                              leading: Icon(icon, color: Theme.of(context).colorScheme.primary), // 테마 primary 색상 사용
                              title: Text(targetDesc, style: Theme.of(context).textTheme.titleMedium),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('사유: ${report['reason']}', style: Theme.of(context).textTheme.bodySmall),
                                  Text(
                                    '신고자: $reporterName',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: reporterColor,
                                      fontWeight: isAiReport ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildStatusBadge(report['status']),
                                  const SizedBox(width: 16),

                                  // [심사하기/조회] 버튼 - 처리 상태에 따라 변경
                                  Builder(
                                    builder: (context) {
                                      final reportStatus = report['status'] as String?;
                                      final isProcessed = reportStatus != null && 
                                          (reportStatus == 'RESOLVED' || 
                                           reportStatus == 'REJECTED' || 
                                           reportStatus == 'COMPLETED');
                                      
                                      return OutlinedButton.icon(
                                        icon: Icon(isProcessed ? Icons.visibility_outlined : Icons.visibility, size: 18),
                                        label: Text(isProcessed ? '조회' : '심사하기'),
                                        onPressed: () async {
                                          final result = await showDialog(
                                            context: context,
                                            builder: (c) => ReportDetailDialog(
                                              reportId: report['report_id'],
                                              targetType: report['target_type'],
                                              targetId: report['target_id'],
                                              reportReason: report['reason'],
                                              reporter: reporterForDialog,
                                              reportDescription: report['description'],
                                              reportStatus: reportStatus, // 신고 상태 전달
                                            ),
                                          );

                                          if (result == true) {
                                            _fetchReports();
                                          }
                                        },
                                      );
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
          ),
        ],
      ),
    );
  }

  // 지역 필터 드롭다운 위젯 빌더
  Widget _buildRegionDropdown({
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
    required String hint,
    bool enabled = true,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).inputDecorationTheme.enabledBorder?.borderSide.color ?? AppColors.line,
          width: Theme.of(context).inputDecorationTheme.enabledBorder?.borderSide.width ?? 1,
        ),
        borderRadius: BorderRadius.circular(8),
        color: enabled ? null : Theme.of(context).disabledColor.withOpacity(0.1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          items: items.map((e) => DropdownMenuItem(
            value: e,
            child: Text(e, style: Theme.of(context).textTheme.bodyMedium),
          )).toList(),
          onChanged: enabled ? onChanged : null,
          hint: Text(hint, style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).disabledColor,
          )),
          isExpanded: false,
          underline: const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String? status) {
    Color color;
    String text;
    switch (status) {
      case 'PENDING': color = AppColors.mood; text = '대기중'; break; // AppColors 사용
      case 'RESOLVED': color = AppColors.success; text = '처리됨'; break; // AppColors 사용
      case 'REJECTED': color = AppColors.textSub; text = '반려됨'; break; // AppColors 사용
      case null: 
        color = AppColors.textSub;
        text = '알 수 없음';
        break;
      default:
        color = AppColors.textMain;
        text = status; // default 분기에서는 status가 null이 아님
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1), // withOpacity 사용
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}