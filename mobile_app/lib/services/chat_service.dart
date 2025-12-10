import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';

class ChatService {
  final SupabaseClient _supabase = Supabase.instance.client;
  RealtimeChannel? _channel;

  User? get currentUser => _supabase.auth.currentUser;

  Future<int?> startChat({
    required int productId,
    required String sellerId,
    required String buyerId,
  }) async {
    if (sellerId == buyerId) {
      throw Exception('본인이 판매한 상품입니다.');
    }

    final existingChat = await _supabase
        .from('chats')
        .select('id')
        .eq('product_id', productId)
        .eq('buyer_id', buyerId)
        .maybeSingle();

    if (existingChat != null) {
      return existingChat['id'] as int;
    } else {
      return null;
    }
  }

  Future<Map<String, dynamic>> getChats() async {
    final user = currentUser;
    if (user == null) {
      return {'buyingChats': [], 'sellingChatsByProduct': {}, 'productsWithChats': []};
    }

    final buyingChatsResponse = await _supabase.from('chats').select('*, products:product_id(*), buyer:buyer_id(*), seller:seller_id(*)').eq('buyer_id', user.id).order('created_at', ascending: false);
    final sellingChatsResponse = await _supabase.from('chats').select('*, products:product_id(*), buyer:buyer_id(*), seller:seller_id(*)').eq('seller_id', user.id).order('created_at', ascending: false);

    List<Map<String, dynamic>> buyingChatsWithLastMessage = [];
    for (var chat in buyingChatsResponse) {
      final lastMessageResponse = await _supabase.from('messages').select().eq('chat_id', chat['id']).order('created_at', ascending: false).limit(1).maybeSingle();
      buyingChatsWithLastMessage.add({...chat, 'last_message': lastMessageResponse});
    }

    List<Map<String, dynamic>> sellingChatsWithLastMessage = [];
    for (var chat in sellingChatsResponse) {
      final lastMessageResponse = await _supabase.from('messages').select().eq('chat_id', chat['id']).order('created_at', ascending: false).limit(1).maybeSingle();
      sellingChatsWithLastMessage.add({...chat, 'last_message': lastMessageResponse});
    }

    Map<int, List<Map<String, dynamic>>> sellingChatsByProduct = {};
    Map<int, Map<String, dynamic>> productsMap = {};

    for (var chat in sellingChatsWithLastMessage) {
      final product = chat['products'] as Map<String, dynamic>?;
      if (product != null && product['id'] != null) {
        final productId = product['id'] as int;
        if (!sellingChatsByProduct.containsKey(productId)) {
          sellingChatsByProduct[productId] = [];
          productsMap[productId] = product;
        }
        sellingChatsByProduct[productId]!.add(chat);
      }
    }

    List<Map<String, dynamic>> productsWithChats = productsMap.values.toList();
    productsWithChats.sort((a, b) {
      final aChats = sellingChatsByProduct[a['id']] ?? [];
      final bChats = sellingChatsByProduct[b['id']] ?? [];
      DateTime? aLatestTime;
      DateTime? bLatestTime;
      for (var chat in aChats) {
        final lastMsg = chat['last_message'] as Map<String, dynamic>?;
        if (lastMsg != null && lastMsg['created_at'] != null) {
          final time = DateTime.parse(lastMsg['created_at'] as String);
          if (aLatestTime == null || time.isAfter(aLatestTime)) aLatestTime = time;
        }
      }
      for (var chat in bChats) {
        final lastMsg = chat['last_message'] as Map<String, dynamic>?;
        if (lastMsg != null && lastMsg['created_at'] != null) {
          final time = DateTime.parse(lastMsg['created_at'] as String);
          if (bLatestTime == null || time.isAfter(bLatestTime)) bLatestTime = time;
        }
      }
      if (aLatestTime == null && bLatestTime == null) return 0;
      if (aLatestTime == null) return 1;
      if (bLatestTime == null) return -1;
      return bLatestTime.compareTo(aLatestTime);
    });

    for (var productId in sellingChatsByProduct.keys) {
      sellingChatsByProduct[productId]!.sort((a, b) {
        final aLastMsg = a['last_message'] as Map<String, dynamic>?;
        final bLastMsg = b['last_message'] as Map<String, dynamic>?;
        DateTime? aTime;
        DateTime? bTime;
        if (aLastMsg != null && aLastMsg['created_at'] != null) aTime = DateTime.parse(aLastMsg['created_at'] as String);
        if (bLastMsg != null && bLastMsg['created_at'] != null) bTime = DateTime.parse(bLastMsg['created_at'] as String);
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime);
      });
    }

