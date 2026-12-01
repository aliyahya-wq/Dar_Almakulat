import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'security_monitoring_service.dart';

/// بيانات تسجيل عامل MFA جديد. تُعرض للمستخدم مرة واحدة ولا تُخزَّن ولا تُسجَّل.
class MfaEnrollmentDraft {
  final String factorId;
  final String secret;
  final String uri;

  const MfaEnrollmentDraft({
    required this.factorId,
    required this.secret,
    required this.uri,
  });
}

/// خدمات المصادقة المشددة: تدقيق الدخول، MFA، إعادة المصادقة، إبطال الجلسات.
class SecurityAuthService {
  static final SupabaseClient _client = Supabase.instance.client;

  /// تجزئة البريد حتى لا يُخزَّن كامل البريد في سجل الأحداث.
  static String emailFingerprint(String email) =>
      sha256.convert(utf8.encode(email.trim().toLowerCase())).toString();

  /// تسجيل نتيجة الدخول عبر الدالة الطرفية (لا عبر إدراج مباشر من العميل).
  /// يُرمز البريد ولا تُسجَّل أي كلمة مرور أو رمز جلسة.
  static Future<void> recordLoginOutcome({
    required String email,
    required bool success,
    Map<String, dynamic> extra = const {},
  }) async {
    await SecurityMonitoringService.logSecurityEvent(
      eventType: success ? 'auth_success' : 'auth_failed',
      severity: success ? 'low' : 'medium',
      requestPath: '/auth/login',
      metadata: {
        'email_sha256': emailFingerprint(email),
        'result': success ? 'success' : 'failure',
        ...extra,
      },
    );
  }

  /// تسجيل رفض الدخول بعد التحقق من الدور (ليس فشل مصادقة).
  static Future<void> recordAccessDenied({
    required String userId,
    required String role,
    required String resource,
  }) async {
    await SecurityMonitoringService.logSecurityEvent(
      eventType: 'admin_access_unauthorized',
      severity: 'high',
      requestPath: resource,
      detectionRule: 'ADMIN_ROUTE_PROBING',
      metadata: {
        'actor_sha256': sha256.convert(utf8.encode(userId)).toString(),
        'role': role,
      },
    );
  }

  static String currentAssuranceLevel() {
    final response = _client.auth.mfa.getAuthenticatorAssuranceLevel();
    return response.currentLevel?.name ?? 'aal1';
  }

  static Future<List<Factor>> verifiedTotpFactors() async {
    final factors = await _client.auth.mfa.listFactors();
    return factors.totp.where((f) => f.status == FactorStatus.verified).toList();
  }

  static Future<MfaEnrollmentDraft> enrollTotp({String? friendlyName}) async {
    final response = await _client.auth.mfa.enroll(
      factorType: FactorType.totp,
      issuer: 'Dar Al-Makulat',
      friendlyName: friendlyName ?? 'تطبيق المصادقة',
    );
    final totp = response.totp;
    if (totp == null) {
      throw Exception('لم يُرجع الخادم بيانات تسجيل التحقق الثنائي');
    }
    // لا تُطبع هذه القيم أبداً؛ تُعرض في واجهة آمنة للمستخدم فقط.
    return MfaEnrollmentDraft(
      factorId: response.id,
      secret: totp.secret,
      uri: totp.uri,
    );
  }

  static Future<MfaEnrollmentDraft> startEnrollment({String? friendlyName}) =>
      enrollTotp(friendlyName: friendlyName);

  static Future<void> confirmEnrollment({
    required String factorId,
    required String challengeId,
    required String code,
  }) async {
    await _client.auth.mfa.verify(
      factorId: factorId,
      challengeId: challengeId,
      code: code,
    );
  }

  static Future<String> createChallenge(String factorId) async {
    final challenge = await _client.auth.mfa.challenge(factorId: factorId);
    return challenge.id;
  }

  static Future<void> verifyChallenge({
    required String factorId,
    required String challengeId,
    required String code,
  }) async {
    await _client.auth.mfa.verify(
      factorId: factorId,
      challengeId: challengeId,
      code: code,
    );
  }

  /// يطلب Supabase إرسال رمز إعادة مصادقة إلى بريد/هاتف الحساب الحالي.
  /// لا تُرسَل كلمة المرور إلى أي خدمة طرفية.
  static Future<void> requestReauthentication() =>
      _client.auth.reauthenticate();

  /// التحقق من رمز إعادة المصادقة المرسل إلى البريد.
  static Future<void> confirmReauthenticationOtp({
    required String email,
    required String token,
  }) async {
    await _client.auth.verifyOTP(
      email: email,
      token: token,
      type: OtpType.email,
    );
  }

  /// إبطال جميع الجلسات الأخرى مع إبقاء الجلسة الحالية.
  static Future<void> revokeOtherSessions() =>
      _client.auth.signOut(scope: SignOutScope.others);

  /// إبطال كل الجلسات بما فيها الحالية (يُستخدم عند الاشتباه).
  static Future<void> revokeAllSessions() =>
      _client.auth.signOut(scope: SignOutScope.global);

  static Future<void> recordMfaOutcome({
    required bool success,
    required String stage,
  }) async {
    try {
      await SecurityMonitoringService.logSecurityEvent(
        eventType: success ? 'auth_mfa_enrolled' : 'auth_mfa_failed',
        severity: success ? 'low' : 'high',
        requestPath: '/auth/mfa',
        metadata: {'stage': stage},
      );
    } catch (_) {
      // فشل التدقيق لا يمنح صلاحية إضافية؛ الدوال الطرفية تتحقق من AAL مباشرة.
    }
  }
}
