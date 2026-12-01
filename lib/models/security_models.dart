import 'dart:convert';

/// مستويات الخطورة الأمنية
enum SecuritySeverity { low, medium, high, critical }

/// أنواع الأحداث الأمنية
enum SecurityEventType {
  authFailed,
  authSuccess,
  sqliAttempt,
  xssDetected,
  idorAttempt,
  adminAccessUnauthorized,
  bruteForceLockout,
  pathTraversalAttempt,
  fileUploadBlocked,
  rateLimitExceeded,
  sessionRevoked,
  privilegeEscalationAttempt,
  custom,
}

/// 1. نموذج الحدث الأمني (Security Event)
class SecurityEventModel {
  final String id;
  final String eventType;
  final String severity; // 'low', 'medium', 'high', 'critical'
  final String sourceIp;
  final String? actorUserId;
  final String? sessionId;
  final String requestMethod;
  final String? requestPath;
  final int statusCode;
  final String? userAgent;
  final String? deviceType;
  final String? countryCode;
  final String? detectionRule;
  final String actionTaken; // 'logged', 'blocked', 'rate_limited', 'alert_created', 'session_revoked'
  final DateTime occurredAt;
  final Map<String, dynamic> metadata;

  SecurityEventModel({
    required this.id,
    required this.eventType,
    required this.severity,
    required this.sourceIp,
    this.actorUserId,
    this.sessionId,
    this.requestMethod = 'POST',
    this.requestPath,
    this.statusCode = 200,
    this.userAgent,
    this.deviceType,
    this.countryCode,
    this.detectionRule,
    this.actionTaken = 'logged',
    DateTime? occurredAt,
    Map<String, dynamic>? metadata,
  })  : occurredAt = occurredAt ?? DateTime.now(),
        metadata = metadata ?? {};

  bool get isCritical => severity == 'critical';
  bool get isHigh => severity == 'high';

  String get severityArabic {
    switch (severity.toLowerCase()) {
      case 'critical':
        return 'حرج جداً';
      case 'high':
        return 'مرتفع';
      case 'medium':
        return 'متوسط';
      case 'low':
      default:
        return 'منخفض';
    }
  }

  String get eventTypeArabic {
    switch (eventType) {
      case 'sqli_attempt':
        return 'محاولة حقن كود SQL';
      case 'xss_detected':
        return 'رصد وسوم XSS خبيثة';
      case 'auth_failed':
        return 'فشل تسجيل الدخول';
      case 'auth_success':
        return 'دخول ناجح';
      case 'brute_force_lockout':
        return 'هجوم تخمين كلمات المرور (Brute Force)';
      case 'idor_attempt':
        return 'محاولة تجاوز الصلاحيات (IDOR)';
      case 'admin_access_unauthorized':
        return 'محاولة وصول غير مصرح للمسارات الإدارية';
      case 'path_traversal_probing':
        return 'محاولة اجتياز المسارات (Path Traversal)';
      case 'file_upload_blocked':
        return 'حظر رفع ملف غير آمن';
      case 'rate_limit_exceeded':
        return 'تجاوز معدل الطلبات المسموح';
      default:
        return eventType;
    }
  }

