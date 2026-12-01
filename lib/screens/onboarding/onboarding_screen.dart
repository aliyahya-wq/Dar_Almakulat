import 'package:flutter/material.dart';

import '../../config/app_brand.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../services/device_recognition_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/brand_logo.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingPage> _pages = const [
    _OnboardingPage(
      icon: Icons.dinner_dining_rounded,
      title: 'سفرة تجمعنا بكل حب',
      description: 'استكشف وتذوق أشهى الأطباق العربية والمنزلية المعدّة بأيدي طهاة وعائلات تعشق فن الطهي الأصيل',
    ),
    _OnboardingPage(
      icon: Icons.volunteer_activism_rounded,
      title: 'شارك طعامك ووصفاتك',
      description: 'شارك وصفاتك وأسرار أطباقك مع المجتمع، لأن متعة وسعادة الطعام تكتمل عندما نتشاركه معاً',
    ),
    _OnboardingPage(
      icon: Icons.groups_rounded,
      title: 'تفاعل مع مجتمع الطهاة',
      description: 'تابع طهاتك المفضلين، قيّم الوصفات، وتبادل الخبرات والنصائح لنصنع معاً أشهى سفرة',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _navigateToHome();
    }
  }

  Future<void> _navigateToHome() async {
    // تسجيل المشاهدة محلياً وسحابياً عبر بصمة الجهاز وعنوان الـ IP
    await DeviceRecognitionService.registerDeviceOnboardingSeen(context: context);
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isShortScreen = size.height < 680;
    final isDark = AppTheme.isDark(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          width: size.width,
          height: size.height,
          decoration: BoxDecoration(
            gradient: AppTheme.backgroundGradientAdaptive(context),
          ),
          child: SafeArea(
            child: Responsive.constrainWidth(
              context,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const BrandLogo(
                              size: 36,
                              showGoldBorder: true,
                              borderWidth: 1.4,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              AppBrand.name,
                              style: AppTheme.cairo(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? AppBrand.goldBright
                                    : AppTheme.textPrimary(context),
                              ),
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: _navigateToHome,
                          child: Text(
                            'تخطي',
                            style: AppTheme.cairo(
                              fontSize: 14,
                              color: AppTheme.textSecondary(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _pages.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) {
                        return _buildPage(_pages[index], size, isFirst: index == 0);
                      },
                    ),
                  ),
                  _buildIndicator(isDark),
                  SizedBox(height: isShortScreen ? 16 : 28),
                  _buildNextButton(),
                  SizedBox(height: isShortScreen ? 20 : 36),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPage(_OnboardingPage page, Size size, {bool isFirst = false}) {
    final isShortScreen = size.height < 680;
    final isNarrow = size.width < 360;
    final boxSize = (size.width * 0.35).clamp(80.0, 150.0);
    final iconSize = boxSize * 0.5;
    final isDark = AppTheme.isDark(context);

    return Center(
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: isNarrow ? 24 : 36),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isFirst)
              BrandLogo(
                size: boxSize,
                showGoldBorder: true,
                borderWidth: 2.2,
                showGlow: true,
                glowColor: AppBrand.goldPrimary,
              )
            else
              Container(
                width: boxSize,
                height: boxSize,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.primaryOrange.withValues(alpha: 0.16)
                      : AppTheme.primaryOrangeSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  page.icon,
                  size: iconSize,
                  color: AppTheme.primaryOrange,
                ),
              ),
            SizedBox(height: isShortScreen ? 20 : 36),
            Text(
              isFirst ? 'أهلاً بك في ${AppBrand.name}' : page.title,
              textAlign: TextAlign.center,
              style: AppTheme.cairo(
                fontSize: isNarrow ? 20 : 23,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              page.description,
              textAlign: TextAlign.center,
              style: AppTheme.cairo(
                fontSize: isNarrow ? 14 : 15,
                color: AppTheme.textSecondary(context),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIndicator(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_pages.length, (index) {
        final isActive = index == _currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 28 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive
                ? AppTheme.primaryOrange
                : (isDark ? const Color(0xFF3F3F46) : const Color(0xFFE4E4E7)),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  Widget _buildNextButton() {
    final isLast = _currentPage == _pages.length - 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _onNext,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryOrange,
            foregroundColor: Colors.white,
            elevation: 3,
            shadowColor: AppTheme.primaryOrange.withValues(alpha: 0.35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isLast ? 'ابدأ الآن' : 'التالي',
                style: AppTheme.cairo(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                isLast ? Icons.check : Icons.arrow_forward,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage {
  final IconData icon;
  final String title;
  final String description;

  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.description,
  });
}
