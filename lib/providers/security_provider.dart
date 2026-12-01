import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/security_models.dart';
import '../services/evidence_vault_service.dart';
import '../services/security_function_client.dart';
import '../services/security_monitoring_service.dart';
import '../services/security_response_service.dart';

/// فشل عملية أمنية: لا تُعرض نتيجة نجاح أبداً عند فشل الخادم.
class SecurityOperationException implements Exception {
  final String message;
  const SecurityOperationException(this.message);
  @override
  String toString() => message;
}

/// مزود الحالة لمنظومة الأمن السيبراني والتحقيق الجنائي الرقمي (SOC & DFIR Provider)
/// كل البيانات قادمة من Supabase فقط؛ لا توجد بيانات تجريبية أو تخمينية.
class SecurityProvider extends ChangeNotifier {
  final SupabaseClient _client = Supabase.instance.client;

  bool _isLoading = false;
  String? _errorMessage;
  final List<String> _loadErrors = [];

  // القوائم الجنائية الـ 9 + سجل حيازة الأدلة
  List<SecurityEventModel> _events = [];
  List<SecurityAlertModel> _alerts = [];
  List<SecurityIncidentModel> _incidents = [];
  List<InvestigationCaseModel> _cases = [];
  List<DigitalEvidenceModel> _evidenceList = [];
  List<EvidenceAccessLogModel> _evidenceLogs = [];
  List<SecurityActionModel> _actions = [];
  List<SecurityRuleModel> _rules = [];
  List<InvestigatorAuditLogModel> _auditLogs = [];

  // فلاتر البحث
  String _searchQuery = '';
  String? _severityFilter;
  String? _eventTypeFilter;

  RealtimeChannel? _realtimeChannel;

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasLoadErrors => _loadErrors.isNotEmpty;
  List<String> get loadErrors => List.unmodifiable(_loadErrors);
  List<SecurityEventModel> get events => _filteredEvents();
  List<SecurityAlertModel> get alerts => _alerts;
  List<SecurityIncidentModel> get incidents => _incidents;
  List<InvestigationCaseModel> get cases => _cases;
  List<DigitalEvidenceModel> get evidenceList => _evidenceList;
  List<EvidenceAccessLogModel> get evidenceLogs => _evidenceLogs;
  List<SecurityActionModel> get actions => _actions;
  List<SecurityRuleModel> get rules => _rules;
  List<InvestigatorAuditLogModel> get auditLogs => _auditLogs;
  String get searchQuery => _searchQuery;
  String? get severityFilter => _severityFilter;

  int get totalEvents => _events.length;
  int get criticalEventsCount => _events.where((e) => e.severity == 'critical').length;
  int get openAlertsCount => _alerts.where((a) => a.status == 'open').length;
  int get activeIncidentsCount => _incidents.where((i) => i.status != 'resolved' && i.status != 'closed').length;
  int get activeBlockedIpsCount => _actions.where((a) => a.actionType == 'ip_block' && a.status == 'active' && !a.isExpired).length;
  int get activeCasesCount => _cases.where((c) => c.status != 'closed').length;

  String get overallThreatLevel {
    if (criticalEventsCount > 0 || openAlertsCount >= 3) return 'حرج (Critical)';
    if (openAlertsCount > 0 || _events.any((e) => e.severity == 'high')) return 'مرتفع (Elevated)';
    if (_events.isNotEmpty) return 'متوسط (Guarded)';
    return 'آمن ومستقر (Normal)';
  }

