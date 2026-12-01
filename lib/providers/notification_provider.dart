import 'package:flutter/foundation.dart';
import '../models/notification.dart';
import '../services/supabase_service.dart';

/// ============================================================================
/// مزود الإشعارات المركزي (Central Notifications Provider)
/// ============================================================================
/// يدير قائمة إشعارات المستخدم الحالي وعدّاد غير المقروء الحي الذي يظهر
/// في رأس الصفحة (AppHeader) وشريط التنقل، مع مزامنة فورية مع Supabase.
/// ============================================================================
class NotificationProvider extends ChangeNotifier {
  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  String? _userId;

  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  /// تحميل/تحديث إشعارات المستخدم من الخادم
  Future<void> refresh({String? userId}) async {
    final uid = userId ?? _userId;
    if (uid == null || uid.isEmpty) {
      _notifications = [];
      notifyListeners();
      return;
    }
    _userId = uid;
    _isLoading = true;
    notifyListeners();
    try {
      _notifications = await SupabaseService.getUserNotifications(uid);
    } catch (_) {
      // نحتفظ بالقائمة القديمة عند فشل الشبكة بدل تفريغها
    }
    _isLoading = false;
    notifyListeners();
  }

  /// تفريغ الحالة (عند تسجيل الخروج أو تبديل الحساب)
  void clear() {
    _notifications = [];
    _userId = null;
    _isLoading = false;
    notifyListeners();
  }

  /// تعليم إشعار واحداً كمقروء (تفاؤلي مع مزامنة خلفية)
  Future<void> markAsRead(String notificationId) async {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index == -1 || _notifications[index].isRead) return;
    _notifications[index].isRead = true;
    notifyListeners();
    try {
      await SupabaseService.markNotificationAsRead(notificationId);
    } catch (_) {}
  }

  /// تعليم جميع الإشعارات كمقروءة
  Future<void> markAllAsRead() async {
    final uid = _userId;
    if (uid == null) return;
    if (_notifications.every((n) => n.isRead)) return;
    for (final n in _notifications) {
      n.isRead = true;
    }
    notifyListeners();
    try {
      await SupabaseService.markAllNotificationsAsRead(uid);
    } catch (_) {}
  }

  /// حذف محلي فوري (يُستخدم مع السحب للحذف في شاشة الإشعارات)
  void removeLocally(String notificationId) {
    _notifications.removeWhere((n) => n.id == notificationId);
    notifyListeners();
  }

  /// حذف إشعار نهائياً من الخادم ومن القائمة المحلية
  Future<void> deleteNotification(String notificationId) async {
    removeLocally(notificationId);
    try {
      await SupabaseService.deleteNotification(notificationId);
    } catch (_) {}
  }
}
