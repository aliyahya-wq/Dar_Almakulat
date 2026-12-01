import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/site_settings.dart';

/// ============================================================================
/// خدمة إعدادات المنصة: بيانات التواصل والحسابات الاجتماعية
/// (Site Settings Service — Contact Info & Social Accounts)
/// ============================================================================
/// - تقرأ الصف الوحيد (id = 'site') من جدول `site_settings` في Supabase.
/// - تحتفظ بنسخة محلية في SharedPreferences كشبكة أمان عند انقطاع الاتصال
///   أو قبل تنفيذ ملف SQL الخاص بالجدول.
/// - تُبث التعديلات فوراً لجميع الواجهات عبر [notifier] (تذييل الموقع مثلاً).
/// ============================================================================
class SiteSettingsService {
  SiteSettingsService._();

  static final SupabaseClient _client = Supabase.instance.client;

  static const String _rowId = 'site';
  static const String _cacheKey = 'site_settings_cache_v1';

  /// آخر إعدادات معروفة، تُحدَّث تلقائياً بعد الجلب أو الحفظ.
  static final ValueNotifier<SiteSettingsModel> notifier =
      ValueNotifier<SiteSettingsModel>(SiteSettingsModel.defaults());

  /// هل جدول `site_settings` متاح فعلاً في Supabase؟
  static bool _remoteReady = false;
  static bool get isRemoteReady => _remoteReady;

  static Future<SiteSettingsModel>? _inflight;

  /// تحميل الإعدادات مرة واحدة فقط (يُستخدم في التذييل).
  static Future<SiteSettingsModel> ensureLoaded() {
    return _inflight ??= load();
  }

  /// جلب الإعدادات من Supabase مع الرجوع للنسخة المحلية ثم الافتراضية.
  static Future<SiteSettingsModel> load({bool force = false}) async {
    if (!force && _remoteReady) return notifier.value;

    SiteSettingsModel model;
    var remoteReady = false;

    try {
      final data = await _client
          .from('site_settings')
          .select()
          .eq('id', _rowId)
          .maybeSingle();

      if (data != null) {
        model = SiteSettingsModel.fromMap(data);
        remoteReady = true;
      } else {
        // قد يكون الجدول موجوداً لكن الصف غير منشأ بعد.
        model = await _readCache() ?? SiteSettingsModel.defaults();
      }
    } catch (e) {
      debugPrint('تعذر جلب إعدادات المنصة من Supabase: $e');
      model = await _readCache() ?? SiteSettingsModel.defaults();
    }

    _remoteReady = remoteReady;
    notifier.value = model;
    await _writeCache(model);
    return model;
  }

  /// حفظ الإعدادات في Supabase (إن كان الجدول متاحاً) وفي النسخة المحلية.
  /// يعيد `true` إذا تم الحفظ في قاعدة البيانات.
  static Future<bool> save(SiteSettingsModel model) async {
    var remoteSaved = false;

    try {
      await _client
          .from('site_settings')
          .upsert(model.toMap(), onConflict: 'id');
      remoteSaved = true;
      _remoteReady = true;
    } catch (e) {
      debugPrint('تعذر حفظ إعدادات المنصة في Supabase: $e');
      _remoteReady = false;
    }

    notifier.value = model;
    await _writeCache(model);
    _inflight = Future.value(model);
    return remoteSaved;
  }

  /// إعادة الإعدادات للقيم الافتراضية (روابط وهمية) وحفظها.
  static Future<bool> resetToDefaults() => save(SiteSettingsModel.defaults());

  static Future<SiteSettingsModel?> _readCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return SiteSettingsModel.fromMap(decoded);
      }
      if (decoded is Map) {
        return SiteSettingsModel.fromMap(Map<String, dynamic>.from(decoded));
      }
    } catch (e) {
      debugPrint('تعذر قراءة نسخة إعدادات المنصة المحلية: $e');
    }
    return null;
  }

  static Future<void> _writeCache(SiteSettingsModel model) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(model.toMap()));
    } catch (e) {
      debugPrint('تعذر حفظ نسخة إعدادات المنصة المحلية: $e');
    }
  }
}
