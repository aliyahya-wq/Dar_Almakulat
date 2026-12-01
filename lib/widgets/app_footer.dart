import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_brand.dart';
import '../config/theme.dart';
import '../config/routes.dart';
import '../config/app_version.dart';
import '../models/app_release.dart';
import '../models/site_settings.dart';
import '../services/app_release_service.dart';
import '../services/site_settings_service.dart';
import 'app_download_dialog.dart';
import 'brand_logo.dart';
import '../utils/responsive.dart';

/// ============================================================================
/// تذييل الصفحة العصري الفائق (Ultra Modern App & Web Footer) — v2
/// ============================================================================
/// تصميم جديد بالكامل:
/// - خلفية إسبريسو فاخرة مع توهجات ضوئية وشريط علوي متدرج نابض بالحياة
/// - 4 أعمدة: الهوية والشبكات، الاستكشاف، الدعم، وبطاقة التطبيق المتوهجة
/// - شارات حية قابلة للنقر (الإصدار + التحميل) بإحصاء حقيقي
/// - شريط سفلي أنيق بالحقوق وملاحظة الصناعة بالحب
/// ============================================================================
class AppFooter extends StatelessWidget {
  final bool showNavLinks;
  final EdgeInsetsGeometry? padding;

  const AppFooter({
    super.key,
    this.showNavLinks = true,
    this.padding,
  });

  // ألوان التذييل الحديثة
  static const Color _footerBg = Color(0xFF16110D); // إسبريسو أعمق
  static const Color _footerAccent = Color(0xFFF06319);
  static const Color _footerGreen = AppTheme.freshGreen;