  factory SecurityEventModel.fromMap(Map<String, dynamic> map) {
    return SecurityEventModel(
      id: map['id']?.toString() ?? '',
      eventType: map['event_type'] ?? '',
      severity: map['severity'] ?? 'medium',
      sourceIp: map['source_ip'] ?? '0.0.0.0',
      actorUserId: map['actor_user_id'],
      sessionId: map['session_id'],
      requestMethod: map['request_method'] ?? 'POST',
      requestPath: map['request_path'],
      statusCode: map['status_code'] is int ? map['status_code'] : 200,
      userAgent: map['user_agent'],
      deviceType: map['device_type'],
      countryCode: map['country_code'],
      detectionRule: map['detection_rule'],
      actionTaken: map['action_taken'] ?? 'logged',
      occurredAt: map['occurred_at'] != null
          ? DateTime.tryParse(map['occurred_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      metadata: map['metadata'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(map['metadata'])
          : (map['metadata'] is String
              ? jsonDecode(map['metadata'])
              : {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'event_type': eventType,
      'severity': severity,
      'source_ip': sourceIp,
      'actor_user_id': actorUserId,
      'session_id': sessionId,
      'request_method': requestMethod,
      'request_path': requestPath,
      'status_code': statusCode,
      'user_agent': userAgent,
      'device_type': deviceType,
      'country_code': countryCode,
      'detection_rule': detectionRule,
      'action_taken': actionTaken,
      'occurred_at': occurredAt.toIso8601String(),
      'metadata': metadata,
    };
  }
}

/// 2. نموذج التنبيه الأمني (Security Alert)
class SecurityAlertModel {
  final String id;
  final String title;
  final String description;
  final String threatType;
  final String severity;
  String status; // 'open', 'acknowledged', 'investigating', 'resolved', 'dismissed'
  final List<String> relatedEventIds;
  final String? suggestedAction;
  final DateTime createdAt;
  DateTime? resolvedAt;
  String? resolvedById;

  SecurityAlertModel({
    required this.id,
    required this.title,
    required this.description,
    required this.threatType,
    required this.severity,
    this.status = 'open',
    List<String>? relatedEventIds,
    this.suggestedAction,
    DateTime? createdAt,
    this.resolvedAt,
    this.resolvedById,
  })  : relatedEventIds = relatedEventIds ?? [],
        createdAt = createdAt ?? DateTime.now();

  String get statusArabic {
    switch (status) {
      case 'open':
        return 'قيد الفتح';
      case 'acknowledged':
        return 'تم الاطلاع';
      case 'investigating':
        return 'قيد التحقيق';
      case 'resolved':
        return 'تم الحل';
      case 'dismissed':
        return 'مرفوض';
      default:
        return status;
    }
  }

  factory SecurityAlertModel.fromMap(Map<String, dynamic> map) {
    return SecurityAlertModel(
      id: map['id']?.toString() ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      threatType: map['threat_type'] ?? '',
      severity: map['severity'] ?? 'medium',
      status: map['status'] ?? 'open',
      relatedEventIds: map['related_event_ids'] != null
          ? List<String>.from((map['related_event_ids'] as List).map((e) => e.toString()))
          : [],
      suggestedAction: map['suggested_action'],
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      resolvedAt: map['resolved_at'] != null
          ? DateTime.tryParse(map['resolved_at'].toString())
          : null,
      resolvedById: map['resolved_by_id'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'threat_type': threatType,
      'severity': severity,
      'status': status,
      'related_event_ids': relatedEventIds,
      'suggested_action': suggestedAction,
      'created_at': createdAt.toIso8601String(),
      'resolved_at': resolvedAt?.toIso8601String(),
      'resolved_by_id': resolvedById,
    };
  }
}

/// 3. نموذج الحادث الأمني (Security Incident)
class SecurityIncidentModel {
  final String id;
  final String incidentNumber;
  final String title;
  final String summary;
  String status; // 'open', 'investigating', 'contained', 'resolved', 'closed'
  final String severity;
  final String priority;
  String? assignedInvestigatorId;
  final DateTime startedAt;
  DateTime? containedAt;
  DateTime? resolvedAt;
  String? rootCause;
  String? findings;
  final DateTime createdAt;

  SecurityIncidentModel({
    required this.id,
    required this.incidentNumber,
    required this.title,
    required this.summary,
    this.status = 'open',
    required this.severity,
    this.priority = 'high',
    this.assignedInvestigatorId,
    DateTime? startedAt,
    this.containedAt,
    this.resolvedAt,
    this.rootCause,
    this.findings,
    DateTime? createdAt,
  })  : startedAt = startedAt ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  String get statusArabic {
    switch (status) {
      case 'open':
        return 'مفتوح';
      case 'investigating':
        return 'جاري التحقيق';
      case 'contained':
        return 'تم الاحتواء';
      case 'resolved':
        return 'تمت المعالجة';
      case 'closed':
        return 'مغلق نهائياً';
      default:
        return status;
    }
  }

  factory SecurityIncidentModel.fromMap(Map<String, dynamic> map) {
    return SecurityIncidentModel(
      id: map['id']?.toString() ?? '',
      incidentNumber: map['incident_number'] ?? '',
      title: map['title'] ?? '',
      summary: map['summary'] ?? '',
      status: map['status'] ?? 'open',
      severity: map['severity'] ?? 'medium',
      priority: map['priority'] ?? 'high',
      assignedInvestigatorId: map['assigned_investigator_id'],
      startedAt: map['started_at'] != null
          ? DateTime.tryParse(map['started_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      containedAt: map['contained_at'] != null
          ? DateTime.tryParse(map['contained_at'].toString())
          : null,
      resolvedAt: map['resolved_at'] != null
          ? DateTime.tryParse(map['resolved_at'].toString())
          : null,
      rootCause: map['root_cause'],
      findings: map['findings'],
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'incident_number': incidentNumber,
      'title': title,
      'summary': summary,
      'status': status,
      'severity': severity,
      'priority': priority,
      'assigned_investigator_id': assignedInvestigatorId,
      'started_at': startedAt.toIso8601String(),
      'contained_at': containedAt?.toIso8601String(),
      'resolved_at': resolvedAt?.toIso8601String(),
      'root_cause': rootCause,
      'findings': findings,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

/// 4. نموذج قضية التحقيق الجنائي (Investigation Case)
class InvestigationCaseModel {
  final String id;
  final String caseNumber;
  final String title;
  final String description;
  String status; // 'open', 'in_progress', 'pending_review', 'closed'
  final String leadInvestigatorId;
  final List<String> targetUserIds;
  final List<String> targetIps;
  final List<String> linkedIncidentIds;
  final List<String> linkedEventIds;
  String? conclusion;
  final DateTime createdAt;
  DateTime updatedAt;

  InvestigationCaseModel({
    required this.id,
    required this.caseNumber,
    required this.title,
    required this.description,
    this.status = 'open',
    required this.leadInvestigatorId,
    List<String>? targetUserIds,
    List<String>? targetIps,
    List<String>? linkedIncidentIds,
    List<String>? linkedEventIds,
    this.conclusion,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : targetUserIds = targetUserIds ?? [],
        targetIps = targetIps ?? [],
        linkedIncidentIds = linkedIncidentIds ?? [],
        linkedEventIds = linkedEventIds ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  String get statusArabic {
    switch (status) {
      case 'open':
        return 'قيد الفتح';
      case 'in_progress':
        return 'قيد التحقيق الجنائي';
      case 'pending_review':
        return 'بانتظار المراجعة القانونية';
      case 'closed':
        return 'مغلقة ومؤرشفة';
      default:
        return status;
    }
  }

  factory InvestigationCaseModel.fromMap(Map<String, dynamic> map) {
    return InvestigationCaseModel(
      id: map['id']?.toString() ?? '',
      caseNumber: map['case_number'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      status: map['status'] ?? 'open',
      leadInvestigatorId: map['lead_investigator_id'] ?? '',
      targetUserIds: List<String>.from(map['target_user_ids'] ?? []),
      targetIps: List<String>.from(map['target_ips'] ?? []),
      linkedIncidentIds: map['linked_incident_ids'] != null
          ? List<String>.from((map['linked_incident_ids'] as List).map((e) => e.toString()))
          : [],
      linkedEventIds: map['linked_event_ids'] != null
          ? List<String>.from((map['linked_event_ids'] as List).map((e) => e.toString()))
          : [],
      conclusion: map['conclusion'],
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'case_number': caseNumber,
      'title': title,
      'description': description,
      'status': status,
      'lead_investigator_id': leadInvestigatorId,
      'target_user_ids': targetUserIds,
      'target_ips': targetIps,
      'linked_incident_ids': linkedIncidentIds,
      'linked_event_ids': linkedEventIds,
      'conclusion': conclusion,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

/// 5. نموذج الدليل الرقمي وسلسلة الحيازة (Digital Evidence)
class DigitalEvidenceModel {
  final String id;
  final String? caseId;
  final String evidenceNumber;
  final String evidenceType; // 'network_packet', 'log_snippet', 'uploaded_file', 'database_record'
  final String source;
  final String description;
  final String collectedById;
  final DateTime collectedAt;
  final String sha256Hash; // البصمة التشفيرية لإثبات سلامة الدليل
  final String? storagePath;
  final int fileSizeBytes;
  String status; // 'stored', 'analyzing', 'archived', 'disposed'
  final Map<String, dynamic> metadata;

  DigitalEvidenceModel({
    required this.id,
    this.caseId,
    required this.evidenceNumber,
    required this.evidenceType,
    required this.source,
    required this.description,
    required this.collectedById,
    DateTime? collectedAt,
    required this.sha256Hash,
    this.storagePath,
    this.fileSizeBytes = 0,
    this.status = 'stored',
    Map<String, dynamic>? metadata,
  })  : collectedAt = collectedAt ?? DateTime.now(),
        metadata = metadata ?? {};

  String get evidenceTypeArabic {
    switch (evidenceType) {
      case 'log_snippet':
        return 'مقتطف سجلات مشفر';
      case 'uploaded_file':
        return 'ملف رقمي مرفوع';
      case 'network_packet':
        return 'حزمة بيانات شبكية';
      case 'database_record':
        return 'سجل قاعدة بيانات مؤكد';
      case 'screenshot':
        return 'لقطة شاشة موثقة';
      default:
        return evidenceType;
    }
  }

  factory DigitalEvidenceModel.fromMap(Map<String, dynamic> map) {
    return DigitalEvidenceModel(
      id: map['id']?.toString() ?? '',
      caseId: map['case_id']?.toString(),
      evidenceNumber: map['evidence_number'] ?? '',
      evidenceType: map['evidence_type'] ?? '',
      source: map['source'] ?? '',
      description: map['description'] ?? '',
      collectedById: map['collected_by_id'] ?? '',
      collectedAt: map['collected_at'] != null
          ? DateTime.tryParse(map['collected_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      sha256Hash: map['sha256_hash'] ?? '',
      storagePath: map['storage_path'],
      fileSizeBytes: map['file_size_bytes'] is int
          ? map['file_size_bytes']
          : int.tryParse(map['file_size_bytes']?.toString() ?? '0') ?? 0,
      status: map['status'] ?? 'stored',
      metadata: map['metadata'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(map['metadata'])
          : {},
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'case_id': caseId,
      'evidence_number': evidenceNumber,
      'evidence_type': evidenceType,
      'source': source,
      'description': description,
      'collected_by_id': collectedById,
      'collected_at': collectedAt.toIso8601String(),
      'sha256_hash': sha256Hash,
      'storage_path': storagePath,
      'file_size_bytes': fileSizeBytes,
      'status': status,
      'metadata': metadata,
    };
  }
}

/// 6. سجل الوصول للأدلة وسلسلة الحيازة (Evidence Access Log - Chain of Custody)
class EvidenceAccessLogModel {
  final String id;
  final String evidenceId;
  final String investigatorId;
  final String action; // 'viewed', 'exported', 'analyzed', 'hash_verified'
  final String reason;
  final DateTime occurredAt;

  EvidenceAccessLogModel({
    required this.id,
    required this.evidenceId,
    required this.investigatorId,
    required this.action,
    required this.reason,
    DateTime? occurredAt,
  }) : occurredAt = occurredAt ?? DateTime.now();

  String get actionArabic {
    switch (action) {
      case 'viewed':
        return 'اطلاع ومعاينة';
      case 'exported':
        return 'تصدير قضائي';
      case 'analyzed':
        return 'تحليل جنائي';
      case 'hash_verified':
        return 'فحص سلامة التجزئة (Hash)';
      default:
        return action;
    }
  }

  factory EvidenceAccessLogModel.fromMap(Map<String, dynamic> map) {
    return EvidenceAccessLogModel(
      id: map['id']?.toString() ?? '',
      evidenceId: map['evidence_id']?.toString() ?? '',
      investigatorId: map['investigator_id'] ?? '',
      action: map['action'] ?? '',
      reason: map['reason'] ?? '',
      occurredAt: map['occurred_at'] != null
          ? DateTime.tryParse(map['occurred_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'evidence_id': evidenceId,
      'investigator_id': investigatorId,
      'action': action,
      'reason': reason,
      'occurred_at': occurredAt.toIso8601String(),
    };
  }
}

/// 7. نموذج إجراءات الاستجابة الأمنية (Security Action)
class SecurityActionModel {
  final String id;
  final String actionType; // 'ip_block', 'account_suspend', 'session_revoke', 'rate_limit_applied'
  final String targetIdentifier; // IP or User ID
  final String reason;
  final int durationMinutes;
  final bool isSimulation; // هل الإجراء محاكاة فقط
  String status; // 'active', 'expired', 'revoked'
  final String executedById;
  final DateTime executedAt;
  DateTime? revokedAt;
  String? notes;

  SecurityActionModel({
    required this.id,
    required this.actionType,
    required this.targetIdentifier,
    required this.reason,
    this.durationMinutes = 60,
    this.isSimulation = false,
    this.status = 'active',
    required this.executedById,
    DateTime? executedAt,
    this.revokedAt,
    this.notes,
  }) : executedAt = executedAt ?? DateTime.now();

  bool get isExpired {
    if (status != 'active') return true;
    return executedAt.add(Duration(minutes: durationMinutes)).isBefore(DateTime.now());
  }

  String get actionTypeArabic {
    switch (actionType) {
      case 'ip_block':
        return 'حظر عنوان IP';
      case 'account_suspend':
        return 'تجميد الحساب المشبوه';
      case 'session_revoke':
        return 'إبطال الجلسة النشطة';
      case 'rate_limit_applied':
        return 'تقييد معدل الطلبات';
      case 'mfa_required':
        return 'فرض التحقق الثنائي MFA';
      default:
        return actionType;
    }
  }

  factory SecurityActionModel.fromMap(Map<String, dynamic> map) {
    return SecurityActionModel(
      id: map['id']?.toString() ?? '',
      actionType: map['action_type'] ?? '',
      targetIdentifier: map['target_identifier'] ?? '',
      reason: map['reason'] ?? '',
      durationMinutes: map['duration_minutes'] is int ? map['duration_minutes'] : 60,
      isSimulation: map['is_simulation'] ?? false,
      status: map['status'] ?? 'active',
      executedById: map['executed_by_id'] ?? '',
      executedAt: map['executed_at'] != null
          ? DateTime.tryParse(map['executed_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      revokedAt: map['revoked_at'] != null
          ? DateTime.tryParse(map['revoked_at'].toString())
          : null,
      notes: map['notes'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'action_type': actionType,
      'target_identifier': targetIdentifier,
      'reason': reason,
      'duration_minutes': durationMinutes,
      'is_simulation': isSimulation,
      'status': status,
      'executed_by_id': executedById,
      'executed_at': executedAt.toIso8601String(),
      'revoked_at': revokedAt?.toIso8601String(),
      'notes': notes,
    };
  }
}

/// 8. نموذج قواعد الكشف والحماية (Security Rule)
class SecurityRuleModel {
  final String id;
  final String ruleName;
  final String category;
  final String description;
  final String severity;
  int thresholdCount;
  int windowSeconds;
  bool isEnabled;
  String autoAction;
  DateTime updatedAt;

  SecurityRuleModel({
    required this.id,
    required this.ruleName,
    required this.category,
    required this.description,
    required this.severity,
    this.thresholdCount = 5,
    this.windowSeconds = 60,
    this.isEnabled = true,
    this.autoAction = 'logged',
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  factory SecurityRuleModel.fromMap(Map<String, dynamic> map) {
    return SecurityRuleModel(
      id: map['id']?.toString() ?? '',
      ruleName: map['rule_name'] ?? '',
      category: map['category'] ?? '',
      description: map['description'] ?? '',
      severity: map['severity'] ?? 'medium',
      thresholdCount: map['threshold_count'] is int ? map['threshold_count'] : 5,
      windowSeconds: map['window_seconds'] is int ? map['window_seconds'] : 60,
      isEnabled: map['is_enabled'] ?? true,
      autoAction: map['auto_action'] ?? 'logged',
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'rule_name': ruleName,
      'category': category,
      'description': description,
      'severity': severity,
      'threshold_count': thresholdCount,
      'window_seconds': windowSeconds,
      'is_enabled': isEnabled,
      'auto_action': autoAction,
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

/// 9. نموذج تدقيق نشاط المحققين (Investigator Audit Log)
class InvestigatorAuditLogModel {
  final String id;
  final String investigatorId;
  final String action;
  final String resourceType;
  final String resourceId;
  final Map<String, dynamic> details;
  final DateTime occurredAt;

  InvestigatorAuditLogModel({
    required this.id,
    required this.investigatorId,
    required this.action,
    required this.resourceType,
    required this.resourceId,
    Map<String, dynamic>? details,
    DateTime? occurredAt,
  })  : details = details ?? {},
        occurredAt = occurredAt ?? DateTime.now();

  String get actionArabic {
    switch (action) {
      case 'rule_modified':
        return 'تعديل قاعدة كشف أمني';
      case 'action_executed':
        return 'تنفيذ إجراء استجابة أو حظر';
      case 'action_revoked':
        return 'إلغاء إجراء حظر أو استجابة';
      case 'evidence_exported':
        return 'تصدير دليل جنائي';
      case 'evidence_verified':
        return 'التحقق من بصمة الدليل SHA-256';
      case 'case_closed':
        return 'إغلاق ملف قضية تحقيق';
      case 'incident_resolved':
        return 'معالجة حادث أمني';
      default:
        return action;
    }
  }

  factory InvestigatorAuditLogModel.fromMap(Map<String, dynamic> map) {
    return InvestigatorAuditLogModel(
      id: map['id']?.toString() ?? '',
      investigatorId: map['investigator_id'] ?? '',
      action: map['action'] ?? '',
      resourceType: map['resource_type'] ?? '',
      resourceId: map['resource_id'] ?? '',
      details: map['details'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(map['details'])
          : {},
      occurredAt: map['occurred_at'] != null
          ? DateTime.tryParse(map['occurred_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'investigator_id': investigatorId,
      'action': action,
      'resource_type': resourceType,
      'resource_id': resourceId,
      'details': details,
      'occurred_at': occurredAt.toIso8601String(),
    };
  }
}
