import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'theme.dart';
import '../providers/auth_provider.dart';

import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/home/recipe_detail_screen.dart';
import '../screens/home/search_screen.dart';
import '../screens/home/advanced_search_screen.dart';
import '../screens/home/following_feed_screen.dart';
import '../screens/home/category_screen.dart';
import '../screens/home/all_categories_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/profile/followers_screen.dart';
import '../screens/profile/following_screen.dart';
import '../screens/profile/user_profile_screen.dart';
import '../screens/recipes/add_recipe_screen.dart';
import '../screens/recipes/edit_recipe_screen.dart';
import '../screens/recipes/my_recipes_screen.dart';
import '../screens/recipes/favorite_recipes_screen.dart';
import '../screens/chat/chat_list_screen.dart';
import '../screens/chat/chat_detail_screen.dart';
import '../screens/chat/chat_requests_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/admin/admin_login_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/manage_users_screen.dart';
import '../screens/admin/manage_recipes_screen.dart';
import '../screens/admin/manage_comments_screen.dart';
import '../screens/admin/manage_categories_screen.dart';
import '../screens/admin/manage_trash_screen.dart';
import '../screens/admin/manage_activity_log_screen.dart';
import '../screens/admin/manage_reports_screen.dart';
import '../screens/admin/manage_ratings_screen.dart';
import '../screens/admin/manage_visits_screen.dart';
import '../screens/admin/manage_app_release_screen.dart';
import '../screens/admin/manage_site_settings_screen.dart';
import '../screens/admin/admin_site_pages_screen.dart';
import '../screens/admin/reports_screen.dart';
import '../screens/security/soc_dashboard_screen.dart';
import '../screens/security/soc_login_screen.dart';
import '../screens/chefs/chef_detail_screen.dart';
import '../screens/chefs/chef_application_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/recipes/recipe_collections_screen.dart';
import '../screens/recipes/drafts_screen.dart';
import '../screens/cooking/add_cooking_video_screen.dart';
import '../screens/help/help_center_screen.dart';
import '../screens/privacy/privacy_policy_screen.dart';

import '../screens/onboarding/onboarding_screen.dart';

/// مسارات التطبيق
class AppRoutes {
  AppRoutes._();

  // ─── مسارات المصادقة ───
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  // ─── مسارات الصفحة الرئيسية ───
  static const String home = '/home';
  static const String recipeDetail = '/recipe-detail';
  static const String search = '/search';
  static const String category = '/category';
  static const String allCategories = '/all-categories';

  // ─── مسارات الملف الشخصي ───
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String userProfile = '/user-profile';
  static const String followers = '/followers';
  static const String following = '/following';

  // ─── مسارات الوصفات ───
  static const String addRecipe = '/add-recipe';
  static const String editRecipe = '/edit-recipe';
  static const String myRecipes = '/my-recipes';
  static const String favoriteRecipes = '/favorite-recipes';
  static const String forSaleRecipes = '/for-sale-recipes';

  // ─── مسارات المحادثات ───
  static const String chatList = '/chat-list';
  static const String chatDetail = '/chat-detail';
  static const String chatRequests = '/chat-requests';

  // ─── مسارات الإشعارات ───
  static const String notifications = '/notifications';

  // ─── مسارات الإدارة ───
  static const String adminLogin = '/admin-login';
  static const String adminDashboard = '/admin-dashboard';
  static const String manageUsers = '/manage-users';
  static const String manageRecipes = '/manage-recipes';
  static const String manageComments = '/manage-comments';
  static const String manageCategories = '/manage-categories';
  static const String manageTrash = '/manage-trash';
  static const String manageActivityLog = '/manage-activity-log';
  static const String manageReports = '/manage-reports';
  static const String manageRatings = '/manage-ratings';
  static const String manageVisits = '/manage-visits';
  static const String manageAppRelease = '/manage-app-release';
  static const String manageSiteSettings = '/manage-site-settings';
  static const String adminSitePages = '/admin-site-pages';
  static const String reports = '/reports';
  static const String socDashboard = '/soc-dfir';
  static const String socLogin = '/soc-login';

