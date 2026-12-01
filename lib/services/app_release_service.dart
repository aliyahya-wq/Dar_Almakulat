import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_release.dart';
import 'device_recognition_service.dart';

/// ============================================================================
/// خدمة إدارة وتتبع تحميلات وإصدارات تطبيق الهاتف
/// (App Release & Real Download Service)
/// ============================================================================
class AppReleaseService {
  AppReleaseService._();

  static final SupabaseClient _client = Supabase.instance.client;
  static const String _kLocalDownloadCountKey = 'app_local_real_download_count';
  static const String _kCachedReleaseUrlKey = 'app_cached_release_file_url';
  static const String _kCachedVersionKey = 'app_cached_release_version';

  /// استرجاع بيانات الإصدار النشط حالياً من Supabase
  static Future<AppReleaseModel> getActiveRelease() async {
    try {
      final data = await _client
          .from('app_releases')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (data != null) {
        final release = AppReleaseModel.fromMap(data);
        // حفظ الرابط محلياً للوصول الفوري
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kCachedReleaseUrlKey, release.fileUrl);
        await prefs.setString(_kCachedVersionKey, release.version);
        return release;
      }
    } catch (e) {
      debugPrint('تعذر جلب الإصدار النشط من Supabase: $e');
    }

    // استرجاع الرابط المحفوظ محلياً إن وجد
    final prefs = await SharedPreferences.getInstance();
    final cachedUrl = prefs.getString(_kCachedReleaseUrlKey);
    final cachedVer = prefs.getString(_kCachedVersionKey);
    final localCount = prefs.getInt(_kLocalDownloadCountKey) ?? 0;

    final defaultRel = AppReleaseModel.defaultRelease();
    if (cachedUrl != null && cachedUrl.isNotEmpty) {
      return defaultRel.copyWith(
        fileUrl: cachedUrl,
        version: cachedVer ?? defaultRel.version,
        downloadCount: localCount > 0 ? localCount : defaultRel.downloadCount,
      );
    }

