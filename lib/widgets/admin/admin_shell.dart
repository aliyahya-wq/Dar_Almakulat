import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../admin/admin_widgets.dart';
import '../brand_logo.dart';
import '../../config/admin_navigation.dart';
import '../../config/app_brand.dart';
import '../../config/role_access.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';

/// ════════════════════════════════════════════════════════════════════════════
/// الهيكل الموحّد لجميع صفحات لوحة الإدارة
/// - شريط جانبي ثابت على سطح المكتب، ودرج على الهاتف والتابلت
/// - شريط علوي يعرض العنوان والمسار وأدوات المظهر والتحديث والموقع
/// - حماية دور صارمة: المدير الإداري فقط (يُمنع المدير الأمني SOC)
/// - تكامل كامل مع الأوضاع النهاري والليلي والتلقائي
/// ════════════════════════════════════════════════════════════════════════════
class AdminShell extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? titleIcon;
  final Widget child;
  final String? currentRoute;
  final String? breadcrumb;
  final List<Widget>? actions;
  final Future<void> Function()? onRefresh;
  final bool showFloatingRefresh;
  final double? maxContentWidth;
  final bool centerContent;
  final EdgeInsetsGeometry? padding;

  const AdminShell({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.titleIcon,
    this.currentRoute,
    this.breadcrumb,
    this.actions,
    this.onRefresh,
    this.showFloatingRefresh = false,
    this.maxContentWidth,
    this.centerContent = true,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final isSecurityAdmin = isSecurityAccount(user);

    if (!canAccessAdminDashboard(user)) {
      return _UnauthorizedView(isSecurityAdmin: isSecurityAdmin);
    }

    final isDesktop = Responsive.isDesktop(context);
    final content = _AdminContent(
      title: title,
      subtitle: subtitle,
      titleIcon: titleIcon,
      currentRoute: currentRoute,
      breadcrumb: breadcrumb,
      actions: actions,
      onRefresh: onRefresh,
      showFloatingRefresh: showFloatingRefresh,
      maxContentWidth: maxContentWidth,
      centerContent: centerContent,
      padding: padding,
      showDrawerButton: !isDesktop,
      child: child,
    );

    if (!isDesktop) return content;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 248,
          child: _AdminSidebar(currentRoute: currentRoute),
        ),
        Expanded(child: content),
      ],
    );
  }
}

