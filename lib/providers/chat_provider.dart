import 'package:flutter/material.dart';
import '../models/chat_request.dart';
import '../models/message.dart';
import '../services/supabase_service.dart';

class ChatProvider extends ChangeNotifier {
  List<ChatRequestModel> _conversations = [];
  List<ChatRequestModel> _pendingRequests = [];
  List<MessageModel> _currentMessages = [];
  bool _isLoading = false;

  List<ChatRequestModel> get conversations => _conversations;
  List<ChatRequestModel> get pendingRequests => _pendingRequests;
  List<MessageModel> get currentMessages => _currentMessages;
  bool get isLoading => _isLoading;

  Future<void> loadConversations(String userId) async {
    _isLoading = true;
    notifyListeners();
    _conversations = await SupabaseService.getAcceptedConversations(userId);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadPendingRequests(String userId) async {
    _pendingRequests = await SupabaseService.getPendingRequestsForUser(userId);
    notifyListeners();
  }

  Future<ChatRequestModel?> sendChatRequest(String senderId, String receiverId) async {
    final existing = await SupabaseService.getPendingChatRequest(senderId, receiverId);
    if (existing != null) return existing;
    final request = await SupabaseService.sendChatRequest(senderId, receiverId);
    notifyListeners();
    return request;
  }

  Future<void> acceptRequest(String requestId) async {
    await SupabaseService.respondToChatRequest(requestId, 'accepted');
    _pendingRequests.removeWhere((r) => r.id == requestId);
    notifyListeners();
  }

  Future<void> rejectRequest(String requestId) async {
    await SupabaseService.respondToChatRequest(requestId, 'rejected');
    _pendingRequests.removeWhere((r) => r.id == requestId);
    notifyListeners();
  }

  Future<ChatRequestModel?> getAcceptedConversation(String userId1, String userId2) async {
    return await SupabaseService.getAcceptedConversationBetween(userId1, userId2);
  }

  Future<bool> hasAcceptedConversation(String userId1, String userId2) async {
    return await SupabaseService.hasExistingAcceptedRequest(userId1, userId2);
  }

  Future<void> loadMessages(String conversationId) async {
    _isLoading = true;
    notifyListeners();
    _currentMessages = await SupabaseService.getConversationMessages(conversationId);
    _isLoading = false;
    notifyListeners();
  }

  /// تحديث الرسائل بصمت في الخلفية دون وميض مؤشر التحميل
  Future<void> refreshMessages(String conversationId) async {
    final msgs = await SupabaseService.getConversationMessages(conversationId);
    if (msgs.length != _currentMessages.length) {
      _currentMessages = msgs;
      notifyListeners();
    }
  }

  Future<void> sendMessage(String conversationId, String senderId, String text) async {
    final tempId = DateTime.now().microsecondsSinceEpoch.toString();
    final message = MessageModel(
      id: tempId,
      conversationId: conversationId,
      senderId: senderId,
      text: text,
      createdAt: DateTime.now(),
    );

    // إضافة تفاؤلية فورية للرسالة
    _currentMessages.add(message);
    notifyListeners();

    try {
      await SupabaseService.sendMessage(message);
    } catch (e) {
      debugPrint('خطأ في إرسال الرسالة: $e');
    }
  }

  Future<void> markAsRead(String conversationId, String userId) async {
    await SupabaseService.markMessagesAsRead(conversationId, userId);
  }

  Future<int> getUnreadCount(String conversationId, String userId) async {
    return await SupabaseService.getUnreadMessageCount(conversationId, userId);
  }
}
