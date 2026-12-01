import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'app_brand.dart';
import 'theme.dart';
import '../widgets/brand_logo.dart';

/// ============================================================================
/// إدارة رقم إصدار التطبيق والموقع (App Version Management)
/// ============================================================================
/// يوفر هذا الملف مصدراً حقيقياً وموحداً لرقم إصدار الموقع والتطبيق.
///
/// 📌 كيفية تغيير وتحديث رقم الإصدار عند التطوير المستمر:
/// 1) الطريقة القياسية (Flutter / Web / Android / iOS):
///    - افتح ملف `pubspec.yaml`
///    - عدّل سطر `version: X.Y.Z+N`
///      * X.Y.Z هو رقم الإصدار (مثلاً 1.0.1 أو 1.1.0)
///      * N هو رقم البناء التراكمي (مثلاً 2 أو 3)
///    - عند بناء الويب أو التطبيق سيتم قراءة هذا الرقم تلقائياً عبر `package_info_plus`.
///
/// 2) خيار التمرير أثناء أمر البناء (CI/CD أو سطر الأوامر):
///    flutter build web --release --build-name=1.0.1 --build-number=2
///    flutter build apk --release --build-name=1.0.1 --build-number=2
///
/// 3) الثوابت الاحتياطية (Fallback Constants) أدناه:
///    - تُستخدم كقيمة أولية ومصدر احتياطي فوري إذا تعذّرت قراءة المنصة لأي سبب.
/// ============================================================================
class AppVersion {
  AppVersion._();

  // ─── ثوابت الإصدار الحالي (قابلة للتعديل عند كل تحديث رئيسي) ───
  static const String fallbackVersion = '1.0.1';
  static const String fallbackBuildNumber = '2';
  static const String releaseDate = 'أكتوبر 2026';
  static const String releaseEnvironment = 'مستقر (Production)';

  // ─── المتغيرات الديناميكية المستخلصة من بيئة التشغيل الفعلية ───
  static String _version = fallbackVersion;
  static String _buildNumber = fallbackBuildNumber;
  static String _appName = AppBrand.name;
  static String _packageName = 'com.daralmakulat.app';
  static bool _isInitialized = false;

  /// تهيئة الإصدار في بدء تشغيل التطبيق
  static Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      if (packageInfo.version.isNotEmpty) {
        _version = packageInfo.version;
      }
      if (packageInfo.buildNumber.isNotEmpty) {
        _buildNumber = packageInfo.buildNumber;
      }
      if (packageInfo.appName.isNotEmpty) {
        _appName = packageInfo.appName;
      }
      if (packageInfo.packageName.isNotEmpty) {
        _packageName = packageInfo.packageName;
      }
      _isInitialized = true;
    } catch (e) {
      // استخدام القيم الاحتياطية بسلاسة دون التسبب في أي عطل
      _version = fallbackVersion;
      _buildNumber = fallbackBuildNumber;
      _isInitialized = true;
    }
  }

  // ─── Getters ───
  /// رقم الإصدار فقط (مثال: 1.0.1)
  static String get version => _version;

  /// رقم البناء فقط (مثال: 2)
  static String get buildNumber => _buildNumber;

  /// اسم التطبيق
  static String get appName => _appName;

  /// اسم الحزمة
  static String get packageName => _packageName;

  /// العرض المختصر للإصدار (مثال: v1.0.1)
  static String get displayVersion => 'v$_version';

  /// العرض الكامل مع رقم البناء (مثال: v1.0.1 (بناء 2))
  static String get fullVersion => 'v$_version (بناء $_buildNumber)';

  /// العرض مع البيئة
  static String get fullVersionWithEnv => '$displayVersion • $releaseEnvironment';

  /// سجل أبرز مميزات وتحديثات هذا الإصدار
  static const List<Map<String, String>> latestChanges = [
    {
      'title': 'تصميم وهوية بصرية عصرية خاصة بمشاركة الطعام',
      'description': 'ألوان دافئة مستوحاة من التوابل والأعشاب الطازجة مع تجربة استخدام جذابة وانسيابية.',
    },
    {
      'title': 'التعرف الذكي التلقائي على الأجهزة',
      'description': 'عرض الصفحات الترحيبية مرة واحدة لكل جهاز، والدخول المباشر للصفحة الرئيسية للأجهزة المعروفة.',
    },
    {
      'title': 'منظومة الأمان والتحقيق الجنائي الرقمي (SOC)',
      'description': 'مراقبة فورية للأنشطة الأمنية، واكتشاف محاولات الاختراق، وحماية متقدمة لقواعد بيانات Supabase.',
    },
    {
      'title': 'التوافق الشامل والريسبونسف العالي',
      'description': 'توافق تام مع مختلف شاشات الهواتف الذكية والأجهزة اللوحية وشاشات الكمبيوتر والمتصفحات.',
    },
  ];

  /// عرض نافذة تفاصيل الإصدار وسجل التحديثات
  static void showChangelogDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        title: Row(
          children: [
            const BrandLogo(size: 42, showGoldBorder: true, showGlow: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppBrand.name,
                    style: AppTheme.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary(ctx),
                    ),
                  ),
                  Text(
                    'معلومات الإصدار وسجل التحديثات',
                    style: AppTheme.cairo(
                      fontSize: 12,
                      color: AppTheme.textSecondary(ctx),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // شارة الإصدار والحالة
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryOrange.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.primaryOrange.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: AppTheme.freshGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          fullVersion,
                          style: AppTheme.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryOrange,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.freshGreen.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'أحدث إصدار نشط',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.freshGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // بيانات الإصدار
                _buildInfoRow(ctx, 'اسم المنصة', AppBrand.name),
                _buildInfoRow(ctx, 'تاريخ الإصدار', releaseDate),
                _buildInfoRow(ctx, 'بيئة التشغيل', releaseEnvironment),
                _buildInfoRow(ctx, 'حزمة التطبيق', _packageName),

                const Divider(height: 24),

                Text(
                  'أبرز ما تم تطويره في هذا الإصدار:',
                  style: AppTheme.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary(ctx),
                  ),
                ),
                const SizedBox(height: 8),

                ...latestChanges.map((change) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 4, left: 8),
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppTheme.freshGreen,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              change['title']!,
                              style: AppTheme.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary(ctx),
                              ),
                            ),
                            Text(
                              change['description']!,
                              style: AppTheme.cairo(
                                fontSize: 12,
                                color: AppTheme.textSecondary(ctx),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.primaryOrange,
            ),
            child: Text(
              'إغلاق',
              style: AppTheme.cairo(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTheme.cairo(
              fontSize: 12,
              color: AppTheme.textSecondary(context),
            ),
          ),
          Text(
            value,
            style: AppTheme.cairo(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary(context),
            ),
          ),
        ],
      ),
    );
  }
}