  @override
  Widget build(BuildContext context) {
    final isDesktop = Responsive.isDesktop(context);
    final isTablet = Responsive.isTablet(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 48),
      decoration: const BoxDecoration(
        color: _footerBg,
      ),
      child: Stack(
        children: [
          // ─── توهج علوي برتقالي ناعم ───
          Positioned(
            top: -120,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Container(
                height: 240,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -1),
                    radius: 1.4,
                    colors: [
                      _footerAccent.withValues(alpha: 0.14),
                      _footerAccent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // ─── الشريط العلوي المتدرج ───
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 3,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _footerGreen,
                    _footerAccent,
                    Color(0xFFFFB25E),
                    _footerAccent,
                    _footerGreen,
                  ],
                ),
              ),
            ),
          ),
          // ─── المحتوى ───
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Padding(
                    padding: padding ??
                        EdgeInsets.symmetric(
                          horizontal: Responsive.padding(
                              context, mobile: 20, tablet: 28, desktop: 40),
                          vertical: 40,
                        ),
                    child: isDesktop
                        ? _buildDesktopColumns(context)
                        : isTablet
                            ? _buildTabletColumns(context)
                            : _buildMobileSections(context),
                  ),
                ),
              ),
              _buildBottomBar(context, isDesktop),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 💻 أعمدة سطح المكتب (Desktop — 4 Columns)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildDesktopColumns(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 4, child: _buildBrandColumn(context)),
        const SizedBox(width: 40),
        if (showNavLinks) ...[
          Expanded(
            flex: 2,
            child: _buildNavColumn(
              title: 'استكشاف الأطباق',
              links: [
                _FooterLinkItem('الرئيسية', () => _go(context, AppRoutes.home)),
                _FooterLinkItem('مجتمع الطهاة', () => _go(context, AppRoutes.chefsList)),
                _FooterLinkItem('جميع التصنيفات', () => _go(context, AppRoutes.allCategories)),
                _FooterLinkItem('البحث المتقدم', () => _go(context, AppRoutes.advancedSearch)),
                _FooterLinkItem('وصفاتي المفضلة', () => _go(context, AppRoutes.favoriteRecipes)),
              ],
            ),
          ),
          const SizedBox(width: 28),
          Expanded(
            flex: 2,
            child: _buildNavColumn(
              title: 'الدعم والمساعدة',
              links: [
                _FooterLinkItem('مركز المساعدة', () => _go(context, AppRoutes.helpCenter)),
                _FooterLinkItem('سياسة الخصوصية', () => _go(context, AppRoutes.privacyPolicy)),
                _FooterLinkItem('إعدادات الحساب', () => _go(context, AppRoutes.settings)),
                _FooterLinkItem('انضم كطاهٍ', () => _go(context, AppRoutes.chefApplication)),
                _FooterLinkItem('سجل التحديثات', () => AppVersion.showChangelogDialog(context)),
              ],
            ),
          ),
          const SizedBox(width: 28),
        ],
        Expanded(flex: 3, child: _buildAppCard(context)),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 📟 أعمدة الأجهزة اللوحية (Tablet)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildTabletColumns(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 5, child: _buildBrandColumn(context)),
            const SizedBox(width: 24),
            Expanded(flex: 4, child: _buildAppCard(context)),
          ],
        ),
        if (showNavLinks) ...[
          const SizedBox(height: 30),
          _divider(),
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildNavColumn(
                  title: 'استكشاف الأطباق',
                  links: [
                    _FooterLinkItem('الرئيسية', () => _go(context, AppRoutes.home)),
                    _FooterLinkItem('مجتمع الطهاة', () => _go(context, AppRoutes.chefsList)),
                    _FooterLinkItem('جميع التصنيفات', () => _go(context, AppRoutes.allCategories)),
                  ],
                ),
              ),
              Expanded(
                child: _buildNavColumn(
                  title: 'الدعم والمساعدة',
                  links: [
                    _FooterLinkItem('مركز المساعدة', () => _go(context, AppRoutes.helpCenter)),
                    _FooterLinkItem('سياسة الخصوصية', () => _go(context, AppRoutes.privacyPolicy)),
                    _FooterLinkItem('إعدادات الحساب', () => _go(context, AppRoutes.settings)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 📱 أقسام الهاتف (Mobile)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildMobileSections(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildBrandColumn(context, isCentered: true),
        const SizedBox(height: 26),
        _buildAppCard(context),
        if (showNavLinks) ...[
          const SizedBox(height: 26),
          _divider(),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              _chipLink(context, 'الرئيسية', () => _go(context, AppRoutes.home)),
              _chipLink(context, 'الطهاة', () => _go(context, AppRoutes.chefsList)),
              _chipLink(context, 'المساعدة', () => _go(context, AppRoutes.helpCenter)),
              _chipLink(context, 'الخصوصية', () => _go(context, AppRoutes.privacyPolicy)),
              _chipLink(context, 'الإعدادات', () => _go(context, AppRoutes.settings)),
            ],
          ),
        ],
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 🧩 المكونات (Components)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _divider() {
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.12),
            Colors.white.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }

  /// عمود الهوية: الشعار + الوصف + أزرار التواصل
  Widget _buildBrandColumn(BuildContext context, {bool isCentered = false}) {
    return Column(
      crossAxisAlignment:
          isCentered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        // الشعار
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandLogo(
              size: 48,
              showGoldBorder: true,
              borderWidth: 1.6,
              showGlow: true,
              glowColor: AppBrand.goldPrimary,
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: isCentered
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  AppBrand.name,
                  style: AppTheme.cairo(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  AppBrand.tagline,
                  style: AppTheme.cairo(
                    fontSize: 10,
                    color: AppBrand.goldBright.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'مجتمع تفاعلي يجمع محبي الطهي المنزلي الأصيل لمشاركة أشهى الوصفات والنكهات العائلية خطوة بخطوة مع نخبة من أمهر الطهاة العرب.',
          textAlign: isCentered ? TextAlign.center : TextAlign.start,
          style: AppTheme.cairo(
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.6),
            height: 1.75,
          ),
        ),
        const SizedBox(height: 18),
        // أيقونات الحسابات الاجتماعية (تُدار من لوحة التحكم)
        _FooterSocialLinks(isCentered: isCentered),
        const SizedBox(height: 14),
        // أدوات سريعة
        Wrap(
          alignment: isCentered ? WrapAlignment.center : WrapAlignment.start,
          spacing: 8,
          runSpacing: 8,
          children: [
            _miniAction(Icons.share_rounded, 'نسخ رابط المنصة', () {
              _copyPublicLink(context);
            }),
            _miniAction(Icons.mail_outline_rounded, 'تواصل معنا', () {
              Navigator.pushNamed(context, AppRoutes.helpCenter);
            }),
            _miniAction(Icons.notifications_active_outlined, 'الإشعارات', () {
              Navigator.pushNamed(context, AppRoutes.notifications);
            }),
          ],
        ),
      ],
    );
  }

  /// نسخ رابط المنصة العام لسهولة مشاركته.
  Future<void> _copyPublicLink(BuildContext context) async {
    final url = AppRoutes.publicUrl(AppRoutes.home);
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم نسخ رابط المنصة: $url'),
        backgroundColor: _footerGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  /// زر سريع زجاجي صغير (نسخ الرابط، التواصل، الإشعارات)
  Widget _miniAction(IconData icon, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.12),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: Colors.white.withValues(alpha: 0.7)),
              const SizedBox(width: 5),
              Text(
                tooltip,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// عمود روابط بعناوين متوهجة
  Widget _buildNavColumn({
    required String title,
    required List<_FooterLinkItem> links,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: _footerAccent,
                borderRadius: BorderRadius.circular(2),
                boxShadow: [
                  BoxShadow(
                    color: _footerAccent.withValues(alpha: 0.5),
                    blurRadius: 5,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 9),
            Text(
              title,
              style: AppTheme.cairo(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...links.map((link) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: InkWell(
                onTap: link.onTap,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.arrow_left_rounded,
                        size: 15,
                        color: _footerAccent.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        link.title,
                        style: AppTheme.cairo(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.68),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )),
      ],
    );
  }

  /// بطاقة تحميل التطبيق المتوهجة
  Widget _buildAppCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Colors.white.withValues(alpha: 0.09),
            Colors.white.withValues(alpha: 0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.13),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _footerGreen.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _footerGreen,
                      _footerGreen.withValues(alpha: 0.75),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: _footerGreen.withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.phone_android_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تطبيق الهاتف المحمول',
                      style: AppTheme.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'APK رسمي • آمن • مباشر',
                      style: AppTheme.cairo(
                        fontSize: 10.5,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'تصفح الوصفات والطهي دون انقطاع، وتلقَّ الإشعارات الفورية لأحدث الوصفات على هاتفك.',
            style: AppTheme.cairo(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.62),
              height: 1.6,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () =>
                  AppDownloadDialog.show(context, source: 'footer_card_button'),
              icon: const Icon(Icons.download_rounded,
                  size: 18, color: Colors.white),
              label: Text(
                'تحميل التطبيق الآن',
                style: AppTheme.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _footerGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// الشريط السفلي: الحقوق + الشارات الحية
  Widget _buildBottomBar(BuildContext context, bool isDesktop) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: isDesktop
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: _buildCopyright()),
                      const SizedBox(width: 16),
                      _buildBadges(context),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildCopyright(),
                      const SizedBox(height: 12),
                      _buildBadges(context),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  /// سطر حقوق النشر
  Widget _buildCopyright() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.favorite_rounded,
          size: 13,
          color: _footerAccent,
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            AppBrand.copyright,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.cairo(
              fontSize: 11.5,
              color: Colors.white.withValues(alpha: 0.6),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  /// شارة الإصدار الحي (تُقرأ تلقائياً من أحدث إصدار منشور)
  Widget _buildBadges(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 8,
      children: [
        _FooterVersionBadge(
          accent: _footerAccent,
          green: _footerGreen,
          onTap: () => AppVersion.showChangelogDialog(context),
        ),
      ],
    );
  }

  /// رابط مضغوط على شكل رقاقة للهاتف
  Widget _chipLink(BuildContext context, String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 1,
          ),
        ),
        child: Text(
          title,
          style: AppTheme.cairo(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.75),
          ),
        ),
      ),
    );
  }

  void _go(BuildContext context, String route) {
    AppRoutes.openPublic(context, route);
  }
}

