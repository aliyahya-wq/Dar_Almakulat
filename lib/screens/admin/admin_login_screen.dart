import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_brand.dart';
import '../../config/role_access.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_widgets.dart';
import '../../widgets/brand_logo.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'admin@daralmakulat.com');
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.elasticOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    try {
      final user = await context.read<AuthProvider>().login(
            _emailController.text.trim(),
            _passwordController.text,
          );

      if (!canAccessAdminDashboard(user)) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('هذا الحساب ليس حساب مدير إداري'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // بعد الدخول الناجح يبدأ الجميع من الصفحة الرئيسية،
      // وتظهر الروابط المناسبة لدوره في القائمة الجانبية.
      if (mounted) {
        AppRoutes.navigateToHome(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.padding(context, mobile: 24, tablet: 48),
              vertical: 20,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: () =>
                              AppRoutes.replaceTo(context, AppRoutes.home),
                          icon: const Icon(Icons.arrow_forward_ios, size: 16),
                          label: Text(
                            'موقع المستخدمين',
                            style: AppTheme.cairo(fontSize: 12),
                          ),
                        ),
                        const AdminThemeSelector(),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ScaleTransition(
                      scale: _scaleAnimation,
                      child: const BrandLogo(
                        size: 92,
                        showGoldBorder: true,
                        borderWidth: 2.0,
                        showGlow: true,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      '${AppBrand.name} — لوحة التحكم',
                      style: AppTheme.cairo(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'أدخل بيانات المدير للوصول للوحة التحكم',
                      style: AppTheme.cairo(
                        fontSize: 13.5,
                        color: AppTheme.textSecondary(context),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.left,
                            style: AppTheme.cairo(
                              color: AppTheme.textPrimary(context),
                            ),
                            decoration: InputDecoration(
                              labelText: 'البريد الإلكتروني',
                              hintText: 'admin@daralmakulat.com',
                              hintStyle: AppTheme.cairo(
                                color: AppTheme.textSecondary(context),
                              ),
                              prefixIcon: const Icon(Icons.email_outlined,
                                  color: AppTheme.primaryOrange),
                              filled: true,
                              fillColor: AppTheme.inputFill(context),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'أدخل البريد الإلكتروني';
                              }
                              if (!value.contains('@')) {
                                return 'البريد الإلكتروني غير صحيح';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            style: AppTheme.cairo(
                              color: AppTheme.textPrimary(context),
                            ),
                            decoration: InputDecoration(
                              labelText: 'كلمة المرور',
                              hintText: '••••••••',
                              hintStyle: AppTheme.cairo(
                                color: AppTheme.textSecondary(context),
                              ),
                              prefixIcon: const Icon(Icons.lock_outline,
                                  color: AppTheme.primaryOrange),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: AppTheme.textSecondary(context),
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                              filled: true,
                              fillColor: AppTheme.inputFill(context),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'أدخل كلمة المرور';
                              }
                              if (value.length < 6) {
                                return 'كلمة المرور قصيرة جداً';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _handleLogin,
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
                                      'دخول لوحة التحكم',
                                      style: AppTheme.cairo(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () =>
                                AppRoutes.replaceTo(context, AppRoutes.home),
                            child: Text(
                              'العودة للتطبيق',
                              style: AppTheme.cairo(
                                fontSize: 13,
                                color: AppTheme.textSecondary(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
