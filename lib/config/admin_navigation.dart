import 'package:flutter/material.dart';

import 'routes.dart';
import '../screens/cookbooks/cookbooks_screen.dart';
import '../screens/cooking/cooking_videos_screen.dart';

/// عنصر تنقل في لوحة الإدارة.
/// يمكن أن يفتح مساراً مسجّلاً [route] أو شاشة مباشرة [builder].
class AdminNavItem {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String group;
  final String? route;
  final WidgetBuilder? builder;
  final bool isPublicPage;

  const AdminNavItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.group,
    this.route,
    this.builder,
    this.isPublicPage = false,
  });

  bool get hasTarget => route != null || builder != null;
}

/// دليل موحّد لكل أقسام لوحة الإدارة وصفحات الموقع العامة.
/// يُستخدم في الشريط الجانبي والدرج ودليل الصفحات داخل اللوحة.
class AdminNavigation {
  AdminNavigation._();

  static const Color orange = AppRoutesAdminColors.orange;
  static const Color green = AppRoutesAdminColors.green;
  static const Color blue = AppRoutesAdminColors.blue;
  static const Color purple = AppRoutesAdminColors.purple;
  static const Color rose = AppRoutesAdminColors.rose;
  static const Color amber = AppRoutesAdminColors.amber;
  static const Color teal = AppRoutesAdminColors.teal;
  static const Color slate = AppRoutesAdminColors.slate;

  /// مجموعة: نظرة عامة
  static const overview = <AdminNavItem>[
    AdminNavItem(
      id: 'dashboard',
      title: 'لوحة التحكم',
      subtitle: 'نظرة شاملة على المنصة',
      icon: Icons.dashboard_rounded,
      color: orange,
      group: 'نظرة عامة',
      route: AppRoutes.adminDashboard,
    ),
    AdminNavItem(
      id: 'site-pages',
      title: 'دليل صفحات الموقع',
      subtitle: 'كل صفحات المستخدم وإدارة المحتوى',
      icon: Icons.language_rounded,
      color: blue,
      group: 'نظرة عامة',
      route: AppRoutes.adminSitePages,
    ),
  ];

  /// مجموعة: إدارة المحتوى
  static const content = <AdminNavItem>[
    AdminNavItem(
      id: 'users',
      title: 'المستخدمون والصلاحيات',
      subtitle: 'حسابات المستخدمين والأدوار',
      icon: Icons.people_alt_outlined,
      color: orange,
      group: 'إدارة المحتوى',
      route: AppRoutes.manageUsers,
    ),
    AdminNavItem(
      id: 'recipes',
      title: 'الوصفات والاعتماد',
      subtitle: 'مراجعة ونشر الوصفات',
      icon: Icons.restaurant_menu_rounded,
      color: green,
      group: 'إدارة المحتوى',
      route: AppRoutes.manageRecipes,
    ),
    AdminNavItem(
      id: 'cookbooks',
      title: 'كتب الطبخ',
      subtitle: 'مكتبة كتب الطبخ',
      icon: Icons.menu_book_rounded,
      color: amber,
      group: 'إدارة المحتوى',
      builder: _cookbooks,
    ),
    AdminNavItem(
      id: 'videos',
      title: 'فيديوهات الطبخ',
      subtitle: 'المرئيات المعتمدة',
      icon: Icons.play_circle_outline_rounded,
      color: rose,
      group: 'إدارة المحتوى',
      builder: _videos,
    ),
    AdminNavItem(
      id: 'categories',
      title: 'التصنيفات والوجبات',
      subtitle: 'تنظيم الأقسام والتصنيفات',
      icon: Icons.category_outlined,
      color: purple,
      group: 'إدارة المحتوى',
      route: AppRoutes.manageCategories,
    ),
    AdminNavItem(
      id: 'comments',
      title: 'التعليقات والردود',
      subtitle: 'الإشراف على التعليقات',
      icon: Icons.chat_bubble_outline_rounded,
      color: blue,
      group: 'إدارة المحتوى',
      route: AppRoutes.manageComments,
    ),
  ];

