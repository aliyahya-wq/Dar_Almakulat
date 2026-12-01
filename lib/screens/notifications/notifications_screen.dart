import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/chat_request.dart';
import '../../models/notification.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../services/supabase_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_image.dart';
import '../../widgets/empty_state_widget.dart';

enum NotificationFilter { all, unread }

/// نوع الإشعار المتعلق بطلبات المراسلة
enum _ChatNotificationKind { request, accepted, rejected }

/// بيانات طلب المراسلة المرتبط بالإشعار (يتم تحميلها مرة واحدة مع القائمة)
class _ChatNotificationInfo {
  final _ChatNotificationKind kind;
  final ChatRequestModel? pendingRequest;
  final ChatRequestModel? acceptedConversation;
  final UserModel? otherUser;

  const _ChatNotificationInfo({
    required this.kind,
    this.pendingRequest,
    this.acceptedConversation,
    this.otherUser,
  });

  bool get canRespond => pendingRequest != null;
  bool get canOpenChat => acceptedConversation != null;
  String get otherName => otherUser?.name ?? 'مستخدم';
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationFilter _currentFilter = NotificationFilter.all;
  List<NotificationModel> _notifications = [];
  final Map<String, _ChatNotificationInfo> _chatInfo = {};
  final Set<String> _processing = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) {
      final notifications = await SupabaseService.getUserNotifications(user.id);
      final chatInfo = await _loadChatInfo(notifications, user.id);
      if (mounted) {
        setState(() {
          _notifications = notifications;
          _chatInfo
            ..clear()
            ..addAll(chatInfo);
          _isLoading = false;
        });
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// تحميل حالة طلبات المراسلة المرتبطة بالإشعارات (معلّق / مقبول / مرفوض)
  Future<Map<String, _ChatNotificationInfo>> _loadChatInfo(
    List<NotificationModel> notifications,
    String currentUserId,
  ) async {
    final result = <String, _ChatNotificationInfo>{};
    final usersCache = <String, UserModel?>{};

    for (final notification in notifications) {
      final kind = _chatKindOf(notification);
      final otherId = notification.relatedUserId;
      if (kind == null || otherId == null || otherId.isEmpty) continue;

      final otherUser = usersCache.containsKey(otherId)
          ? usersCache[otherId]
          : usersCache[otherId] = await SupabaseService.getUserById(otherId);

      switch (kind) {
        case _ChatNotificationKind.request:
          final pending = await SupabaseService.getPendingChatRequest(
            otherId,
            currentUserId,
          );
          ChatRequestModel? accepted;
          if (pending == null) {
            accepted = await SupabaseService.getAcceptedConversationBetween(
              currentUserId,
              otherId,
            );
          }
          result[notification.id] = _ChatNotificationInfo(
            kind: kind,
            pendingRequest: pending,
            acceptedConversation: accepted,
            otherUser: otherUser,
          );
          break;
        case _ChatNotificationKind.accepted:
          final accepted = await SupabaseService.getAcceptedConversationBetween(
            currentUserId,
            otherId,
          );
          result[notification.id] = _ChatNotificationInfo(
            kind: kind,
            acceptedConversation: accepted,
            otherUser: otherUser,
          );
          break;
        case _ChatNotificationKind.rejected:
          result[notification.id] = _ChatNotificationInfo(
            kind: kind,
            otherUser: otherUser,
          );
          break;
      }
    }

    return result;
  }

  /// تحديد نوع الإشعار إن كان متعلقاً بالمراسلة
  _ChatNotificationKind? _chatKindOf(NotificationModel notification) {
    switch (notification.type) {
      case NotificationType.chatRequest:
        return _ChatNotificationKind.request;
      case NotificationType.chatRequestAccepted:
        return _ChatNotificationKind.accepted;
      case NotificationType.chatRequestRejected:
        return _ChatNotificationKind.rejected;
      default:
        break;
    }

    // دعم الإشعارات القديمة التي كانت تُحفظ بنوع update
    final title = notification.title;
    if (!title.contains('مراسلة')) return null;
    if (title.contains('قبول')) return _ChatNotificationKind.accepted;
    if (title.contains('رفض')) return _ChatNotificationKind.rejected;
    return _ChatNotificationKind.request;
  }

  List<NotificationModel> get _filteredNotifications {
    if (_currentFilter == NotificationFilter.unread) {
      return _notifications.where((n) => !n.isRead).toList();
    }
    return _notifications;
  }

  int get _unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> _markAsRead(NotificationModel notification) async {
    if (notification.isRead) return;
    await SupabaseService.markNotificationAsRead(notification.id);
    if (!mounted) return;
    setState(() {
      final index = _notifications.indexWhere((n) => n.id == notification.id);
      if (index != -1) _notifications[index].isRead = true;
    });
  }

  Future<void> _markAllAsRead() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;
    await SupabaseService.markAllNotificationsAsRead(user.id);
    setState(() {
      for (var n in _notifications) {
        n.isRead = true;
      }
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم تحديد جميع الإشعارات كمقروءة',
          style: AppTheme.cairo(fontSize: 14, color: Colors.white),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deleteNotification(NotificationModel notification) async {
    await SupabaseService.deleteNotification(notification.id);
    setState(() {
      _notifications.removeWhere((n) => n.id == notification.id);
      _chatInfo.remove(notification.id);
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم حذف الإشعار',
          style: AppTheme.cairo(fontSize: 14, color: Colors.white),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // إجراءات طلبات المراسلة
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _handleNotificationTap(NotificationModel notification) async {
    await _markAsRead(notification);
    if (!mounted) return;

    final info = _chatInfo[notification.id];
    if (info == null) return;

    if (info.canRespond) {
      await _showChatRequestSheet(notification, info);
    } else if (info.canOpenChat) {
      await _openChat(notification, info);
    } else if (info.kind == _ChatNotificationKind.rejected) {
      _showSnack('تم رفض طلب المراسلة، لا يمكن فتح المحادثة', isError: true);
    }
  }

  Future<void> _respondToRequest(
    NotificationModel notification,
    _ChatNotificationInfo info, {
    required bool accept,
  }) async {
    final pending = info.pendingRequest;
    final user = context.read<AuthProvider>().currentUser;
    if (pending == null || user == null || _processing.contains(notification.id)) {
      return;
    }

    setState(() => _processing.add(notification.id));

    try {
      final chatProvider = context.read<ChatProvider>();
      if (accept) {
        await chatProvider.acceptRequest(pending.id);
        if (!mounted) return;
        setState(() {
          _chatInfo[notification.id] = _ChatNotificationInfo(
            kind: _ChatNotificationKind.accepted,
            acceptedConversation: pending.copyWith(status: 'accepted'),
            otherUser: info.otherUser,
          );
        });
        await _markAsRead(notification);
        _showSnack('تم قبول الطلب، يمكن الآن بدء المحادثة');
      } else {
        await chatProvider.rejectRequest(pending.id);
        if (!mounted) return;
        setState(() {
          _chatInfo[notification.id] = _ChatNotificationInfo(
            kind: _ChatNotificationKind.rejected,
            otherUser: info.otherUser,
          );
        });
        await _markAsRead(notification);
        _showSnack('تم رفض طلب المراسلة');
      }
    } catch (_) {
      _showSnack('تعذّر تنفيذ الطلب، حاول مرة أخرى', isError: true);
    } finally {
      if (mounted) {
        setState(() => _processing.remove(notification.id));
      }
    }
  }

  /// فتح المحادثة مسموح فقط عند وجود طلب مقبول
  Future<void> _openChat(
    NotificationModel notification,
    _ChatNotificationInfo info,
  ) async {
    final conversation = info.acceptedConversation;
    if (conversation == null) {
      _showSnack('لا يمكن فتح المحادثة قبل قبول الطلب', isError: true);
      return;
    }

    await _markAsRead(notification);
    if (!mounted) return;

    await Navigator.pushNamed(
      context,
      AppRoutes.chatDetail,
      arguments: {
        'chatId': conversation.id,
        'userName': info.otherName,
      },
    );
  }

  Future<void> _showChatRequestSheet(
    NotificationModel notification,
    _ChatNotificationInfo info,
  ) async {
    final other = info.otherUser;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.cardColor(context),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 46,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.textSecondary(context).withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.primaryOrange.withValues(alpha: 0.25),
                          width: 3,
                        ),
                      ),
                      child: AppAvatar(
                        imageUrl: other?.profileImage,
                        name: info.otherName,
                        radius: 36,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      info.otherName,
                      textAlign: TextAlign.center,
                      style: AppTheme.cairo(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryOrangeSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'يريد مراسلتك',
                        style: AppTheme.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryOrange,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      notification.body,
                      textAlign: TextAlign.center,
                      style: AppTheme.cairo(
                        fontSize: 13,
                        height: 1.6,
                        color: AppTheme.textSecondaryLight,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'قبول الطلب يسمح للطرف الآخر ببدء المحادثة معك، والرفض يمنعه من ذلك.',
                      textAlign: TextAlign.center,
                      style: AppTheme.cairo(
                        fontSize: 11,
                        height: 1.5,
                        color: AppTheme.textSecondaryLight.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                Navigator.pop(sheetContext);
                                _respondToRequest(
                                  notification,
                                  info,
                                  accept: true,
                                );
                              },
                              icon: const Icon(Icons.check_rounded, size: 19),
                              label: Text(
                                'قبول الطلب',
                                style: AppTheme.cairo(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.success,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(sheetContext);
                                _respondToRequest(
                                  notification,
                                  info,
                                  accept: false,
                                );
                              },
                              icon: const Icon(Icons.close_rounded, size: 19),
                              label: Text(
                                'رفض',
                                style: AppTheme.cairo(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.error,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.error,
                                side: const BorderSide(
                                  color: AppTheme.error,
                                  width: 1.3,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      child: Text(
                        'لاحقاً',
                        style: AppTheme.cairo(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondaryLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: AppTheme.cairo(fontSize: 13, color: Colors.white),
        ),
        backgroundColor: isError ? AppTheme.error : AppTheme.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        appBar: AppBar(
          backgroundColor: isDark ? AppTheme.surfaceDark : const Color(0xFF4A3B2A),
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
            'الإشعارات',
            style: AppTheme.cairo(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          actions: [
            if (_unreadCount > 0)
              TextButton(
                onPressed: _markAllAsRead,
                child: Text(
                  'قراءة الكل',
                  style: AppTheme.cairo(
                    fontSize: 13,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _buildFilterChip('الكل', NotificationFilter.all),
                  const SizedBox(width: 8),
                  _buildFilterChip('غير مقروءة', NotificationFilter.unread),
                ],
              ),
            ),
          ),
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Responsive.constrainWidth(context, child: _buildNotificationsList());
  }

  Widget _buildFilterChip(String label, NotificationFilter filter) {
    final isActive = _currentFilter == filter;
    return GestureDetector(
      onTap: () => setState(() => _currentFilter = filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.primaryOrange : Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? AppTheme.primaryOrange : Colors.white.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: AppTheme.cairo(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationsList() {
    final filtered = _filteredNotifications;

    if (filtered.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(vertical: Responsive.verticalPadding(context)),
        itemCount: filtered.length,
        separatorBuilder: (context, index) => Divider(
          height: 1,
          indent: 76,
          endIndent: 16,
          color: AppTheme.textSecondaryLight.withValues(alpha: 0.15),
        ),
        itemBuilder: (context, index) {
          final notification = filtered[index];
          return _buildNotificationTile(notification);
        },
      ),
    );
  }

  Widget _buildNotificationTile(NotificationModel notification) {
    final chatKind = _chatKindOf(notification);
    final iconData = chatKind != null
        ? _iconForChatKind(chatKind)
        : _iconForType(notification.type);
    final color = chatKind != null
        ? _colorForChatKind(chatKind)
        : _colorForType(notification.type);
    final time = _formatTime(notification.createdAt);
    final chatInfo = _chatInfo[notification.id];
    final isDark = AppTheme.isDark(context);
    final cardBg = notification.isRead
        ? AppTheme.cardColor(context)
        : (isDark ? const Color(0xFF26262B) : AppTheme.primaryOrange.withValues(alpha: 0.05));

    return Dismissible(
      key: ValueKey(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _deleteNotification(notification),
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 24),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.error,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 26),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
        child: Material(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _handleNotificationTap(notification),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(iconData, color: color, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    notification.title,
                                    style: AppTheme.cairo(
                                      fontSize: 14,
                                      fontWeight: notification.isRead
                                          ? FontWeight.w500
                                          : FontWeight.w700,
                                      color: AppTheme.textPrimary(context),
                                    ),
                                  ),
                                ),
                                if (!notification.isRead)
                                  Container(
                                    width: 9,
                                    height: 9,
                                    margin: const EdgeInsets.only(left: 6),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF2196F3),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              notification.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.cairo(
                                fontSize: 12,
                                color: AppTheme.textSecondary(context),
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              time,
                              style: AppTheme.cairo(
                                fontSize: 11,
                                color: AppTheme.textSecondary(context).withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (chatInfo != null) _buildChatActions(notification, chatInfo),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatActions(
    NotificationModel notification,
    _ChatNotificationInfo info,
  ) {
    final isProcessing = _processing.contains(notification.id);

    // طلب معلّق: زرا القبول والرفض
    if (info.canRespond) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: isProcessing
                      ? null
                      : () => _respondToRequest(notification, info, accept: true),
                  icon: isProcessing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    'قبول الطلب',
                    style: AppTheme.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.success,
                    disabledBackgroundColor: AppTheme.success.withValues(alpha: 0.55),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: isProcessing
                      ? null
                      : () => _respondToRequest(notification, info, accept: false),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: Text(
                    'رفض',
                    style: AppTheme.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.error,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.error,
                    side: const BorderSide(color: AppTheme.error, width: 1.2),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // طلب مقبول: الانتقال إلى المحادثة
    if (info.canOpenChat) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: SizedBox(
          width: double.infinity,
          height: 44,
          child: ElevatedButton.icon(
            onPressed: () => _openChat(notification, info),
            icon: const Icon(Icons.forum_rounded, size: 17),
            label: Text(
              'فتح المحادثة',
              style: AppTheme.cairo(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ),
      );
    }

    // مرفوض أو لم يعد متاحاً: لا يمكن فتح المحادثة
    final isAcceptedKind = info.kind == _ChatNotificationKind.accepted;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Icon(
            isAcceptedKind ? Icons.info_outline_rounded : Icons.block_rounded,
            size: 15,
            color: isAcceptedKind
                ? AppTheme.textSecondaryLight
                : AppTheme.error,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              isAcceptedKind
                  ? 'المحادثة غير متاحة حالياً'
                  : 'تم رفض طلب المراسلة — لا يمكن فتح المحادثة',
              style: AppTheme.cairo(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isAcceptedKind
                    ? AppTheme.textSecondaryLight
                    : AppTheme.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    if (_currentFilter == NotificationFilter.unread) {
      return EmptyStateWidget(
        icon: Icons.mark_email_read_outlined,
        title: 'لا توجد إشعارات جديدة',
        subtitle: 'جميع إشعاراتك مقروءة',
        iconColor: AppTheme.primaryOrange,
      );
    }
    return EmptyStatePresets.noNotifications();
  }

  IconData _iconForChatKind(_ChatNotificationKind kind) {
    switch (kind) {
      case _ChatNotificationKind.request:
        return Icons.mark_chat_unread_outlined;
      case _ChatNotificationKind.accepted:
        return Icons.forum_rounded;
      case _ChatNotificationKind.rejected:
        return Icons.chat_bubble_outline_rounded;
    }
  }

  Color _colorForChatKind(_ChatNotificationKind kind) {
    switch (kind) {
      case _ChatNotificationKind.request:
        return AppTheme.primaryOrange;
      case _ChatNotificationKind.accepted:
        return AppTheme.success;
      case _ChatNotificationKind.rejected:
        return AppTheme.error;
    }
  }

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.newRecipe:
        return Icons.restaurant_menu;
      case NotificationType.newComment:
        return Icons.comment;
      case NotificationType.reply:
        return Icons.reply;
      case NotificationType.newFollower:
        return Icons.person_add;
      case NotificationType.like:
        return Icons.favorite;
      case NotificationType.recipeApproved:
        return Icons.check_circle;
      case NotificationType.recipeRejected:
        return Icons.cancel;
      case NotificationType.reportResolved:
        return Icons.flag;
      case NotificationType.upgrade:
        return Icons.workspace_premium;
      case NotificationType.reminder:
        return Icons.alarm;
      case NotificationType.chatRequest:
        return Icons.mark_chat_unread_outlined;
      case NotificationType.chatRequestAccepted:
        return Icons.forum_rounded;
      case NotificationType.chatRequestRejected:
        return Icons.chat_bubble_outline_rounded;
      case NotificationType.update:
        return Icons.system_update;
    }
  }

  Color _colorForType(NotificationType type) {
    switch (type) {
      case NotificationType.newRecipe:
        return AppTheme.primaryOrange;
      case NotificationType.newComment:
        return AppTheme.oliveGreen;
      case NotificationType.reply:
        return AppTheme.primaryOrange;
      case NotificationType.newFollower:
        return const Color(0xFF5C6BC0);
      case NotificationType.like:
        return AppTheme.error;
      case NotificationType.recipeApproved:
        return AppTheme.success;
      case NotificationType.recipeRejected:
        return AppTheme.error;
      case NotificationType.reportResolved:
        return AppTheme.warning;
      case NotificationType.upgrade:
        return AppTheme.primaryOrange;
      case NotificationType.reminder:
        return AppTheme.oliveGreen;
      case NotificationType.chatRequest:
        return AppTheme.primaryOrange;
      case NotificationType.chatRequestAccepted:
        return AppTheme.success;
      case NotificationType.chatRequestRejected:
        return AppTheme.error;
      case NotificationType.update:
        return const Color(0xFF5C6BC0);
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
    if (diff.inDays < 30) return 'منذ ${(diff.inDays / 7).floor()} أسبوع';
    return 'منذ ${(diff.inDays / 30).floor()} شهر';
  }
}
