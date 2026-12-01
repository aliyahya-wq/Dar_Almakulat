import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_brand.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/device_recognition_service.dart';
import '../../widgets/brand_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 0.8, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
    _initApp();
  }

  Future<void> _initApp() async {
    final auth = context.read<AuthProvider>();

    // انتظر حتى يكتمل التهيئة أو يُغلق المكوّن
    while (mounted && !auth.initialized) {
      await Future.delayed(const Duration(milliseconds: 50));
    }

    // انتظر الانتهاء من الأنيميشن على الأقل
    if (mounted) {
      await Future.delayed(const Duration(milliseconds: 500));
    }

    if (!mounted) return;

    // رابط وصفة مُشارك (?recipe=<id>) → فتح الوصفة مباشرة
    if (kIsWeb) {
      final sharedRecipeId = Uri.base.queryParameters['recipe'];
      if (sharedRecipeId != null && sharedRecipeId.trim().isNotEmpty) {
        Navigator.pushReplacementNamed(
          context,
          AppRoutes.recipeDetail,
          arguments: {'recipeId': sharedRecipeId.trim()},
        );
        return;
      }
      final fragment = Uri.base.fragment;
      if (fragment.isNotEmpty &&
          fragment != '/' &&
          fragment != '/splash' &&
          fragment != '/home') {
        final cleanFragment =
            fragment.startsWith('/') ? fragment : '/$fragment';
        if (AppRoutes.routes.containsKey(cleanFragment)) {
          Navigator.pushReplacementNamed(context, cleanFragment);
          return;
        }
      }
    }

    // مستخدم مسجّل الدخول → الصفحة الرئيسية مباشرة (لا تعرض الواجهات الترحيبية)
    if (auth.isLoggedIn) {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
      return;
    }

    // فحص ذكي متعدد الطبقات للجهاز والشبكة (Local + Fingerprint + IP + Supabase Cloud)
    // لضمان عرض الواجهات الترحيبية مرة واحدة فقط لكل شخص وجهاز حتى عند مسح الذاكرة أو التصفح الخفي
    final hasSeenOnboarding =
        await DeviceRecognitionService.hasDeviceSeenOnboarding(context: context);

    if (!mounted) return;

    if (hasSeenOnboarding) {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
      return;
    }

    // أول دخول للجهاز → عرض الواجهات الترحيبية لمرة واحدة فقط
    Navigator.pushReplacementNamed(context, AppRoutes.onboarding);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppBrand.obsidianBlack,
        body: Container(
          width: size.width,
          height: size.height,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.15,
              colors: [
                Color(0xFF1D150A),
                Color(0xFF0A0805),
                AppBrand.obsidianBlack,
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // خلفية خفيفة بشعار دار المأكولات تتلاشى بنعومة مع التدرج الداكن
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: ShaderMask(
                      shaderCallback: (rect) => const RadialGradient(
                        colors: [
                          Color(0x16FFFFFF),
                          Color(0x00FFFFFF),
                        ],
                        stops: [0.2, 0.9],
                      ).createShader(rect),
                      blendMode: BlendMode.dstIn,
                      child: ClipOval(
                        child: Image.asset(
                          AppBrand.logoAssetWebp,
                          width: size.shortestSide * 1.05,
                          height: size.shortestSide * 1.05,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 3),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: const BrandLogo(
                        size: 164,
                        showGoldBorder: true,
                        borderWidth: 2.2,
                        showGlow: true,
                        glowColor: AppBrand.goldPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  SlideTransition(
                    position: _slideAnimation,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: Column(
                        children: [
                          Text(
                            AppBrand.name,
                            style: AppTheme.cairo(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              color: AppBrand.goldBright,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              AppBrand.tagline,
                              textAlign: TextAlign.center,
                              style: AppTheme.cairo(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(flex: 3),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(
                        color: AppBrand.goldPrimary.withValues(alpha: 0.9),
                        strokeWidth: 3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
