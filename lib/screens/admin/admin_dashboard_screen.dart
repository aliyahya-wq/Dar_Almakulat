import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/admin_navigation.dart';
import '../../config/app_brand.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/activity_log.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cooking_video_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../services/app_release_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';
import '../../widgets/brand_logo.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Map<String, dynamic> _stats = {};
  List<ActivityLogModel> _recentLogs = [];
  int _totalComments = 0;
  int _totalAppDownloads = 0;
  bool _isLoading = true;

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final adminProvider = context.read<AdminProvider>();
      if (!context.read<AuthProvider>().isAdmin) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }
      await adminProvider.loadDashboard();
      if (!mounted) return;
      setState(() {
        _stats = adminProvider.stats;
        _totalAppDownloads = (_stats['totalDownloads'] as num?)?.toInt() ?? 0;
      });

      final logs = await adminProvider.getActivityLogs();
      final comments = await adminProvider.getAllComments();
      final analytics = await AppReleaseService.getDownloadAnalytics();
      if (!mounted) return;
      setState(() {
        _recentLogs = logs.take(6).toList();
        _totalComments = comments.length;
        if (_totalAppDownloads == 0) {
          _totalAppDownloads =
              (analytics['totalDownloads'] as num?)?.toInt() ?? 0;
        }
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('خطأ في تحميل بيانات لوحة التحكم: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AuthProvider>().currentUser;

    return AdminShell(
      title: 'لوحة التحكم',
      subtitle: 'تحكم كامل ودقيق في جميع صفحات ومحتويات المنصة',
      titleIcon: Icons.dashboard_rounded,
      currentRoute: AppRoutes.adminDashboard,
      breadcrumb: 'لوحة التحكم',
      onRefresh: _loadData,
      showFloatingRefresh: true,
      actions: [
        AdminStatusPill(
          label: 'مدير النظام',
          status: AdminStatus.success,
          icon: Icons.verified_rounded,
        ),
      ],
      child: _isLoading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(60),
                child: CircularProgressIndicator(color: AppTheme.primaryOrange),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _WelcomeCard(adminName: admin?.name ?? 'المدير العام'),
                const SizedBox(height: 18),
                _StatsGrid(
                  stats: _stats,
                  totalComments: _totalComments,
                  totalDownloads: _totalAppDownloads,
                ),
                const SizedBox(height: 24),
                _QuickActions(),
                const SizedBox(height: 24),
                _RecentActivity(logs: _recentLogs),
              ],
            ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  final String adminName;

  const _WelcomeCard({required this.adminName});

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return Container(
      padding: EdgeInsets.all(Responsive.padding(context, mobile: 18)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  const Color(0xFF1B1B1F),
                  AppTheme.primaryOrangeDark.withValues(alpha: 0.5),
                  const Color(0xFF121214),
                ]
              : [
                  const Color(0xFF1C1310),
                  const Color(0xFF4A2A16),
                  const Color(0xFF1C1310),
                ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const BrandLogo(size: 52, showGoldBorder: true, showGlow: true),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مرحباً، $adminName',
                  style: AppTheme.cairo(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${AppBrand.name} • تحكم شامل في كل صفحات المنصة وإعداداتها',
                  style: AppTheme.cairo(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final Map<String, dynamic> stats;
  final int totalComments;
  final int totalDownloads;

  const _StatsGrid({
    required this.stats,
    required this.totalComments,
    required this.totalDownloads,
  });

  @override
  Widget build(BuildContext context) {
    final recipeProvider = context.watch<RecipeProvider>();
    final videoProvider = context.watch<CookingVideoProvider>();

    return GridView.count(
      crossAxisCount: Responsive.gridCrossAxisCount(
        context,
        mobile: 2,
        tablet: 3,
        desktop: 3,
      ),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: Responsive.gridChildAspectRatio(
        context,
        mobile: 1.45,
        tablet: 1.6,
        desktop: 1.75,
      ),
      children: [
        AdminStatCard(
          title: 'إجمالي المستخدمين',
          value: '${stats['totalUsers'] ?? 0}',
          icon: Icons.people_alt_rounded,
          color: AdminNavigation.orange,
          onTap: () => AppRoutes.navigateTo(context, AppRoutes.manageUsers),
        ),
        AdminStatCard(
          title: 'الوصفات المعتمدة',
          value: '${recipeProvider.recipes.length}',
          icon: Icons.restaurant_menu_rounded,
          color: AdminNavigation.green,
          onTap: () => AppRoutes.navigateTo(context, AppRoutes.manageRecipes),
        ),
        AdminStatCard(
          title: 'فيديوهات الطبخ',
          value: '${videoProvider.approvedVideos.length}',
          icon: Icons.play_circle_fill_rounded,
          color: AdminNavigation.rose,
        ),
        AdminStatCard(
          title: 'تحميلات التطبيق',
          value: '$totalDownloads',
          icon: Icons.install_mobile_rounded,
          color: AdminNavigation.blue,
          onTap: () =>
              AppRoutes.navigateTo(context, AppRoutes.manageAppRelease),
        ),
        AdminStatCard(
          title: 'التعليقات والمراجعات',
          value: '$totalComments',
          icon: Icons.chat_bubble_outline_rounded,
          color: AdminNavigation.purple,
          onTap: () => AppRoutes.navigateTo(context, AppRoutes.manageComments),
        ),
        AdminStatCard(
          title: 'إجمالي الزيارات',
          value: '${stats['totalVisits'] ?? 0}',
          icon: Icons.visibility_outlined,
          color: AdminNavigation.amber,
          onTap: () => AppRoutes.navigateTo(context, AppRoutes.manageVisits),
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final items = AdminNavigation.items;
    return AdminSectionCard(
      title: 'أقسام الإدارة والتحكم في صفحات المنصة',
      icon: Icons.dashboard_customize_rounded,
      actions: [
        TextButton(
          onPressed: () =>
              AppRoutes.navigateTo(context, AppRoutes.adminSitePages),
          child: Text(
            'دليل كل الصفحات',
            style: AppTheme.cairo(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.primaryOrange,
            ),
          ),
        ),
      ],
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: Responsive.gridCrossAxisCount(
            context,
            mobile: 3,
            tablet: 4,
            desktop: 5,
          ),
          childAspectRatio: Responsive.gridChildAspectRatio(
            context,
            mobile: 0.92,
            tablet: 1.05,
            desktop: 1.15,
          ),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => AdminNavigation.open(context, item),
              child: Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceRaised(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderColor(context)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: item.color.withValues(alpha: 0.13),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(item.icon, color: item.color, size: 21),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      item.title,
                      style: AppTheme.cairo(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary(context),
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RecentActivity extends StatelessWidget {
  final List<ActivityLogModel> logs;

  const _RecentActivity({required this.logs});

  @override
  Widget build(BuildContext context) {
    return AdminSectionCard(
      title: 'آخر نشاطات وأحداث المنصة',
      icon: Icons.history_rounded,
      actions: [
        TextButton(
          onPressed: () =>
              AppRoutes.navigateTo(context, AppRoutes.manageActivityLog),
          child: Text(
            'عرض الكل',
            style: AppTheme.cairo(
              color: AppTheme.primaryOrange,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
            ),
          ),
        ),
      ],
      child: logs.isEmpty
          ? const AdminEmptyState(
              icon: Icons.history_toggle_off_rounded,
              title: 'لا توجد نشاطات مسجلة حالياً',
            )
          : Column(
              children: logs.map(_buildLogCard).toList(),
            ),
    );
  }

  Widget _buildLogCard(ActivityLogModel log) {
    return Builder(
      builder: (context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.surfaceRaised(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor(context)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor:
                  AppTheme.primaryOrange.withValues(alpha: 0.12),
              child: Icon(_getLogIcon(log.action),
                  color: AppTheme.primaryOrange, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    log.details ?? log.action,
                    style: AppTheme.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    _formatDate(log.createdAt),
                    style: AppTheme.cairo(
                      fontSize: 10.5,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.year}/${dt.month}/${dt.day} - ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  IconData _getLogIcon(String action) {
    switch (action) {
      case 'add_recipe':
        return Icons.add_circle_outline;
      case 'edit_recipe':
        return Icons.edit_outlined;
      case 'delete_recipe':
        return Icons.delete_outline;
      case 'like_recipe':
        return Icons.favorite_outline;
      case 'comment':
        return Icons.comment_outlined;
      case 'report':
        return Icons.flag_outlined;
      default:
        return Icons.info_outline;
    }
  }
}