  // ─── مسارات الطباخين ───
  static const String chefsList = '/chefs-list';
  static const String chefDetail = '/chef-detail';
  static const String chefApplication = '/chef-application';

  // ─── مسارات الإعدادات ───
  static const String settings = '/settings';
  static const String mealPlanner = '/meal-planner';
  static const String cookbooks = '/cookbooks';
  static const String recipeCollections = '/recipe-collections';
  static const String drafts = '/drafts';
  static const String helpCenter = '/help-center';
  static const String privacyPolicy = '/privacy-policy';

  // ─── مسارات الميزات الجديدة ───
  static const String advancedSearch = '/advanced-search';
  static const String followingFeed = '/following-feed';
  static const String cookingVideos = '/cooking-videos';
  static const String addCookingVideo = '/add-cooking-video';

  // ─── خريطة المسارات ───
  static Map<String, WidgetBuilder> get routes => {
        splash: (context) => const SplashScreen(),
        onboarding: (context) => const OnboardingScreen(),
        login: (context) => const LoginScreen(),
        register: (context) => const RegisterScreen(),
        forgotPassword: (context) => const ForgotPasswordScreen(),
        home: (context) => const HomeScreen(),
        recipeDetail: (context) => const RecipeDetailScreen(),
        search: (context) => const SearchScreen(),
        category: (context) => const CategoryScreen(),
        allCategories: (context) => const AllCategoriesScreen(),
        profile: (context) => const ProfileScreen(),
        editProfile: (context) => const EditProfileScreen(),
        userProfile: (context) => const UserProfileScreen(),
        followers: (context) => const FollowersScreen(),
        following: (context) => const FollowingScreen(),
        addRecipe: (context) => const AddRecipeScreen(),
        editRecipe: (context) => const EditRecipeScreen(),
        myRecipes: (context) => const MyRecipesScreen(),
        favoriteRecipes: (context) => const FavoriteRecipesScreen(),
        forSaleRecipes: (context) => const HomeScreen(initialIndex: 5),
        chatList: (context) => const ChatListScreen(),
        chatDetail: (context) => const ChatDetailScreen(),
        chatRequests: (context) => const ChatRequestsScreen(),
        notifications: (context) => const NotificationsScreen(),
        adminLogin: (context) => const AdminLoginScreen(),
        adminDashboard: (context) => const AdminDashboardScreen(),
        '/admin': (context) => const AdminDashboardScreen(),
        manageUsers: (context) => const ManageUsersScreen(),
        manageRecipes: (context) => const ManageRecipesScreen(),
        manageComments: (context) => const ManageCommentsScreen(),
        manageCategories: (context) => const ManageCategoriesScreen(),
        manageTrash: (context) => const ManageTrashScreen(),
        manageActivityLog: (context) => const ManageActivityLogScreen(),
        manageReports: (context) => const ManageReportsScreen(),
        manageRatings: (context) => const ManageRatingsScreen(),
        manageVisits: (context) => const ManageVisitsScreen(),
        manageAppRelease: (context) => const ManageAppReleaseScreen(),
        manageSiteSettings: (context) => const ManageSiteSettingsScreen(),
        adminSitePages: (context) => const AdminSitePagesScreen(),
        reports: (context) => const ReportsScreen(),
        socDashboard: (context) => const SocDashboardScreen(),
        '/soc-dashboard': (context) => const SocDashboardScreen(),
        socLogin: (context) => const SocLoginScreen(),
        chefsList: (context) => const HomeScreen(initialIndex: 1),
        chefDetail: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          final chefId = (args is Map<String, dynamic> && args.containsKey('chefId'))
              ? args['chefId'] as String
              : (args is String ? args : '');
          return ChefDetailScreen(chefId: chefId);
        },
        chefApplication: (context) => const ChefApplicationScreen(),
        settings: (context) => const SettingsScreen(),
        mealPlanner: (context) => const HomeScreen(initialIndex: 3),
        cookbooks: (context) => const HomeScreen(initialIndex: 4),
        recipeCollections: (context) => const RecipeCollectionsScreen(),
        drafts: (context) => const DraftsScreen(),
        helpCenter: (context) => const HelpCenterScreen(),
        privacyPolicy: (context) => const PrivacyPolicyScreen(),
        advancedSearch: (context) => const AdvancedSearchScreen(),
        followingFeed: (context) => const FollowingFeedScreen(),
        cookingVideos: (context) => const HomeScreen(initialIndex: 2),
        addCookingVideo: (context) => const AddCookingVideoScreen(),
      };

  // ─── دوال التنقل ───

  /// رابط عام قابل للنسخ والمشاركة للمسار المحدد (على الويب).
  /// مثال: https://example.com/#/chefs-list
  static String publicUrl(String route) {
    if (!kIsWeb) return route;
    return Uri.base.replace(fragment: route).toString();
  }

  /// فتح صفحة عامة: على الويب في تبويب جديد برابط حقيقي،
  /// وعلى التطبيقات بالتنقل الداخلي المعتاد.
  static Future<void> openPublic(
    BuildContext context,
    String route, {
    Object? arguments,
  }) async {
    if (kIsWeb) {
      final uri = Uri.parse(publicUrl(route));
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
      if (opened) return;
    }
    if (!context.mounted) return;
    Navigator.pushNamed(context, route, arguments: arguments);
  }

  /// الانتقال لصفحة تسجيل الدخول مع مسح الذاكرة
  static void navigateToLogin(BuildContext context) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      login,
      (route) => false,
    );
  }

  /// الانتقال للصفحة الرئيسية مع مسح الذاكرة
  static void navigateToHome(BuildContext context) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      home,
      (route) => false,
    );
  }

  /// الانتقال لصفحة مع استبدال الحالي
  static void navigateTo(BuildContext context, String routeName,
      {Object? arguments}) {
    Navigator.pushNamed(
      context,
      routeName,
      arguments: arguments,
    );
  }

  /// الانتقال لصفحة مع الاستبدال
  static void replaceTo(BuildContext context, String routeName,
      {Object? arguments}) {
    Navigator.pushReplacementNamed(
      context,
      routeName,
      arguments: arguments,
    );
  }

  /// الرجوع للخلف
  static void goBack(BuildContext context) {
    Navigator.pop(context);
  }

  // ─── مساعد استخراج المعاملات ───

  /// استخراج معرف الوصفة من المسار
  static String getRecipeId(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic> && args.containsKey('recipeId')) {
      return args['recipeId'] as String;
    }
    if (args is String) return args;
    return '';
  }

  /// استخراج معرف المستخدم من المسار
  static String getUserId(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic> && args.containsKey('userId')) {
      return args['userId'] as String;
    }
    if (args is String) return args;
    return '';
  }

  /// استخراج معرف المحادثة من المسار
  static String getChatId(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic> && args.containsKey('chatId')) {
      return args['chatId'] as String;
    }
    if (args is String) return args;
    return '';
  }

  /// استخراج معرف التصنيف من المسار
  static String getCategoryId(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic> && args.containsKey('categoryId')) {
      return args['categoryId'] as String;
    }
    if (args is String) return args;
    return '';
  }

  // ─── أدوات تحسين التجربة ───

  /// تأكيد تسجيل الخروج
  static Future<bool> confirmLogout(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('تسجيل الخروج'),
        content: const Text('هل أنت متأكد من تسجيل الخروج؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'تسجيل الخروج',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// إظهار رسالة نجاح
  static void showSuccess(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.primaryGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// إظهار رسالة خطأ
  static void showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// تنفيذ تسجيل الخروج (بدون تأكيد)
  static Future<void> performLogout(BuildContext context) async {
    await context.read<AuthProvider>().logout();
    if (context.mounted) {
      navigateToLogin(context);
    }
  }

  /// تنفيذ تسجيل الخروج مع تأكيد
  static Future<void> logoutWithConfirm(BuildContext context) async {
    final confirmed = await confirmLogout(context);
    if (confirmed && context.mounted) {
      await performLogout(context);
    }
  }
}