    return {'buyingChats': buyingChatsWithLastMessage, 'sellingChatsByProduct': sellingChatsByProduct, 'productsWithChats': productsWithChats};
  }

  // [수정 전]
  // void subscribeToChanges(Function callback) {
  //   final user = currentUser;
  //   if (user == null) return;
  //   _supabase.from('chats').stream(primaryKey: ['id']).listen((data) => callback());
  //   _supabase.from('messages').stream(primaryKey: ['id']).listen((data) => callback());
  // }

  // [수정 후] 콜백 함수가 '새로운 메시지 데이터'를 받도록 변경
  void subscribeToChanges(Function(Map<String, dynamic>) onMessageReceived) {
    final user = currentUser;
    if (user == null) return;

    // messages 테이블에 INSERT(새 메시지)가 발생했을 때만 감지
    _channel = _supabase.channel('public:messages')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'messages',
        callback: (payload) {
          // 새 메시지 데이터를 화면으로 전달
          onMessageReceived(payload.newRecord);
        },
      )
      .subscribe();
  }

  Future<Map<String, dynamic>> getChatRoomDetails(int? chatId, int? productId, String? sellerId) async {
    final user = currentUser;
    if (user == null) throw Exception("User not logged in");

    int? effectiveChatId = chatId;
    Map<String, dynamic>? chat;
    Map<String, dynamic>? otherUser;
    Map<String, dynamic>? product;
    List<Map<String, dynamic>> messages = [];

    if (effectiveChatId == null && productId != null && sellerId != null) {
      final existingChatResponse = await _supabase.from('chats').select('id').eq('product_id', productId).eq('buyer_id', user.id).maybeSingle();
      if (existingChatResponse != null) effectiveChatId = existingChatResponse['id'];
    }

    if (effectiveChatId != null) {
      final chatResponse = await _supabase.from('chats').select('*, buyer:users!buyer_id(*), seller:users!seller_id(*), products:product_id(*)').eq('id', effectiveChatId).single();
      chat = chatResponse;
      otherUser = chatResponse['buyer_id'] == user.id ? chatResponse['seller'] : chatResponse['buyer'];
      product = chatResponse['products'] as Map<String, dynamic>?;
      final messagesResponse = await _supabase.from('messages').select('*, is_read').eq('chat_id', effectiveChatId).order('created_at', ascending: true);
      messages = List<Map<String, dynamic>>.from(messagesResponse);
      await markAsRead(effectiveChatId);
    } else if (productId != null) {
      // 채팅방이 없지만 productId가 있는 경우 상품 정보 가져오기
      final productResponse = await _supabase.from('products').select().eq('id', productId).maybeSingle();
      product = productResponse;
      if (sellerId != null) {
        final sellerResponse = await _supabase.from('users').select().eq('id', sellerId).maybeSingle();
        otherUser = sellerResponse;
      }
    } else if (sellerId != null) {
      final sellerResponse = await _supabase.from('users').select().eq('id', sellerId).maybeSingle();
      otherUser = sellerResponse;
    }

    return {'chat': chat, 'otherUser': otherUser, 'product': product, 'messages': messages, 'effectiveChatId': effectiveChatId};
  }

  Future<void> markAsRead(int chatId) async {
    final user = currentUser;
    if (user == null) return;
    final unreadMessages = await _supabase.from('messages').select('id').eq('chat_id', chatId).neq('sender_id', user.id).or('is_read.is.null,is_read.is.false');
    if (unreadMessages.isNotEmpty) {
      final messageIds = unreadMessages.map((msg) => msg['id']).toList();
      await _supabase
          .from('messages')
          .update({'is_read': true})
          .filter('id', 'in', messageIds); // 'id' 컬럼이 messageIds 리스트 'in'(안에) 있는지 확인
    }
  }

  Future<Map<String, dynamic>> sendMessage({required String text, int? chatId, int? productId, String? sellerId, Map<String, dynamic>? otherUser}) async {
    final user = currentUser;
    if (user == null) throw Exception("User not logged in");

    int? effectiveChatId = chatId;
    if (effectiveChatId == null) {
      if (productId == null || sellerId == null) throw Exception("Cannot create chat room");
      final newChat = await _supabase.from('chats').insert({'product_id': productId, 'buyer_id': user.id, 'seller_id': sellerId}).select().single();
      effectiveChatId = newChat['id'];
    }

    final response = await _supabase.from('messages').insert({'chat_id': effectiveChatId, 'sender_id': user.id, 'text': text}).select().single();
    _sendPushNotification(response, effectiveChatId, otherUser);
    return response;
  }

  Future<Map<String, dynamic>?> getSingleChatInfo(int chatId) async {
    try {
      final response = await _supabase
          .from('chats')
          .select('*, products:product_id(*), buyer:users!buyer_id(*), seller:users!seller_id(*)')
          .eq('id', chatId)
          .maybeSingle();
      
      return response;
    } catch (e) {
      debugPrint('단건 채팅 조회 실패: $e');
      return null;
    }
  }

  void _sendPushNotification(Map<String, dynamic> message, int? chatId, Map<String, dynamic>? otherUser) async {
    if (chatId == null || otherUser == null) return;
    try {
      final user = currentUser;
      if (user == null) return;
      final otherUserId = otherUser['id'];
      if (otherUserId == null) return;
      final senderName = user.userMetadata?['full_name'] ?? 'Viraen';
      await _supabase.functions.invoke('send-push-notification', body: {'user_id': otherUserId, 'title': senderName, 'body': message['text'] ?? '', 'chat_id': chatId.toString()});
    } catch (e) {
      debugPrint('Push notification failed: $e');
    }
  }

  void subscribeToMessages(int chatId, Function(Map<String, dynamic>) onNewMessage, Function(Map<String, dynamic>) onUpdateMessage) {
    if (_channel != null) _supabase.removeChannel(_channel!);
    _channel = _supabase.channel('chat_$chatId')
      ..onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'messages', filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'chat_id', value: chatId), callback: (payload) => onNewMessage(payload.newRecord))
      ..onPostgresChanges(event: PostgresChangeEvent.update, schema: 'public', table: 'messages', filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'chat_id', value: chatId), callback: (payload) => onUpdateMessage(payload.newRecord))
      ..subscribe();
  }

  void unsubscribe() {
    if (_channel != null) _supabase.removeChannel(_channel!);
  }
}
