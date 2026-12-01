import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_brand.dart';
import '../../config/role_access.dart';
import '../../config/routes.dart';
import '../../config/soc_navigation.dart';
import '../../config/theme.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../brand_logo.dart';
import 'soc_widgets.dart';

/// ════════════════════════════════════════════════════════════════════════════
/// الهيكل الموحّد لمركز العمليات والتحقيق الأمني (SOC Shell)
/// - شريط جانبي على سطح المكتب، ودرج على الهاتف والتابلت
/// - شريط علوي بنفس لغة تصميم لوحة الإدارة وصفحات المستخدم
/// - منتقي مظهر مشترك (نهاري / ليلي / تلقائي) عبر ThemeProvider
/// - حماية دور صارمة: المدير الأمني والمحققون والمدير العام فقط
/// ════════════════════════════════════════════════════════════════════════════
class SocShell extends StatelessWidget {
  final Widget child;
  final int currentIndex;
  final ValueChanged<int> onNavigate;
  final String threatLevel;
  final Color threatColor;
  final Map<int, int> badges;
  final VoidCallback? onRefresh;
  final VoidCallback? onBlockIp;
  final VoidCallback? onDrill;
  final String? breadcrumb;
  final bool showFloatingRefresh;

  const SocShell({
    super.key,
    required this.child,
    required this.currentIndex,
    required this.onNavigate,
    required this.threatLevel,
    required this.threatColor,
    this.badges = const {},
    this.onRefresh,
    this.onBlockIp,
    this.onDrill,
    this.breadcrumb,
    this.showFloatingRefresh = false,
  });

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (!canAccessSoc(user)) {
      return SocUnauthorizedView(isSecurityAccount: isSecurityAccount(user));
    }

    final section = SocNavigation
        .sections[currentIndex.clamp(0, SocNavigation.sections.length - 1)];
    final isDesktop = Responsive.isDesktop(context);
    final content = _SocContent(
      section: section,
      currentIndex: currentIndex,
      onNavigate: onNavigate,
      threatLevel: threatLevel,
      threatColor: threatColor,
      badges: badges,
      onRefresh: onRefresh,
      onBlockIp: onBlockIp,
      onDrill: onDrill,
      breadcrumb: breadcrumb,
      showFloatingRefresh: showFloatingRefresh,
      showDrawerButton: !isDesktop,
      user: user,
      child: child,
    );

    if (!isDesktop) return content;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 268,
          child: Material(
            color: AppTheme.cardColor(context),
            child: _SocSidebar(
              currentIndex: currentIndex,
              onNavigate: onNavigate,
              badges: badges,
              user: user,
            ),
          ),
        ),
        Expanded(child: content),
      ],
    );
  }
}

class _SocContent extends StatelessWidget {
  final Widget child;
  final SocSection section;
  final int currentIndex;
  final ValueChanged<int> onNavigate;
  final String threatLevel;
  final Color threatColor;
  final Map<int, int> badges;
  final VoidCallback? onRefresh;
  final VoidCallback? onBlockIp;
  final VoidCallback? onDrill;
  final String? breadcrumb;
  final bool showFloatingRefresh;
  final bool showDrawerButton;
  final UserModel? user;

  const _SocContent({
    required this.child,
    required this.section,
    required this.currentIndex,
    required this.onNavigate,
    required this.threatLevel,
    required this.threatColor,
    required this.badges,
    required this.showDrawerButton,
    this.onRefresh,
    this.onBlockIp,
    this.onDrill,
    this.breadcrumb,
    this.showFloatingRefresh = false,
    this.user,
  });