    return defaultRel.copyWith(
      downloadCount: localCount > 0 ? localCount : defaultRel.downloadCount,
    );
  }

  /// تسجيل عملية تحميل حقيقية وموثقة في قاعدة البيانات
  static Future<int> recordRealDownload({
    String? releaseId,
    String source = 'web_home',
  }) async {
    int updatedCount = 0;
    try {
      final fingerprint = DeviceRecognitionService.getDeviceFingerprint();
      final uid = _client.auth.currentUser?.id;

      String platformName = 'Web';
      if (!kIsWeb) {
        platformName = defaultTargetPlatform.name;
      } else {
        platformName = 'Web (${defaultTargetPlatform.name})';
      }

      // محاولة استخدام الإجراء المخزن (RPC) الذري
      try {
        final rpcRes = await _client.rpc('record_app_download', params: {
          'p_release_id': releaseId,
          'p_fingerprint': fingerprint,
          'p_ip': null,
          'p_platform': platformName,
          'p_user_agent': 'Flutter $platformName',
          'p_user_id': uid,
          'p_source': source,
        });
        if (rpcRes != null) {
          updatedCount = (rpcRes as num).toInt();
        }
      } catch (rpcError) {
        debugPrint('RPC record_app_download لم يتوفر، استخدام الاستعلام المباشر: $rpcError');

        // إدراج مباشر في جدول app_downloads
        final insertData = <String, dynamic>{
          'device_fingerprint': fingerprint,
          'platform': platformName,
          'user_agent': 'Flutter $platformName',
          'source': source,
        };
        if (releaseId != null) insertData['release_id'] = releaseId;
        if (uid != null) insertData['user_id'] = uid;

        await _client.from('app_downloads').insert(insertData);

        // زيادة العداد في جدول app_releases
        if (releaseId != null && releaseId.isNotEmpty) {
          final relData = await _client
              .from('app_releases')
              .select('download_count')
              .eq('id', releaseId)
              .maybeSingle();

          final currentCount = (relData?['download_count'] as num?)?.toInt() ?? 0;
          updatedCount = currentCount + 1;

          await _client
              .from('app_releases')
              .update({'download_count': updatedCount, 'updated_at': DateTime.now().toIso8601String()})
              .eq('id', releaseId);
        }
      }
    } catch (e) {
      debugPrint('خطأ في تسجيل التحميل في Supabase: $e');
    }

    // تحديث النسخة المخزنة محلياً
    try {
      final prefs = await SharedPreferences.getInstance();
      final local = (prefs.getInt(_kLocalDownloadCountKey) ?? 0) + 1;
      if (updatedCount == 0) updatedCount = local;
      await prefs.setInt(_kLocalDownloadCountKey, updatedCount);
    } catch (_) {}

    return updatedCount;
  }

  /// إطلاق رابط تحميل ملف التطبيق في المتصفح أو مشغل التحميل بالنظام
  static Future<bool> startAppDownload(
    BuildContext context, {
    required String fileUrl,
    String? releaseId,
    String source = 'web_home',
  }) async {
    // 1. تسجيل التحميل الحقيقي في قاعدة البيانات
    recordRealDownload(releaseId: releaseId, source: source);

    // 2. إطلاق الرابط عبر المتصفح/النظام
    final uri = Uri.parse(fileUrl);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return true;
      } else {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
        return true;
      }
    } catch (e) {
      debugPrint('فشل فتح رابط التحميل: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر بدء التحميل تلقائياً. الرابط: $fileUrl'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  /// استرجاع إحصائيات التحميلات الحقيقية للوحة التحكم
  static Future<Map<String, dynamic>> getDownloadAnalytics() async {
    int totalDownloads = 0;
    int todayDownloads = 0;
    int uniqueDevices = 0;
    List<AppDownloadLogModel> recentLogs = [];

    try {
      // 1. جلب إجمالي التحميلات من جدول الإصدارات
      final releases = await _client
          .from('app_releases')
          .select('download_count') as List<dynamic>;

      for (final r in releases) {
        totalDownloads += (r['download_count'] as num?)?.toInt() ?? 0;
      }

      // 2. جلب سجل التحميلات المفصل
      final logsData = await _client
          .from('app_downloads')
          .select()
          .order('downloaded_at', ascending: false)
          .limit(100) as List<dynamic>;

      recentLogs = logsData.map((d) => AppDownloadLogModel.fromMap(d)).toList();

      if (totalDownloads == 0 && recentLogs.isNotEmpty) {
        totalDownloads = recentLogs.length;
      }

      // 3. حساب تحميلات اليوم
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      todayDownloads = recentLogs.where((l) => l.downloadedAt.isAfter(todayStart)).length;

      // 4. حساب الأجهزة الفريدة
      final deviceSet = <String>{};
      for (final l in recentLogs) {
        if (l.deviceFingerprint != null && l.deviceFingerprint!.isNotEmpty) {
          deviceSet.add(l.deviceFingerprint!);
        } else if (l.ipAddress != null && l.ipAddress!.isNotEmpty) {
          deviceSet.add(l.ipAddress!);
        }
      }
      uniqueDevices = deviceSet.isNotEmpty ? deviceSet.length : (recentLogs.isNotEmpty ? recentLogs.length : 0);
    } catch (e) {
      debugPrint('خطأ في استخراج إحصائيات التحميلات من Supabase: $e');
    }

    // مطابقة مع المحلي في حال عدم توفر اتصال
    final prefs = await SharedPreferences.getInstance();
    final localCount = prefs.getInt(_kLocalDownloadCountKey) ?? 0;
    if (totalDownloads < localCount) {
      totalDownloads = localCount;
    }

    return {
      'totalDownloads': totalDownloads,
      'todayDownloads': todayDownloads,
      'uniqueDevices': uniqueDevices,
      'recentLogs': recentLogs,
    };
  }

  /// حفظ وتحديث بيانات ورابط الإصدار من لوحة التحكم
  static Future<bool> saveReleaseSettings(AppReleaseModel release) async {
    try {
      final map = release.toMap();
      if (release.id.isNotEmpty && release.id != 'default-release') {
        await _client
            .from('app_releases')
            .update(map)
            .eq('id', release.id);
      } else {
        await _client.from('app_releases').insert(map);
      }

      // حفظ الرابط محلياً
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCachedReleaseUrlKey, release.fileUrl);
      await prefs.setString(_kCachedVersionKey, release.version);

      return true;
    } catch (e) {
      debugPrint('خطأ في حفظ بيانات الإصدار في Supabase: $e');
      // الحفظ محلياً على الأقل
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCachedReleaseUrlKey, release.fileUrl);
      await prefs.setString(_kCachedVersionKey, release.version);
      return false;
    }
  }

  /// رفع ملف APK جديد إلى Supabase Storage Bucket `app_releases`
  static Future<String?> uploadApkToStorage(Uint8List bytes, String fileName) async {
    try {
      final path = 'releases/${DateTime.now().millisecondsSinceEpoch}_$fileName';
      await _client.storage.from('app_releases').uploadBinary(
        path,
        bytes,
        fileOptions: const FileOptions(
          contentType: 'application/vnd.android.package-archive',
          upsert: true,
        ),
      );
      final publicUrl = _client.storage.from('app_releases').getPublicUrl(path);
      return publicUrl;
    } catch (e) {
      debugPrint('تعذر رفع ملف APK إلى Storage: $e');
      return null;
    }
  }
}