/// ============================================================================
/// صف أيقونات الحسابات الاجتماعية في تذييل الموقع
/// ============================================================================
/// يقرأ الروابط من جدول `site_settings` عبر [SiteSettingsService]،
/// وتُحدَّث فوراً عند تعديلها من لوحة التحكم.
class _FooterSocialLinks extends StatefulWidget {
  final bool isCentered;

  const _FooterSocialLinks({required this.isCentered});

  @override
  State<_FooterSocialLinks> createState() => _FooterSocialLinksState();
}

class _FooterSocialLinksState extends State<_FooterSocialLinks> {
  @override
  void initState() {
    super.initState();
    // جلب الإعدادات مرة واحدة؛ القيم الافتراضية تظهر مباشرة قبل اكتمال الجلب.
    SiteSettingsService.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SiteSettingsModel>(
      valueListenable: SiteSettingsService.notifier,
      builder: (context, settings, _) {
        final links =
            settings.socialLinks.where((l) => l.isConfigured).toList();
        if (links.isEmpty) return const SizedBox.shrink();

        return Wrap(
          alignment:
              widget.isCentered ? WrapAlignment.center : WrapAlignment.start,
          spacing: 10,
          runSpacing: 10,
          children: links.map((link) {
            return _FooterBrandButton(link: link);
          }).toList(),
        );
      },
    );
  }
}

