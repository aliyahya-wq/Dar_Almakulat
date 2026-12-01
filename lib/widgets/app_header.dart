import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_brand.dart';
import '../config/theme.dart';
import '../config/routes.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../utils/responsive.dart';
import 'app_download_dialog.dart';
import 'app_image.dart';
import 'brand_logo.dart';

/// ============================================================================
/// رأس الصفحة العصري الفائق (Ultra Modern App & Web Header) — v2
/// ============================================================================
/// تصميم جديد بالكامل:
/// - خلفية بتدرج حراري داكن فاخر مع توهجات ضوئية ناعمة (Glow Orbs)
/// - شعار زجاجي (Glassmorphism) مع حلقة توهج نابضة
/// - روابط تنقل ب انديكاتور حي متحرك للأجهزة الكبيرة
/// - أزرار دائرية زجاجية موحدة للبحث/الإشعارات/التحميل مع شارة عدّاد متوهجة
/// - أفاتار المستخدم بحلقة متدرجة وحالة اتصال خضراء
/// - تكيّف كامل: موبايل / لوحي / سطح مكتب
/// ============================================================================
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final int currentNavIndex;
  final ValueChanged<int>? onNavTap;
  final VoidCallback? onSearchTap;
  final bool showSearch;
  final bool showDrawerButton;
  final String? title;
  final Widget? customTitle;
  final List<Widget>? extraActions;

  const AppHeader({
    super.key,
    this.currentNavIndex = 0,
    this.onNavTap,
    this.onSearchTap,
    this.showSearch = true,
    this.showDrawerButton = true,
    this.title,
    this.customTitle,
    this.extraActions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(72);

  // ألوان الرأس الحديثة
  static const Color _headerBase = Color(0xFF1C1310); // إسبريسو داكن
  static const Color _headerAccent = Color(0xFFF06319); // برتقالي ناري

  @override
  Widget build(BuildContext context) {
    final isDesktop = Responsive.isDesktop(context);
    final user = context.watch<AuthProvider>().currentUser;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            _headerBase,
            Color(0xFF2A1810),
            _headerBase,
          ],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // ─── توهجات ضوئية ناعمة (Atmospheric Glows) ───
          Positioned(
            top: -60,
            right: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _headerAccent.withValues(alpha: 0.35),
                    _headerAccent.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            left: 40,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.freshGreen.withValues(alpha: 0.16),
                    AppTheme.freshGreen.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          // ─── الخط السفلي المتدرج اللامع ───
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: 2.5,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _headerAccent,
                    Color(0xFFFFB25E),
                    AppTheme.freshGreen,
                    _headerAccent,
                  ],
                ),
              ),
            ),
          ),
          // ─── المحتوى ───
          SafeArea(
            bottom: false,
            child: SizedBox(
              height: 72,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal:
                      Responsive.padding(context, mobile: 12, tablet: 20, desktop: 32),
                ),
                child: isDesktop
                    ? _buildDesktopHeader(context, user)
                    : _buildMobileHeader(context, user),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 💻 رأس سطح المكتب والويب (Desktop / Web)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildDesktopHeader(BuildContext context, dynamic user) {
    return Row(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 215),
          child: _buildBrand(context, showTagline: true),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
            children: [
              _buildNavLink(
                context,
                label: 'الرئيسية',
                icon: Icons.home_rounded,
                isActive: currentNavIndex == 0,
                onTap: () {
                  if (onNavTap != null) {
                    onNavTap!(0);
                  } else {
                    Navigator.pushReplacementNamed(context, AppRoutes.home);
                  }
                },
              ),
              _buildNavLink(
                context,
                label: 'الطهاة',
                icon: Icons.people_alt_rounded,
                isActive: currentNavIndex == 1,
                onTap: () {
                  if (onNavTap != null) {
                    onNavTap!(1);
                  } else {
                    Navigator.pushNamed(context, AppRoutes.chefsList);
                  }
                },
              ),
              _buildNavLink(
                context,
                label: 'الفيديوهات',
                icon: Icons.play_circle_fill_rounded,
                isActive: currentNavIndex == 2,
                onTap: () {
                  if (onNavTap != null) {
                    onNavTap!(2);
                  } else {
                    Navigator.pushNamed(context, AppRoutes.cookingVideos);
                  }
                },
              ),
              _buildNavLink(
                context,
                label: 'الوجبات',
                icon: Icons.calendar_month_rounded,
                isActive: currentNavIndex == 3,
                onTap: () {
                  if (onNavTap != null) {
                    onNavTap!(3);
                  } else {
                    Navigator.pushNamed(context, AppRoutes.mealPlanner);
                  }
                },
              ),
              _buildNavLink(
                context,
                label: 'الكتب',
                icon: Icons.menu_book_rounded,
                isActive: currentNavIndex == 4,
                onTap: () {
                  if (onNavTap != null) {
                    onNavTap!(4);
                  } else {
                    Navigator.pushNamed(context, AppRoutes.cookbooks);
                  }
                },
              ),
              _buildNavLink(
                context,
                label: 'للبيع',
                icon: Icons.shopping_bag_rounded,
                isActive: currentNavIndex == 5,
                onTap: () {
                  if (onNavTap != null) {
                    onNavTap!(5);
                  } else {
                    Navigator.pushNamed(context, AppRoutes.forSaleRecipes);
                  }
                },
              ),
            ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (showSearch) ...[
          _buildSearchPill(context),
          const SizedBox(width: 14),
        ],
        _buildDesktopAddRecipeButton(context, user),
        const SizedBox(width: 12),
        _buildDownloadCta(context),
        const SizedBox(width: 10),
        if (user != null) _buildNotificationButton(context),
        if (user != null) const SizedBox(width: 10),
        _buildUserSection(context, user),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 📱 رأس الهاتف والأجهزة اللوحية (Mobile / Tablet)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildMobileHeader(BuildContext context, dynamic user) {
    return Row(
      children: [
        if (showDrawerButton)
          _buildGlassIconButton(
            icon: Icons.menu_rounded,
            tooltip: 'القائمة',
            onTap: () => Scaffold.of(context).openDrawer(),
          )
        else
          _buildGlassIconButton(
            icon: Icons.arrow_forward_rounded,
            tooltip: 'رجوع',
            onTap: () => Navigator.maybePop(context),
          ),
        const SizedBox(width: 6),
        Expanded(
          child: customTitle ?? _buildBrand(context, showTagline: false),
        ),
        const SizedBox(width: 4),
        if (showSearch)
          _buildGlassIconButton(
            icon: Icons.search_rounded,
            tooltip: 'البحث',
            onTap: onSearchTap ?? () => Navigator.pushNamed(context, AppRoutes.search),
          ),
        if (user != null) ...[
          const SizedBox(width: 5),
          _buildNotificationButton(context, isCompact: true),
        ],
        const SizedBox(width: 5),
        _buildUserSection(context, user, isCompact: true),
        ...?extraActions,
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 🧩 المكونات المشتركة (Shared Components)
  // ═══════════════════════════════════════════════════════════════════════════

  /// شعار المنصة: أيقونة زجاجية متوهجة + الاسم + الوصف
  Widget _buildBrand(BuildContext context, {required bool showTagline}) {
    final isMobile = !Responsive.isDesktop(context);
    final logoSize = isMobile ? 36.0 : 42.0;

    return InkWell(
      onTap: () {
        if (onNavTap != null) {
          onNavTap!(0);
        } else {
          Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (r) => false);
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // شعار دار المأكولات الذهبي الفاخر
            BrandLogo(
              size: logoSize,
              showGoldBorder: true,
              borderWidth: 1.4,
              showGlow: true,
              glowColor: AppBrand.goldPrimary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title ?? AppBrand.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.cairo(
                      fontSize: isMobile ? 15 : 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (showTagline)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: AppBrand.goldBright,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            AppBrand.shortTagline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.cairo(
                              fontSize: 9.8,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// رابط تنقل مع انديكاتور سفلي متوهج
  Widget _buildNavLink(
    BuildContext context, {
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: isActive
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.65),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTheme.cairo(
                    fontSize: 13.5,
                    fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                    color: isActive
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // انديكاتور حي
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              width: isActive ? 26 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: isActive ? _headerAccent : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: _headerAccent.withValues(alpha: 0.8),
                          blurRadius: 6,
                        ),
                      ]
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// شريط البحث الزجاجي الواسع (سطح المكتب)
  Widget _buildSearchPill(BuildContext context) {
    return InkWell(
      onTap: onSearchTap ?? () => Navigator.pushNamed(context, AppRoutes.search),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.16),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_rounded,
                color: Colors.white.withValues(alpha: 0.85), size: 17),
            const SizedBox(width: 8),
            Text(
              'ابحث عن وصفة...',
              style: AppTheme.cairo(
                fontSize: 12.5,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(width: 22),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _headerAccent.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '⌘K',
                style: AppTheme.cairo(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// زر إضافة وصفة بارز (سطح المكتب — للطهاة والمديرين)
  Widget _buildDesktopAddRecipeButton(BuildContext context, dynamic user) {
    if (user == null || user.isNormalUser) return const SizedBox.shrink();
    return ElevatedButton.icon(
      onPressed: () => Navigator.pushNamed(context, AppRoutes.addRecipe),
      icon: const Icon(Icons.add_circle_rounded,
          size: 17, color: Colors.white),
      label: Text(
        'أضف وصفة',
        style: AppTheme.cairo(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: _headerAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  /// زر تحميل التطبيق (CTA متدرج)
  Widget _buildDownloadCta(BuildContext context) {
    return InkWell(
      onTap: () => AppDownloadDialog.show(context, source: 'header_desktop_cta'),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.freshGreen, Color(0xFF128A3E)],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppTheme.freshGreen.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.install_mobile_rounded, color: Colors.white, size: 16),
            const SizedBox(width: 7),
            Text(
              'تحميل التطبيق',
              style: AppTheme.cairo(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// زر أيقونة زجاجي دائري موحد
  Widget _buildGlassIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(7.5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.15),
              width: 1,
            ),
          ),
          child: Icon(icon, color: Colors.white, size: 19),
        ),
      ),
    );
  }

  /// زر الإشعارات مع شارة عدّاد متوهجة حية
  Widget _buildNotificationButton(BuildContext context, {bool isCompact = false}) {
    return _HeaderNotificationButton(isCompact: isCompact);
  }

  /// قسم المستخدم: أفاتار بحلقة متدرجة + نقطة حالة، أو زر دخول أنيق
  Widget _buildUserSection(BuildContext context, dynamic user,
      {bool isCompact = false}) {
    if (user == null) {
      final isVeryNarrow = Responsive.screenWidth(context) < 380;
      return InkWell(
        onTap: () => Navigator.pushNamed(context, AppRoutes.login),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? (isVeryNarrow ? 8 : 10) : 16,
            vertical: isCompact ? 7 : 10,
          ),
          decoration: BoxDecoration(
            gradient: AppTheme.orangeGradient,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: _headerAccent.withValues(alpha: 0.35),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.login_rounded, color: Colors.white, size: 15),
              if (!isVeryNarrow) ...[
                const SizedBox(width: 4),
                Text(
                  isCompact ? 'دخول' : 'تسجيل الدخول',
                  style: AppTheme.cairo(
                    fontSize: isCompact ? 11.5 : 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [_headerAccent, Color(0xFFFFB25E)],
          ),
          boxShadow: [
            BoxShadow(
              color: _headerAccent.withValues(alpha: 0.4),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            AppAvatar(
              imageUrl: user.profileImage,
              name: user.name,
              radius: isCompact ? 15 : 18,
            ),
            // نقطة الحالة الخضراء
            Positioned(
              bottom: 0,
              left: 0,
              child: Container(
                width: isCompact ? 9 : 11,
                height: isCompact ? 9 : 11,
                decoration: BoxDecoration(
                  color: AppTheme.freshGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: _headerBase, width: 1.8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ============================================================================
/// زر الإشعارات الحي: يزامن عدّاد غير المقروء تلقائياً مع تغيّر المستخدم
/// ويعيد التحديث عند العودة من شاشة الإشعارات.
/// ============================================================================
class _HeaderNotificationButton extends StatefulWidget {
  final bool isCompact;

  const _HeaderNotificationButton({this.isCompact = false});

  @override
  State<_HeaderNotificationButton> createState() =>
      _HeaderNotificationButtonState();
}

class _HeaderNotificationButtonState extends State<_HeaderNotificationButton> {
  String? _syncedUserId;

  void _syncIfNeeded(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final notifProvider = context.read<NotificationProvider>();
    final userId = user?.id;
    if (userId == _syncedUserId) return;
    _syncedUserId = userId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (userId == null || userId.isEmpty) {
        notifProvider.clear();
      } else {
        notifProvider.refresh(userId: userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _syncIfNeeded(context);
    final notifProvider = context.watch<NotificationProvider>();
    final unreadCount = notifProvider.unreadCount;

    return Tooltip(
      message: 'الإشعارات',
      child: InkWell(
        onTap: () async {
          await Navigator.pushNamed(context, AppRoutes.notifications);
          // تحديث العدّاد بعد العودة من شاشة الإشعارات
          if (mounted) notifProvider.refresh();
        },
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.15),
              width: 1,
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                color: Colors.white,
                size: 21,
              ),
              if (unreadCount > 0)
                Positioned(
                  top: -7,
                  right: -8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppHeader._headerBase, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFFEF4444).withValues(alpha: 0.6),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    constraints:
                        const BoxConstraints(minWidth: 17, minHeight: 17),
                    child: Center(
                      child: Text(
                        unreadCount > 9 ? '9+' : '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
