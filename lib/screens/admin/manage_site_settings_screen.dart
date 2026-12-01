import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/site_settings.dart';
import '../../services/site_settings_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

/// ============================================================================
/// إدارة بيانات التواصل والحسابات الاجتماعية (Manage Site Settings)
/// ============================================================================
/// صفحة في لوحة التحكم تتيح للمدير:
/// - تعديل بيانات التواصل (البريد، الهاتف، واتساب، ساعات الدعم، العنوان).
/// - تعديل روابط إنستغرام/تيك توك/يوتيوب/فيسبوك/إكس.
/// - معاينة مباشرة لشكل الأزرار في تذييل الموقع.
/// التعديلات تُحفظ في جدول `site_settings` وتُعرض فوراً في التذييل.
/// ============================================================================
class ManageSiteSettingsScreen extends StatefulWidget {
  const ManageSiteSettingsScreen({super.key});

  @override
  State<ManageSiteSettingsScreen> createState() =>
      _ManageSiteSettingsScreenState();
}

class _ManageSiteSettingsScreenState extends State<ManageSiteSettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _email;
  late TextEditingController _phone;
  late TextEditingController _whatsapp;
  late TextEditingController _hours;
  late TextEditingController _address;
  late TextEditingController _instagram;
  late TextEditingController _tiktok;
  late TextEditingController _youtube;
  late TextEditingController _facebook;
  late TextEditingController _x;

  SiteSettingsModel _settings = SiteSettingsModel.defaults();
  bool _isLoading = true;
  bool _isSaving = false;
  bool _remoteReady = false;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController();
    _phone = TextEditingController();
    _whatsapp = TextEditingController();
    _hours = TextEditingController();
    _address = TextEditingController();
    _instagram = TextEditingController();
    _tiktok = TextEditingController();
    _youtube = TextEditingController();
    _facebook = TextEditingController();
    _x = TextEditingController();
    _load();
  }

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _hours.dispose();
    _address.dispose();
    _instagram.dispose();
    _tiktok.dispose();
    _youtube.dispose();
    _facebook.dispose();
    _x.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final model = await SiteSettingsService.load(force: true);
    if (!mounted) return;
    setState(() {
      _settings = model;
      _remoteReady = SiteSettingsService.isRemoteReady;
      _fillForm(model);
      _isLoading = false;
    });
  }

  void _fillForm(SiteSettingsModel m) {
    _email.text = m.contactEmail;
    _phone.text = m.contactPhone;
    _whatsapp.text = m.whatsapp;
    _hours.text = m.supportHours;
    _address.text = m.address;
    _instagram.text = m.instagramUrl;
    _tiktok.text = m.tiktokUrl;
    _youtube.text = m.youtubeUrl;
    _facebook.text = m.facebookUrl;
    _x.text = m.xUrl;
  }

  SiteSettingsModel _collectForm() {
    return _settings.copyWith(
      contactEmail: _email.text.trim(),
      contactPhone: _phone.text.trim(),
      whatsapp: _whatsapp.text.trim(),
      supportHours: _hours.text.trim(),
      address: _address.text.trim(),
      instagramUrl: _instagram.text.trim(),
      tiktokUrl: _tiktok.text.trim(),
      youtubeUrl: _youtube.text.trim(),
      facebookUrl: _facebook.text.trim(),
      xUrl: _x.text.trim(),
      updatedAt: DateTime.now(),
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    final model = _collectForm();
    final remoteSaved = await SiteSettingsService.save(model);

    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _settings = model;
      _remoteReady = remoteSaved;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          remoteSaved
              ? 'تم حفظ بيانات التواصل والروابط وتحديث تذييل الموقع فوراً.'
              : 'تم الحفظ محلياً على هذا المتصفح. نفّذ ملف docs/site_settings_table.sql لتفعيل الحفظ السحابي.',
          style: AppTheme.cairo(fontWeight: FontWeight.w700),
        ),
        backgroundColor:
            remoteSaved ? AppTheme.freshGreen : AppTheme.warning,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _resetToDefaults() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppTheme.cardColor(ctx),
          title: Text(
            'إعادة الروابط الوهمية الافتراضية',
            style: AppTheme.cairo(
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary(ctx),
            ),
          ),
          content: Text(
            'سيتم استبدال جميع بيانات التواصل والروابط بقيم افتراضية مؤقتة. هل تريد المتابعة؟',
            style: AppTheme.cairo(
              fontSize: 13,
              height: 1.6,
              color: AppTheme.textSecondary(ctx),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء', style: AppTheme.cairo()),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                'إعادة التعيين',
                style: AppTheme.cairo(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirm != true) return;
    setState(() => _isSaving = true);
    final remoteSaved = await SiteSettingsService.resetToDefaults();
    final model = SiteSettingsService.notifier.value;
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _settings = model;
      _remoteReady = remoteSaved;
      _fillForm(model);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تمت إعادة الروابط الوهمية الافتراضية بنجاح.',
          style: AppTheme.cairo(fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppTheme.freshGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      title: 'التواصل والحسابات',
      subtitle: 'بيانات التواصل وروابط الحسابات الاجتماعية في تذييل الموقع',
      titleIcon: Icons.contact_support_rounded,
      currentRoute: AppRoutes.manageSiteSettings,
      breadcrumb: 'إعدادات الموقع',
      onRefresh: _load,
      actions: [
        AdminStatusPill(
          label: _remoteReady ? 'حفظ سحابي' : 'حفظ محلي',
          status: _remoteReady ? AdminStatus.success : AdminStatus.warning,
          icon: _remoteReady ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
        ),
      ],
      child: Responsive.constrainWidth(
        context,
        child: _isLoading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryOrange,
                  ),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildInfoBanner(),
                  const SizedBox(height: 16),
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildContactCard(),
                        const SizedBox(height: 16),
                        _buildSocialCard(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildPreviewCard(),
                  const SizedBox(height: 22),
                  _buildActions(),
                  const SizedBox(height: 32),
                ],
              ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 🧭 البانر التوضيحي
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryOrange.withValues(alpha: 0.12),
            AppTheme.primaryOrange.withValues(alpha: 0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.primaryOrange.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryOrange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: AppTheme.primaryOrange,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'روابط وهمية جاهزة للتعديل',
                  style: AppTheme.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'كل ما تعدّله هنا يظهر فوراً في تذييل الموقع (أيقونات التواصل وبيانات الاتصال). '
                  'استبدل الروابط الوهمية بروابط حساباتك الرسمية عند جاهزيتها.',
                  style: AppTheme.cairo(
                    fontSize: 12,
                    height: 1.6,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 8),
                _buildStatusChip(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip() {
    final ok = _remoteReady;
    final color = ok ? AppTheme.freshGreen : AppTheme.warning;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            ok ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              ok
                  ? 'متصل بقاعدة البيانات — الحفظ سحابي ويظهر لكل الزوار'
                  : 'حفظ محلي مؤقت — نفّذ ملف إعداد الجدول لتفعيل الحفظ السحابي',
              style: AppTheme.cairo(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ☎️ بطاقة بيانات التواصل
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildContactCard() {
    return _card(
      icon: Icons.contact_phone_rounded,
      iconColor: AppTheme.freshGreen,
      title: 'بيانات التواصل',
      subtitle: 'تظهر في التذييل وصفحات المساعدة للتواصل مع فريق المنصة',
      children: [
        _field(
          controller: _email,
          label: 'البريد الإلكتروني',
          hint: 'support@example.com',
          icon: Icons.alternate_email_rounded,
          keyboardType: TextInputType.emailAddress,
          validator: (v) {
            final t = v?.trim() ?? '';
            if (t.isEmpty) return null;
            if (!t.contains('@') || !t.contains('.')) {
              return 'البريد الإلكتروني غير صالح';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        _responsivePair(
          _field(
            controller: _phone,
            label: 'رقم الهاتف',
            hint: '+9665xxxxxxxx',
            icon: Icons.phone_rounded,
            keyboardType: TextInputType.phone,
          ),
          _field(
            controller: _whatsapp,
            label: 'رقم واتساب',
            hint: '+9665xxxxxxxx',
            icon: FontAwesomeIcons.whatsapp,
            keyboardType: TextInputType.phone,
          ),
        ),
        const SizedBox(height: 12),
        _responsivePair(
          _field(
            controller: _hours,
            label: 'ساعات الدعم',
            hint: 'يومياً من 9 صباحاً حتى 9 مساءً',
            icon: Icons.schedule_rounded,
          ),
          _field(
            controller: _address,
            label: 'العنوان',
            hint: 'الرياض، المملكة العربية السعودية',
            icon: Icons.location_on_rounded,
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 🔗 بطاقة الحسابات الاجتماعية
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildSocialCard() {
    return _card(
      icon: Icons.share_rounded,
      iconColor: const Color(0xFFDB2777),
      title: 'الحسابات الاجتماعية',
      subtitle: 'روابط الصفحات الرسمية التي تظهر كأيقونات في تذييل الموقع',
      children: [
        _socialField(
          controller: _instagram,
          label: 'إنستغرام',
          hint: 'https://instagram.com/username',
          icon: FontAwesomeIcons.instagram,
          color: const Color(0xFFE1306C),
        ),
        const SizedBox(height: 12),
        _socialField(
          controller: _tiktok,
          label: 'تيك توك',
          hint: 'https://tiktok.com/@username',
          icon: FontAwesomeIcons.tiktok,
          color: const Color(0xFF111827),
        ),
        const SizedBox(height: 12),
        _socialField(
          controller: _youtube,
          label: 'يوتيوب',
          hint: 'https://youtube.com/@channel',
          icon: FontAwesomeIcons.youtube,
          color: const Color(0xFFFF0000),
        ),
        const SizedBox(height: 12),
        _socialField(
          controller: _facebook,
          label: 'فيسبوك',
          hint: 'https://facebook.com/page',
          icon: FontAwesomeIcons.facebookF,
          color: const Color(0xFF1877F2),
        ),
        const SizedBox(height: 12),
        _socialField(
          controller: _x,
          label: 'إكس (تويتر)',
          hint: 'https://x.com/username',
          icon: FontAwesomeIcons.xTwitter,
          color: const Color(0xFF111827),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 👁️ معاينة مباشرة
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildPreviewCard() {
    return _card(
      icon: Icons.visibility_rounded,
      iconColor: const Color(0xFF2563EB),
      title: 'معاينة شكل التذييل',
      subtitle: 'هكذا ستظهر الأيقونات للزوار (تتحدث أثناء الكتابة)',
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderColor(context)),
          ),
          child: ValueListenableBuilder<SiteSettingsModel>(
            valueListenable: SiteSettingsService.notifier,
            builder: (context, live, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: live.socialLinks
                        .where((l) => l.isConfigured)
                        .map(_previewSocialButton)
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    live.contactEmail,
                    textAlign: TextAlign.center,
                    style: AppTheme.cairo(
                      fontSize: 12,
                      color: AppTheme.textPrimary(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${live.supportHours} • ${live.address}',
                    textAlign: TextAlign.center,
                    style: AppTheme.cairo(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'ملاحظة: المعاينة تعرض آخر نسخة محفوظة، وتتحدث بعد الحفظ.',
                    style: AppTheme.cairo(
                      fontSize: 10,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _previewSocialButton(SiteSocialLink link) {
    final color = _socialColor(context, link.key);
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Center(
        child: FaIcon(_socialIcon(link.key), size: 17, color: color),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 💾 أزرار الحفظ
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildActions() {
    return Wrap(
      spacing: 12,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: [
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: _isSaving ? null : _save,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_rounded),
            label: Text(
              _isSaving ? 'جارٍ الحفظ...' : 'حفظ وتحديث التذييل',
              style: AppTheme.cairo(
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: _isSaving ? null : _resetToDefaults,
            icon: const Icon(Icons.restart_alt_rounded),
            label: Text(
              'إعادة الروابط الوهمية',
              style: AppTheme.cairo(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textSecondary(context),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              side: BorderSide(color: AppTheme.borderColor(context)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // 🧩 عناصر مساعدة
  // ══════════════════════════════════════════════════════════════════════════
  Widget _card({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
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
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 21),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTheme.cairo(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: AppTheme.cairo(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          ...children,
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required dynamic icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: _fieldIcon(icon),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            isDense: true,
          ),
        ),
      ],
    );
  }

  Widget _socialField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required FaIconData icon,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            FaIcon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTheme.cairo(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.url,
          textDirection: TextDirection.ltr,
          validator: (v) {
            final t = v?.trim() ?? '';
            if (t.isEmpty) return null;
            if (!t.startsWith('http://') && !t.startsWith('https://')) {
              return 'يجب أن يبدأ الرابط بـ http:// أو https://';
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: SizedBox(
              width: 42,
              child: Center(child: FaIcon(icon, size: 16, color: color)),
            ),
            suffixIcon: IconButton(
              tooltip: 'فتح الرابط',
              icon: const Icon(
                Icons.open_in_new_rounded,
                size: 18,
                color: AppTheme.primaryOrange,
              ),
              onPressed: () => _openUrl(controller.text),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            isDense: true,
          ),
        ),
      ],
    );
  }

  Widget _responsivePair(Widget a, Widget b) {
    if (!Responsive.isDesktop(context)) {
      return Column(
        children: [a, const SizedBox(height: 12), b],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 12),
        Expanded(child: b),
      ],
    );
  }

  Widget _fieldIcon(dynamic icon) {
    if (icon is IconData) {
      return Icon(icon, color: AppTheme.primaryOrange);
    }
    if (icon is FaIconData) {
      return SizedBox(
        width: 44,
        child: Center(
          child: FaIcon(icon, size: 16, color: AppTheme.freshGreen),
        ),
      );
    }
    return const Icon(Icons.edit_rounded, color: AppTheme.primaryOrange);
  }

  FaIconData _socialIcon(String key) {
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

  Color _socialColor(BuildContext context, String key) {
    switch (key) {
      case 'instagram':
        return const Color(0xFFF472B6);
      case 'tiktok':
        return const Color(0xFF67E8F9);
      case 'youtube':
        return const Color(0xFFFF4D4D);
      case 'facebook':
        return const Color(0xFF60A5FA);
      case 'x':
        return AppTheme.textPrimary(context);
      default:
        return AppTheme.primaryOrange;
    }
  }

  Future<void> _openUrl(String raw) async {
    final url = raw.trim();
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('الرابط غير صالح', style: AppTheme.cairo()),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر فتح الرابط', style: AppTheme.cairo()),
          backgroundColor: AppTheme.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
