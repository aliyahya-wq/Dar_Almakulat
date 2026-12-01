import 'package:supabase_flutter/supabase_flutter.dart';

import 'security_function_client.dart';

/// استجابة الحوادث: كل عملية تمر عبر دالة طرفية تتحقق من الدور وMFA
/// وتسجّل التدقيق. لا يوجد إدراج مباشر من العميل في جداول الإجراءات.
class SecurityResponseService {
  static Future<Map<String, dynamic>> executeAction({
    required String actionType,
    required String targetIdentifier,
    required String reason,
    int durationMinutes = 60,
    bool isSimulation = false,
    String? notes,
  }) {
    return SecurityFunctionClient.invoke('security-incident-response', body: {
      'action_type': actionType,
      'target_identifier': targetIdentifier,
      'reason': reason,
      'duration_minutes': durationMinutes,
      'is_simulation': isSimulation,
      'notes': notes,
    });
  }

  static Future<Map<String, dynamic>> revokeAction(
    String actionId, {
    String notes = 'إلغاء بأمر المحقق الأمني',
  }) {
    return SecurityFunctionClient.invoke('security-incident-response', body: {
      'action': 'revoke',
      'action_id': actionId,
      'notes': notes,
    });
  }

  static Future<Map<String, dynamic>> updateAlertStatus(
    String alertId,
    String status, {
    String? notes,
  }) {
    return SecurityFunctionClient.invoke('security-alert-dispatch', body: {
      'alert_id': alertId,
      'status': status,
      'notes': notes,
    });
  }

  static Future<Map<String, dynamic>> exportEvents({
    int limit = 100,
    String? severity,
    String? eventType,
    String? sourceIp,
  }) {
    final params = <String, dynamic>{'limit': limit};
    if (severity != null) params['severity'] = severity;
    if (eventType != null) params['event_type'] = eventType;
    if (sourceIp != null) params['source_ip'] = sourceIp;
    return SecurityFunctionClient.invoke(
      'security-event-export',
      queryParameters: params,
      method: HttpMethod.get,
    );
  }

  static Future<Map<String, dynamic>> generateReport({
    String? caseId,
    String? incidentId,
  }) {
    final params = <String, dynamic>{};
    if (caseId != null) params['case_id'] = caseId;
    if (incidentId != null) params['incident_id'] = incidentId;
    return SecurityFunctionClient.invoke(
      'investigation-report',
      queryParameters: params,
      method: HttpMethod.get,
    );
  }
}
