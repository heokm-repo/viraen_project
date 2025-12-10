import 'package:flutter/material.dart';
import '../services/chat_service.dart';
import '../services/active_chat_room_manager.dart';
import '../services/product_service.dart';
import '../constants/app_colors.dart';
import '../widgets/report_dialog.dart';
import '../widgets/product_image.dart';
import '../widgets/product_status_badge.dart';

class ChatRoomScreen extends StatefulWidget {
  final int? chatId;
  final int? productId;
  final String? sellerId;

  const ChatRoomScreen({
    super.key,
    this.chatId,
    this.productId,
    this.sellerId,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final ChatService _chatService = ChatService();
  final ProductService _productService = ProductService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  Map<String, dynamic>? _otherUser;
  Map<String, dynamic>? _product;
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  int? _effectiveChatId;
  final Set<String> _sendingMessageIds = {};

  @override
  void initState() {
    super.initState();
    _loadChatRoom();
  }

  @override
  void dispose() {
    _chatService.unsubscribe();
    ActiveChatRoomManager().setActiveChatId(null);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadChatRoom() async {
    setState(() => _isLoading = true);

    try {
      final details = await _chatService.getChatRoomDetails(widget.chatId, widget.productId, widget.sellerId);
      
      setState(() {
        _otherUser = details['otherUser'];
        _product = details['product'];
        _messages = details['messages'];
        _effectiveChatId = details['effectiveChatId'];
        _isLoading = false;
      });

      if (_effectiveChatId != null) {
        ActiveChatRoomManager().setActiveChatId(_effectiveChatId);
        _chatService.subscribeToMessages(_effectiveChatId!, _onNewMessage, _onUpdateMessage);
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  void _onNewMessage(Map<String, dynamic> newMessage) {
    if (!mounted) return;

    final currentUserId = _chatService.currentUser?.id;
    if (currentUserId == null) return;
    
    if (newMessage['sender_id'] == currentUserId) {
      setState(() {
        final index = _messages.indexWhere((msg) => _sendingMessageIds.contains(msg['id']) && msg['text'] == newMessage['text']);
        if (index != -1) {
          final tempId = _messages[index]['id'];
          _sendingMessageIds.remove(tempId);
          _messages[index] = newMessage;
        } else {
          if (!_messages.any((msg) => msg['id'] == newMessage['id'])) {
            _messages.add(newMessage);
          }
        }
      });
    } else {
      setState(() => _messages.add(newMessage));
      if (_effectiveChatId != null) {
        _chatService.markAsRead(_effectiveChatId!);
      }
    }
    _scrollToBottom();
  }
  
  void _onUpdateMessage(Map<String, dynamic> updatedMessage) {
    if (!mounted) return;
    setState(() {
      final index = _messages.indexWhere((msg) => msg['id'] == updatedMessage['id']);
      if (index != -1) {
        _messages[index] = updatedMessage;
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    _messageController.clear();

    if (text.isEmpty) return;

    final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
    final tempMessage = {
      'id': tempId,
      'chat_id': _effectiveChatId,
      'sender_id': _chatService.currentUser!.id,
      'text': text,
      'created_at': DateTime.now().toIso8601String(),
      'is_read': false,
    };
    
    setState(() {
      _messages.add(tempMessage);
      _sendingMessageIds.add(tempId);
    });
    _scrollToBottom();

    try {
      final sentMessage = await _chatService.sendMessage(
        text: text,
        chatId: _effectiveChatId,
        productId: widget.productId,
        sellerId: widget.sellerId,
        otherUser: _otherUser,
      );
      
      if (_effectiveChatId == null) {
        _effectiveChatId = sentMessage['chat_id'];
        ActiveChatRoomManager().setActiveChatId(_effectiveChatId);
        _chatService.subscribeToMessages(_effectiveChatId!, _onNewMessage, _onUpdateMessage);
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('메시지 전송 중 오류: $e')));
        setState(() {
          _messages.removeWhere((msg) => msg['id'] == tempId);
          _sendingMessageIds.remove(tempId);
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
  
  String _formatMessageTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _formatPrice(dynamic price) {
    if (price == null || price == 0) {
      return '나눔';
    }
    return '${price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}원';
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'SALE':
        return '판매중';
      case 'SOLD':
        return '거래완료';
      case 'RESERVED':
        return '예약중';
      default:
        return status;
    }
  }

  Future<void> _updateProductStatus(String newStatus) async {
    if (_product == null) return;

    final productId = _product!['id'] as int;
    final user = _chatService.currentUser;
    if (user == null) return;

    // 판매자 확인
    final sellerId = _product!['seller_id'] as String;
    if (sellerId != user.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('판매자만 상품 상태를 변경할 수 있습니다.')),
      );
      return;
    }

    try {
      await _productService.updateProductStatus(
        productId: productId,
        status: newStatus,
      );

      setState(() {
        _product!['status'] = newStatus;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('상품 상태가 "${_getStatusText(newStatus)}"로 변경되었습니다.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('상품 상태 변경 실패: $e')),
        );
      }
    }
  }

  Future<void> _showSoldWarningDialog() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('거래 완료'),
        content: const Text('거래가 완료되면 해당 상품의 상태를 변경할 수 없습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('확인'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      _updateProductStatus('SOLD');
    }
  }

  void _showStatusChangeDialog() {
    if (_product == null) return;

    final user = _chatService.currentUser;
    if (user == null) return;

    final sellerId = _product!['seller_id'] as String;
    if (sellerId != user.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('판매자만 상품 상태를 변경할 수 있습니다.')),
      );
      return;
    }

    final currentStatus = _product!['status'] as String? ?? 'SALE';
    final isSold = currentStatus == 'SOLD';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('상품 상태 변경'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('판매중', style: TextStyle(color: isSold ? AppColors.textSub : AppColors.textMain)),
              trailing: currentStatus == 'SALE' ? const Icon(Icons.check, color: AppColors.primary) : null,
              enabled: !isSold,
              onTap: isSold ? null : () {
                Navigator.pop(context);
                _updateProductStatus('SALE');
              },
            ),
            ListTile(
              title: Text('예약중', style: TextStyle(color: isSold ? AppColors.textSub : AppColors.textMain)),
              trailing: currentStatus == 'RESERVED' ? const Icon(Icons.check, color: AppColors.primary) : null,
              enabled: !isSold,
              onTap: isSold ? null : () {
                Navigator.pop(context);
                _updateProductStatus('RESERVED');
              },
            ),
            ListTile(
              title: const Text('거래완료'),
              trailing: currentStatus == 'SOLD' ? const Icon(Icons.check, color: AppColors.primary) : null,
              onTap: () {
                Navigator.pop(context);
                _showSoldWarningDialog();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _chatService.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text('로그인이 필요합니다.')));
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final otherUserName = _otherUser?['nickname'] ?? _otherUser?['google_name'] ?? '상대방';

    return Scaffold(
      appBar: AppBar(
        title: Text(otherUserName),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'report_user') {
                final otherUserId = _otherUser?['id'];
                if (otherUserId != null) {
                  // Type 0: 유저 신고
                  ReportDialog.show(context, 0, otherUserId);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('상대방 정보를 불러오는 중입니다.')),
                  );
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'report_user',
                child: Row(
                  children: [
                    Icon(Icons.person_off, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text('상대방 신고하기', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ], 
      ),
      body: Column(
        children: [
          // 상품 정보 표시 (앱바 아래)
          if (_product != null)
            Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: AppColors.line, width: 1),
                ),
              ),
              child: Row(
                children: [
                  // 상품 이미지
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ProductImage(
                      imageUrl: (_product!['images'] as List<dynamic>? ?? []).isNotEmpty
                          ? (_product!['images'] as List<dynamic>)[0] as String
                          : '',
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // 상품 정보
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _product!['title'] ?? '제목 없음',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatPrice(_product!['price']),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSub,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 상품 상태 (판매자만 변경 가능)
                  GestureDetector(
                    onTap: () {
                      final user = _chatService.currentUser;
                      if (user != null && _product!['seller_id'] == user.id) {
                        _showStatusChangeDialog();
                      }
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ProductStatusBadge(
                          status: _product!['status'] ?? 'SALE',
                          fontSize: 12,
                        ),
                        const SizedBox(width: 4),
                        if (_chatService.currentUser != null && _product!['seller_id'] == _chatService.currentUser!.id)
                          const Icon(
                            Icons.arrow_drop_down,
                            size: 20,
                            color: AppColors.textSub,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16.0),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isMe = message['sender_id'] == user.id;
                final messageTime = DateTime.parse(message['created_at']);
                final isRead = message['is_read'] == true;
                final isSending = _sendingMessageIds.contains(message['id']);

                IconData statusIcon;
                Color statusColor;
                if (isSending) {
                  statusIcon = Icons.done;
                  statusColor = AppColors.textSub;
                } else if (isRead) {
                  statusIcon = Icons.done_all;
                  statusColor = AppColors.success;
                } else {
                  statusIcon = Icons.done_all;
                  statusColor = AppColors.textSub;
                }

                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (isMe) ...[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Icon(statusIcon, size: 14, color: statusColor),
                              const SizedBox(height: 4),
                              Text(_formatMessageTime(messageTime), style: const TextStyle(fontSize: 10, color: AppColors.textSub)),
                            ],
                          ),
                          const SizedBox(width: 4),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
                          decoration: BoxDecoration(
                            color: isMe ? AppColors.primary : AppColors.line,
                            borderRadius: BorderRadius.circular(16.0),
                          ),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.6),
                          child: Text(
                            message['text'] ?? '',
                            style: TextStyle(color: isMe ? AppColors.textLight : AppColors.textMain),
                          ),
                        ),
                         if (!isMe) ...[
                          const SizedBox(width: 4),
                          Text(_formatMessageTime(messageTime), style: const TextStyle(fontSize: 10, color: AppColors.textSub)),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(color: Theme.of(context).cardColor),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        hintText: '메시지를 입력하세요...',
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: _sendMessage,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}