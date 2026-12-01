import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/chat_request.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../services/supabase_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/app_image.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  List<Map<String, dynamic>> _conversationsWithData = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    setState(() => _isLoading = true);
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final chatProvider = context.read<ChatProvider>();
    await chatProvider.loadConversations(user.id);

    _conversationsWithData = [];
    for (final conv in chatProvider.conversations) {
      final otherId = conv.senderId == user.id ? conv.receiverId : conv.senderId;
      final otherUser = await SupabaseService.getUserById(otherId);
      final lastMsg = await SupabaseService.getLastMessage(conv.id);
      final unread = await SupabaseService.getUnreadMessageCount(conv.id, user.id);

      _conversationsWithData.add({
        'conversation': conv,
        'otherUser': otherUser,
        'lastMessage': lastMsg,
        'unreadCount': unread,
      });
    }

    if (mounted) setState(() => _isLoading = false);
  }

  List<Map<String, dynamic>> get _filteredConversations {
    if (_searchQuery.isEmpty) return _conversationsWithData;
    return _conversationsWithData.where((c) {
      final user = c['otherUser'] as dynamic;
      final name = user?.name ?? '';
      return name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        appBar: AppBar(
          backgroundColor: isDark ? AppTheme.surfaceDark : AppTheme.primaryOrange,
          foregroundColor: Colors.white,
          elevation: 0,
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'المحادثات',
            style: AppTheme.cairo(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'بحث في المحادثات...',
                    hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
                    prefixIcon: Icon(Icons.search, color: Colors.white.withValues(alpha: 0.7)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
          ),
        ),
        body: Responsive.constrainWidth(
          context,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredConversations.isEmpty
                  ? EmptyStatePresets.noChats()
                  : RefreshIndicator(
                      onRefresh: _loadConversations,
                      child: ListView.separated(
                        padding: EdgeInsets.symmetric(vertical: Responsive.verticalPadding(context)),
                        itemCount: _filteredConversations.length,
                        separatorBuilder: (_, _) => const SizedBox.shrink(),
                        itemBuilder: (context, index) {
                          final item = _filteredConversations[index];
                          return _buildConversationTile(item);
                        },
                      ),
                    ),
        ),
      ),
    );
  }

  Widget _buildConversationTile(Map<String, dynamic> item) {
    final conv = item['conversation'] as ChatRequestModel;
    final otherUser = item['otherUser'] as dynamic;
    final lastMsg = item['lastMessage'] as dynamic;
    final unread = item['unreadCount'] as int;
    final otherName = otherUser?.name ?? 'مستخدم';
    final lastText = lastMsg?.text ?? 'لا توجد رسائل بعد';
    final timeAgo = lastMsg != null ? _formatTime(lastMsg.createdAt) : '';

    final currentUser = context.read<AuthProvider>().currentUser;
    final conversationId = conv.id;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: AppAvatar(
        imageUrl: otherUser?.profileImage,
        name: otherName,
        radius: 26,
      ),
      title: Text(
        otherName,
        style: AppTheme.cairo(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary(context),
        ),
      ),
      subtitle: Text(
        lastText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.cairo(
          fontSize: 13,
          color: AppTheme.textSecondary(context),
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (timeAgo.isNotEmpty)
            Text(
              timeAgo,
              style: AppTheme.cairo(
                fontSize: 11,
                color: AppTheme.textSecondary(context).withValues(alpha: 0.7),
              ),
            ),
          if (unread > 0) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$unread',
                style: AppTheme.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
      onTap: () async {
        if (currentUser != null) {
          await SupabaseService.markMessagesAsRead(conversationId, currentUser.id);
        }
        if (!mounted) return;
        Navigator.pushNamed(context, AppRoutes.chatDetail, arguments: {
          'chatId': conversationId,
          'userName': otherName,
        });
      },
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} د';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} س';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} ي';
    return '${time.day}/${time.month}';
  }
}