  @override
  Widget build(BuildContext context) {
    final accent = SocColors.accent(context);
    final wide = Responsive.isDesktop(context) || Responsive.isTablet(context);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground(context),
      appBar: AppBar(
        automaticallyImplyLeading: showDrawerButton,
        backgroundColor: AppTheme.cardColor(context),
        foregroundColor: AppTheme.textPrimary(context),
        // صريح لأن الأيقونات الافتراضية في الثيم الفاتح بيضاء.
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${AppBrand.name} • مركز التحقيق الأمني',
                    style: AppTheme.cairo(
                      fontSize: Responsive.isSmallPhone(context) ? 11.5 : 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (wide)
                    Text(
                      section.subtitle,
                      style: AppTheme.cairo(fontSize: 9.5, color: accent),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SocThemeSelector(),
          ],
        ),
        actions: [
          _ThreatBadge(level: threatLevel, color: threatColor, compact: !wide),
          const SizedBox(width: 4),
          if (wide && onRefresh != null)
            IconButton(
              tooltip: 'تحديث البيانات',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: onRefresh,
            ),
          if (wide && onBlockIp != null)
            IconButton(
              tooltip: 'حظر عنوان IP',
              icon: const Icon(Icons.block_rounded),
              onPressed: onBlockIp,
            ),
          if (wide && onDrill != null)
            IconButton(
              tooltip: 'محاكاة هجوم تدريبي',
              icon: const Icon(Icons.science_outlined),
              onPressed: onDrill,
            ),
          IconButton(
            tooltip: 'الصفحة الرئيسية',
            icon: const Icon(Icons.storefront_outlined),
            onPressed: () => AppRoutes.replaceTo(context, AppRoutes.home),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => AppRoutes.logoutWithConfirm(context),
          ),
          const SizedBox(width: 2),
        ],
      ),
      drawer: showDrawerButton
          ? Drawer(
              backgroundColor: AppTheme.cardColor(context),
              width: 292,
              child: _SocDrawer(
                currentIndex: currentIndex,
                onNavigate: onNavigate,
                badges: badges,
                user: user,
              ),
            )
          : null,
      floatingActionButton: showFloatingRefresh && onRefresh != null
          ? FloatingActionButton.small(
              onPressed: onRefresh,
              tooltip: 'تحديث',
              child: const Icon(Icons.refresh_rounded),
            )
          : null,
      body: Column(
        children: [
          if (!showDrawerButton)
            _QuickPills(currentIndex: currentIndex, onNavigate: onNavigate),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _ThreatBadge extends StatelessWidget {
  final String level;
  final Color color;
  final bool compact;

  const _ThreatBadge({
    required this.level,
    required this.color,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.65), blurRadius: 6),
              ],
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 6),
            Text(
              level,
              style: AppTheme.cairo(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Widget _sectionTile({
  required BuildContext context,
  required SocSection section,
  required int index,
  required bool selected,
  required VoidCallback onTap,
  int? badge,
  bool dense = false,
  bool drawerStyle = false,
}) {
  final accent = SocColors.accent(context);
  final titleColor = selected ? accent : AppTheme.textPrimary(context);
  final subtitleColor = selected ? accent : SocColors.faint(context);

  if (drawerStyle) {
    return ListTile(
      dense: dense,
      leading: Icon(
        section.icon,
        color: selected ? accent : SocColors.muted(context),
        size: 20,
      ),
      title: Text(
        section.title,
        style: AppTheme.cairo(
          fontSize: 12.5,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: titleColor,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        section.subtitle,
        style: AppTheme.cairo(fontSize: 9.5, color: subtitleColor),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: badge != null && badge > 0
          ? _Badge(count: badge, color: SocColors.critical(context))
          : null,
      selected: selected,
      selectedTileColor: accent.withValues(alpha: 0.10),
      onTap: onTap,
    );
  }

  return Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: Material(
      color: selected ? accent.withValues(alpha: 0.11) : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: selected
            ? BorderSide(color: accent.withValues(alpha: 0.32))
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          child: Row(
            children: [
              Icon(
                section.icon,
                size: 18,
                color: selected ? accent : SocColors.muted(context),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title,
                      style: AppTheme.cairo(
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: titleColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      section.subtitle,
                      style: AppTheme.cairo(
                        fontSize: 9.5,
                        color: subtitleColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (badge != null && badge > 0)
                _Badge(count: badge, color: SocColors.critical(context)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Badge extends StatelessWidget {
  final int count;
  final Color color;

  const _Badge({required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}

BoxDecoration _headerGradient(BuildContext context) {
  final accent = SocColors.accent(context);
  return BoxDecoration(
    gradient: LinearGradient(
      colors: SocColors.isDark(context)
          ? [const Color(0xFF0D1620), accent.withValues(alpha: 0.34)]
          : [const Color(0xFF0B2233), const Color(0xFF075985)],
    ),
    border: Border(bottom: BorderSide(color: AppTheme.borderColor(context))),
  );
}

class _SocSidebar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onNavigate;
  final Map<int, int> badges;
  final UserModel? user;

  const _SocSidebar({
    required this.currentIndex,
    required this.onNavigate,
    required this.badges,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final accent = SocColors.accent(context);
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        border: Border(left: BorderSide(color: AppTheme.borderColor(context))),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 16,
              bottom: 16,
              left: 14,
              right: 14,
            ),
            decoration: _headerGradient(context),
            child: Row(
              children: [
                const BrandLogo(size: 40, showGoldBorder: true),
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'مركز العمليات والتحقيق الأمني',
                        style: AppTheme.cairo(
                          fontSize: 10,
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
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              children: [
                for (final category in SocNavigation.categories) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 10, 8, 5),
                    child: Text(
                      category,
                      style: AppTheme.cairo(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: SocColors.muted(context),
                      ),
                    ),
                  ),
                  ...SocNavigation.inCategory(category).map((section) {
                    final index = SocNavigation.sections.indexOf(section);
                    return _sectionTile(
                      context: context,
                      section: section,
                      index: index,
                      selected: currentIndex == index,
                      badge: badges[index],
                      onTap: () => onNavigate(index),
                    );
                  }),
                ],
                const Divider(height: 18),
                _sideLink(
                  context,
                  icon: Icons.storefront_outlined,
                  title: 'موقع المستخدمين',
                  color: accent,
                  onTap: () => AppRoutes.replaceTo(context, AppRoutes.home),
                ),
                if (canAccessAdminDashboard(user))
                  _sideLink(
                    context,
                    icon: Icons.admin_panel_settings_rounded,
                    title: 'لوحة التحكم الإدارية',
                    color: AppTheme.primaryOrange,
                    onTap: () =>
                        AppRoutes.replaceTo(context, AppRoutes.adminDashboard),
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
                  backgroundColor: accent.withValues(alpha: 0.14),
                  child: Icon(Icons.shield_rounded, size: 18, color: accent),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'المحقق الأمني',
                        style: AppTheme.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        roleLabelArabic(user),
                        style: AppTheme.cairo(
                          fontSize: 10,
                          color: SocColors.success(context),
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
}

Widget _sideLink(
  BuildContext context, {
  required IconData icon,
  required String title,
  required Color color,
  required VoidCallback onTap,
}) {
  return Material(
    color: Colors.transparent,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: ListTile(
        dense: true,
        leading: Icon(icon, size: 18, color: color),
        title: Text(
          title,
          style: AppTheme.cairo(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary(context),
          ),
        ),
        onTap: onTap,
      ),
    ),
  );
}

class _SocDrawer extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onNavigate;
  final Map<int, int> badges;
  final UserModel? user;

  const _SocDrawer({
    required this.currentIndex,
    required this.onNavigate,
    required this.badges,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final accent = SocColors.accent(context);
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
            decoration: _headerGradient(context),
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
                        user?.name ?? 'المحقق الأمني',
                        style: AppTheme.cairo(
                          fontSize: 11.5,
                          color: Colors.white70,
                        ),
                      ),
                      Text(
                        roleLabelArabic(user),
                        style: AppTheme.cairo(
                          fontSize: 10,
                          color: accent.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (final category in SocNavigation.categories) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                category,
                style: AppTheme.cairo(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: SocColors.muted(context),
                ),
              ),
            ),
            ...SocNavigation.inCategory(category).map((section) {
              final index = SocNavigation.sections.indexOf(section);
              return _sectionTile(
                context: context,
                section: section,
                index: index,
                selected: currentIndex == index,
                badge: badges[index],
                dense: true,
                drawerStyle: true,
                onTap: () {
                  Navigator.pop(context);
                  onNavigate(index);
                },
              );
            }),
          ],
          const Divider(height: 1),
          _sideLink(
            context,
            icon: Icons.storefront_outlined,
            title: 'موقع المستخدمين',
            color: accent,
            onTap: () {
              Navigator.pop(context);
              AppRoutes.replaceTo(context, AppRoutes.home);
            },
          ),
          if (canAccessAdminDashboard(user))
            _sideLink(
              context,
              icon: Icons.admin_panel_settings_rounded,
              title: 'لوحة التحكم الإدارية',
              color: AppTheme.primaryOrange,
              onTap: () {
                Navigator.pop(context);
                AppRoutes.replaceTo(context, AppRoutes.adminDashboard);
              },
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _QuickPills extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onNavigate;

  const _QuickPills({required this.currentIndex, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final accent = SocColors.accent(context);
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        border: Border(
          bottom: BorderSide(color: AppTheme.borderColor(context)),
        ),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        itemCount: SocNavigation.sections.length,
        itemBuilder: (context, index) {
          final section = SocNavigation.sections[index];
          final selected = currentIndex == index;
          return Padding(
            padding: const EdgeInsets.only(left: 6),
            child: FilterChip(
              selected: selected,
              showCheckmark: false,
              label: Text(
                section.title,
                style: AppTheme.cairo(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? SocColors.onAccent(context)
                      : SocColors.muted(context),
                ),
              ),
              selectedColor: accent,
              backgroundColor: AppTheme.surfaceRaised(context),
              side: BorderSide(
                color: selected ? accent : AppTheme.borderColor(context),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              onSelected: (_) => onNavigate(index),
            ),
          );
        },
      ),
    );
  }
}

/// شاشة refused access موحّدة، تمنع المدير الأمني من لوحة الإدارة والعكس.
class SocUnauthorizedView extends StatelessWidget {
  final bool isSecurityAccount;

  const SocUnauthorizedView({super.key, required this.isSecurityAccount});

  @override
  Widget build(BuildContext context) {
    final accent = SocColors.accent(context);
    final title = isSecurityAccount
        ? 'هذا الحساب مخصص لمركز التحقيق الأمني'
        : 'منطقة أمنية مقيدة ومحمية';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        appBar: AppBar(
          backgroundColor: AppTheme.cardColor(context),
          foregroundColor: AppTheme.textPrimary(context),
          iconTheme: IconThemeData(color: AppTheme.textPrimary(context)),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'الوصول محجوب',
            style: AppTheme.cairo(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary(context),
            ),
          ),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: SocSectionCard(
              padding: const EdgeInsets.all(30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.gpp_bad_rounded,
                    size: 64,
                    color: SocColors.critical(context),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTheme.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'يتطلب الدخول إلى مركز العمليات الجنائية حساب محقق أمني أو مدير نظام معتمد.',
                    textAlign: TextAlign.center,
                    style: AppTheme.cairo(
                      fontSize: 13,
                      color: SocColors.muted(context),
                    ),
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton.icon(
                    onPressed: () =>
                        AppRoutes.replaceTo(context, AppRoutes.socLogin),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: SocColors.onAccent(context),
                    ),
                    icon: const Icon(Icons.shield_outlined),
                    label: Text(
                      'تسجيل الدخول الأمني المعتمد',
                      style: AppTheme.cairo(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () =>
                        AppRoutes.replaceTo(context, AppRoutes.home),
                    icon: const Icon(Icons.home_outlined),
                    label: Text(
                      'العودة للصفحة الرئيسية',
                      style: AppTheme.cairo(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
