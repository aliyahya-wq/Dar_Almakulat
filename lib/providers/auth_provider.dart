import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/activity_log.dart';
import '../services/security_auth_service.dart';
import '../services/security_monitoring_service.dart';
import '../services/supabase_service.dart';

String _logId() {
  final now = DateTime.now().microsecondsSinceEpoch;
  final rand = Random().nextInt(99999);
  return '${now}_$rand';
}

class AuthProvider extends ChangeNotifier {
  UserModel? _currentUser;
  bool _isLoading = false;
  bool _initialized = false;
  String? _lastAuditError;

  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isChef => _currentUser?.isChef ?? false;
  bool get isLoading => _isLoading;
  bool get initialized => _initialized;

  /// فشل تسجيل التدقيق لا يمنح صلاحية ولا يُخفى؛ تعرضه الواجهة إن وُجد.
  String? get lastAuditError => _lastAuditError;

  String get assuranceLevel => SecurityAuthService.currentAssuranceLevel();

  void clearAuditError() {
    _lastAuditError = null;
    notifyListeners();
  }

  void _setCurrentUser(UserModel? user) {
    _currentUser = user;
    notifyListeners();
  }

  Future<void> _recordAudit(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      _lastAuditError =
          'تعذّر تسجيل الحدث الأمني: ${e.toString().replaceAll('Exception: ', '')}';
      notifyListeners();
    }
  }

  /// تعيين مستخدم تجريبي للمعاينة والاختبار السريع
  void setDemoUser({String role = 'admin', String name = 'مدير النظام'}) {
    _currentUser = UserModel(
      id: 'demo_$role',
      name: name,
      email: '$role@daralmakulat.com',
      phone: '+967770000000',
      role: role,
      createdAt: DateTime.now(),
    );
    notifyListeners();
  }

  Future<void> init() async {
    try {
      final user = await SupabaseService.getCurrentUser();
      if (user != null) {
        _setCurrentUser(user);
      }
    } catch (_) {}
    _initialized = true;
    notifyListeners();
  }

  Future<UserModel?> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final user = await SupabaseService.login(
        email: email,
        password: password,
      );
      SecurityMonitoringService.clearFailedLoginAttempts(email);
      await _recordAudit(() => SecurityAuthService.recordLoginOutcome(
            email: email,
            success: true,
            extra: {'role': user.role, 'actor_sha256': _hash(user.id)},
          ));
      _setCurrentUser(user);
      SupabaseService.addLog(ActivityLogModel(
        id: _logId(),
        userId: user.id,
        action: 'login',
        createdAt: DateTime.now(),
      ));
      _isLoading = false;
      notifyListeners();
      return user;
    } catch (e) {
      final lockout = SecurityMonitoringService.recordFailedLogin(email);
      final count = SecurityMonitoringService.recentFailedAttempts(email);
      await _recordAudit(() => SecurityAuthService.recordLoginOutcome(
            email: email,
            success: false,
            extra: {
              'attempt_count': count,
              'local_threshold_exceeded': lockout,
              'reason': e.toString().replaceAll('Exception: ', ''),
            },
          ));
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  static String _hash(String value) =>
      SecurityAuthService.emailFingerprint(value);

  /// رفض الوصول لدور غير مخوّل بعد نجاح المصادقة.
  Future<void> recordAccessDenied(String resource) async {
    final user = _currentUser;
    if (user == null) return;
    await _recordAudit(() => SecurityAuthService.recordAccessDenied(
          userId: user.id,
          role: user.role,
          resource: resource,
        ));
  }

  // ═══════════════════════════════════════════
  // المصادقة المشددة (MFA / إعادة المصادقة / الجلسات)
  // ═══════════════════════════════════════════

  Future<Map<String, dynamic>> enrollMfa() async {
    final draft = await SecurityAuthService.startEnrollment();
    // السر يُعرض للمستخدم مرة واحدة فقط ولا يُخزَّن في الحالة ولا يُسجَّل.
    return {
      'factor_id': draft.factorId,
      'secret': draft.secret,
      'uri': draft.uri,
    };
  }

  Future<String> createMfaChallenge(String factorId) =>
      SecurityAuthService.createChallenge(factorId);

  Future<void> confirmMfaEnrollment({
    required String factorId,
    required String challengeId,
    required String code,
  }) async {
    await SecurityAuthService.confirmEnrollment(
      factorId: factorId,
      challengeId: challengeId,
      code: code,
    );
    await _recordAudit(() => SecurityAuthService.recordMfaOutcome(
          success: true,
          stage: 'enrollment',
        ));
  }

  /// تحقق MFA عند الدخول؛ يرفع مستوى الضمان إلى AAL2.
  Future<void> verifyMfa({
    required String factorId,
    required String challengeId,
    required String code,
  }) async {
    await SecurityAuthService.verifyChallenge(
      factorId: factorId,
      challengeId: challengeId,
      code: code,
    );
    try {
      final refreshed = await SupabaseService.getCurrentUser();
      if (refreshed != null) _setCurrentUser(refreshed);
    } catch (_) {
      // الجلسة محدثة في عميل Supabase؛ فشل قراءة الملف لا يلغي التحقق.
    }
    await _recordAudit(() => SecurityAuthService.recordMfaOutcome(
          success: true,
          stage: 'login',
        ));
  }

  Future<void> requestReauthentication() =>
      SecurityAuthService.requestReauthentication();

  Future<void> confirmReauthenticationOtp({
    required String email,
    required String token,
  }) => SecurityAuthService.confirmReauthenticationOtp(email: email, token: token);

  Future<void> revokeOtherSessions() => SecurityAuthService.revokeOtherSessions();

  Future<void> revokeAllSessions() => SecurityAuthService.revokeAllSessions();

  Future<List<String>> verifiedMfaFactorIds() async {
    final factors = await SecurityAuthService.verifiedTotpFactors();
    return factors.map((f) => f.id).toList();
  }

  Future<UserModel?> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    String role = 'user',
    String? bio,
    Uint8List? imageBytes,
    String? imageFileName,
    String? defaultImagePath,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final user = await SupabaseService.register(
        name: name,
        email: email,
        password: password,
        phone: phone,
        role: role,
        bio: bio,
        profileImage: imageBytes == null ? defaultImagePath : null,
      );

      if (imageBytes != null && imageFileName != null) {
        final url = await SupabaseService.uploadProfileImage(user.id, imageBytes, imageFileName);
        final updated = user.copyWith(profileImage: url);
        _setCurrentUser(updated);
      } else {
        _setCurrentUser(user);
      }
      SupabaseService.addLog(ActivityLogModel(
        id: _logId(),
        userId: user.id,
        action: 'register',
        createdAt: DateTime.now(),
      ));
      _isLoading = false;
      notifyListeners();
      return _currentUser;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> logout() async {
    if (_currentUser != null) {
      SupabaseService.addLog(ActivityLogModel(
        id: _logId(),
        userId: _currentUser!.id,
        action: 'logout',
        createdAt: DateTime.now(),
      ));
    }
    await SupabaseService.logout();
    _setCurrentUser(null);
  }

  Future<UserModel?> updateProfile(UserModel user) async {
    try {
      final updated = await SupabaseService.updateProfile(user);
      _setCurrentUser(updated);
      SupabaseService.addLog(ActivityLogModel(
        id: _logId(),
        userId: updated.id,
        action: 'update_profile',
        details: 'تحديث الملف الشخصي',
        createdAt: DateTime.now(),
      ));
      return updated;
    } catch (e) {
      rethrow;
    }
  }

  Future<String?> uploadProfileImage(Uint8List bytes, String fileName) async {
    if (_currentUser == null) return null;
    try {
      final url = await SupabaseService.uploadProfileImage(
        _currentUser!.id,
        bytes,
        fileName,
      );
      _currentUser = _currentUser!.copyWith(profileImage: url);
      notifyListeners();
      return url;
    } catch (e) {
      return null;
    }
  }

  bool isFollowing(String chefId) {
    return _currentUser?.followingChefIds.contains(chefId) ?? false;
  }

  Future<void> followChef(String chefId) async {
    if (_currentUser == null) {
      throw Exception('يجب تسجيل الدخول أولاً لمتابعة الشيف');
    }
    if (_currentUser!.id == chefId) {
      throw Exception('لا يمكنك متابعة حسابك الشخصي');
    }

    // التحديث التفاؤلي الفوري في الواجهة
    if (!_currentUser!.followingChefIds.contains(chefId)) {
      _currentUser = _currentUser!.copyWith(
        followingChefIds: [..._currentUser!.followingChefIds, chefId],
      );
      notifyListeners();
    }

    try {
      await SupabaseService.followChef(chefId);
      SupabaseService.addLog(ActivityLogModel(
        id: _logId(),
        userId: _currentUser!.id,
        action: 'follow',
        targetId: chefId,
        targetType: 'chef',
        createdAt: DateTime.now(),
      ));
    } catch (e) {
      // التراجع في حال الفشل
      final rollback = List<String>.from(_currentUser!.followingChefIds)..remove(chefId);
      _currentUser = _currentUser!.copyWith(followingChefIds: rollback);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> unfollowChef(String chefId) async {
    if (_currentUser == null) {
      throw Exception('يجب تسجيل الدخول أولاً');
    }

    // التحديث التفاؤلي الفوري
    final oldList = List<String>.from(_currentUser!.followingChefIds);
    final newList = List<String>.from(_currentUser!.followingChefIds)..remove(chefId);
    _currentUser = _currentUser!.copyWith(followingChefIds: newList);
    notifyListeners();

    try {
      await SupabaseService.unfollowChef(chefId);
    } catch (e) {
      // التراجع في حال الفشل
      _currentUser = _currentUser!.copyWith(followingChefIds: oldList);
      notifyListeners();
      rethrow;
    }
  }

  Future<bool> isFollowingChef(String chefId) async {
    if (_currentUser != null) {
      return _currentUser!.followingChefIds.contains(chefId);
    }
    return await SupabaseService.isFollowingChef(chefId);
  }

  Future<List<UserModel>> getAllChefs() async {
    return await SupabaseService.getAllChefs();
  }

  Future<UserModel?> getUserById(String id) async {
    return await SupabaseService.getUserById(id);
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await SupabaseService.sendPasswordResetEmail(email);
  }

  Future<void> verifyPasswordResetOTP({
    required String email,
    required String token,
  }) async {
    await SupabaseService.verifyPasswordResetOTP(email: email, token: token);
  }

  Future<void> updatePassword(String newPassword) async {
    await SupabaseService.updatePassword(newPassword);
  }

  Future<void> resetPasswordWithOTP({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    await SupabaseService.resetPasswordWithOTP(
      email: email,
      token: token,
      newPassword: newPassword,
    );
  }
}
