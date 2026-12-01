import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/app_brand.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../config/app_version.dart';
import '../../widgets/app_footer.dart';
import '../../widgets/brand_logo.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/responsive.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _emailNotifications = true;
  bool _recipeUpdates = true;
  bool _newFollowers = true;
  bool _comments = true;
  String _selectedLanguage = 'ar';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
      _emailNotifications = prefs.getBool('emailNotifications') ?? true;
      _recipeUpdates = prefs.getBool('recipeUpdates') ?? true;
      _newFollowers = prefs.getBool('newFollowers') ?? true;
      _comments = prefs.getBool('comments') ?? true;
      _selectedLanguage = prefs.getString('language') ?? 'ar';
    });
  }

  Future<void> _saveSetting(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) {
      await prefs.setBool(key, value);
    } else if (value is String) {
      await prefs.setString(key, value);
    }
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'تسجيل الخروج',
          style: AppTheme.cairo(
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary(context),
          ),
        ),
        content: Text(
          'هل تريد تسجيل الخروج من هذا الجهاز فقط أم من جميع الأجهزة المسجلة لحسابك؟',
          style: AppTheme.cairo(
            fontSize: 14,
            color: AppTheme.textSecondary(context),
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _logoutCurrentDevice();
            },
            child: Text(
              'هذا الجهاز فقط',
              style: AppTheme.cairo(
                color: AppTheme.primaryOrange,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _logoutAllDevices();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'جميع الأجهزة',
              style: AppTheme.cairo(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _logoutCurrentDevice() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم تسجيل الخروج من هذا الجهاز بنجاح',
          style: AppTheme.cairo(color: Colors.white),
        ),
        backgroundColor: AppTheme.freshGreen,
      ),
    );
  }

  Future<void> _logoutAllDevices() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم إنهاء كافة الجلسات وتسجيل الخروج من جميع الأجهزة',
          style: AppTheme.cairo(color: Colors.white),
        ),
        backgroundColor: AppTheme.freshGreen,
      ),
    );
  }

  void _deleteAccount() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppTheme.error, size: 26),
            const SizedBox(width: 8),
            Text(
              'حذف الحساب نهائياً',
              style: AppTheme.cairo(
                fontWeight: FontWeight.w800,
                color: AppTheme.error,
              ),
            ),
          ],
        ),
        content: Text(
          'تحذير: سيتم حذف كافة وصفاتك ومجموعاتك وتعليقاتك وسجل محادثاتك بشكل دائم ولا يمكن استرجاعها.',
          style: AppTheme.cairo(
            fontSize: 13.5,
            color: AppTheme.textSecondary(context),
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'إلغاء',
              style: AppTheme.cairo(color: AppTheme.textSecondary(context)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmDeleteAccount();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            child: Text(
              'متابعة الحذف',
              style: AppTheme.cairo(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'تأكيد الحذف النهائي',
          style: AppTheme.cairo(
            fontWeight: FontWeight.w800,
            color: AppTheme.error,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'يرجى كتابة كلمة "حذف" في المربع أدناه للمتابعة:',
              style: AppTheme.cairo(fontSize: 13, color: AppTheme.textPrimary(context)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              style: AppTheme.cairo(color: AppTheme.textPrimary(context)),
              decoration: InputDecoration(
                hintText: 'اكتب "حذف"',
                hintStyle: AppTheme.cairo(color: Colors.grey),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: AppTheme.cairo(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim() == 'حذف') {
                Navigator.pop(ctx);
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.login,
                  (route) => false,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'تم حذف الحساب بالكامل',
                      style: AppTheme.cairo(color: Colors.white),
                    ),
                    backgroundColor: AppTheme.error,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            child: Text('تأكيد الحذف', style: AppTheme.cairo(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkModeActive(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        appBar: AppBar(
          title: Text(
            'الإعدادات والمظهر',
            style: AppTheme.cairo(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          centerTitle: true,
          backgroundColor: AppTheme.primaryOrange,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: RefreshIndicator(
          color: AppTheme.primaryOrange,
          onRefresh: () async {
            await _loadSettings();
            if (mounted) setState(() {});
          },
          child: Responsive.constrainWidth(
            context,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(Responsive.padding(context)),
              children: [
                // ─── قسم المظهر والوضع الليلي الشامل ───
                _buildSectionHeader('المظهر ومود العرض', Icons.palette_outlined),
                _buildAppearanceSelectorCard(themeProvider, isDark),
                const SizedBox(height: 18),

                // ─── اللغة ───
                _buildSectionHeader('اللغة والمنطقة', Icons.language_rounded),
                _buildLanguageCard(isDark),
                const SizedBox(height: 18),

                // ─── الإشعارات والتنبيهات ───
                _buildSectionHeader('الإشعارات والرسائل التفاعلية', Icons.notifications_active_outlined),
                _buildNotificationsSection(isDark),
                const SizedBox(height: 18),

                // ─── خدمات المنصة والمساعدة ───
                _buildSectionHeader('المساعدة والأمان', Icons.shield_outlined),
                _buildNavigationCard(
                  title: 'مركز المساعدة والشيف الذكي (AI)',
                  subtitle: 'استشارات الطهي الفورية وإرشادات المنصة الذكية',
                  icon: Icons.auto_awesome_rounded,
                  iconColor: AppTheme.primaryOrange,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.helpCenter),
                ),
                _buildNavigationCard(
                  title: 'سياسة الخصوصية وأمان البيانات',
                  subtitle: 'تشفير البيانات وحماية الجلسات وشهادة TLS 1.3',
                  icon: Icons.lock_outline_rounded,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.privacyPolicy),
                ),
                const SizedBox(height: 18),

                // ─── إدارة الحساب والجلسات ───
                _buildSectionHeader('إدارة الحساب والجلسات', Icons.person_outline_rounded),
                _buildNavigationCard(
                  title: 'تسجيل الخروج من هذا الجهاز',
                  subtitle: 'إنهاء الجلسة الحالية والعودة لصفحة تسجيل الدخول',
                  icon: Icons.logout_rounded,
                  iconColor: const Color(0xFFF59E0B),
                  textColor: const Color(0xFFF59E0B),
                  onTap: _logoutCurrentDevice,
                ),
                _buildNavigationCard(
                  title: 'تسجيل الخروج من جميع الأجهزة',
                  subtitle: 'حماية أمنية فورية وإلغاء صلاحية كافة الجلسات النشطة',
                  icon: Icons.devices_other_rounded,
                  iconColor: AppTheme.error,
                  textColor: AppTheme.error,
                  onTap: _logout,
                ),
                _buildNavigationCard(
                  title: 'حذف الحساب نهائياً',
                  subtitle: 'مسح الحساب وجميع البيانات والوصفات نهائياً',
                  icon: Icons.delete_forever_rounded,
                  iconColor: AppTheme.error,
                  textColor: AppTheme.error,
                  onTap: _deleteAccount,
                ),
                const SizedBox(height: 20),

                // ─── معلومات الإصدار ───
                _buildVersionCard(isDark),
                const SizedBox(height: 16),
                const AppFooter(showNavLinks: false),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // بطاقة التحكم الثلاثي بالمظهر (نهاري / ليلي / تلقائي)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildAppearanceSelectorCard(ThemeProvider themeProvider, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  color: AppTheme.primaryOrange,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مظهر وشاشات التطبيق',
                      style: AppTheme.cairo(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    Text(
                      'الوضع الحالي: ${themeProvider.themeModeNameArabic}',
                      style: AppTheme.cairo(
                        fontSize: 11.5,
                        color: AppTheme.primaryOrange,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'تحكم كامل في مظهر جميع الشاشات والصفحات والرسائل والإشعارات في كل أرجاء المنصة:',
            style: AppTheme.cairo(
              fontSize: 12,
              color: AppTheme.textSecondary(context),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),

          // محدد الثيمات الثلاثي التفاعلي
          Row(
            children: [
              Expanded(
                child: _buildThemeOptionTile(
                  title: 'النهاري',
                  subtitle: 'فاتح ومشرق',
                  icon: Icons.wb_sunny_rounded,
                  isSelected: themeProvider.isLight,
                  activeColor: const Color(0xFFF59E0B),
                  onTap: () => themeProvider.setLightMode(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeOptionTile(
                  title: 'الليلي',
                  subtitle: 'مريح للعين',
                  icon: Icons.nightlight_round,
                  isSelected: themeProvider.isDark,
                  activeColor: const Color(0xFF818CF8),
                  onTap: () => themeProvider.setDarkMode(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildThemeOptionTile(
                  title: 'تلقائي',
                  subtitle: 'حسب النظام',
                  icon: Icons.brightness_auto_rounded,
                  isSelected: themeProvider.isSystem,
                  activeColor: AppTheme.primaryOrange,
                  onTap: () => themeProvider.setSystemMode(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOptionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    final isDark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: isDark ? 0.2 : 0.1)
              : (isDark ? const Color(0xFF26262B) : const Color(0xFFF9F9FA)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? activeColor : (isDark ? const Color(0xFF33333A) : const Color(0xFFE5E7EB)),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? activeColor.withValues(alpha: 0.2)
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 22,
                color: isSelected ? activeColor : Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: AppTheme.cairo(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                color: isSelected ? activeColor : AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: AppTheme.cairo(
                fontSize: 10,
                color: isSelected ? activeColor.withValues(alpha: 0.85) : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageCard(bool isDark) {
    return _buildSettingCard(
      title: 'لغة التطبيق',
      subtitle: _selectedLanguage == 'ar' ? 'اللغة العربية (الافتراضية)' : 'English',
      icon: Icons.translate_rounded,
      trailing: DropdownButton<String>(
        value: _selectedLanguage,
        underline: const SizedBox(),
        dropdownColor: AppTheme.cardColor(context),
        style: AppTheme.cairo(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppTheme.textPrimary(context),
        ),
        items: [
          DropdownMenuItem(
            value: 'ar',
            child: Text('العربية', style: AppTheme.cairo(color: AppTheme.textPrimary(context))),
          ),
          DropdownMenuItem(
            value: 'en',
            child: Text('English', style: AppTheme.cairo(color: AppTheme.textPrimary(context))),
          ),
        ],
        onChanged: (value) {
          if (value != null) {
            setState(() => _selectedLanguage = value);
            _saveSetting('language', value);
          }
        },
      ),
    );
  }

  Widget _buildNotificationsSection(bool isDark) {
    return Column(
      children: [
        _buildSettingCard(
          title: 'الإشعارات العامة',
          subtitle: 'تفعيل أو كتم كافة الإشعارات الفورية',
          icon: Icons.notifications_active_outlined,
          trailing: Switch(
            value: _notificationsEnabled,
            onChanged: (value) {
              setState(() => _notificationsEnabled = value);
              _saveSetting('notificationsEnabled', value);
            },
            activeThumbColor: AppTheme.primaryOrange,
          ),
        ),
        if (_notificationsEnabled) ...[
          _buildSettingCard(
            title: 'تنبيهات الوصفات الجديدة',
            subtitle: 'إشعار فوري عند نشر وصفة جديدة من طهاتك المفضلين',
            icon: Icons.restaurant_menu_rounded,
            trailing: Switch(
              value: _recipeUpdates,
              onChanged: (value) {
                setState(() => _recipeUpdates = value);
                _saveSetting('recipeUpdates', value);
              },
              activeThumbColor: AppTheme.primaryOrange,
            ),
          ),
          _buildSettingCard(
            title: 'المتابعون والتفاعل',
            subtitle: 'إشعار عند متابعتك أو إعجاب أحدهم بأطباقك',
            icon: Icons.person_add_outlined,
            trailing: Switch(
              value: _newFollowers,
              onChanged: (value) {
                setState(() => _newFollowers = value);
                _saveSetting('newFollowers', value);
              },
              activeThumbColor: AppTheme.primaryOrange,
            ),
          ),
          _buildSettingCard(
            title: 'التعليقات والردود',
            subtitle: 'تنبيه عند الرد على تعليقك أو استفسارك في الوصفات',
            icon: Icons.chat_bubble_outline_rounded,
            trailing: Switch(
              value: _comments,
              onChanged: (value) {
                setState(() => _comments = value);
                _saveSetting('comments', value);
              },
              activeThumbColor: AppTheme.primaryOrange,
            ),
          ),
          _buildSettingCard(
            title: 'رسائل البريد الإلكتروني الأسبوعية',
            subtitle: 'استلام موجز لأبرز وألذ وصفات المجتمع عبر الإيميل',
            icon: Icons.mail_outline_rounded,
            trailing: Switch(
              value: _emailNotifications,
              onChanged: (value) {
                setState(() => _emailNotifications = value);
                _saveSetting('emailNotifications', value);
              },
              activeThumbColor: AppTheme.primaryOrange,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildVersionCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const BrandLogo(size: 42, showGoldBorder: true, borderWidth: 1.5),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppBrand.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.cairo(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                Text(
                  'الإصدار: ${AppVersion.fullVersion}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.cairo(
                    fontSize: 11.5,
                    color: AppTheme.primaryOrange,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () => AppVersion.showChangelogDialog(context),
            icon: const Icon(Icons.history_rounded, size: 15),
            label: Text(
              'سجل التحديثات',
              style: AppTheme.cairo(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppTheme.primaryOrange),
          const SizedBox(width: 8),
          Text(
            title,
            style: AppTheme.cairo(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.primaryOrange,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingCard({
    required String title,
    required String subtitle,
    required Widget trailing,
    required IconData icon,
  }) {
    final isDark = AppTheme.isDark(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.primaryOrange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppTheme.primaryOrange, size: 20),
        ),
        title: Text(
          title,
          style: AppTheme.cairo(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary(context),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: AppTheme.cairo(
            fontSize: 11.5,
            color: AppTheme.textSecondary(context),
          ),
        ),
        trailing: trailing,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      ),
    );
  }

  Widget _buildNavigationCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
  }) {
    final isDark = AppTheme.isDark(context);
    final finalIconColor = iconColor ?? AppTheme.primaryOrange;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: finalIconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: finalIconColor, size: 20),
        ),
        title: Text(
          title,
          style: AppTheme.cairo(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: textColor ?? AppTheme.textPrimary(context),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: AppTheme.cairo(
            fontSize: 11.5,
            color: AppTheme.textSecondary(context),
          ),
        ),
        trailing: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 15,
          color: AppTheme.textSecondary(context),
        ),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      ),
    );
  }
}
