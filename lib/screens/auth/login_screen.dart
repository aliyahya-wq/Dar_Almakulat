import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_brand.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/brand_logo.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoading = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _animController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _animController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'الرجاء إدخال البريد الإلكتروني';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'الرجاء إدخال بريد إلكتروني صحيح';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'الرجاء إدخال كلمة المرور';
    }
    if (value.length < 6) {
      return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
    }
    return null;
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await context.read<AuthProvider>().login(
        _emailController.text.trim(),
        _passwordController.text,
      );

      if (!mounted) return;

      AppRoutes.navigateToHome(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            textAlign: TextAlign.center,
            style: AppTheme.cairo(fontSize: 14, color: Colors.white),
          ),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDark = AppTheme.isDark(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(
          children: [
            Container(
              height: size.height,
              decoration: BoxDecoration(
                gradient: AppTheme.backgroundGradientAdaptive(context),
              ),
            ),
            // لمسة خلفية ذهبية خفيفة مستوحاة من هوية دار المأكولات
            Positioned(
              top: -size.width * 0.25,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: size.width * 1.1,
                    height: size.width * 0.9,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppBrand.goldPrimary.withValues(alpha: isDark ? 0.14 : 0.08),
                          AppBrand.goldPrimary.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (isDark)
              Positioned(
                top: 24,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: ShaderMask(
                      shaderCallback: (rect) => const RadialGradient(
                        colors: [
                          Color(0x14FFFFFF),
                          Color(0x00FFFFFF),
                        ],
                        stops: [0.2, 0.9],
                      ).createShader(rect),
                      blendMode: BlendMode.dstIn,
                      child: ClipOval(
                        child: Image.asset(
                          AppBrand.logoAssetWebp,
                          width: 280,
                          height: 280,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            SizedBox(
              height: size.height,
              child: SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                        minHeight: size.height - MediaQuery.of(context).padding.top),
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: Responsive.padding(context, mobile: 20, tablet: 40),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(height: size.height * 0.06),
                              _buildHeader(),
                              SizedBox(height: size.height * 0.04),
                              _buildFormCard(),
                              SizedBox(height: size.height * 0.03),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final avatarSize = Responsive.screenWidth(context) < 400 ? 86.0 : 108.0;
    final titleSize = Responsive.fontSize(context, mobile: 28, tablet: 32);
    final subtitleSize = Responsive.fontSize(context, mobile: 16, tablet: 17);
    return Column(
      children: [
        GestureDetector(
          onLongPress: () {
            Navigator.pushNamed(context, AppRoutes.adminLogin);
          },
          child: BrandLogo(
            size: avatarSize,
            showGoldBorder: true,
            borderWidth: 2.0,
            showGlow: true,
            glowColor: AppBrand.goldPrimary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          AppBrand.name,
          style: AppTheme.cairo(
            fontSize: titleSize,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary(context),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'أهلاً بك مجدداً!',
          style: AppTheme.cairo(
            fontSize: subtitleSize,
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard() {
    final cardPadding = Responsive.padding(context, mobile: 20, tablet: 32);
    final formWidth = Responsive.maxContentWidth(context);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: formWidth),
        child: Container(
          padding: EdgeInsets.all(cardPadding),
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.borderColor(context)),
            boxShadow: AppTheme.isDark(context)
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    )
                  ]
                : AppTheme.cardShadow,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'تسجيل الدخول',
                  textAlign: TextAlign.center,
                  style: AppTheme.cairo(
                    fontSize: Responsive.fontSize(context, mobile: 22, tablet: 24),
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 24),
                _buildTextField(
                  controller: _emailController,
                  label: 'البريد الإلكتروني',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                ),
                const SizedBox(height: 16),
                _buildPasswordField(),
                const SizedBox(height: 8),
                _buildRememberMeRow(),
                const SizedBox(height: 24),
                _buildLoginButton(),
                const SizedBox(height: 16),
                _buildForgotPasswordLink(),
                Divider(color: AppTheme.borderColor(context), height: 32),
                _buildRegisterLink(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
      style: AppTheme.cairo(fontSize: 15, color: AppTheme.textPrimary(context)),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppTheme.oliveGreen, size: 22),
      ),
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      validator: _validatePassword,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
      style: AppTheme.cairo(fontSize: 15, color: AppTheme.textPrimary(context)),
      decoration: InputDecoration(
        labelText: 'كلمة المرور',
        prefixIcon: Icon(Icons.lock_outline, color: AppTheme.oliveGreen, size: 22),
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: AppTheme.textSecondary(context),
            size: 22,
          ),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        ),
      ),
    );
  }

  Widget _buildRememberMeRow() {
    return Row(
      children: [
        Expanded(
          child: CheckboxListTile(
              value: _rememberMe,
              onChanged: (val) => setState(() => _rememberMe = val ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                'تذكرني',
                style: AppTheme.cairo(
                  fontSize: 14,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ),
        ),
      ],
    );
  }

  Widget _buildLoginButton() {
    final btnHeight = Responsive.screenWidth(context) < 400 ? 48.0 : 54.0;
    return Container(
      height: btnHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: AppTheme.orangeGradient,
        boxShadow: AppTheme.buttonShadow,
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _login,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                'تسجيل الدخول',
                style: AppTheme.cairo(
                  fontSize: Responsive.fontSize(context, mobile: 17, tablet: 18),
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _buildForgotPasswordLink() {
    return TextButton(
      onPressed: () {
        Navigator.pushNamed(context, AppRoutes.forgotPassword);
      },
      child: Text(
        'نسيت كلمة المرور؟',
        style: AppTheme.cairo(
          color: AppTheme.oliveGreen,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildRegisterLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'ليس لديك حساب؟',
          style: AppTheme.cairo(
            color: AppTheme.textSecondary(context),
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () {
            Navigator.pushReplacementNamed(context, AppRoutes.register);
          },
          child: Text(
            'إنشاء حساب',
            style: AppTheme.cairo(
              color: AppTheme.primaryOrange,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
