import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'local_storage_service.dart';
import 'supabase_service.dart';

/// خدمة التعرف المتقدم على الجهاز (Device Recognition & Fingerprinting Service)
/// تضمن عرض الواجهات الترحيبية (Onboarding) مرة واحدة فقط لكل شخص/جهاز
/// بالاعتماد على 3 طبقات:
/// 1. التخزين المحلي السريع (LocalStorage / SharedPreferences)
/// 2. البصمة الرقمية المشفرة للجهاز (Hardware / Screen / Platform Fingerprint SHA-256)
/// 3. التحقق السحابي عبر قاعدة بيانات Supabase (onboarding_devices Table)
///
/// ملاحظة أمنية/أدائية: لا يجري التطبيق أي نداء من المتصفح لخدمات تحديد
/// عنوان IP العام (مثل ipify أو icanhazip)، لأن ذلك يضيف طلبات طرف ثالث
/// تتعطل في الشبكات المحجوبة وتُبطئ الإقلاع دون قيمة موثوقة. يُترك الحقل
/// `ip_address` فارغاً ويُستكمل من جهة الخادم عند الحاجة.
class DeviceRecognitionService {
  DeviceRecognitionService._();

  static const String _tableName = 'onboarding_devices';
  static const String _deviceUuidKey = 'persistent_device_uuid';
  static const String _fingerprintCacheKey = 'cached_device_fingerprint';

  static String? _cachedFingerprint;

