import 'package:flutter/material.dart';

/// نظام التصميم المتجاوب الشامل لتطبيق دار المأكولات
/// يدعم جميع فئات الهواتف (الصغيرة، القياسية، الكبيرة/بلس) والأجهزة اللوحية وشاشات الحواسيب
class Responsive {
  /// هاتف صغير جداً (عرض أقل من 360 مثل iPhone SE 1st أو أجهزة أندرويد الاقتصادية)
  static bool isSmallPhone(BuildContext context) =>
      MediaQuery.of(context).size.width < 360;

  /// هاتف قياسي متوسط (360 إلى 420 مثل iPhone 13/14/15/16 أو Galaxy S22/S23)
  static bool isMediumPhone(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return w >= 360 && w < 420;
  }

  /// هاتف كبير أو فئة بلس / ماكس (420 إلى 600 مثل iPhone Pro Max أو Galaxy Ultra)
  static bool isLargePhone(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return w >= 420 && w < 600;
  }

  /// جميع الهواتف
  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 600;

  /// الأجهزة اللوحية والهواتف القابلة للطي في وضع الفتح
  static bool isTablet(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return w >= 600 && w < 1024;
  }

  /// شاشات سطح المكتب والويب
  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= 1024;

  static double screenWidth(BuildContext context) =>
      MediaQuery.of(context).size.width;

  static double screenHeight(BuildContext context) =>
      MediaQuery.of(context).size.height;

  /// اختيار قيمة متجاوبة حسب حجم الشاشة
  static T value<T>(BuildContext context, {
    required T mobile,
    T? smallMobile,
    T? tablet,
    T? desktop,
  }) {
    final w = screenWidth(context);
    if (w >= 1024) return desktop ?? tablet ?? mobile;
    if (w >= 600) return tablet ?? mobile;
    if (w < 360) return smallMobile ?? mobile;
    return mobile;
  }

  /// حجم خط متجاوب يمنع تكسر النصوص على الهواتف الصغيرة
  static double fontSize(BuildContext context, {
    required double mobile,
    double? smallMobile,
    double? tablet,
    double? desktop,
  }) {
    final w = screenWidth(context);
    if (w >= 1024) return desktop ?? tablet ?? mobile * 1.2;
    if (w >= 600) return tablet ?? mobile * 1.1;
    if (w < 360) return smallMobile ?? (mobile * 0.90).clamp(9.0, 36.0);
    return mobile;
  }

  /// هوامش وحشوات داخلية متجاوبة تحافظ على المساحة في الهواتف الصغيرة
  static double padding(BuildContext context, {
    double mobile = 16,
    double? smallMobile,
    double? tablet,
    double? desktop,
  }) {
    final w = screenWidth(context);
    if (w >= 1024) return desktop ?? tablet ?? mobile * 1.5;
    if (w >= 600) return tablet ?? mobile * 1.25;
    if (w < 360) return smallMobile ?? (mobile * 0.75).clamp(8.0, 16.0);
    return mobile;
  }

  static double horizontalPadding(BuildContext context) => padding(context);

  static double verticalPadding(BuildContext context) => padding(context) * 0.75;

  /// عدد أعمدة الشبكات مع مراعاة الهواتف الضيقة والأجهزة اللوحية
  static int gridCrossAxisCount(BuildContext context, {
    int? smallMobile,
    int mobile = 2,
    int? tablet,
    int? desktop,
  }) {
    final w = screenWidth(context);
    if (w >= 1200) return desktop ?? 4;
    if (w >= 1024) return desktop ?? 3;
    if (w >= 600) return tablet ?? 3;
    if (w < 330) return smallMobile ?? 1;
    return mobile;
  }

  /// نسبة العرض للارتفاع لبطاقات الشبكة - تمنح ارتفاعاً كافياً للبطاقات في الهواتف الصغيرة لمنع الـ Overflow
  static double gridChildAspectRatio(BuildContext context, {
    double mobile = 0.75,
    double? smallMobile,
    double? tablet,
    double? desktop,
  }) {
    final w = screenWidth(context);
    if (w >= 1024) return desktop ?? tablet ?? 0.85;
    if (w >= 600) return tablet ?? 0.80;
    if (w < 360) return smallMobile ?? (mobile * 0.90);
    if (w < 400) return mobile * 0.95;
    return mobile;
  }

  /// أقصى عرض لمحتوى الشاشات لضمان التناسق على التابلت والحاسوب
  static double maxContentWidth(BuildContext context) {
    final w = screenWidth(context);
    if (w >= 1024) return 900;
    if (w >= 600) return 600;
    return w;
  }

  /// توسيط وتقييد العرض لشاشات التابلت والكمبيوتر لتبدو كصفحة احترافية
  static Widget constrainWidth(BuildContext context, {
    required Widget child,
    double? maxWidth,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth ?? maxContentWidth(context)),
        child: child,
      ),
    );
  }

  static double iconSize(BuildContext context, {double mobile = 24, double? tablet}) {
    final w = screenWidth(context);
    if (w >= 600) return tablet ?? mobile * 1.2;
    if (w < 360) return mobile * 0.9;
    return mobile;
  }

  static double avatarRadius(BuildContext context, {double mobile = 30, double? tablet}) {
    final w = screenWidth(context);
    if (w >= 600) return tablet ?? mobile * 1.3;
    if (w < 360) return mobile * 0.85;
    return mobile;
  }
}
