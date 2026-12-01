import 'package:flutter/material.dart';
import '../config/app_brand.dart';
import '../config/theme.dart';
import '../models/app_release.dart';
import '../services/app_release_service.dart';
import '../utils/responsive.dart';
import 'brand_logo.dart';

/// ============================================================================
/// نافذة وبنر تحميل تطبيق الهاتف (App Download Modal & Banner)
/// ============================================================================
class AppDownloadDialog extends StatefulWidget {
  final String source;

  const AppDownloadDialog({
    super.key,
    this.source = 'web_home',
  });

  static Future<void> show(BuildContext context, {String source = 'web_home'}) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AppDownloadDialog(source: source),
    );
  }

  @override
  State<AppDownloadDialog> createState() => _AppDownloadDialogState();
}

class _AppDownloadDialogState extends State<AppDownloadDialog> {
  AppReleaseModel? _release;
  bool _isLoading = true;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _fetchReleaseInfo();
  }

  Future<void> _fetchReleaseInfo() async {
    final release = await AppReleaseService.getActiveRelease();
    if (mounted) {
      setState(() {
        _release = release;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleDownload() async {
    if (_release == null || _isDownloading) return;

    setState(() => _isDownloading = true);

    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    // تسجيل التحميل الحقيقي وبدء التنزيل
    await AppReleaseService.startAppDownload(
      context,
      fileUrl: _release!.fileUrl,
      releaseId: _release!.id,
      source: widget.source,
    );

    if (mounted) {
      setState(() {
        _isDownloading = false;
        if (_release != null) {
          _release = _release!.copyWith(downloadCount: _release!.downloadCount + 1);
        }
      });

      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'بدأ تحميل تطبيق ${AppBrand.name} (APK) بنجاح!',
                  style: AppTheme.cairo(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.freshGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

      nav.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rel = _release ?? AppReleaseModel.defaultRelease();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: AppTheme.cardColor(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        elevation: 16,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _isLoading
                ? const SizedBox(
                    height: 200,
                    child: Center(
                      child: CircularProgressIndicator(color: AppTheme.primaryOrange),
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ─── شعار وعنوان التحميل ───
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const BrandLogo(
                            size: 56,
                            showGoldBorder: true,
                            borderWidth: 1.8,
                            showGlow: true,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'تحميل تطبيق الهاتف',
                                        style: AppTheme.cairo(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.textPrimary(context),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppTheme.freshGreen.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'APK مجاني',
                                        style: AppTheme.cairo(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.freshGreen,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'تطبيق ${AppBrand.name} لهواتف أندرويد',
                                  style: AppTheme.cairo(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // ─── بطاقة إحصائيات ومعلومات التطبيق ───
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.scaffoldBackground(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.borderColor(context),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildSpecItem(context, Icons.verified_outlined, 'الإصدار', 'v${rel.version}'),
                                _buildSpecItem(context, Icons.sd_storage_outlined, 'الحجم', rel.fileSizeDisplay),
                                _buildSpecItem(context, Icons.phone_android_rounded, 'النظام', 'Android 6.0+'),
                              ],
                            ),
                            const Divider(height: 18),
                            // شارة عدد التحميلات الحقيقية
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.local_fire_department_rounded,
                                  color: AppTheme.primaryOrange,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'إجمالي التحميلات الحقيقية: ',
                                  style: AppTheme.cairo(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryOrange.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${rel.downloadCount} تحميلة',
                                    style: AppTheme.cairo(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primaryOrange,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ─── مميزات التطبيق ───
                      _buildFeatureRow(context, Icons.bolt_rounded, 'سرعة استجابة فائقة وتصفح انسيابي لكافة الوصفات'),
                      _buildFeatureRow(context, Icons.notifications_active_outlined, 'إشعارات لحظية للتعليقات، المتابعين، والوصفات الجديدة'),
                      _buildFeatureRow(context, Icons.camera_alt_outlined, 'التقاط ومشاركة صور وصفاتك المنزلية مباشرة من الكاميرا'),
                      _buildFeatureRow(context, Icons.offline_pin_outlined, 'حفظ الوصفات وتصفح المكونات وطريقة التحضير بدون إنترنت'),

                      const SizedBox(height: 20),

                      // ─── زر التحميل الرئيسي ───
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _isDownloading ? null : _handleDownload,
                          icon: _isDownloading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.download_rounded, size: 22),
                          label: Text(
                            _isDownloading ? 'جاري بدء التحميل...' : 'تحميل التطبيق الآن (APK مباشر)',
                            style: AppTheme.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryOrange,
                            foregroundColor: Colors.white,
                            elevation: 3,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'إلغاء والعودة للموقع',
                          style: AppTheme.cairo(
                            fontSize: 13,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpecItem(BuildContext context, IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 18, color: AppTheme.primaryOrange),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTheme.cairo(fontSize: 11, color: AppTheme.textSecondary(context)),
        ),
        Text(
          value,
          style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context)),
        ),
      ],
    );
  }

  Widget _buildFeatureRow(BuildContext context, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppTheme.freshGreen),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTheme.cairo(fontSize: 12, color: AppTheme.textPrimary(context), height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

/// بنر إعلاني جذاب لتحميل التطبيق يظهر داخل صفحات الموقع
class AppDownloadBanner extends StatelessWidget {
  final VoidCallback? onDismiss;

  const AppDownloadBanner({
    super.key,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);

    final brandInfo = Row(
      children: [
        BrandLogo(
          size: isMobile ? 46 : 48,
          showGoldBorder: true,
          borderWidth: 1.5,
          showGlow: true,
        ),
        SizedBox(width: isMobile ? 12 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'تطبيق ${AppBrand.name} للهاتف',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.cairo(
                        fontSize: isMobile ? 14 : 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.freshGreen,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'مباشر',
                      style: AppTheme.cairo(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                isMobile
                    ? 'تصفح أسرع وإشعارات لحظية ومشاركة فورية لأطباقك.'
                    : 'تصفح أسرع وإشعارات لحظية ومشاركة فورية لأطباقك المنزلية.',
                style: AppTheme.cairo(
                  fontSize: isMobile ? 11.5 : 12.5,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
                maxLines: isMobile ? 2 : 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );

    final downloadBtn = ElevatedButton.icon(
      onPressed: () => AppDownloadDialog.show(context, source: 'home_banner'),
      icon: const Icon(Icons.download_rounded, size: 16),
      label: Text(
        'تحميل التطبيق',
        style: AppTheme.cairo(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.primaryOrange,
        foregroundColor: Colors.white,
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 14 : 16,
          vertical: isMobile ? 9 : 10,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      padding: EdgeInsets.all(isMobile ? 14 : 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF070504),
            Color(0xFF1A120A),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppBrand.goldPrimary.withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                brandInfo,
                const SizedBox(height: 10),
                downloadBtn,
              ],
            )
          : Row(
              children: [
                Expanded(child: brandInfo),
                const SizedBox(width: 10),
                downloadBtn,
              ],
            ),
    );
  }
}