class _AdminContent extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? titleIcon;
  final Widget child;
  final String? currentRoute;
  final String? breadcrumb;
  final List<Widget>? actions;
  final Future<void> Function()? onRefresh;
  final bool showFloatingRefresh;
  final double? maxContentWidth;
  final bool centerContent;
  final EdgeInsetsGeometry? padding;
  final bool showDrawerButton;

  const _AdminContent({
    required this.title,
    required this.subtitle,
    required this.titleIcon,
    required this.child,
    required this.showDrawerButton,
    this.currentRoute,
    this.breadcrumb,
    this.actions,
    this.onRefresh,
    this.showFloatingRefresh = false,
    this.maxContentWidth,
    this.centerContent = true,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final scaffoldBg = AppTheme.scaffoldBackground(context);
    Widget body = SingleChildScrollView(
      padding: padding ??
          EdgeInsets.all(Responsive.padding(context, mobile: 14, desktop: 22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: title,
            subtitle: subtitle,
            icon: titleIcon,
            breadcrumb: breadcrumb,
            actions: actions,
          ),
          const SizedBox(height: 18),
          child,
          const SizedBox(height: 32),
        ],
      ),
    );

    if (maxContentWidth != null && centerContent) {
      body = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth!),
          child: body,
        ),
      );
    }

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        automaticallyImplyLeading: showDrawerButton,
        backgroundColor: AppTheme.cardColor(context),
        foregroundColor: AppTheme.textPrimary(context),
        // صريح لأن الأيقونات الافتراضية في الثيم الفاتح بيضاء،
        // مما يجعلها غير مرئية على خلفية الشريط الفاتحة.
        iconTheme: IconThemeData(color: AppTheme.textPrimary(context)),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.borderColor(context)),
        ),
        title: Row(
          children: [
            const BrandLogo(size: 32, showGlow: false),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppBrand.name,
                style: AppTheme.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary(context),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const AdminThemeSelector(),
          ],
        ),
        actions: [
          if (onRefresh != null)
            IconButton(
              tooltip: 'تحديث البيانات',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: onRefresh,
            ),
          IconButton(
            tooltip: 'العودة لموقع المستخدمين',
            icon: const Icon(Icons.storefront_outlined),
            onPressed: () =>
                AppRoutes.replaceTo(context, AppRoutes.home),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => AppRoutes.logoutWithConfirm(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: showDrawerButton
          ? Drawer(
              backgroundColor: AppTheme.cardColor(context),
              child: _AdminDrawer(currentRoute: currentRoute),
            )
          : null,
      floatingActionButton: showFloatingRefresh && onRefresh != null
          ? FloatingActionButton.small(
              onPressed: onRefresh,
              tooltip: 'تحديث',
              child: const Icon(Icons.refresh_rounded),
            )
          : null,
      body: body,
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  final String? currentRoute;

  const _AdminSidebar({this.currentRoute});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().currentUser;
    final surface = AppTheme.cardColor(context);

    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border(
          left: BorderSide(color: AppTheme.borderColor(context)),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 18,
              bottom: 18,
              left: 14,
              right: 14,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: AppTheme.isDark(context)
                    ? [
                        const Color(0xFF1B1B1F),
                        AppTheme.primaryOrangeDark.withValues(alpha: 0.45),
                      ]
                    : [
                        const Color(0xFF1C1310),
                        const Color(0xFF4A2A16),
                      ],
              ),
            ),
            child: Row(
              children: [
                const BrandLogo(size: 42, showGoldBorder: true),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppBrand.name,
                        style: AppTheme.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'لوحة التحكم الإدارية',
                        style: AppTheme.cairo(
                          fontSize: 10.5,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
              children: [
                _sidebarLabel('القائمة الرئيسية', context),
                ...AdminNavigation.items.map(
                  (item) => _SidebarTile(
                    item: item,
                    selected: currentRoute != null &&
                        item.route == currentRoute,
                  ),
                ),
                const SizedBox(height: 8),
                _sidebarLabel('صفحات الموقع', context),
                _SidebarTile(
                  item: const AdminNavItem(
                    id: 'site-pages-desktop',
                    title: 'دليل صفحات الموقع',
                    subtitle: 'كل صفحات المستخدم',
                    icon: Icons.language_rounded,
                    color: AdminNavigation.blue,
                    group: 'صفحات الموقع',
                    route: AppRoutes.adminSitePages,
                  ),
                  selected: currentRoute == AppRoutes.adminSitePages,
                ),
                const Divider(height: 20),
                _SidebarTile(
                  item: const AdminNavItem(
                    id: 'soc',
                    title: 'مركز التحقيق الأمني',
                    subtitle: 'نظام منفصل تماماً',
                    icon: Icons.security_rounded,
                    color: Color(0xFF00D4FF),
                    group: 'أمن',
                    route: AppRoutes.socDashboard,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: AppTheme.borderColor(context)),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor:
                      AppTheme.primaryOrange.withValues(alpha: 0.15),
                  child: Icon(Icons.admin_panel_settings_rounded,
                      size: 18, color: AppTheme.primaryOrange),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'مدير النظام',
                        style: AppTheme.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'مدير إداري',
                        style: AppTheme.cairo(
                          fontSize: 10,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarLabel(String label, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      child: Text(
        label,
        style: AppTheme.cairo(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppTheme.textSecondary(context),
        ),
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  final AdminNavItem item;
  final bool selected;

  const _SidebarTile({required this.item, this.selected = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => AdminNavigation.open(context, item),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: selected
                  ? AppTheme.primaryOrange.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: selected
                  ? Border.all(
                      color: AppTheme.primaryOrange.withValues(alpha: 0.3))
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: 19,
                  color: selected
                      ? AppTheme.primaryOrange
                      : AppTheme.textSecondary(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.title,
                    style: AppTheme.cairo(
                      fontSize: 12.5,
                      fontWeight:
                          selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected
                          ? AppTheme.primaryOrange
                          : AppTheme.textPrimary(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (selected)
                  const Icon(Icons.chevron_left,
                      size: 15, color: AppTheme.primaryOrange),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminDrawer extends StatelessWidget {
  final String? currentRoute;

  const _AdminDrawer({this.currentRoute});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().currentUser;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
              18,
              MediaQuery.of(context).padding.top + 18,
              18,
              18,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: AppTheme.isDark(context)
                    ? [
                        const Color(0xFF1B1B1F),
                        AppTheme.primaryOrangeDark.withValues(alpha: 0.45),
                      ]
                    : [
                        const Color(0xFF1C1310),
                        const Color(0xFF4A2A16),
                      ],
              ),
            ),
            child: Row(
              children: [
                const BrandLogo(size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppBrand.name,
                        style: AppTheme.cairo(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        user?.name ?? 'مدير النظام',
                        style: AppTheme.cairo(
                          fontSize: 11.5,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ...AdminNavigation.items.map(
            (item) => _DrawerTile(
              item: item,
              selected: currentRoute != null && item.route == currentRoute,
              onTap: () {
                Navigator.pop(context);
                AdminNavigation.open(context, item);
              },
            ),
          ),
          const Divider(height: 1),
          _DrawerTile(
            item: const AdminNavItem(
              id: 'site-pages-drawer',
              title: 'دليل صفحات الموقع',
              subtitle: 'كل صفحات المستخدم',
              icon: Icons.language_rounded,
              color: AdminNavigation.blue,
              group: 'صفحات الموقع',
              route: AppRoutes.adminSitePages,
            ),
            selected: currentRoute == AppRoutes.adminSitePages,
            onTap: () {
              Navigator.pop(context);
              AppRoutes.navigateTo(context, AppRoutes.adminSitePages);
            },
          ),
          _DrawerTile(
            item: const AdminNavItem(
              id: 'soc-drawer',
              title: 'مركز التحقيق الأمني (SOC)',
              subtitle: 'نظام منفصل',
              icon: Icons.security_rounded,
              color: Color(0xFF00D4FF),
              group: 'أمن',
              route: AppRoutes.socDashboard,
            ),
            onTap: () {
              Navigator.pop(context);
              AppRoutes.replaceTo(context, AppRoutes.socDashboard);
            },
          ),
          const Divider(height: 1),
          _DrawerTile(
            item: const AdminNavItem(
              id: 'home-drawer',
              title: 'العودة لموقع المستخدمين',
              subtitle: '',
              icon: Icons.storefront_outlined,
              color: AdminNavigation.orange,
              group: 'عام',
              route: AppRoutes.home,
            ),
            onTap: () {
              Navigator.pop(context);
              AppRoutes.replaceTo(context, AppRoutes.home);
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  final AdminNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerTile({
    required this.item,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        item.icon,
        size: 21,
        color: selected ? AppTheme.primaryOrange : AppTheme.textSecondary(context),
      ),
      title: Text(
        item.title,
        style: AppTheme.cairo(
          fontSize: 13,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? AppTheme.primaryOrange : AppTheme.textPrimary(context),
        ),
      ),
      selected: selected,
      selectedTileColor: AppTheme.primaryOrange.withValues(alpha: 0.1),
      onTap: onTap,
    );
  }
}

class _UnauthorizedView extends StatelessWidget {
  final bool isSecurityAdmin;

  const _UnauthorizedView({required this.isSecurityAdmin});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground(context),
      appBar: AppBar(
        title: Text(
          isSecurityAdmin ? 'الوصول محجوب للمدير الأمني' : 'غير مصرح',
          style: AppTheme.cairo(color: Colors.white),
        ),
        backgroundColor: AppTheme.primaryOrange,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSecurityAdmin
                    ? Icons.shield_rounded
                    : Icons.lock_person_outlined,
                size: 72,
                color: isSecurityAdmin
                    ? const Color(0xFF00E5FF)
                    : AppTheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                isSecurityAdmin
                    ? 'هذا الحساب مخصص للمدير الأمني (Security Admin)'
                    : 'غير مصرح لك بالدخول إلى لوحة الإدارة',
                style: AppTheme.cairo(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary(context),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                isSecurityAdmin
                    ? 'لوحة الإدارة منفصلة تماماً عن مركز التحقيق الأمني. يرجى التوجه لمركز التحقيق الخاص بصلاحياتك.'
                    : 'لوحة التحكم مخصصة لمدراء النظام الإداريين فقط.',
                style: AppTheme.cairo(
                  fontSize: 13,
                  color: AppTheme.textSecondary(context),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              if (isSecurityAdmin)
                ElevatedButton.icon(
                  onPressed: () =>
                      AppRoutes.replaceTo(context, AppRoutes.socDashboard),
                  icon: const Icon(Icons.shield_outlined),
                  label: Text('الانتقال لمركز التحقيق الأمني',
                      style: AppTheme.cairo(fontWeight: FontWeight.bold)),
                ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () => AppRoutes.replaceTo(context, AppRoutes.home),
                icon: const Icon(Icons.home),
                label: Text('العودة للتطبيق الرئيسي',
                    style: AppTheme.cairo(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
