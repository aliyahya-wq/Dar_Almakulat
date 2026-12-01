import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/app_release.dart';
import '../../services/app_release_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

/// ============================================================================
/// شاشة إدارة تطبيق الهاتف والتحميلات في لوحة التحكم
/// (Manage App Release & Download Analytics Screen)
/// ============================================================================
class ManageAppReleaseScreen extends StatefulWidget {
  const ManageAppReleaseScreen({super.key});

  @override
  State<ManageAppReleaseScreen> createState() => _ManageAppReleaseScreenState();
}

class _ManageAppReleaseScreenState extends State<ManageAppReleaseScreen> {
  AppReleaseModel? _release;
  Map<String, dynamic> _analytics = {};
  bool _isLoading = true;
  bool _isSaving = false;

  final _formKey = GlobalKey<FormState>();
  late TextEditingController _fileUrlController;
  late TextEditingController _versionController;
  late TextEditingController _buildNumberController;
  late TextEditingController _fileNameController;
  late TextEditingController _fileSizeController;
  late TextEditingController _minOsController;
  late TextEditingController _releaseNotesController;
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    _fileUrlController = TextEditingController();
    _versionController = TextEditingController();
    _buildNumberController = TextEditingController();
    _fileNameController = TextEditingController();
    _fileSizeController = TextEditingController();
    _minOsController = TextEditingController();
    _releaseNotesController = TextEditingController();
    _loadData();
  }

  @override
  void dispose() {
    _fileUrlController.dispose();
    _versionController.dispose();
    _buildNumberController.dispose();
    _fileNameController.dispose();
    _fileSizeController.dispose();
    _minOsController.dispose();
    _releaseNotesController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final release = await AppReleaseService.getActiveRelease();
      final analytics = await AppReleaseService.getDownloadAnalytics();

      if (mounted) {
        setState(() {
          _release = release;
          _analytics = analytics;
          _fileUrlController.text = release.fileUrl;
          _versionController.text = release.version;
          _buildNumberController.text = release.buildNumber.toString();
          _fileNameController.text = release.fileName;
          _fileSizeController.text = release.fileSizeDisplay;
          _minOsController.text = release.minOsVersion;
          _releaseNotesController.text = release.releaseNotes;
          _isActive = release.isActive;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('خطأ في تحميل بيانات الإصدار: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final currentRel = _release ?? AppReleaseModel.defaultRelease();

    final updated = currentRel.copyWith(
      fileUrl: _fileUrlController.text.trim(),
      version: _versionController.text.trim(),
      buildNumber: int.tryParse(_buildNumberController.text.trim()) ?? currentRel.buildNumber,
      fileName: _fileNameController.text.trim(),
      fileSizeDisplay: _fileSizeController.text.trim(),
      minOsVersion: _minOsController.text.trim(),
      releaseNotes: _releaseNotesController.text.trim(),
      isActive: _isActive,
      updatedAt: DateTime.now(),
    );

    final success = await AppReleaseService.saveReleaseSettings(updated);

    if (mounted) {
      setState(() {
        _isSaving = false;
        if (success) _release = updated;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success ? 'تم حفظ وتحديث بيانات التطبيق في Supabase بنجاح!' : 'تم حفظ الإعدادات محلياً مع التزامن.',
            style: AppTheme.cairo(fontWeight: FontWeight.bold),
          ),
          backgroundColor: success ? AppTheme.freshGreen : AppTheme.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      title: 'إدارة تطبيق الهاتف والتحميلات',
      subtitle: 'إعدادات الإصدار وملف التحميل مع إحصائيات التنزيل',
      titleIcon: Icons.android_rounded,
      currentRoute: AppRoutes.manageAppRelease,
      breadcrumb: 'تطبيق الهاتف',
      onRefresh: _loadData,
      actions: [
        AdminStatusPill(
          label: _isActive ? 'التحميل متاح' : 'التحميل معطل',
          status: _isActive ? AdminStatus.success : AdminStatus.warning,
          icon: _isActive
              ? Icons.check_circle_outline
              : Icons.pause_circle_outline,
        ),
      ],
      child: Responsive.constrainWidth(
        context,
        child: _isLoading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child:
                      CircularProgressIndicator(color: AppTheme.primaryOrange),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ─── بطاقات الإحصائيات الحقيقية ───
                  _buildAnalyticsGrid(),
                  const SizedBox(height: 20),

                  // ─── نموذج بيانات الإصدار وملف التحميل ───
                  _buildReleaseForm(),
                  const SizedBox(height: 24),

                  // ─── سجل التحميلات الفعلي الحقيقي ───
                  _buildDownloadsLogSection(),
                  const SizedBox(height: 32),
                ],
              ),
      ),
    );
  }

  Widget _buildAnalyticsGrid() {
    final total = _analytics['totalDownloads'] ?? (_release?.downloadCount ?? 0);
    final today = _analytics['todayDownloads'] ?? 0;
    final unique = _analytics['uniqueDevices'] ?? 0;
    final size = _release?.fileSizeDisplay ?? '65.0 ميجابايت';

    final crossCount = Responsive.gridCrossAxisCount(context, mobile: 2, tablet: 4, desktop: 4);

    return GridView.count(
      crossAxisCount: crossCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: Responsive.gridChildAspectRatio(context, mobile: 1.4, tablet: 1.6, desktop: 1.7),
      children: [
        _buildStatCard('إجمالي التحميلات الحقيقية', '$total', Icons.download_done_rounded, AppTheme.primaryOrange),
        _buildStatCard('تحميلات اليوم', '$today', Icons.today_rounded, AppTheme.freshGreen),
        _buildStatCard('الأجهزة الفريدة', '$unique', Icons.devices_rounded, const Color(0xFF2563EB)),
        _buildStatCard('حجم ملف التطبيق (APK)', size, Icons.sd_storage_rounded, const Color(0xFF9333EA)),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTheme.cairo(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary(context),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                title,
                style: AppTheme.cairo(
                  fontSize: 11,
                  color: AppTheme.textSecondary(context),
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReleaseForm() {
    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryOrange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.tune_rounded, color: AppTheme.primaryOrange, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'إعدادات ملف التطبيق والإصدار',
                        style: AppTheme.cairo(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'تحديد رابط تحميل الـ APK والبيانات الظاهرة للمستخدمين في الموقع',
                        style: AppTheme.cairo(fontSize: 12, color: AppTheme.textSecondary(context)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // رابط ملف التطبيق
            Text(
              'رابط تحميل ملف التطبيق المباشر (APK URL):',
              style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _fileUrlController,
              decoration: InputDecoration(
                hintText: 'https://...',
                prefixIcon: const Icon(Icons.link_rounded, color: AppTheme.primaryOrange),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.open_in_new, color: AppTheme.primaryOrange, size: 20),
                  tooltip: 'تجربة الرابط',
                  onPressed: () {
                    final url = _fileUrlController.text.trim();
                    if (url.isNotEmpty) {
                      AppReleaseService.startAppDownload(context, fileUrl: url, source: 'admin_test');
                    }
                  },
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (v) => (v == null || v.isEmpty) ? 'الرجاء إدخال رابط تحميل ملف التطبيق' : null,
            ),
            const SizedBox(height: 14),

            // الصف الأول: رقم الإصدار ورقم البناء
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('رقم الإصدار (Version):', style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _versionController,
                        decoration: InputDecoration(
                          hintText: '1.0.1',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('رقم البناء (Build):', style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _buildNumberController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: '2',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'مطلوب' : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // الصف الثاني: اسم الملف وحجمه المعروض
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('اسم الملف (File Name):', style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _fileNameController,
                        decoration: InputDecoration(
                          hintText: 'dar-almakulat-v1.0.1.apk',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('حجم الملف المعروض:', style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _fileSizeController,
                        decoration: InputDecoration(
                          hintText: '65.0 ميجابايت',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // الحد الأدنى لنظام التشغيل
            Text('الحد الأدنى للنظام (Min OS):', style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            TextFormField(
              controller: _minOsController,
              decoration: InputDecoration(
                hintText: 'Android 6.0 فما فوق',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),

            // ملاحظات الإصدار
            Text('ملاحظات وتفاصيل التحديث:', style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            TextFormField(
              controller: _releaseNotesController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'أبرز مميزات هذا الإصدار وتفاصيل التحسينات...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),

            // مفتاح تفعيل إتاحة التحميل
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.scaffoldBackground(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'إتاحة تحميل التطبيق للمستخدمين في الموقع',
                        style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        _isActive ? 'الزر نشط ويظهر للزوار في الموقع' : 'الزر معطل مؤقتاً',
                        style: AppTheme.cairo(fontSize: 11, color: _isActive ? AppTheme.freshGreen : AppTheme.error),
                      ),
                    ],
                  ),
                  Switch(
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                    activeThumbColor: AppTheme.primaryOrange,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // زر الحفظ
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveSettings,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.save_rounded, size: 20),
                label: Text(
                  _isSaving ? 'جاري حفظ التعديلات في Supabase...' : 'حفظ تعديلات التطبيق في قاعدة البيانات',
                  style: AppTheme.cairo(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryOrange,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDownloadsLogSection() {
    final List<AppDownloadLogModel> logs = (_analytics['recentLogs'] as List<dynamic>?)?.cast<AppDownloadLogModel>() ?? [];

    return Container(
      padding: const EdgeInsets.all(20),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.freshGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.history_rounded, color: AppTheme.freshGreen, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'سجل عمليات التحميل الحقيقية اللحظي',
                    style: AppTheme.cairo(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.freshGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${logs.length} عملية مسجلة',
                  style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.freshGreen),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (logs.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 30),
              alignment: Alignment.center,
              child: Column(
                children: [
                  Icon(Icons.cloud_download_outlined,
                      size: 40, color: AppTheme.textSecondary(context)),
                  const SizedBox(height: 8),
                  Text(
                    'لم يتم تسجيل أي عمليات تحميل بعد',
                    style: AppTheme.cairo(fontSize: 13, color: AppTheme.textSecondary(context)),
                  ),
                  Text(
                    'ستظهر هنا بيانات كل زائر يقوم بالنقر على زر تحميل التطبيق مع توثيق الوقت والجهاز.',
                    style: AppTheme.cairo(fontSize: 11, color: AppTheme.textSecondary(context)),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: logs.length > 15 ? 15 : logs.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final log = logs[index];
                final dateStr = DateFormat('yyyy-MM-dd • hh:mm a').format(log.downloadedAt);
                final fp = (log.deviceFingerprint != null && log.deviceFingerprint!.length > 12)
                    ? '${log.deviceFingerprint!.substring(0, 10)}...'
                    : (log.deviceFingerprint ?? 'غير معروف');

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primaryOrange.withValues(alpha: 0.1),
                    child: const Icon(Icons.file_download_done_rounded, color: AppTheme.primaryOrange, size: 20),
                  ),
                  title: Row(
                    children: [
                      Text(
                        log.platform,
                        style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceRaised(context),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          log.source,
                          style: AppTheme.cairo(fontSize: 10, color: AppTheme.textSecondary(context)),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    'الجهاز: $fp • $dateStr',
                    style: AppTheme.cairo(fontSize: 11, color: AppTheme.textSecondary(context)),
                  ),
                  trailing: (log.ipAddress != null && log.ipAddress!.isNotEmpty)
                      ? Text(
                          log.ipAddress!,
                          style: AppTheme.cairo(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context)),
                        )
                      : null,
                );
              },
            ),
        ],
      ),
    );
  }
}