  /// مجموعة: المجتمع والجودة
  static const moderation = <AdminNavItem>[
    AdminNavItem(
      id: 'reports',
      title: 'البلاغات والشكاوى',
      subtitle: 'معالجة بلاغات المستخدمين',
      icon: Icons.flag_outlined,
      color: orange,
      group: 'المجتمع والجودة',
      route: AppRoutes.manageReports,
    ),
    AdminNavItem(
      id: 'ratings',
      title: 'التقييمات والمراجعات',
      subtitle: 'جودة التقييمات وحذف المسيء',
      icon: Icons.star_rate_rounded,
      color: amber,
      group: 'المجتمع والجودة',
      route: AppRoutes.manageRatings,
    ),
    AdminNavItem(
      id: 'trash',
      title: 'سلة المهملات',
      subtitle: 'الاستعادة والحذف النهائي',
      icon: Icons.delete_outline_rounded,
      color: rose,
      group: 'المجتمع والجودة',
      route: AppRoutes.manageTrash,
    ),
    AdminNavItem(
      id: 'activity',
      title: 'سجل النشاطات',
      subtitle: 'تدقيق الأحداث والتغييرات',
      icon: Icons.history_rounded,
      color: slate,
      group: 'المجتمع والجودة',
      route: AppRoutes.manageActivityLog,
    ),
    AdminNavItem(
      id: 'visits',
      title: 'إحصائيات الزيارات',
      subtitle: 'تحليلات الحركة اليومية',
      icon: Icons.analytics_outlined,
      color: blue,
      group: 'المجتمع والجودة',
      route: AppRoutes.manageVisits,
    ),
  ];

  /// مجموعة: إعدادات المنصة
  static const system = <AdminNavItem>[
    AdminNavItem(
      id: 'release',
      title: 'ملف التطبيق والتحميلات',
      subtitle: 'إصدار APK ومتابعة التحميلات',
      icon: Icons.install_mobile_rounded,
      color: teal,
      group: 'إعدادات المنصة',
      route: AppRoutes.manageAppRelease,
    ),
    AdminNavItem(
      id: 'site-settings',
      title: 'بيانات التواصل ووسائل التواصل',
      subtitle: 'إعدادات الموقع والتواصل',
      icon: Icons.share_rounded,
      color: rose,
      group: 'إعدادات المنصة',
      route: AppRoutes.manageSiteSettings,
    ),
  ];

  /// كل عناصر الإدارة.
  static const List<AdminNavItem> items = [
    ...overview,
    ...content,
    ...moderation,
    ...system,
  ];

