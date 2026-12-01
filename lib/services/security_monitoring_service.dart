import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'security_function_client.dart';

/// خدمة المراقبة الأمنية واكتشاف الهجمات والتحقيق الجنائي الرقمي (SOC & DFIR Engine)
class SecurityMonitoringService {
  SecurityMonitoringService._();

  static final SupabaseClient _client = Supabase.instance.client;

  // معرف الجلسة الداخلي غير الحساس
  static final String _sessionId = _generateSessionId();

  // ذاكرة تتبع محاولات الدخول الفاشلة لمنع هجمات Brute Force محلياً
  static final Map<String, List<DateTime>> _failedAuthAttempts = {};

  static String _generateSessionId() {
    final now = DateTime.now().microsecondsSinceEpoch.toString();
    final bytes = utf8.encode('sess_$now');
    return sha256.convert(bytes).toString().substring(0, 16);
  }

  /// الحصول على معرّف الجلسة الداخلي
  static String get sessionId => _sessionId;

  /// الحصول على نوع الجهاز التقريبي بناءً على المنصة
  static String get deviceType {
    if (kIsWeb) return 'Web Browser';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android Device';
      case TargetPlatform.iOS:
        return 'iOS Device';
      case TargetPlatform.windows:
        return 'Windows Desktop';
      case TargetPlatform.macOS:
        return 'macOS Desktop';
      case TargetPlatform.linux:
        return 'Linux Desktop';
      default:
        return 'Unknown Client';
    }
  }

  /// هوية العميل تُرسل كبيانات وصفية فقط؛ عنوان IP يُستخرج من الترويسات
  /// الموثوقة على الخادم ولا يُثق بقيمة يرسلها العميل.
  static String get userAgent {
    if (kIsWeb) return 'DarAlmakulat-Web/1.0';
    return 'DarAlmakulat/${defaultTargetPlatform.name}/1.0';
  }

  // ═════════════════════════════════════════════════════════════════════════════
  // محرك كشف الهجمات (Attack Detection Engine)
  // ═════════════════════════════════════════════════════════════════════════════

  /// 1. فحص كشف حقن SQL (SQL Injection)
  static bool detectSqlInjection(String input) {
    if (input.trim().isEmpty) return false;
    final lower = input.toLowerCase();

    final patterns = [
      RegExp(r"(\%27)|(')|(--)|(\%23)|(#)"),
      RegExp(r"\b(select|union|insert|update|delete|drop|truncate|alter|create|exec|execute)\b.*\b(from|into|table|database|schema)\b"),
      RegExp(r"\b(or|and)\b\s+['\x22]?\w+['\x22]?\s*=\s*['\x22]?\w+"),
      RegExp(r"\bunion\b\s+\ball\b\s+\bselect\b"),
      RegExp(r"\bpg_sleep\b|\bwaitfor\b\s+\bdelay\b"),
      RegExp(r";\s*--"),
    ];

    for (final pattern in patterns) {
      if (pattern.hasMatch(lower)) return true;
    }
    return false;
  }

  /// 2. فحص كشف وسوم XSS (Cross-Site Scripting)
  static bool detectXss(String input) {
    if (input.trim().isEmpty) return false;
    final lower = input.toLowerCase();

    final patterns = [
      RegExp(r"<\s*script[^>]*>"),
      RegExp(r"javascript\s*:"),
      RegExp(r"onerror\s*=|onload\s*=|onclick\s*=|onmouseover\s*="),
      RegExp(r"<\s*iframe[^>]*>"),
      RegExp(r"<\s*img[^>]+src\s*=\s*['\x22]?javascript:"),
      RegExp(r"eval\s*\(|document\.cookie|window\.location"),
    ];

    for (final pattern in patterns) {
      if (pattern.hasMatch(lower)) return true;
    }
    return false;
  }

  /// 3. فحص كشف اجتياز المسارات (Path Traversal)
  static bool detectPathTraversal(String input) {
    if (input.trim().isEmpty) return false;
    final lower = input.toLowerCase();
    final patterns = [
      RegExp(r"\.\./|\.\.\\"),
      RegExp(r"%2e%2e[/|\\]"),
      RegExp(r"/etc/passwd|/windows/system32"),
      RegExp(r"c:\\windows"),
    ];

    for (final pattern in patterns) {
      if (pattern.hasMatch(lower)) return true;
    }
    return false;
  }

  // ═════════════════════════════════════════════════════════════════════════════
  // تسجيل الأحداث وتخزينها في قاعدة البيانات (Ingestion)
  // ═════════════════════════════════════════════════════════════════════════════

  /// تسجيل حدث أمني عبر الدالة الطرفية الوحيدة المصرّح بها.
  /// الإجراءات مثل الحظر أو إلغاء الجلسة لا يقررها العميل أبداً؛ الخادم وحده
  /// يحدد action_taken ويطبّق الإجراءات عبر security-incident-response.
  /// يرمي [SecurityFunctionException] عند الفشل حتى لا يُدعى تسجيلٌ لم يحدث.
  static Future<String> logSecurityEvent({
    required String eventType,
    required String severity,
    String? requestPath,
    String requestMethod = 'POST',
    int statusCode = 200,
    String? detectionRule,
    Map<String, dynamic>? metadata,
  }) async {
    final result = await SecurityFunctionClient.invoke(
      'security-event-ingest',
      body: {
        'event_type': eventType,
        'severity': severity,
        'session_id': _sessionId,
        'request_method': requestMethod,
        'request_path': requestPath,
        'status_code': statusCode,
        'device_type': deviceType,
        'detection_rule': detectionRule,
        'metadata': {
          ...?metadata,
          'client_user_agent': userAgent,
        },
      },
    );
    final eventId = result['event_id']?.toString();
    if (eventId == null || eventId.isEmpty) {
      throw const SecurityFunctionException(
        message: 'أُكّد استقبال الحدث لكن الخادم لم يُرجع معرّفاً',
        code: 'missing_event_id',
        status: 200,
      );
    }
    return eventId;
  }

  static String _emailKey(String email) =>
      sha256.convert(utf8.encode(email.trim().toLowerCase())).toString();

  /// تحديث العدّاد المحلي لمحاولات الدخول الفاشلة.
  /// لا يُنشئ حدثاً أمنياً بنفسه؛ التدقيق الموحّد يتم عبر
  /// [SecurityAuthService.recordLoginOutcome] حتى لا يتكرر التسجيل.
  /// العتبة المحلية للتنبيه فقط؛ الحظر الفعلي يتقرر على الخادم.
  static bool recordFailedLogin(String email) {
    final now = DateTime.now();
    final key = _emailKey(email);

    _failedAuthAttempts.putIfAbsent(key, () => []);
    _failedAuthAttempts[key]!.add(now);
    _failedAuthAttempts[key] = _failedAuthAttempts[key]!
        .where((d) => now.difference(d).inSeconds <= 120)
        .toList();

    return _failedAuthAttempts[key]!.length >= 4;
  }

  /// عدد المحاولات الفاشلة خلال نافذة الدقيقتين الأخيرتين.
  static int recentFailedAttempts(String email) =>
      _failedAuthAttempts[_emailKey(email)]?.length ?? 0;

  /// مسح سجل المحاولات المحلي بعد نجاح الدخول.
  static void clearFailedLoginAttempts(String email) =>
      _failedAuthAttempts.remove(_emailKey(email));

  /// تسجيل attempt محلياً حتى لو تعذّر إرساله؛ لا يُمنح المدخل قبولاً عند الفشل.
  static Future<void> _recordDetection({
    required String eventType,
    required String severity,
    required String path,
    required String rule,
    required Map<String, dynamic> metadata,
  }) async {
    try {
      await logSecurityEvent(
        eventType: eventType,
        severity: severity,
        requestPath: path,
        detectionRule: rule,
        metadata: metadata,
      );
    } catch (e) {
      debugPrint('[SOC] تعذر تسجيل محاولة $eventType: $e');
    }
  }

  /// فحص المدخلات العامة قبل إرسالها لأي جدول (حماية وقائية وتنبيه أمني)
  static Future<bool> sanitizeAndInspectInput(
    String fieldName,
    String value, {
    String? path,
  }) async {
    final snippet = value.length > 80 ? value.substring(0, 80) : value;

    if (detectSqlInjection(value)) {
      await _recordDetection(
        eventType: 'sqli_attempt',
        severity: 'critical',
        path: path ?? '/input_validation',
        rule: 'SQL_INJECTION_DETECTED',
        metadata: {'field_name': fieldName, 'snippet': snippet},
      );
      return false;
    }

    if (detectXss(value)) {
      await _recordDetection(
        eventType: 'xss_detected',
        severity: 'high',
        path: path ?? '/input_validation',
        rule: 'XSS_ATTACK_DETECTED',
        metadata: {'field_name': fieldName, 'snippet': snippet},
      );
      return false;
    }

    if (detectPathTraversal(value)) {
      await _recordDetection(
        eventType: 'path_traversal_probing',
        severity: 'critical',
        path: path ?? '/file_path_check',
        rule: 'PATH_TRAVERSAL_PROBING',
        metadata: {'field_name': fieldName, 'snippet': snippet},
      );
      return false;
    }

    return true;
  }

  /// 4. فحص كشف الملفات الضارة والتنفيذية (Malicious File Detection)
  static bool detectMaliciousFile(String fileName) {
    if (fileName.trim().isEmpty) return false;
    final lower = fileName.toLowerCase();
    final dangerousExtensions = [
      '.exe', '.bat', '.cmd', '.sh', '.bash', '.php', '.phtml', '.php5',
      '.jsp', '.asp', '.aspx', '.cgi', '.pl', '.py', '.vbs', '.js',
      '.scr', '.msi', '.com', '.pif', '.hta', '.jar', '.vbe',
    ];

    for (final ext in dangerousExtensions) {
      if (lower.endsWith(ext) || lower.contains('$ext.')) {
        return true;
      }
    }
    return false;
  }

  /// 5. التحقق مما إذا كان الحساب الحالي محظوراً بإجراء أمني نشط.
  /// حظر عنوان IP يُطبَّق فعلياً على الخادم في security-event-ingest من
  /// الترويسات الموثوقة؛ لا يُعتمد على قيمة IP يرسلها العميل.
  static Future<bool> isCurrentAccountBlocked() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return false;
    try {
      final res = await _client.rpc('is_target_blocked', params: {'p_target': userId});
      return res == true;
    } catch (e) {
      debugPrint('[SOC] check isCurrentAccountBlocked error: $e');
      return false;
    }
  }

  /// 6. تسجيل محاولة وصول غير مصرح لواجهات الإدارة
  static Future<void> logUnauthorizedAdminAccess(String path) async {
    await _recordDetection(
      eventType: 'admin_access_unauthorized',
      severity: 'critical',
      path: path,
      rule: 'ADMIN_ROUTE_PROBING',
      metadata: {'attempted_path': path},
    );
  }

  /// 7. تسجيل محاولة تجاوز الصلاحيات (IDOR)
  static Future<void> logIdorAttempt(String resourceType, String resourceId) async {
    await _recordDetection(
      eventType: 'idor_attempt',
      severity: 'high',
      path: '/$resourceType/$resourceId',
      rule: 'IDOR_UNAUTHORIZED_ACCESS',
      metadata: {
        'resource_type': resourceType,
        'target_id': resourceId,
      },
    );
  }

  /// حساب بصمة التجزئة التشفيرية SHA-256 لأي دليل رقمي أو نص
  static String calculateSha256(String data) {
    final bytes = utf8.encode(data);
    return sha256.convert(bytes).toString();
  }

  /// حساب بصمة التجزئة التشفيرية SHA-256 لملف ثنائي
  static String calculateSha256Bytes(List<int> bytes) {
    return sha256.convert(bytes).toString();
  }
}
