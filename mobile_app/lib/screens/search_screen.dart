import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_constants.dart';

class SearchScreen extends StatefulWidget {
  final String? initialKeyword;
  final String? initialSortOrder;
  final String? initialCategory;
  final int? initialMinPrice;
  final int? initialMaxPrice;

  const SearchScreen({
    super.key,
    this.initialKeyword,
    this.initialSortOrder,
    this.initialCategory,
    this.initialMinPrice,
    this.initialMaxPrice,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _keywordController = TextEditingController();
  final TextEditingController _minPriceController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();
  
  String _sortOrder = 'date'; // 'date', 'dist', 'price_asc', 'price_desc'
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _keywordController.text = widget.initialKeyword ?? '';
    _minPriceController.text = widget.initialMinPrice?.toString() ?? '';
    _maxPriceController.text = widget.initialMaxPrice?.toString() ?? '';
    _sortOrder = widget.initialSortOrder ?? 'date';
    _selectedCategory = widget.initialCategory;
  }

  @override
  void dispose() {
    _keywordController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  void _applySearch() {
    final keyword = _keywordController.text.trim().isEmpty 
        ? null 
        : _keywordController.text.trim();
    
    int? minPrice;
    int? maxPrice;
    
    if (_minPriceController.text.trim().isNotEmpty) {
      minPrice = int.tryParse(_minPriceController.text.trim());
    }
    if (_maxPriceController.text.trim().isNotEmpty) {
      maxPrice = int.tryParse(_maxPriceController.text.trim());
    }

    Navigator.pop(context, {
      'keyword': keyword,
      'sortOrder': _sortOrder,
      'category': _selectedCategory,
      'minPrice': minPrice,
      'maxPrice': maxPrice,
    });
  }

  void _clearFilters() {
    setState(() {
      _keywordController.clear();
      _minPriceController.clear();
      _maxPriceController.clear();
      _sortOrder = 'date';
      _selectedCategory = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('검색'),
        actions: [
          TextButton(
            onPressed: _clearFilters,
            child: const Text('초기화'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 검색어 입력
            TextField(
              controller: _keywordController,
              decoration: const InputDecoration(
                labelText: '검색어',
                hintText: '상품명 또는 설명을 입력하세요',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _applySearch(),
            ),
            const SizedBox(height: 24),

            // 정렬 옵션
            Text(
              '정렬',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildSortChip('date', '최신순', Icons.access_time),
                _buildSortChip('dist', '거리순', Icons.location_on),
                _buildSortChip('price_asc', '가격 낮은순', Icons.arrow_upward),
                _buildSortChip('price_desc', '가격 높은순', Icons.arrow_downward),
              ],
            ),
            const SizedBox(height: 24),

            // 가격 범위
            Text(
              '가격 범위',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPriceController,
                    decoration: const InputDecoration(
                      labelText: '최소 가격',
                      hintText: '0',
                      border: OutlineInputBorder(),
                      prefixText: '₩ ',
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.0),
                  child: Text('~'),
                ),
                Expanded(
                  child: TextField(
                    controller: _maxPriceController,
                    decoration: const InputDecoration(
                      labelText: '최대 가격',
                      hintText: '99999999',
                      border: OutlineInputBorder(),
                      prefixText: '₩ ',
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 카테고리 선택
            Text(
              '카테고리',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildCategoryChip(null, '전체'),
                ...AppConstants.categories.map(
                  (category) => _buildCategoryChip(category, category),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // 검색 버튼
            ElevatedButton(
              onPressed: _applySearch,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text(
                '검색',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortChip(String value, String label, IconData icon) {
    final isSelected = _sortOrder == value;
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _sortOrder = value;
          });
        }
      },
    );
  }

  Widget _buildCategoryChip(String? value, String label) {
    final isSelected = _selectedCategory == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedCategory = selected ? value : null;
        });
      },
    );
  }
}

