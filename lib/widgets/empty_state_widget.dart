import 'package:flutter/material.dart';
import '../config/theme.dart';

class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? actionIcon;
  final double iconSize;
  final Color? iconColor;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
    this.iconSize = 80,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: iconSize + 40,
              height: iconSize + 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    (iconColor ?? AppTheme.primaryOrange).withValues(alpha: 0.1),
                    (iconColor ?? AppTheme.primaryOrange).withValues(alpha: 0.05),
                  ],
                ),
              ),
              child: Icon(
                icon,
                size: iconSize,
                color: iconColor ?? AppTheme.primaryOrange.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: AppTheme.cairo(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimaryLight,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: AppTheme.cairo(
                fontSize: 14,
                color: AppTheme.textSecondaryLight,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: Icon(actionIcon ?? Icons.refresh_rounded, size: 20),
                label: Text(
                  actionLabel!,
                  style: AppTheme.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryOrange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 2,
                  shadowColor: AppTheme.primaryOrange.withValues(alpha: 0.3),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyStatePresets {
  EmptyStatePresets._();

  static Widget noRecipes({VoidCallback? onRefresh}) => EmptyStateWidget(
    icon: Icons.restaurant_menu_rounded,
    title: 'لا توجد وصفات بعد',
    subtitle: 'لم نتمكن من العثور على وصفات\nجرّب التصفح لاحقاً أو أضف وصفتك الأولى!',
    actionLabel: ' تحديث القائمة',
    onAction: onRefresh,
    actionIcon: Icons.refresh_rounded,
  );

  static Widget noSearchResults(String query, {VoidCallback? onClear}) => EmptyStateWidget(
    icon: Icons.search_off_rounded,
    title: 'لا توجد نتائج',
    subtitle: 'لم نعثر على نتائج لـ"$query"\nجرّب كلمات بحث مختلفة',
    actionLabel: 'مسح البحث',
    onAction: onClear,
    actionIcon: Icons.clear_all_rounded,
    iconColor: Colors.orange,
  );

  static Widget noFavorites({VoidCallback? onBrowse}) => EmptyStateWidget(
    icon: Icons.favorite_border_rounded,
    title: 'المفضلة فارغة',
    subtitle: 'لم تُضف أي وصفة للمفضلة بعد\nاضغط على أيقونة القلب في أي وصفة لإضافتها',
    actionLabel: 'تصفح الوصفات',
    onAction: onBrowse,
    actionIcon: Icons.explore_rounded,
    iconColor: Colors.red,
  );

  static Widget noComments({VoidCallback? onComment}) => EmptyStateWidget(
    icon: Icons.chat_bubble_outline_rounded,
    title: 'لا توجد تعليقات',
    subtitle: 'كن أول من يعلق على هذه الوصفة!',
    actionLabel: 'أضف تعليقاً',
    onAction: onComment,
    actionIcon: Icons.edit_rounded,
    iconColor: AppTheme.oliveGreen,
    iconSize: 60,
  );

  static Widget noChefRecipes() => EmptyStateWidget(
    icon: Icons.restaurant_rounded,
    title: 'لا توجد وصفات',
    subtitle: 'لم يُنشر أي وصفة من هذا الطاهي بعد',
    iconSize: 60,
  );

  static Widget noChats({VoidCallback? onStartChat}) => EmptyStateWidget(
    icon: Icons.chat_bubble_outline_rounded,
    title: 'لا توجد محادثات',
    subtitle: 'ابدأ محادثة مع طاهيك المفضل',
    actionLabel: 'ابدأ محادثة',
    onAction: onStartChat,
    actionIcon: Icons.message_rounded,
    iconColor: AppTheme.primaryGreen,
  );

  static Widget noNotifications({VoidCallback? onRefresh}) => EmptyStateWidget(
    icon: Icons.notifications_none_rounded,
    title: 'لا توجد إشعارات',
    subtitle: 'ستظهر هنا الإشعارات الجديدة\nعندما يتفاعل أحد مع وصفاتك',
    actionLabel: 'تحديث',
    onAction: onRefresh,
    actionIcon: Icons.refresh_rounded,
  );

  static Widget noCollections({VoidCallback? onCreate}) => EmptyStateWidget(
    icon: Icons.collections_bookmark_outlined,
    title: 'لا توجد مجموعات',
    subtitle: 'أنشئ مجموعتك الخاصة لتنظيم وصفاتك',
    actionLabel: 'إنشاء مجموعة',
    onAction: onCreate,
    actionIcon: Icons.add_rounded,
    iconColor: AppTheme.oliveGreen,
  );

  static Widget noDrafts({VoidCallback? onCreate}) => EmptyStateWidget(
    icon: Icons.drafts_outlined,
    title: 'لا توجد مسودات',
    subtitle: 'ابدأ بإضافة وصفة جديدة واحفظها كمسودة',
    actionLabel: 'إضافة وصفة',
    onAction: onCreate,
    actionIcon: Icons.add_rounded,
  );

  static Widget noFollowedChefs({VoidCallback? onBrowse}) => EmptyStateWidget(
    icon: Icons.person_add_outlined,
    title: 'لا تتابع أي طاهٍ',
    subtitle: 'تابع الطهاة المفضلين لديك لرؤية\nأحدث وصفاتهم في خلاصة المتابعين',
    actionLabel: 'تصفح الطهاة',
    onAction: onBrowse,
    actionIcon: Icons.explore_rounded,
  );

  static Widget error(String message, {VoidCallback? onRetry}) => EmptyStateWidget(
    icon: Icons.error_outline_rounded,
    title: 'حدث خطأ',
    subtitle: message,
    actionLabel: 'إعادة المحاولة',
    onAction: onRetry,
    actionIcon: Icons.refresh_rounded,
    iconColor: Colors.red,
  );
}
