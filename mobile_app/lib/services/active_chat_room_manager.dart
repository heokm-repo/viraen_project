class ActiveChatRoomManager {
  static final ActiveChatRoomManager _instance = ActiveChatRoomManager._internal();

  factory ActiveChatRoomManager() {
    return _instance;
  }

  ActiveChatRoomManager._internal();

  int? _activeChatId;

  int? get activeChatId => _activeChatId;

  void setActiveChatId(int? chatId) {
    _activeChatId = chatId;
  }
}
