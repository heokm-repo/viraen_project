import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/product_service.dart';
import '../constants/app_colors.dart';
import '../constants/app_constants.dart'; // 카테고리 상수 import
import '../utils/category_classifier.dart'; // AI 분류기 import
import '../widgets/product_image.dart'; // 기존 이미지 표시용

class UploadScreen extends StatefulWidget {
  final Map<String, dynamic>? product;
  const UploadScreen({super.key, this.product});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _locationController = TextEditingController();
  final _dayTimeController = TextEditingController();
  
  List<XFile> _selectedImages = [];
  List<String> _existingImageUrls = []; // 기존 이미지 URL 목록
  bool _isSharing = false;
  bool _isPriceNegotiable = false;
  bool _hasDayTime = false;
  bool _canChangeLocationTime = false;
  bool _isUploading = false;
  String? _selectedCategory;        // 누락됨 -> 추가
  final CategoryClassifier _classifier = CategoryClassifier(); // 누락됨 -> 추가
  
  final ProductService _productService = ProductService();
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      _isEditMode = true;
      _loadProductData(widget.product!);
    }
  }

  void _loadProductData(Map<String, dynamic> product) {
    _titleController.text = product['title'] ?? '';
    _descriptionController.text = product['description'] ?? '';
    
    final price = product['price'] ?? 0;
    _priceController.text = price == 0 ? '' : price.toString();

    _locationController.text = product['trade_location'] ?? '';
    _dayTimeController.text = product['trade_time'] ?? '';

    // 기존 이미지 URL 로드
    final images = product['images'] as List<dynamic>?;
    final existingUrls = images != null
        ? images.map((e) => e.toString()).where((url) => url.isNotEmpty).toList()
        : <String>[];

    setState(() {
      _selectedCategory = product['category'];
      _isSharing = price == 0;
      _isPriceNegotiable = product['is_price_negotiable'] ?? false;
      _hasDayTime = (product['trade_time'] as String?)?.isNotEmpty ?? false;
      _canChangeLocationTime = product['is_location_negotiable'] ?? false;
      _existingImageUrls = existingUrls;
    });
  }

  @override
  void dispose() {
    _classifier.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _dayTimeController.dispose();
    super.dispose();
  }

  Future<void> _pickImages(ImageSource source) async {
    try {
      final List<XFile> images = await _productService.pickImages(source, multi: source == ImageSource.gallery);
      if (images.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(images);
          if (_selectedImages.length > 10) {
            _selectedImages = _selectedImages.sublist(0, 10);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('최대 10개까지 선택 가능합니다.')),
            );
          }
        });
        if (images.isNotEmpty) {
           _analyzeImage(images.first.path);
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('이미지 선택 중 오류가 발생했습니다: $e')),
      );
    }
  }

  Future<void> _removeImage(int index) async {
    setState(() {
      if (index < _existingImageUrls.length) {
        // 기존 이미지 삭제
        _existingImageUrls.removeAt(index);
      } else {
        // 새로 선택한 이미지 삭제
        final newImageIndex = index - _existingImageUrls.length;
        _selectedImages.removeAt(newImageIndex);
      }
    });
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // 이미지 필수 체크 (기존 이미지 + 새 이미지 합계)
    if (_existingImageUrls.length + _selectedImages.length == 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('최소 1개의 이미지를 선택해주세요.')),
      );
      return;
    }

    if (_selectedCategory == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('카테고리를 선택해주세요.')),
      );
      return;
    }

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('로그인이 필요합니다! 다시 로그인해주세요.')),
      );
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      final priceValue = _isSharing ? 0 : int.tryParse(_priceController.text) ?? 0;

      if (_isEditMode) {
        // --- 수정 로직 ---
        await _productService.updateProduct(
          productId: widget.product!['id'],
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          price: priceValue,
          category: _selectedCategory!,
          tradeLocation: _locationController.text.trim(),
          tradeTime: _hasDayTime ? _dayTimeController.text.trim() : null,
          isPriceNegotiable: _isPriceNegotiable,
          isLocationNegotiable: _canChangeLocationTime,
          newImages: _selectedImages.isNotEmpty ? _selectedImages : null,
          existingImageUrls: _existingImageUrls.isNotEmpty ? _existingImageUrls : null,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('상품 정보가 수정되었습니다.')),
        );
        Navigator.of(context).pop(true); // Pop with a result to indicate success
      } else {
        // --- 생성 로직 ---
        final userResponse = await Supabase.instance.client
            .from('users')
            .select('active_region_id')
            .eq('id', user.id)
            .maybeSingle();
        
        final regionId = userResponse?['active_region_id'] as String?;

        await _productService.submitProduct(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          price: priceValue,
          images: _selectedImages,
          sellerId: user.id,
          regionId: regionId,
          category: _selectedCategory!,
          tradeLocation: _locationController.text.trim(),
          tradeTime: _hasDayTime ? _dayTimeController.text.trim() : null,
          isPriceNegotiable: _isPriceNegotiable,
          isLocationNegotiable: _canChangeLocationTime,
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('상품 등록 성공!')),
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_isEditMode ? '수정' : '등록'} 실패: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }
  
  // 이미지 분석 및 처리 함수
  Future<void> _analyzeImage(String path) async {
    // 로딩 인디케이터 보여주기 (선택 사항)
    // setState(() => _isLoading = true);

    final result = await _classifier.analyzeImage(path);
    if (!mounted) return;

    // setState(() => _isLoading = false);

    // 🚨 Case 1: 금지 품목 발견!
    if (result.isProhibited) {
      _showProhibitedDialog(result.warningMessage!);
    } else if (result.category != null) {
      setState(() {
        _selectedCategory = result.category;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AI가 카테고리를 "${result.category}"(으)로 설정했습니다.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // [추가] 카테고리 선택 바텀시트
  void _showCategoryPicker() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text('카테고리 선택', style: Theme.of(context).textTheme.titleLarge),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: AppConstants.categories.length, // 여기서 사용됨!
                  itemBuilder: (context, index) {
                    final category = AppConstants.categories[index];
                    return ListTile(
                      title: Text(category),
                      onTap: () {
                        setState(() => _selectedCategory = category); // 여기서 사용됨!
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 경고 팝업 함수
  void _showProhibitedDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('등록 주의'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? '게시글 수정' : '상품 등록'),
        actions: [
          if (_isUploading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _submitForm,
              child: Text(
                _isEditMode ? '수정' : '등록',
                style: const TextStyle(color: AppColors.textLight),
              ),
            ),
        ],
      ),
      body: _isUploading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '상품 이미지 *',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 120,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _existingImageUrls.length + _selectedImages.length + 1,
                        itemBuilder: (context, index) {
                          final totalImages = _existingImageUrls.length + _selectedImages.length;
                          
                          // 이미지 추가 버튼
                          if (index == totalImages) {
                            return GestureDetector(
                              onTap: () => _showImageSourceDialog(),
                              child: Container(
                                width: 120,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColors.line),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_photo_alternate, size: 40),
                                    SizedBox(height: 4),
                                    Text('이미지 추가', style: TextStyle(fontSize: 12)),
                                  ],
                                ),
                              ),
                            );
                          }
                          
                          // 기존 이미지 또는 새 이미지 표시
                          final isExistingImage = index < _existingImageUrls.length;
                          
                          return Stack(
                            children: [
                              Container(
                                width: 120,
                                height: 120,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: isExistingImage
                                      ? ProductImage(
                                          imageUrl: _existingImageUrls[index],
                                          width: 120,
                                          height: 120,
                                          fit: BoxFit.cover,
                                        )
                                      : Image.file(
                                          File(_selectedImages[index - _existingImageUrls.length].path),
                                          width: 120,
                                          height: 120,
                                          fit: BoxFit.cover,
                                        ),
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 12,
                                child: GestureDetector(
                                  onTap: () => _removeImage(index),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: AppColors.error,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close, color: AppColors.textLight, size: 16),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    GestureDetector(
                      onTap: _showCategoryPicker,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.line),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _selectedCategory ?? '카테고리 선택', // 선택된 값 표시
                              style: TextStyle(
                                color: _selectedCategory == null ? AppColors.textSub : AppColors.textMain,
                                fontSize: 16,
                              ),
                            ),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: '상품명 *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return '상품명을 입력해주세요.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: '설명',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 5,
                    ),
                    const SizedBox(height: 16),
                    
                    CheckboxListTile(
                      title: const Text('나눔'),
                      value: _isSharing,
                      onChanged: (value) {
                        setState(() {
                          _isSharing = value ?? false;
                          if (_isSharing) {
                            _isPriceNegotiable = false;
                          }
                        });
                      },
                    ),
                    
                    if (!_isSharing) ...[
                      TextFormField(
                        controller: _priceController,
                        decoration: const InputDecoration(
                          labelText: '가격 *',
                          border: OutlineInputBorder(),
                          hintText: '숫자만 입력',
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return '가격을 입력해주세요.';
                          }
                          if (int.tryParse(value) == null) {
                            return '올바른 숫자를 입력해주세요.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),
                      
                      CheckboxListTile(
                        title: const Text('가격 제안 가능'),
                        value: _isPriceNegotiable,
                        onChanged: (value) {
                          setState(() {
                            _isPriceNegotiable = value ?? false;
                          });
                        },
                      ),
                    ],
                    
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: '거래 장소',
                        border: OutlineInputBorder(),
                        hintText: '예: 서울시 강남구 역삼동',
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    CheckboxListTile(
                      title: const Text('요일 및 시간 설정'),
                      value: _hasDayTime,
                      onChanged: (value) {
                        setState(() {
                          _hasDayTime = value ?? false;
                          if (!_hasDayTime) {
                            _canChangeLocationTime = false;
                          }
                        });
                      },
                    ),
                    
                    if (_hasDayTime) ...[
                      TextFormField(
                        controller: _dayTimeController,
                        decoration: const InputDecoration(
                          labelText: '요일 및 시간',
                          border: OutlineInputBorder(),
                          hintText: '예: 월요일 오후 2시 ~ 6시',
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      CheckboxListTile(
                        title: const Text('거래 장소와 요일/시간 변경 가능'),
                        value: _canChangeLocationTime,
                        onChanged: (value) {
                          setState(() {
                            _canChangeLocationTime = value ?? false;
                          });
                        },
                      ),
                    ],
                    
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  void _showImageSourceDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('이미지 선택'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('갤러리에서 선택'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImages(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('카메라로 촬영'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImages(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      }
    );
  }
}
