import 'package:flutter/material.dart';
import '../services/chat_service.dart';
import '../constants/app_colors.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/product_image.dart';
import 'chat_room_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> with SingleTickerProviderStateMixin {
  final ChatService _chatService = ChatService();
  List<Map<String, dynamic>> _buyingChats = [];
  Map<int, List<Map<String, dynamic>>> _sellingChatsByProduct = {};
  List<Map<String, dynamic>> _productsWithChats = [];
  bool _isLoading = true;
  late TabController _tabController;
  final Map<int, bool> _expandedProducts = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadChats();
    // _chatService.subscribeToChanges(() {
    //   if (mounted) {
    //     _loadChats();
    //   }
    // });
    _chatService.subscribeToChanges((newMessage) {
      if (mounted) {
        _updateChatListLocally(newMessage);
      }
    });
  }

  void _updateChatListLocally(Map<String, dynamic> newMessage) {
    // 이미 있는 방인지 확인 로직
    final int chatId = newMessage['chat_id'];
    bool found = false;

    setState(() {
      // 구매 목록 확인
      final buyIndex = _buyingChats.indexWhere((chat) => chat['id'] == chatId);
      if (buyIndex != -1) {
        _buyingChats[buyIndex]['last_message'] = newMessage;
        final updatedChat = _buyingChats.removeAt(buyIndex);
        _buyingChats.insert(0, updatedChat);
        found = true;
      }

      // 판매 목록 확인
      if (!found) {
        _sellingChatsByProduct.forEach((productId, chats) {
          if (found) return;
          final sellIndex = chats.indexWhere((chat) => chat['id'] == chatId);
          if (sellIndex != -1) {
            chats[sellIndex]['last_message'] = newMessage;
            final updatedChat = chats.removeAt(sellIndex);
            chats.insert(0, updatedChat);
            found = true;
          }
        });
      }
    });

    // 2. [핵심 변경] 리스트에 없는 '완전히 새로운 방'일 때
    if (!found) {
      // ❌ 기존: _loadChats(); (전체 새로고침 -> 비효율)
      // ✅ 변경: 해당 채팅방 정보만 가져와서 끼워넣기
      _fetchAndAddSingleChat(chatId, newMessage);
    }
  }

  // [신규 함수] 새 채팅방 1개만 가져와서 리스트에 예쁘게 넣기
  Future<void> _fetchAndAddSingleChat(int chatId, Map<String, dynamic> newMessage) async {
    try {
      // 1. 서버에서 채팅방 정보 가져오기 (가벼운 쿼리)
      final newChat = await _chatService.getSingleChatInfo(chatId);
      if (newChat == null) return;

      // 2. 메시지 정보 합치기
      newChat['last_message'] = newMessage;

      // 3. 내 ID 확인 (판매자인지 구매자인지 구분)
      final myId = _chatService.currentUser?.id;
      final isBuyer = newChat['buyer_id'] == myId;

      if (!mounted) return;

      setState(() {
        if (isBuyer) {
          // [구매 탭] 맨 위에 추가
          _buyingChats.insert(0, newChat);
        } else {
          // [판매 탭] 상품별로 묶어서 추가
          final product = newChat['products'] as Map<String, dynamic>?;
          if (product != null) {
            final productId = product['id'] as int;
            
            // 이미 있는 상품이면 리스트에 추가, 없으면 새로 만듦
            if (_sellingChatsByProduct.containsKey(productId)) {
              _sellingChatsByProduct[productId]!.insert(0, newChat);
            } else {
              _sellingChatsByProduct[productId] = [newChat];
              
              // 상품 목록(_productsWithChats)에도 추가해야 UI에 뜸
              // (채팅방 정보 안에 products 정보가 있으니 그걸 활용)
              _productsWithChats.insert(0, product);
            }
            
            // (선택) 방금 채팅 온 상품을 자동으로 펼쳐주려면:
            // _expandedProducts[productId] = true;
          }
        }
      });
    } catch (e) {
      debugPrint('새 채팅방 추가 중 오류: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadChats() async {
    setStateIfMounted(() {
      _isLoading = true;
    });

    try {
      final chatData = await _chatService.getChats();
      setStateIfMounted(() {
        _buyingChats = chatData['buyingChats'];
        _sellingChatsByProduct = chatData['sellingChatsByProduct'];
        _productsWithChats = chatData['productsWithChats'];
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('채팅 목록을 불러오는 중 오류가 발생했습니다: $e')),
        );
      }
      setStateIfMounted(() {
        _isLoading = false;
      });
    }
  }

  void setStateIfMounted(f) {
    if (mounted) setState(f);
  }

  String _getOtherUserName(Map<String, dynamic> chat, String currentUserId) {
    final buyer = chat['buyer'] as Map<String, dynamic>?;
    final seller = chat['seller'] as Map<String, dynamic>?;
    
    if (chat['buyer_id'] == currentUserId) {
      return seller?['nickname'] ?? seller?['google_name'] ?? '판매자';
    } else {
      return buyer?['nickname'] ?? buyer?['google_name'] ?? '구매자';
    }
  }

  String? _getOtherUserProfileImage(Map<String, dynamic> chat, String currentUserId) {
    final buyer = chat['buyer'] as Map<String, dynamic>?;
    final seller = chat['seller'] as Map<String, dynamic>?;
    
    if (chat['buyer_id'] == currentUserId) {
      return seller?['profile_image'];
    } else {
      return buyer?['profile_image'];
    }
  }

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return '방금 전';
        }
        return '${difference.inMinutes}분 전';
      }
      return '${difference.inHours}시간 전';
    } else if (difference.inDays == 1) {
      return '어제';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}일 전';
    } else {
      final year = dateTime.year.toString().substring(2); // '2025' -> '25'
      final month = dateTime.month.toString().padLeft(2, '0'); // '4' -> '04'
      final day = dateTime.day.toString().padLeft(2, '0');     // '5' -> '05'
    
      return '$year/$month/$day';
    }
  }

  Widget _buildBuyingTab() {
    if (_buyingChats.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.chat_bubble_outline,
        message: '구매 채팅이 없습니다',
      );
    }

    final user = _chatService.currentUser!;
    
    return ListView.builder(
      itemCount: _buyingChats.length,
      itemBuilder: (context, index) {
        final chat = _buyingChats[index];
        final product = chat['products'] as Map<String, dynamic>?;
        final lastMessage = chat['last_message'] as Map<String, dynamic>?;
        
        final productTitle = product?['title'] ?? '상품 정보 없음';
        final productImages = product?['images'] as List<dynamic>? ?? [];
        final firstImage = productImages.isNotEmpty ? productImages[0] : '';
        
        final otherUserName = _getOtherUserName(chat, user.id);
        final otherUserProfileImage = _getOtherUserProfileImage(chat, user.id);
        
        final lastMessageText = lastMessage?['text'] ?? '';
        final lastMessageTime = lastMessage != null && lastMessage['created_at'] != null
            ? DateTime.parse(lastMessage['created_at'] as String)
            : null;

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
          child: ListTile(
            leading: Stack(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundImage: otherUserProfileImage != null && otherUserProfileImage.isNotEmpty
                      ? NetworkImage(otherUserProfileImage) as ImageProvider
                      : null,
                  child: otherUserProfileImage == null || otherUserProfileImage.isEmpty
                      ? const Icon(Icons.person)
                      : null,
                ),
                if (firstImage.isNotEmpty)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.textLight, width: 2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: ProductImage(
                          imageUrl: firstImage,
                          width: 24,
                          height: 24,
                          fit: BoxFit.cover,
                          borderRadius: BorderRadius.circular(2),
                          placeholderIcon: Icons.image,
                          placeholderIconSize: 16,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            title: Text(
              otherUserName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  productTitle,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (lastMessageText.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    lastMessageText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
            trailing: lastMessageTime != null
                ? Text(
                    _formatDateTime(lastMessageTime),
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                : null,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatRoomScreen(chatId: chat['id']),
                ),
              ).then((_) {
                _loadChats();
              });
            },
          ),
        );
      },
    );
  }

  Widget _buildSellingTab() {
    if (_productsWithChats.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.shopping_bag_outlined,
        message: '판매 채팅이 없습니다',
      );
    }

    return ListView.builder(
      itemCount: _productsWithChats.length,
      itemBuilder: (context, index) {
        final product = _productsWithChats[index];
        final productId = product['id'] as int;
        final productTitle = product['title'] ?? '상품 정보 없음';
        final productImages = product['images'] as List<dynamic>? ?? [];
        final firstImage = productImages.isNotEmpty ? productImages[0] : '';
        final chats = _sellingChatsByProduct[productId] ?? [];
        final isExpanded = _expandedProducts[productId] ?? false;

        // 가장 최근 메시지 시간 찾기
        DateTime? latestMessageTime;
        for (var chat in chats) {
          final lastMsg = chat['last_message'] as Map<String, dynamic>?;
          if (lastMsg != null && lastMsg['created_at'] != null) {
            final time = DateTime.parse(lastMsg['created_at'] as String);
            if (latestMessageTime == null || time.isAfter(latestMessageTime)) {
              latestMessageTime = time;
            }
          }
        }

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
          child: Column(
            children: [
              // 상품 헤더 (클릭 가능)
              ListTile(
                leading: ProductImage(
                  imageUrl: firstImage.isNotEmpty ? firstImage : null,
                  width: 56,
                  height: 56,
                  placeholderIcon: Icons.image,
                ),
                title: Text(
                  productTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${chats.length}개의 채팅',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (latestMessageTime != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: Text(
                          _formatDateTime(latestMessageTime),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    Icon(
                      isExpanded ? Icons.expand_less : Icons.expand_more,
                    ),
                  ],
                ),
                onTap: () {
                  setState(() {
                    _expandedProducts[productId] = !isExpanded;
                  });
                },
              ),
              // 채팅 목록 (펼쳐졌을 때만 표시)
              if (isExpanded)
                ...chats.map((chat) {
                  final buyer = chat['buyer'] as Map<String, dynamic>?;
                  final buyerName = buyer?['nickname'] ?? buyer?['google_name'] ?? '구매자';
                  final buyerProfileImage = buyer?['profile_image'];
                  final lastMessage = chat['last_message'] as Map<String, dynamic>?;
                  final lastMessageText = lastMessage?['text'] ?? '';
                  final lastMessageTime = lastMessage != null && lastMessage['created_at'] != null
                      ? DateTime.parse(lastMessage['created_at'] as String)
                      : null;

                  return Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor.withAlpha(240),
                      border: Border(
                        top: BorderSide(color: Theme.of(context).dividerColor),
                      ),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        radius: 20,
                        backgroundImage: buyerProfileImage != null && buyerProfileImage.isNotEmpty
                            ? NetworkImage(buyerProfileImage) as ImageProvider
                            : null,
                        child: buyerProfileImage == null || buyerProfileImage.isEmpty
                            ? const Icon(Icons.person, size: 20)
                            : null,
                      ),
                      title: Text(
                        buyerName,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      subtitle: lastMessageText.isNotEmpty
                          ? Text(
                              lastMessageText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            )
                          : null,
                      trailing: lastMessageTime != null
                          ? Text(
                              _formatDateTime(lastMessageTime),
                              style: Theme.of(context).textTheme.labelSmall,
                            )
                          : null,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChatRoomScreen(chatId: chat['id']),
                          ),
                        ).then((_) {
                          _loadChats();
                        });
                      },
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_chatService.currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('채팅 목록')),
        body: const Center(child: Text('로그인이 필요합니다.')),
      );
    }

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('채팅 목록')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('채팅 목록'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '구매 채팅'),
            Tab(text: '판매 채팅'),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadChats,
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildBuyingTab(),
            _buildSellingTab(),
          ],
        ),
      ),
    );
  }
}
