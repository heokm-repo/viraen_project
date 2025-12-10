import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/product_service.dart';
import '../services/chat_service.dart';
import '../constants/app_colors.dart';
import '../widgets/product_status_badge.dart';
import '../widgets/product_image.dart';
import 'chat_room_screen.dart';
import '../widgets/report_dialog.dart';
import 'upload_screen.dart';

class DetailScreen extends StatefulWidget {
  final int productId;

  const DetailScreen({super.key, required this.productId});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final ProductService _productService = ProductService();
  final ChatService _chatService = ChatService();
  Map<String, dynamic>? _product;
  Map<String, dynamic>? _seller;
  bool _isLoading = true;
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadProductDetail();
  }

  Future<void> _loadProductDetail() async {
    try {
      final productData = await _productService.getProductDetail(widget.productId);
      setState(() {
        _product = productData['product'];
        _seller = productData['seller'];
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('상품 정보를 불러오는 중 오류가 발생했습니다: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _startChat() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('로그인이 필요합니다.')),
        );
        return;
      }

      if (_product == null) return;

      final sellerId = _product!['seller_id'];
      final productId = _product!['id'];

      final existingChatId = await _chatService.startChat(
        productId: productId,
        sellerId: sellerId,
        buyerId: user.id,
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => existingChatId != null
                ? ChatRoomScreen(chatId: existingChatId)
                : ChatRoomScreen(
                    productId: productId,
                    sellerId: sellerId,
                  ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('채팅을 시작하는 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  Future<void> _navigateToEditScreen() async {
    if (_product == null) return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UploadScreen(product: _product!),
      ),
    );

    if (result == true && mounted) {
      _loadProductDetail();
    }
  }

  Future<void> _deleteProduct() async {
    try {
      await _productService.deleteProduct(widget.productId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('게시글이 삭제되었습니다.')),
        );
        Navigator.of(context).pop(); // Go back after deletion
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('게시글 삭제 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  Future<void> _showDeleteConfirmationDialog() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // User must tap button
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('게시글 삭제'),
          content: const SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text('정말로 이 게시글을 삭제하시겠습니까?'),
                Text('삭제된 데이터는 복구할 수 없습니다.'),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('취소'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('삭제', style: TextStyle(color: AppColors.error)),
              onPressed: () {
                Navigator.of(context).pop();
                _deleteProduct();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('상품 상세')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('상품 상세')),
        body: const Center(child: Text('상품을 찾을 수 없습니다.')),
      );
    }

    final images = _product!['images'] as List<dynamic>? ?? [];
    final price = _product!['price'] ?? 0;
    final status = _product!['status'] ?? 'SALE';
    final sellerName = _seller?['nickname'] ?? 
                      _seller?['google_name'] ?? 
                      '판매자';

    return Scaffold(
      appBar: AppBar(
        title: const Text('상품 상세'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'report') {
                ReportDialog.show(context, 1, widget.productId.toString());
              } else if (value == 'edit') {
                _navigateToEditScreen();
              } else if (value == 'delete') {
                _showDeleteConfirmationDialog();
              }
            },
            itemBuilder: (context) {
              final isOwner = Supabase.instance.client.auth.currentUser?.id ==
                  _product!['seller_id'];
              final status = _product!['status'] ?? 'SALE';
              final isSold = status == 'SOLD';

              if (isOwner) {
                final menuItems = <PopupMenuEntry<String>>[];
                
                // 판매 완료가 아닐 때만 수정 메뉴 표시
                if (!isSold) {
                  menuItems.add(
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('게시글 수정'),
                    ),
                  );
                }
                
                menuItems.add(
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('삭제', style: TextStyle(color: AppColors.error)),
                  ),
                );
                
                return menuItems;
              } else {
                return [
                  const PopupMenuItem(
                    value: 'report',
                    child: Row(
                      children: [
                        Icon(Icons.report_problem, color: AppColors.error, size: 20),
                        SizedBox(width: 8),
                        Text('이 게시글 신고하기', style: TextStyle(color: AppColors.error)),
                      ],
                    ),
                  ),
                ];
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // 이미지 캐러셀
          if (images.isNotEmpty)
            SizedBox(
              height: 300,
              child: PageView.builder(
                itemCount: images.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentImageIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  return ProductImage(
                    imageUrl: images[index],
                    width: double.infinity,
                    height: 300,
                    fit: BoxFit.cover,
                    borderRadius: BorderRadius.zero,
                  );
                },
              ),
            )
          else
            Container(
              height: 300,
              color: AppColors.line,
              child: const Center(
                child: Icon(Icons.image_not_supported, size: 64),
              ),
            ),
          
          // 이미지 인디케이터
          if (images.length > 1)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  images.length,
                  (index) => Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _currentImageIndex == index
                          ? AppColors.primary
                          : AppColors.line,
                    ),
                  ),
                ),
              ),
            ),

          // 상품 정보
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 상태 배지
                  ProductStatusBadge(status: status),
                  const SizedBox(height: 16),
                  
                  // 제목
                  Text(
                    _product!['title'] ?? '제목 없음',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  
                  // 가격
                  Text(
                    price == 0 || price == null
                        ? '나눔'
                        : '${price.toString()}원',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // 판매자 정보
                  Row(
                    children: [
                      const Icon(Icons.person, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        sellerName,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  const Divider(),
                  const SizedBox(height: 16),
                  
                  // 설명
                  const Text(
                    '상품 설명',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _product!['description'] ?? '설명이 없습니다.',
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Builder(
        builder: (context) {
          final user = Supabase.instance.client.auth.currentUser;
          final isOwner = user?.id == _product!['seller_id'];
          
          // 내 상품이면 채팅하기 버튼 숨기기
          if (isOwner) {
            return const SizedBox.shrink();
          }
          
          // 판매 완료가 아니면 채팅하기 버튼 표시
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton.icon(
                onPressed: status == 'SALE' ? _startChat : null,
                icon: const Icon(Icons.chat),
                label: Text(status == 'SALE' ? '채팅하기' : '판매완료'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textLight,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