  /// صفحات المستخدم التي يمكن للمدير معاينتها مباشرة.
  static const List<AdminNavItem> publicPages = <AdminNavItem>[
    AdminNavItem(id: 'p-home', title: 'الرئيسية', subtitle: '/home', icon: Icons.home_rounded, color: orange, group: 'صفحات المستخدم', route: AppRoutes.home, isPublicPage: true),
    AdminNavItem(id: 'p-search', title: 'البحث', subtitle: '/search', icon: Icons.search_rounded, color: blue, group: 'صفحات المستخدم', route: AppRoutes.search, isPublicPage: true),
    AdminNavItem(id: 'p-advanced-search', title: 'البحث المتقدم', subtitle: '/advanced-search', icon: Icons.manage_search_rounded, color: blue, group: 'صفحات المستخدم', route: AppRoutes.advancedSearch, isPublicPage: true),
    AdminNavItem(id: 'p-categories', title: 'كل التصنيفات', subtitle: '/all-categories', icon: Icons.category_outlined, color: purple, group: 'صفحات المستخدم', route: AppRoutes.allCategories, isPublicPage: true),
    AdminNavItem(id: 'p-chefs', title: 'دليل الطباخين', subtitle: '/chefs-list', icon: Icons.person_search_rounded, color: green, group: 'صفحات المستخدم', route: AppRoutes.chefsList, isPublicPage: true),
    AdminNavItem(id: 'p-recipes', title: 'وصفاتي', subtitle: '/my-recipes', icon: Icons.restaurant_menu_rounded, color: green, group: 'صفحات المستخدم', route: AppRoutes.myRecipes, isPublicPage: true),
    AdminNavItem(id: 'p-favorites', title: 'المفضلة', subtitle: '/favorite-recipes', icon: Icons.favorite_outline_rounded, color: rose, group: 'صفحات المستخدم', route: AppRoutes.favoriteRecipes, isPublicPage: true),
    AdminNavItem(id: 'p-cookbooks', title: 'كتب الطبخ', subtitle: '/cookbooks', icon: Icons.menu_book_rounded, color: amber, group: 'صفحات المستخدم', route: AppRoutes.cookbooks, isPublicPage: true),
    AdminNavItem(id: 'p-collections', title: 'مجموعات الوصفات', subtitle: '/recipe-collections', icon: Icons.collections_bookmark_outlined, color: amber, group: 'صفحات المستخدم', route: AppRoutes.recipeCollections, isPublicPage: true),
    AdminNavItem(id: 'p-videos', title: 'فيديوهات الطبخ', subtitle: '/cooking-videos', icon: Icons.play_circle_outline_rounded, color: rose, group: 'صفحات المستخدم', route: AppRoutes.cookingVideos, isPublicPage: true),
    AdminNavItem(id: 'p-meal-planner', title: 'مخطط الوجبات', subtitle: '/meal-planner', icon: Icons.calendar_month_outlined, color: teal, group: 'صفحات المستخدم', route: AppRoutes.mealPlanner, isPublicPage: true),
    AdminNavItem(id: 'p-chat', title: 'المحادثات', subtitle: '/chat-list', icon: Icons.chat_rounded, color: blue, group: 'صفحات المستخدم', route: AppRoutes.chatList, isPublicPage: true),
    AdminNavItem(id: 'p-notifications', title: 'الإشعارات', subtitle: '/notifications', icon: Icons.notifications_none_rounded, color: orange, group: 'صفحات المستخدم', route: AppRoutes.notifications, isPublicPage: true),
    AdminNavItem(id: 'p-profile', title: 'الملف الشخصي', subtitle: '/profile', icon: Icons.person_outline_rounded, color: purple, group: 'صفحات المستخدم', route: AppRoutes.profile, isPublicPage: true),
    AdminNavItem(id: 'p-settings', title: 'الإعدادات والمظهر', subtitle: '/settings', icon: Icons.settings_outlined, color: slate, group: 'صفحات المستخدم', route: AppRoutes.settings, isPublicPage: true),
    AdminNavItem(id: 'p-drafts', title: 'المسودات', subtitle: '/drafts', icon: Icons.drafts_outlined, color: slate, group: 'صفحات المستخدم', route: AppRoutes.drafts, isPublicPage: true),
    AdminNavItem(id: 'p-chef-apply', title: 'طلب أن تصبح طباخاً', subtitle: '/chef-application', icon: Icons.restaurant_rounded, color: green, group: 'صفحات المستخدم', route: AppRoutes.chefApplication, isPublicPage: true),
    AdminNavItem(id: 'p-help', title: 'مركز المساعدة', subtitle: '/help-center', icon: Icons.help_outline_rounded, color: blue, group: 'صفحات المستخدم', route: AppRoutes.helpCenter, isPublicPage: true),
    AdminNavItem(id: 'p-privacy', title: 'سياسة الخصوصية', subtitle: '/privacy-policy', icon: Icons.privacy_tip_outlined, color: slate, group: 'صفحات المستخدم', route: AppRoutes.privacyPolicy, isPublicPage: true),
  ];

  static Widget _cookbooks(BuildContext _) =>
      const CookbooksScreen(isEmbedded: false);
  static Widget _videos(BuildContext _) =>
      const CookingVideosScreen(isEmbedded: false);

  /// تنفيذ التنقل إلى عنصر معين.
  static void open(BuildContext context, AdminNavItem item) {
    if (item.isPublicPage && item.route != null) {
      AppRoutes.openPublic(context, item.route!);
      return;
    }
    if (item.route != null) {
      Navigator.of(context).pushNamed(item.route!);
      return;
    }
    if (item.builder != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: item.builder!),
      );
    }
  }

  /// إيجاد عنصر بالمسار الحالي.
  static AdminNavItem? findByRoute(String route) {
    for (final item in items) {
      if (item.route == route) return item;
    }
    return null;
  }
}

/// ألوان ثابتة خفيفة تُستخدم كمعرفات بصرية للأقسام فقط،
/// بينما تُكيّف الخلفيات والنصوص حسب الثيم الحالي.
class AppRoutesAdminColors {
  static const Color orange = Color(0xFFE8590C);
  static const Color green = Color(0xFF16A34A);
  static const Color blue = Color(0xFF2563EB);
  static const Color purple = Color(0xFF8B5CF6);
  static const Color rose = Color(0xFFE11D48);
  static const Color amber = Color(0xFFD97706);
  static const Color teal = Color(0xFF0D9488);
  static const Color slate = Color(0xFF4B5563);
}