/// زر دائري بهوية الشبكة الاجتماعية مع تأثير تكبير خفيف عند التمرير.
class _FooterBrandButton extends StatefulWidget {
  final SiteSocialLink link;

  const _FooterBrandButton({required this.link});

  @override
  State<_FooterBrandButton> createState() => _FooterBrandButtonState();
}

class _FooterBrandButtonState extends State<_FooterBrandButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final key = widget.link.key;
    final gradient = _gradientFor(key);
    final borderColor = key == 'x'
        ? Colors.white.withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: 0.10);

    return Tooltip(
      message: widget.link.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: _open,
          child: AnimatedScale(
            scale: _hovered ? 1.08 : 1.0,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradient,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: gradient.first.withValues(
                      alpha: _hovered ? 0.45 : 0.22,
                    ),
                    blurRadius: _hovered ? 14 : 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: FaIcon(
                  _iconFor(key),
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open() async {
    var raw = widget.link.url.trim();
    if (raw.isEmpty) return;
    if (!raw.startsWith('http://') && !raw.startsWith('https://')) {
      raw = 'https://$raw';
    }
    final uri = Uri.tryParse(raw);
    if (uri == null) return;

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
      if (!opened && mounted) _showError();
    } catch (_) {
      if (mounted) _showError();
    }
  }

  void _showError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تعذر فتح رابط ${widget.link.label}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<Color> _gradientFor(String key) {
    switch (key) {
      case 'instagram':
        return const [
          Color(0xFFF9CE34),
          Color(0xFFEE2A7B),
          Color(0xFF6228D7),
        ];
      case 'tiktok':
        return const [
          Color(0xFF00F2EA),
          Color(0xFF0F172A),
          Color(0xFFFF0050),
        ];
      case 'youtube':
        return const [Color(0xFFFF0000), Color(0xFFB91C1C)];
      case 'facebook':
        return const [Color(0xFF1877F2), Color(0xFF0C4DA2)];
      case 'x':
        return const [Color(0xFF1F2937), Color(0xFF000000)];
      default:
        return const [Color(0xFFF06319), Color(0xFFB8440C)];
    }
  }

  FaIconData _iconFor(String key) {
    switch (key) {
      case 'instagram':
        return FontAwesomeIcons.instagram;
      case 'tiktok':
        return FontAwesomeIcons.tiktok;
      case 'youtube':
        return FontAwesomeIcons.youtube;
      case 'facebook':
        return FontAwesomeIcons.facebookF;
      case 'x':
        return FontAwesomeIcons.xTwitter;
      default:
        return FontAwesomeIcons.globe;
    }
  }
}

/// شارة إصدار حية تُحدَّث تلقائياً من أحدث إصدار منشور في Supabase.
class _FooterVersionBadge extends StatefulWidget {
  final Color accent;
  final Color green;
  final VoidCallback onTap;

  const _FooterVersionBadge({
    required this.accent,
    required this.green,
    required this.onTap,
  });

  @override
  State<_FooterVersionBadge> createState() => _FooterVersionBadgeState();
}

class _FooterVersionBadgeState extends State<_FooterVersionBadge> {
  late final Future<AppReleaseModel> _releaseFuture =
      AppReleaseService.getActiveRelease();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppReleaseModel>(
      future: _releaseFuture,
      builder: (context, snapshot) {
        final release = snapshot.data;
        final label = release != null
            ? 'الإصدار v${release.version} (بناء ${release.buildNumber})'
            : 'الإصدار ${AppVersion.fullVersion}';

        return InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            decoration: BoxDecoration(
              color: widget.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: widget.accent.withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: widget.green,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: widget.green.withValues(alpha: 0.8),
                        blurRadius: 5,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: widget.accent,
                  ),
                ),
                const SizedBox(width: 5),
                Icon(
                  Icons.info_outline_rounded,
                  size: 13,
                  color: widget.accent,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FooterLinkItem {
  final String title;
  final VoidCallback onTap;

  _FooterLinkItem(this.title, this.onTap);
}

/// إصدار التذييل المدمج — يُقرأ تلقائياً من الإصدار النشط في Supabase.
class _CompactVersionLabel extends StatefulWidget {
  const _CompactVersionLabel();

  @override
  State<_CompactVersionLabel> createState() => _CompactVersionLabelState();
}

class _CompactVersionLabelState extends State<_CompactVersionLabel> {
  late final Future<AppReleaseModel> _releaseFuture =
      AppReleaseService.getActiveRelease();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppReleaseModel>(
      future: _releaseFuture,
      builder: (context, snapshot) {
        final release = snapshot.data;
        final label =
            release != null ? 'v${release.version}' : AppVersion.displayVersion;
        return Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.primaryOrange,
          ),
        );
      },
    );
  }
}

/// ============================================================================
/// نسخة مدمجة لتذييل الصفحات الداخلية (AppFooterCompact) — v2
/// ============================================================================
class AppFooterCompact extends StatelessWidget {
  final bool showCopyright;

  const AppFooterCompact({
    super.key,
    this.showCopyright = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _FooterSocialLinks(isCentered: true),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // شارة تحميل التطبيق
              InkWell(
                onTap: () =>
                    AppDownloadDialog.show(context, source: 'compact_footer'),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppTheme.freshGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.freshGreen.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.install_mobile_rounded,
                          size: 14, color: AppTheme.freshGreen),
                      SizedBox(width: 6),
                      Text(
                        'تحميل التطبيق',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.freshGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // شارة الإصدار
              InkWell(
                onTap: () => AppVersion.showChangelogDialog(context),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryOrange.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.primaryOrange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppTheme.freshGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const _CompactVersionLabel(),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (showCopyright) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.favorite_rounded,
                  size: 11,
                  color: AppTheme.primaryOrange.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 5),
                Text(
                  AppBrand.shortCopyright,
                  style: AppTheme.cairo(
                    fontSize: 11,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
