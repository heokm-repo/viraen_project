import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/product_service.dart';
import '../widgets/product_list_item.dart';
import '../widgets/empty_state_widget.dart';
import 'detail_screen.dart';
import 'upload_screen.dart';
import 'region_auth_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with AutomaticKeepAliveClientMixin {
  final SupabaseClient _supabase = Supabase.instance.client;
  // 서비스 인스턴스 생성
  final ProductService _productService = ProductService();
  
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;
  String _sortOrder = 'date'; // 'date', 'dist', 'price_asc', 'price_desc'
  String? _keyword;
  String? _selectedCategory;
  final bool _showOnlyActive = false;
  int? _minPrice;
  int? _maxPrice;
  
  // 동네 관련 상태
  String? _activeRegionId;
  String? _activeRegionName;
  List<Map<String, dynamic>> _userRegions = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadUserRegions();
  }

  /// 사용자의 동네 목록과 현재 활성 동네를 로드
  Future<void> _loadUserRegions() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      // 1. 현재 사용자의 active_region_id 가져오기
      final userResponse = await _supabase
          .from('users')
          .select('active_region_id')
          .eq('id', user.id)
          .maybeSingle();

      _activeRegionId = userResponse?['active_region_id'];

      // 2. user_regions 테이블에서 내 동네 목록 가져오기
      // ▼▼▼ [수정 핵심] id -> region_id 로 변경하고, eup_myeon_dong 추가 ▼▼▼
      final regionsResponse = await _supabase
          .from('user_regions')
          .select('''
            region_id,
            regions!inner(region_id, full_name, eup_myeon_dong) 
          ''')
          .eq('user_id', user.id);

      _userRegions = List<Map<String, dynamic>>.from(regionsResponse);

      // 3. 현재 활성 동네 이름 찾기
      if (_activeRegionId != null) {
        final activeRegion = _userRegions.firstWhere(
          (ur) => ur['region_id'] == _activeRegionId,
          orElse: () => {},
        );
        
        // ▼▼▼ [수정] 긴 주소(full_name) 대신 짧은 동네 이름(eup_myeon_dong) 우선 사용 ▼▼▼
        if (activeRegion.isNotEmpty && activeRegion['regions'] != null) {
           _activeRegionName = activeRegion['regions']['eup_myeon_dong'] ?? activeRegion['regions']['full_name'];
        } else {
           _activeRegionName = '동네 선택';
        }
      } else {
        _activeRegionName = '동네 선택';
      }

      // 4. 상품 목록 로드
      await _loadProducts();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('동네 정보를 불러오는 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  /// 동네 변경 처리
  Future<void> _changeActiveRegion(String? regionId) async {
    if (regionId == null || regionId == _activeRegionId) return;

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;

      // users 테이블의 active_region_id 업데이트
      await _supabase
          .from('users')
          .update({'active_region_id': regionId})
          .eq('id', user.id);

      // 상태 업데이트
      _activeRegionId = regionId;
      final selectedRegion = _userRegions.firstWhere(
        (ur) => ur['region_id'] == regionId,
        orElse: () => {},
      );
      _activeRegionName = selectedRegion['regions']?['full_name'] ?? '동네 선택';

      // 상품 목록 새로고침
      await _loadProducts(refresh: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('동네 변경 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  Future<void> _loadProducts({bool refresh = false}) async {
    // active_region_id가 없으면 상품을 로드하지 않음
    if (_activeRegionId == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _products = [];
        });
      }
      return;
    }

    if (refresh && mounted) {
      setState(() {
        _products = [];
      });
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final newProducts = await _productService.getProducts(
        regionId: _activeRegionId!,
        page: 0, // (참고: 무한 스크롤 구현 시 page 변수 사용)
        pageSize: 100, // 일단 넉넉하게
        keyword: _keyword,
        category: _selectedCategory,
        sortOrder: _sortOrder,
        onlyActive: _showOnlyActive,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
      );

      if (mounted) {
        setState(() {
          _products = newProducts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('상품 목록을 불러오는 중 오류가 발생했습니다: $e')),
        );
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// 필터가 적용되었는지 확인
  bool _hasActiveFilters() {
    return _keyword != null && _keyword!.isNotEmpty ||
        _selectedCategory != null ||
        _minPrice != null ||
        _maxPrice != null ||
        _sortOrder != 'date';
  }

  /// 검색 화면으로 이동
  Future<void> _navigateToSearch() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => SearchScreen(
          initialKeyword: _keyword,
          initialSortOrder: _sortOrder,
          initialCategory: _selectedCategory,
          initialMinPrice: _minPrice,
          initialMaxPrice: _maxPrice,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _keyword = result['keyword'];
        _sortOrder = result['sortOrder'] ?? 'date';
        _selectedCategory = result['category'];
        _minPrice = result['minPrice'];
        _maxPrice = result['maxPrice'];
      });
      _loadProducts(refresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // AutomaticKeepAliveClientMixin 필수 호출

    return Scaffold(
      // ❌ 기존 appBar 속성은 제거합니다. (SliverAppBar가 대신함)
      
      body: RefreshIndicator(
        onRefresh: () => _loadProducts(refresh: true),
        child: CustomScrollView(
          slivers: [
            // 1. [반응형 앱바] 스크롤에 따라 숨겨짐/나타남
            SliverAppBar(
              floating: true, // 스크롤을 위로 올리면 즉시 나타남
              snap: true,     // 중간에 걸치지 않고 자석처럼 붙음
              pinned: false,  // false: 스크롤 내리면 사라짐 (true: 항상 고정)
              
              // 기존 AppBar의 디자인 요소 그대로 적용
              title: GestureDetector(
                onTap: () => _showRegionMenu(context),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _activeRegionName ?? '동네 선택',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_drop_down, size: 20),
                  ],
                ),
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    Icons.search,
                    color: _hasActiveFilters()
                        ? Theme.of(context).colorScheme.primary
                        : null,
                  ),
                  onPressed: _navigateToSearch,
                  tooltip: '검색',
                ),
              ],
            ),

            // 2. [본문 내용] 상태에 따라 다른 Sliver 위젯 표시
            if (_isLoading && _products.isEmpty)
              // 로딩 중일 때 (중앙 정렬을 위해 SliverFillRemaining 사용)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_products.isEmpty)
              // 상품이 없을 때
              const SliverFillRemaining(
                child: EmptyStateWidget(
                  icon: Icons.inventory_2_outlined,
                  message: '등록된 상품이 없습니다',
                ),
              )
            else
              // 상품 리스트 (SliverList 사용)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final product = _products[index];
                    return ProductListItem(
                      product: product,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DetailScreen(productId: product['id']),
                          ),
                        ).then((_) {
                          _loadProducts(refresh: true);
                        });
                      },
                      showDescription: true,
                      isCompact: false,
                    );
                  },
                  childCount: _products.length,
                ),
              ),
          ],
        ),
      ),
      
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const UploadScreen()),
          ).then((_) {
            _loadProducts(refresh: true);
          });
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  /// 동네 선택 메뉴 표시
  void _showRegionMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  '동네 선택',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const Divider(),
              if (_userRegions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text('등록된 동네가 없습니다'),
                )
              else
                ..._userRegions.map((userRegion) {
                  final regionId = userRegion['region_id'];
                  final regionName = userRegion['regions']?['full_name'] ?? '알 수 없음';
                  final isActive = regionId == _activeRegionId;

                  return ListTile(
                    title: Text(regionName),
                    trailing: isActive
                        ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                        : null,
                    onTap: () {
                      Navigator.pop(context);
                      _changeActiveRegion(regionId);
                    },
                  );
                }),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.add_location_alt),
                title: const Text('동네 설정'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RegionAuthScreen(),
                    ),
                  ).then((_) {
                    // 동네 설정 화면에서 돌아왔을 때 목록 새로고침
                    _loadUserRegions();
                  });
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}
