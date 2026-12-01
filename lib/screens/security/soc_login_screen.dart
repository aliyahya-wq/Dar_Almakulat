import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_brand.dart';
import '../../config/role_access.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/security_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/soc/soc_widgets.dart';

/// ════════════════════════════════════════════════════════════════════════════
/// بوابة الدخول المأمونة لمركز التحقيق الأمني (SOC Login)
/// - مصادقة حقيقية عبر AuthProvider / Supabase (بدون حساب تجريبي)
/// - التحقق من الدور بعد نجاح الدخول فقط
/// - التوجه دائماً إلى الصفحة الرئيسية، ثم تظهر روابط الدور المناسبة
/// - مشترك في منتقي المظهر مع بقية الصفحات (نهاري / ليلي / تلقائي)
/// ════════════════════════════════════════════════════════════════════════════
class SocLoginScreen extends StatefulWidget {
  const SocLoginScreen({super.key});

  @override
  State<SocLoginScreen> createState() => _SocLoginScreenState();
}

class _SocLoginScreenState extends State<SocLoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _codeCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  static String _friendlyError(Object e) {
    final text = e.toString();
    if (text.contains('mfa_required')) {
      return 'هذا الحساب يتطلب تحققاً ثنائياً (MFA) قبل الدخول';
    }
    if (text.contains('reauth_required') || text.contains('reauthentication_needed')) {
      return 'مطلوب إعادة مصادقة حديثة؛ استخدم زر «إعادة المصادقة» ثم حاول مجدداً';
    }
    if (text.contains('rate_limit_exceeded')) {
      return 'تجاوزت عدد المحاولات المسموح بها؛ انتظر قليلاً ثم حاول مجدداً';
    }
    return text.replaceAll('Exception: ', '');
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: AppTheme.cairo(color: Colors.white)),
        backgroundColor: AppTheme.error,
      ),
    );
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final auth = context.read<AuthProvider>();

    try {
      final user = await auth.login(
        _emailCtrl.text.trim(),
        _passwordCtrl.text,
      );

      // لا يُسجّل أي تدقيق أمني إلا بعد التحقق الفعلي من الدور.
      if (!canAccessSoc(user)) {
        await auth.recordAccessDenied('/soc');
        if (!mounted) return;
        setState(() => _isLoading = false);
        _showError('هذا الحساب غير مُخوّل لمركز التحقيق الأمني');
        return;
      }

      // بوابة MFA: لا يُسمح بدخول SOC بمستوى ضمان aal1.
      if (auth.assuranceLevel != 'aal2') {
        if (!mounted) return;
        setState(() => _isLoading = false);
        final factors = await auth.verifiedMfaFactorIds();
        if (!mounted) return;
        final passed = await _showMfaGate(factors);
        if (passed != true) return;
      }

      final auditError = auth.lastAuditError;
      if (auditError != null) _showError(auditError);

      if (!mounted) return;
      // توثيق الدخول بعد نجاح المصادقة والتحقق من الصلاحية.
      await context.read<SecurityProvider>().logInvestigatorAudit(
            action: 'soc_login',
            resourceType: 'auth_session',
            resourceId: user!.id,
            details: {
              'method': 'Supabase_Auth + MFA',
              'role': user.role,
              'redirect': AppRoutes.home,
            },
          );

      if (!mounted) return;
      AppRoutes.navigateToHome(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError('تعذّر تسجيل الدخول: ${_friendlyError(e)}');
    }
  }

  /// نافذة تحقق إلزامية: تستخدم عاملاً مُسجَّلاً أو تسجّل عاملاً جديداً.
  Future<bool?> _showMfaGate(List<String> factors) async {
    final auth = context.read<AuthProvider>();
    String factorId = factors.isNotEmpty ? factors.first : '';
    String? secret;
    String? challengeId;
    String? error;
    bool busy = false;
    final enrollmentNeeded = factors.isEmpty;

    if (enrollmentNeeded) {
      try {
        final draft = await auth.enrollMfa();
        factorId = draft['factor_id'] as String;
        secret = draft['secret'] as String?;
      } catch (e) {
        _showError('تعذر بدء تسجيل التحقق الثنائي: ${_friendlyError(e)}');
        return false;
      }
    }

    if (!mounted) return false;

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          backgroundColor: AppTheme.cardColor(ctx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.verified_user_outlined, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      enrollmentNeeded
                          ? 'تسجيل التحقق الثنائي (MFA)'
                          : 'التحقق الثنائي مطلوب',
                      style: AppTheme.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(ctx),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  enrollmentNeeded
                      ? 'أضف هذا السر إلى تطبيق المصادقة ثم أدخل الرمز المكوّن من 6 أرقام. '
                          'يُعرض السر مرة واحدة فقط ولا يُخزَّن في التطبيق.'
                      : 'أدخل الرمز الحالي من تطبيق المصادقة للمتابعة إلى مركز التحقيق.',
                  style: AppTheme.cairo(
                    fontSize: 12,
                    color: SocColors.muted(ctx),
                    height: 1.6,
                  ),
                ),
                if (secret != null) ...[
                  const SizedBox(height: 12),
                  SelectableText(
                    secret,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: _codeCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: 'الرمز المكوّن من 6 أرقام',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: TextStyle(color: AppTheme.error, fontSize: 12)),
                ],
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text('إلغاء', style: AppTheme.cairo(fontSize: 12)),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: busy
                          ? null
                          : () async {
                              if (_codeCtrl.text.trim().length != 6) return;
                              setDialogState(() {
                                busy = true;
                                error = null;
                              });
                              try {
                                challengeId = await auth.createMfaChallenge(factorId);
                                if (enrollmentNeeded) {
                                  await auth.confirmMfaEnrollment(
                                    factorId: factorId,
                                    challengeId: challengeId!,
                                    code: _codeCtrl.text.trim(),
                                  );
                                } else {
                                  await auth.verifyMfa(
                                    factorId: factorId,
                                    challengeId: challengeId!,
                                    code: _codeCtrl.text.trim(),
                                  );
                                }
                                if (ctx.mounted) Navigator.pop(ctx, true);
                              } catch (e) {
                                setDialogState(() {
                                  busy = false;
                                  error = _friendlyError(e);
                                });
                              }
                            },
                      child: Text(busy ? 'جارٍ التحقق…' : 'تحقق ومتابعة'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// إرسال رمز إعادة مصادقة إلى بريد الحساب الحالي ثم التحقق منه.
  Future<void> _handleReauthentication() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      _showError('أدخل البريد الإلكتروني أولاً');
      return;
    }
    try {
      setState(() => _isLoading = true);
      await context.read<AuthProvider>().requestReauthentication();
      if (!mounted) return;
      final token = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          final tokenCtrl = TextEditingController();
          return Dialog(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'أدخل رمز إعادة المصادقة المرسل إلى بريدك',
                    style: AppTheme.cairo(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: tokenCtrl),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, tokenCtrl.text.trim()),
                    child: const Text('تأكيد'),
                  ),
                ],
              ),
            ),
          );
        },
      );
      if (token != null && token.isNotEmpty && mounted) {
        await context.read<AuthProvider>().confirmReauthenticationOtp(
              email: email,
              token: token,
            );
      }
    } catch (e) {
      _showError('إعادة المصادقة: ${_friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = SocColors.accent(context);
    final isDesktop = Responsive.isDesktop(context);
    final isTablet = Responsive.isTablet(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        body: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _GridPainter(
                  lineColor: accent.withValues(
                    alpha: SocColors.isDark(context) ? 0.10 : 0.07,
                  ),
                  backgroundColor: AppTheme.scaffoldBackground(context),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildTopBar(accent),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: isDesktop
                              ? 24
                              : isTablet
                              ? 40
                              : 18,
                          vertical: 24,
                        ),
                        child: FadeTransition(
                          opacity: _fadeAnim,
                          child: SlideTransition(
                            position: _slideAnim,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 470),
                              child: _buildLoginCard(accent),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _buildFooter(accent),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        border: Border(
          bottom: BorderSide(color: AppTheme.borderColor(context)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'الصفحة الرئيسية',
            icon: Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppTheme.textPrimary(context),
            ),
            onPressed: () => AppRoutes.replaceTo(context, AppRoutes.home),
          ),
          const SizedBox(width: 6),
          const BrandLogo(size: 32, showGoldBorder: true),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'SOC | ${AppBrand.name}',
              style: AppTheme.cairo(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary(context),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SocThemeSelector(),
          const SizedBox(width: 8),
          SocStatusPill(
            label: 'اتصال مشفّر',
            status: SocStatus.success,
            icon: Icons.lock_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCard(Color accent) {
    return SocSectionCard(
      padding: const EdgeInsets.all(28),
      accent: accent,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(accent),
            const SizedBox(height: 24),
            _buildSeparationNotice(),
            const SizedBox(height: 22),
            _fieldLabel('البريد الإلكتروني الأمني', 'Security Email'),
            const SizedBox(height: 8),
            _emailField(accent),
            const SizedBox(height: 16),
            _fieldLabel('كلمة المرور', 'Password'),
            const SizedBox(height: 8),
            _passwordField(accent),
            const SizedBox(height: 24),
            _loginButton(accent),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _isLoading ? null : _handleReauthentication,
                icon: Icon(Icons.lock_reset_rounded, size: 15, color: accent),
                label: Text(
                  'إعادة المصادقة (Reauth)',
                  style: AppTheme.cairo(fontSize: 11, color: accent),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'يُقبل حساب المدير الأمني أو المحقق أو المدير العام المخوّل بعد التحقق الثنائي. بعد الدخول ستفتح الصفحة الرئيسية مع روابط دورك.',
              textAlign: TextAlign.center,
              style: AppTheme.cairo(
                fontSize: 11,
                color: SocColors.muted(context),
                height: 1.6,
              ),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () => AppRoutes.replaceTo(context, AppRoutes.home),
              icon: Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: SocColors.muted(context),
              ),
              label: Text(
                'العودة إلى تطبيق المستخدمين',
                style: AppTheme.cairo(
                  fontSize: 12,
                  color: SocColors.muted(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Color accent) {
    return Column(
      children: [
        Container(
          width: 78,
          height: 78,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent.withValues(alpha: 0.12),
            border: Border.all(
              color: accent.withValues(alpha: 0.65),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.20),
                blurRadius: 22,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(Icons.security_rounded, size: 40, color: accent),
        ),
        const SizedBox(height: 16),
        Text(
          'مركز التحقيق الأمني — ${AppBrand.name}',
          textAlign: TextAlign.center,
          style: AppTheme.cairo(
            fontSize: 19,
            fontWeight: FontWeight.w900,
            color: AppTheme.textPrimary(context),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Security Operations Center (SOC · DFIR)',
          style: AppTheme.cairo(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: accent,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'بوابة الدخول المأمونة للمدير الأمني وضباط التحليل الجنائي الرقمي',
          textAlign: TextAlign.center,
          style: AppTheme.cairo(
            fontSize: 11.5,
            color: SocColors.muted(context),
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildSeparationNotice() {
    final success = SocColors.success(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: success.withValues(
          alpha: SocColors.isDark(context) ? 0.08 : 0.10,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: success.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, size: 17, color: success),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'صلاحيات هذا المركز منفصلة عن لوحة الإدارة، وتُتحقق من دور الحساب بعد المصادقة.',
              style: AppTheme.cairo(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: success,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String arabic, String english) {
    return Row(
      children: [
        Text(
          arabic,
          style: AppTheme.cairo(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary(context),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '($english)',
          style: AppTheme.cairo(fontSize: 10, color: SocColors.faint(context)),
        ),
      ],
    );
  }

  InputDecoration _decoration(Color accent, IconData icon, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTheme.cairo(fontSize: 12, color: SocColors.faint(context)),
      filled: true,
      fillColor: AppTheme.inputFill(context),
      prefixIcon: Icon(icon, color: accent, size: 19),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppTheme.borderColor(context)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: accent, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.error, width: 1.6),
      ),
    );
  }

  Widget _emailField(Color accent) {
    return TextFormField(
      controller: _emailCtrl,
      keyboardType: TextInputType.emailAddress,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
      style: AppTheme.cairo(fontSize: 13, color: AppTheme.textPrimary(context)),
      decoration: _decoration(
        accent,
        Icons.badge_outlined,
        'sec-admin@daralmakulat.com',
      ),
      validator: (value) {
        final email = value?.trim() ?? '';
        if (email.isEmpty) return 'أدخل البريد الإلكتروني';
        if (!email.contains('@')) return 'البريد الإلكتروني غير صحيح';
        return null;
      },
    );
  }

  Widget _passwordField(Color accent) {
    return TextFormField(
      controller: _passwordCtrl,
      obscureText: _obscurePassword,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
      style: AppTheme.cairo(fontSize: 13, color: AppTheme.textPrimary(context)),
      decoration: _decoration(accent, Icons.lock_outline, '••••••••').copyWith(
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: SocColors.muted(context),
            size: 19,
          ),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'أدخل كلمة المرور';
        return null;
      },
    );
  }

  Widget _loginButton(Color accent) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleLogin,
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: SocColors.onAccent(context),
          disabledBackgroundColor: SocColors.accentDim(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: _isLoading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: SocColors.onAccent(context),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.fingerprint_rounded, size: 21),
                  const SizedBox(width: 10),
                  Text(
                    'تسجيل الدخول والانتقال للرئيسية',
                    style: AppTheme.cairo(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: SocColors.onAccent(context),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildFooter(Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        border: Border(top: BorderSide(color: AppTheme.borderColor(context))),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 16,
        runSpacing: 6,
        children: [
          _statusDot(SocColors.success(context), 'الشبكة آمنة'),
          _statusDot(accent, 'التشفير نشط'),
          _statusDot(SocColors.medium(context), 'الوصول مقيد بالدور'),
        ],
      ),
    );
  }

  Widget _statusDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 6),
            ],
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTheme.cairo(fontSize: 10, color: SocColors.muted(context)),
        ),
      ],
    );
  }
}

class _GridPainter extends CustomPainter {
  final Color lineColor;
  final Color backgroundColor;

  const _GridPainter({required this.lineColor, required this.backgroundColor});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = backgroundColor);
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;

    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor ||
      oldDelegate.backgroundColor != backgroundColor;
}