  Color get threatLevelColor {
    switch (overallThreatLevel) {
      case 'حرج (Critical)':
        return Colors.red;
      case 'مرتفع (Elevated)':
        return Colors.orange;
      case 'متوسط (Guarded)':
        return Colors.amber;
      default:
        return const Color(0xFF00E676);
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSeverityFilter(String? severity) {
    _severityFilter = severity;
    notifyListeners();
  }

  void setEventTypeFilter(String? type) {
    _eventTypeFilter = type;
    notifyListeners();
  }

  List<SecurityEventModel> _filteredEvents() {
    return _events.where((e) {
      final matchQuery = _searchQuery.isEmpty ||
          e.eventType.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          e.sourceIp.contains(_searchQuery) ||
          e.eventTypeArabic.contains(_searchQuery) ||
          (e.detectionRule ?? '').toLowerCase().contains(_searchQuery.toLowerCase());
      final matchSeverity = _severityFilter == null || e.severity == _severityFilter;
      final matchType = _eventTypeFilter == null || e.eventType == _eventTypeFilter;
      return matchQuery && matchSeverity && matchType;
    }).toList();
  }

  // ═════════════════════════════════════════════════════════════════════════════
  // تحميل البيانات والاشتراك اللحظي
  // ═════════════════════════════════════════════════════════════════════════════

  Future<void> init() async {
    await loadAllData();
    _subscribeToRealtime();
  }

  static String _describe(Object e) {
    if (e is SecurityFunctionException) return e.message;
    if (e is SecurityOperationException) return e.message;
    if (e is PostgrestException) return e.message;
    return e.toString().replaceAll('Exception: ', '');
  }

  Future<void> _safeLoad(String label, Future<void> Function() loader) async {
    try {
      await loader();
    } catch (e) {
      _loadErrors.add('$label: ${_describe(e)}');
    }
  }

  Future<void> loadAllData() async {
    _isLoading = true;
    _errorMessage = null;
    _loadErrors.clear();
    notifyListeners();

    await Future.wait([
      _safeLoad('الأحداث', _loadEvents),
      _safeLoad('التنبيهات', _loadAlerts),
      _safeLoad('الحوادث', _loadIncidents),
      _safeLoad('القضايا', _loadCases),
      _safeLoad('الأدلة', _loadEvidence),
      _safeLoad('سجل الحيازة', _loadEvidenceLogs),
      _safeLoad('الإجراءات', _loadActions),
      _safeLoad('القواعد', _loadRules),
      _safeLoad('سجل التدقيق', _loadAuditLogs),
    ]);

    if (_loadErrors.isNotEmpty) {
      _errorMessage = 'تعذر تحميل بعض بيانات المركز الأمني: ${_loadErrors.join(' | ')}';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<T> _run<T>(String label, Future<T> Function() action) async {
    try {
      final result = await action();
      _errorMessage = null;
      notifyListeners();
      return result;
    } catch (e) {
      _errorMessage = '$label: ${_describe(e)}';
      notifyListeners();
      throw SecurityOperationException(_errorMessage!);
    }
  }

  Future<void> _loadEvents() async {
    final data = await _client
        .from('security_events')
        .select()
        .order('occurred_at', ascending: false)
        .limit(200) as List<dynamic>;
    _events = data.map((e) => SecurityEventModel.fromMap(e)).toList();
  }

  Future<void> _loadAlerts() async {
    final data = await _client
        .from('security_alerts')
        .select()
        .order('created_at', ascending: false)
        .limit(100) as List<dynamic>;
    _alerts = data.map((e) => SecurityAlertModel.fromMap(e)).toList();
  }

  Future<void> _loadIncidents() async {
    final data = await _client
        .from('security_incidents')
        .select()
        .order('created_at', ascending: false)
        .limit(100) as List<dynamic>;
    _incidents = data.map((e) => SecurityIncidentModel.fromMap(e)).toList();
  }

  Future<void> _loadCases() async {
    final data = await _client
        .from('investigation_cases')
        .select()
        .order('created_at', ascending: false)
        .limit(100) as List<dynamic>;
    _cases = data.map((e) => InvestigationCaseModel.fromMap(e)).toList();
  }

  Future<void> _loadEvidence() async {
    final data = await _client
        .from('digital_evidence')
        .select()
        .order('collected_at', ascending: false)
        .limit(100) as List<dynamic>;
    _evidenceList = data.map((e) => DigitalEvidenceModel.fromMap(e)).toList();
  }

  Future<void> _loadEvidenceLogs() async {
    final data = await _client
        .from('evidence_access_log')
        .select()
        .order('occurred_at', ascending: false)
        .limit(100) as List<dynamic>;
    _evidenceLogs = data.map((e) => EvidenceAccessLogModel.fromMap(e)).toList();
  }

  Future<void> _loadActions() async {
    final data = await _client
        .from('security_actions')
        .select()
        .order('executed_at', ascending: false)
        .limit(100) as List<dynamic>;
    _actions = data.map((e) => SecurityActionModel.fromMap(e)).toList();
  }

  Future<void> _loadRules() async {
    final data = await _client
        .from('security_rules')
        .select()
        .order('rule_name', ascending: true) as List<dynamic>;
    _rules = data.map((e) => SecurityRuleModel.fromMap(e)).toList();
  }

  Future<void> _loadAuditLogs() async {
    final data = await _client
        .from('investigator_audit_logs')
        .select()
        .order('occurred_at', ascending: false)
        .limit(100) as List<dynamic>;
    _auditLogs = data.map((e) => InvestigatorAuditLogModel.fromMap(e)).toList();
  }

  /// تطبيق تغيير Realtime على القائمة المحلية بدون إ entry مكررة.
  void _applyChange<T>({
    required List<T> list,
    required PostgresChangePayload payload,
    required T Function(Map<String, dynamic>) fromMap,
    required String Function(T) idOf,
  }) {
    if (payload.eventType == PostgresChangeEvent.delete) {
      final id = payload.oldRecord['id']?.toString();
      list.removeWhere((item) => idOf(item) == id);
    } else {
      final model = fromMap(payload.newRecord);
      final index = list.indexWhere((item) => idOf(item) == idOf(model));
      if (index == -1) {
        list.insert(0, model);
      } else {
        list[index] = model;
      }
    }
  }

  void _watchTable(String table, void Function(PostgresChangePayload) handler) {
    _realtimeChannel!.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: table,
      callback: handler,
    );
  }

  void _subscribeToRealtime() {
    _realtimeChannel?.unsubscribe();
    try {
      _realtimeChannel = _client.channel('public:soc_all');
      _watchTable('security_events', (p) => _applyChange(
            list: _events, payload: p,
            fromMap: SecurityEventModel.fromMap, idOf: (e) => e.id));
      _watchTable('security_alerts', (p) => _applyChange(
            list: _alerts, payload: p,
            fromMap: SecurityAlertModel.fromMap, idOf: (a) => a.id));
      _watchTable('security_incidents', (p) => _applyChange(
            list: _incidents, payload: p,
            fromMap: SecurityIncidentModel.fromMap, idOf: (i) => i.id));
      _watchTable('investigation_cases', (p) => _applyChange(
            list: _cases, payload: p,
            fromMap: InvestigationCaseModel.fromMap, idOf: (c) => c.id));
      _watchTable('digital_evidence', (p) => _applyChange(
            list: _evidenceList, payload: p,
            fromMap: DigitalEvidenceModel.fromMap, idOf: (e) => e.id));
      _watchTable('evidence_access_log', (p) => _applyChange(
            list: _evidenceLogs, payload: p,
            fromMap: EvidenceAccessLogModel.fromMap, idOf: (l) => l.id));
      _watchTable('security_actions', (p) => _applyChange(
            list: _actions, payload: p,
            fromMap: SecurityActionModel.fromMap, idOf: (a) => a.id));
      _watchTable('security_rules', (p) => _applyChange(
            list: _rules, payload: p,
            fromMap: SecurityRuleModel.fromMap, idOf: (r) => r.id));
      _watchTable('investigator_audit_logs', (p) => _applyChange(
            list: _auditLogs, payload: p,
            fromMap: InvestigatorAuditLogModel.fromMap, idOf: (l) => l.id));
      _realtimeChannel!.subscribe();
    } catch (e) {
      // الاشتراك اللحظي مكمّل؛ فشله لا يمنع العرض من التحميل الأخير.
      debugPrint('[SOC] Realtime subscription failed: ${_describe(e)}');
    }
  }

  // ═════════════════════════════════════════════════════════════════════════════
  // عمليات المحقق — كل فشل يظهر ولا يُخفى خلف return true
  // ═════════════════════════════════════════════════════════════════════════════

  static String get _investigatorId {
    final id = Supabase.instance.client.auth.currentUser?.id;
    if (id == null || id.isEmpty) {
      throw const SecurityOperationException('يجب تسجيل الدخول أولاً');
    }
    return id;
  }

  static String _documentNumber(String prefix) {
    final now = DateTime.now();
    final tail = now.millisecondsSinceEpoch.toString().substring(7);
    final rand = now.microsecondsSinceEpoch.remainder(1000).toString().padLeft(3, '0');
    return '$prefix-${now.year}-$tail$rand';
  }

  /// 1. إنشاء حادث أمني جديد
  Future<bool> createIncident({
    required String title,
    required String summary,
    required String severity,
    required String priority,
  }) async {
    await _run('تعذر إنشاء الحادث', () async {
      final payload = <String, dynamic>{
        'incident_number': _documentNumber('INC'),
        'title': title,
        'summary': summary,
        'status': 'open',
        'severity': severity,
        'priority': priority,
        'assigned_investigator_id': _investigatorId,
        'started_at': DateTime.now().toIso8601String(),
      };
      final inserted = await _client
          .from('security_incidents')
          .insert(payload)
          .select()
          .single();
      _incidents.insert(0, SecurityIncidentModel.fromMap(inserted));
      await logInvestigatorAudit(
        action: 'incident_created',
        resourceType: 'security_incidents',
        resourceId: inserted['id'].toString(),
        details: {'title': title, 'severity': severity},
      );
    });
    return true;
  }

  /// 2. إنشاء قضية تحقيق جنائي
  Future<bool> createInvestigationCase({
    required String title,
    required String description,
    List<String> targetIps = const [],
    List<String> targetUserIds = const [],
  }) async {
    await _run('تعذر إنشاء قضية التحقيق', () async {
      final payload = <String, dynamic>{
        'case_number': _documentNumber('CASE'),
        'title': title,
        'description': description,
        'status': 'open',
        'lead_investigator_id': _investigatorId,
        'target_ips': targetIps,
        'target_user_ids': targetUserIds,
      };
      final inserted = await _client
          .from('investigation_cases')
          .insert(payload)
          .select()
          .single();
      _cases.insert(0, InvestigationCaseModel.fromMap(inserted));
      await logInvestigatorAudit(
        action: 'case_created',
        resourceType: 'investigation_cases',
        resourceId: inserted['id'].toString(),
        details: {'title': title},
      );
    });
    return true;
  }

  /// 3. إضافة دليل رقمي مع بصمة SHA-256 محسوبة محلياً وإثباتها في السجل.
  Future<bool> addDigitalEvidence({
    String? caseId,
    required String evidenceType,
    required String source,
    required String description,
    required String rawEvidenceContent,
    Map<String, dynamic>? metadata,
  }) async {
    await _run('تعذر تحريز الدليل', () async {
      final hash = SecurityMonitoringService.calculateSha256(rawEvidenceContent);
      final payload = <String, dynamic>{
        'evidence_number': _documentNumber('EVD'),
        'case_id': caseId,
        'evidence_type': evidenceType,
        'source': source,
        'description': description,
        'collected_by_id': _investigatorId,
        'sha256_hash': hash,
        'file_size_bytes': rawEvidenceContent.length,
        'status': 'stored',
        'metadata': metadata ?? {'content_preview': _preview(rawEvidenceContent)},
      };
      final inserted = await _client
          .from('digital_evidence')
          .insert(payload)
          .select()
          .single();
      _evidenceList.insert(0, DigitalEvidenceModel.fromMap(inserted));
      await logInvestigatorAudit(
        action: 'evidence_added',
        resourceType: 'digital_evidence',
        resourceId: inserted['id'].toString(),
        details: {'sha256': hash, 'type': evidenceType},
      );
    });
    return true;
  }

  static String _preview(String value) =>
      value.length <= 120 ? value : '${value.substring(0, 120)}…';

  /// 4. التحقق الخادمي من سلامة الدليل عبر RPC مع تسجيل سلسلة الحيازة.
  Future<bool> verifyEvidenceHash(
      DigitalEvidenceModel evidence, String currentContent) async {
    return _run('تعذر التحقق من سلامة الدليل', () async {
      final computed = SecurityMonitoringService.calculateSha256(currentContent);
      final valid = await _client.rpc<bool>('verify_evidence_integrity', params: {
        'p_evidence_id': evidence.id,
        'p_computed_hash': computed,
        'p_reason': 'تحقق من محتوى نصي مُدخل عبر لوحة التحقيق',
        'p_actor_id': _investigatorId,
      });
      await _loadEvidenceLogs();
      return valid;
    });
  }

  /// تحقق خادمي من ملف مخزّن (SHA-256 للملف نفسه داخل الدالة الطرفية).
  Future<Map<String, dynamic>> verifyStoredEvidence(String evidenceId) =>
      _run('تعذر التحقق من ملف الدليل',
          () => EvidenceVaultService.verifyEvidence(evidenceId));

  /// رابط موقّع قصير الأمد لملف الدليل (لا يُمنح رابط دائم للعميل).
  Future<String> signedEvidenceUrl(String evidenceId, {int seconds = 60}) =>
      _run('تعذر إنشاء الرابط الموقّع',
          () => EvidenceVaultService.createSignedUrl(evidenceId, expiresInSeconds: seconds));

  /// 5. تنفيذ إجراء استجابة عبر الدالة الطرفية (MFA/reauth + أثر فعلي + تدقيق).
  Future<bool> executeSecurityAction({
    required String actionType,
    required String targetIdentifier,
    required String reason,
    int durationMinutes = 60,
    bool isSimulation = false,
  }) async {
    await _run('تعذر تنفيذ الإجراء الأمني', () async {
      await SecurityResponseService.executeAction(
        actionType: actionType,
        targetIdentifier: targetIdentifier,
        reason: reason,
        durationMinutes: durationMinutes,
        isSimulation: isSimulation,
      );
      await _loadActions();
      await _loadAuditLogs();
    });
    return true;
  }

  Future<bool> blockIp({required String ip, required String reason}) =>
      executeSecurityAction(
        actionType: 'ip_block',
        targetIdentifier: ip,
        reason: reason,
      );

  /// 6. إلغاء إجراء أمني عبر الدالة الطرفية.
  Future<bool> revokeSecurityAction(String actionId,
      [String notes = 'إلغاء بأمر المحقق الأمني']) async {
    await _run('تعذر إلغاء الإجراء الأمني', () async {
      await SecurityResponseService.revokeAction(actionId, notes: notes);
      await _loadActions();
      await _loadAuditLogs();
    });
    return true;
  }

  /// 7. تحديث قاعدة كشف (تعديل محلي مباشر محمي بـ RLS).
  Future<bool> updateSecurityRule(String ruleId,
      {required bool isEnabled, required int threshold}) async {
    await _run('تعذر تحديث القاعدة', () async {
      await _client.from('security_rules').update({
        'is_enabled': isEnabled,
        'threshold_count': threshold,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', ruleId);
      await _loadRules();
      await logInvestigatorAudit(
        action: 'rule_modified',
        resourceType: 'security_rules',
        resourceId: ruleId,
        details: {'enabled': isEnabled, 'threshold': threshold},
      );
    });
    return true;
  }

  Future<bool> toggleRule(String ruleId, bool isEnabled) async {
    final index = _rules.indexWhere((r) => r.id == ruleId);
    final threshold = index != -1 ? _rules[index].thresholdCount : 5;
    return updateSecurityRule(ruleId, isEnabled: isEnabled, threshold: threshold);
  }

  /// 8. تحديث حالة التنبيه عبر دالة إرسال التنبيهات (تسجيل وتدقيق).
  Future<bool> updateAlertStatus(String alertId, String newStatus) async {
    await _run('تعذر تحديث حالة التنبيه', () async {
      await SecurityResponseService.updateAlertStatus(alertId, newStatus);
      await _loadAlerts();
      await _loadAuditLogs();
    });
    return true;
  }

  /// 9. تحديث حالة الحادث الأمني.
  Future<bool> updateIncidentStatus(String incidentId, String newStatus,
      {String? rootCause, String? findings}) async {
    await _run('تعذر تحديث حالة الحادث', () async {
      final data = <String, dynamic>{
        'status': newStatus,
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (rootCause != null) data['root_cause'] = rootCause;
      if (findings != null) data['findings'] = findings;
      if (newStatus == 'contained') data['contained_at'] = DateTime.now().toIso8601String();
      if (newStatus == 'resolved' || newStatus == 'closed') {
        data['resolved_at'] = DateTime.now().toIso8601String();
      }
      await _client.from('security_incidents').update(data).eq('id', incidentId);
      await _loadIncidents();
      await logInvestigatorAudit(
        action: 'incident_status_updated',
        resourceType: 'security_incidents',
        resourceId: incidentId,
        details: {'status': newStatus},
      );
    });
    return true;
  }

  /// 10. تحديث حالة القضية الجنائية.
  Future<bool> updateCaseStatus(String caseId, String newStatus,
      {String? conclusion}) async {
    await _run('تعذر تحديث حالة القضية', () async {
      final data = <String, dynamic>{
        'status': newStatus,
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (conclusion != null) data['conclusion'] = conclusion;
      await _client.from('investigation_cases').update(data).eq('id', caseId);
      await _loadCases();
      await logInvestigatorAudit(
        action: 'case_status_updated',
        resourceType: 'investigation_cases',
        resourceId: caseId,
        details: {'status': newStatus},
      );
    });
    return true;
  }

  /// 11. توثيق نشاط المحقق (يُستخدم للعمليات التي لا تُسجَّل تلقائياً).
  Future<void> logInvestigatorAudit({
    required String action,
    required String resourceType,
    required String resourceId,
    Map<String, dynamic>? details,
  }) async {
    final inserted = await _client.from('investigator_audit_logs').insert({
      'investigator_id': _investigatorId,
      'action': action,
      'resource_type': resourceType,
      'resource_id': resourceId,
      'details': details ?? {},
      'occurred_at': DateTime.now().toIso8601String(),
    }).select().single();
    _auditLogs.insert(0, InvestigatorAuditLogModel.fromMap(inserted));
  }

  /// تصدير أحداث موقّع ببصمة SHA-256 محسوبة على الخادم.
  Future<Map<String, dynamic>> exportEvents({int limit = 100}) =>
      _run('تعذر تصدير الأحداث',
          () => SecurityResponseService.exportEvents(limit: limit));

  /// تقرير تحقيق مبني على بيانات قاعدة البيانات فقط.
  Future<Map<String, dynamic>> generateReport({String? caseId, String? incidentId}) =>
      _run('تعذر إنشاء التقرير',
          () => SecurityResponseService.generateReport(caseId: caseId, incidentId: incidentId));

  /// فحص صحة المنظومة (يحتاج صلاحية محقق).
  Future<Map<String, dynamic>> healthCheck() =>
      _run('تعذر إجراء فحص الصحة', EvidenceVaultService.healthCheck);

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    super.dispose();
  }
}