  /// الحصول على معرّف الجهاز الثابت المحفوظ محلياً أو إنشاء معرّف فريد جديد
  static String getOrCreateDeviceUuid() {
    try {
      final existing = LocalStorageService.getString(_deviceUuidKey);
      if (existing != null && existing.isNotEmpty) {
        return existing;
      }
      final now = DateTime.now().microsecondsSinceEpoch;
      final seed = '$now-${defaultTargetPlatform.name}-${kIsWeb ? "web" : "native"}';
      final newUuid = 'dev_${sha256.convert(utf8.encode(seed)).toString().substring(0, 24)}';
      LocalStorageService.saveString(_deviceUuidKey, newUuid);
      return newUuid;
    } catch (_) {
      return 'dev_${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  /// استخراج البصمة الرقمية الدقيقة للجهاز (Deterministic Device Fingerprint)
  /// تجمع خصائص الجهاز والشاشة والمنطقة الجغرافية ونظام التشغيل وتنتج SHA-256 فريد
  static String getDeviceFingerprint({BuildContext? context}) {
    if (_cachedFingerprint != null && _cachedFingerprint!.isNotEmpty) {
      return _cachedFingerprint!;
    }

    final cachedStored = LocalStorageService.getString(_fingerprintCacheKey);
    if (cachedStored != null && cachedStored.isNotEmpty) {
      _cachedFingerprint = cachedStored;
      return cachedStored;
    }

    try {
      final buffer = StringBuffer();

      // 1. نوع المنصة ونظام التشغيل
      buffer.write('${defaultTargetPlatform.name}|');
      buffer.write(kIsWeb ? 'web|' : 'native|');

      // 2. أبعاد الشاشة وكثافة البكسل
      Size? screenSize;
      double? pixelRatio;

      if (context != null) {
        final mq = MediaQuery.maybeOf(context);
        if (mq != null) {
          screenSize = mq.size;
          pixelRatio = mq.devicePixelRatio;
        }
      }

      if (screenSize == null) {
        final views = PlatformDispatcher.instance.views;
        if (views.isNotEmpty) {
          final view = views.first;
          screenSize = view.physicalSize;
          pixelRatio = view.devicePixelRatio;
        }
      }

      if (screenSize != null) {
        buffer.write('${screenSize.width.toInt()}x${screenSize.height.toInt()}|');
        buffer.write('${(pixelRatio ?? 1.0).toStringAsFixed(2)}|');
      } else {
        buffer.write('default_screen|');
      }

      // 3. المنطقة الزمنية وفرق التوقيت
      final now = DateTime.now();
      buffer.write('${now.timeZoneName}|');
      buffer.write('${now.timeZoneOffset.inMinutes}|');

      // 4. لغة النظام والإعدادات الإقليمية
      final locale = PlatformDispatcher.instance.locale;
      buffer.write('${locale.languageCode}_${locale.countryCode ?? ""}|');

      // 5. نمط السطوع
      buffer.write('${PlatformDispatcher.instance.platformBrightness.name}|');

      // ملح التشفير للتطبيق
      buffer.write('dar_almakulat_security_salt_2026');

      final rawData = buffer.toString();
      final hash = sha256.convert(utf8.encode(rawData)).toString();
      _cachedFingerprint = hash;
      LocalStorageService.saveString(_fingerprintCacheKey, hash);
      return hash;
    } catch (_) {
      final fallback = 'dev_${defaultTargetPlatform.name}_${DateTime.now().timeZoneOffset.inMinutes}';
      return sha256.convert(utf8.encode(fallback)).toString();
    }
  }

  /// التحقق الشامل: هل شاهد هذا الشخص أو الجهاز الواجهات الترحيبية من قبل؟
  /// يفحص التخزين المحلي أولاً (فوري)، ثم يستعلم سحابياً عبر البصمة الرقمية
  static Future<bool> hasDeviceSeenOnboarding({BuildContext? context}) async {
    // استخراج البصمة الرقمية فوراً وبشكل متزامن قبل أي انتظار غير متزامن
    final fingerprint = getDeviceFingerprint(context: context);

    // 1. فحص التخزين المحلي (فوري 0 مللي ثانية)
    if (LocalStorageService.hasSeenOnboarding()) {
      return true;
    }

    // 2. إذا لم يكن محفوظاً محلياً (مثلاً: تصفح خفي، أو مسح الكوكيز والذاكرة، أو تثبيت جديد)
    // نبدأ الفحص الذكي عبر السحابة (Supabase)
    try {
      // استعلام قاعدة البيانات لمعرفة ما إذا كانت هذه البصمة قد سُجلت من قبل
      final client = SupabaseService.client;

      final List<dynamic> fingerprintMatches = await client
          .from(_tableName)
          .select('id, has_seen_onboarding, platform')
          .eq('device_fingerprint', fingerprint)
          .limit(1)
          .timeout(
            const Duration(seconds: 2),
            onTimeout: () => [],
          );

      if (fingerprintMatches.isNotEmpty) {
        final match = fingerprintMatches.first as Map<String, dynamic>;
        if (match['has_seen_onboarding'] == true) {
          // تم التعرف على الجهاز بنجاح! نثبت ذلك محلياً لعدم تكرار الاستعلام
          await LocalStorageService.markOnboardingSeen();
          _updateLastSeen(match['id']?.toString());
          return true;
        }
      }
    } catch (e) {
      // في حال عدم وجود الجدول بعد في Supabase أو انقطاع النت، نعتمد على الحالة المحلية بأمان تام
      debugPrint('[DeviceRecognitionService] Check notice: $e');
    }

    return false;
  }

  /// تسجيل إتمام/مشاهدة الواجهات الترحيبية للجهاز وتخزينها محلياً وسحابياً
  static Future<void> registerDeviceOnboardingSeen({BuildContext? context}) async {
    // استخراج أبعاد الشاشة والبصمة فوراً وبشكل متزامن قبل أي await
    Size? screenSize;
    double? pixelRatio;
    if (context != null) {
      final mq = MediaQuery.maybeOf(context);
      if (mq != null) {
        screenSize = mq.size;
        pixelRatio = mq.devicePixelRatio;
      }
    }
    final fingerprint = getDeviceFingerprint(context: context);

    // 1. الحفظ المحلي المباشر
    await LocalStorageService.markOnboardingSeen();

    // 2. الحفظ السحابي في جدول onboarding_devices لمنع الظهور مرة أخرى حتى مع التصفح الخفي أو حذف البيانات
    try {
      final uuid = getOrCreateDeviceUuid();
      final now = DateTime.now().toIso8601String();

      final resolution = screenSize != null
          ? '${screenSize.width.toInt()}x${screenSize.height.toInt()}@${(pixelRatio ?? 1.0).toStringAsFixed(2)}'
          : 'unknown';

      final recordId = 'dev_${fingerprint.substring(0, 16)}';

      final data = {
        'id': recordId,
        'device_uuid': uuid,
        'device_fingerprint': fingerprint,
        'platform': defaultTargetPlatform.name,
        'is_web': kIsWeb,
        'screen_resolution': resolution,
        'language': PlatformDispatcher.instance.locale.toString(),
        'timezone': DateTime.now().timeZoneName,
        'has_seen_onboarding': true,
        'first_seen_at': now,
        'last_seen_at': now,
      };

      await SupabaseService.client
          .from(_tableName)
          .upsert(data, onConflict: 'id')
          .timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('[DeviceRecognitionService] Cloud persistence notice: $e');
    }
  }

  /// تحديث تاريخ آخر ظهور للجهاز في الخلفية
  static void _updateLastSeen(String? recordId) {
    if (recordId == null || recordId.isEmpty) return;
    try {
      final now = DateTime.now().toIso8601String();
      SupabaseService.client
          .from(_tableName)
          .update({'last_seen_at': now})
          .eq('id', recordId)
          .then((_) {})
          .catchError((_) {});
    } catch (_) {}
  }

  /// إعادة تعيين حالة الواجهات الترحيبية (مخصصة للمطورين والمدراء أو خيار استعراض الترحيب)
  static Future<void> resetOnboardingStatus() async {
    await LocalStorageService.resetOnboarding();
    _cachedFingerprint = null;
  }
}
