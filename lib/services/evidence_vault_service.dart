import 'package:supabase_flutter/supabase_flutter.dart';

import 'security_function_client.dart';

/// خزنة الأدلة: الروابط الموقّعة والتحقق الخادمي تتم داخل دالة طرفية،
/// ولا يُمنح العميل مفتاح service_role أو رابطاً دائماً للملف.
class EvidenceVaultService {
  static Future<String> createSignedUrl(
    String evidenceId, {
    int expiresInSeconds = 60,
  }) async {
    final result = await SecurityFunctionClient.invoke(
      'security-evidence-vault',
      body: {
        'evidence_id': evidenceId,
        'action': 'sign',
        'expires_in': expiresInSeconds,
      },
    );
    final url = result['signed_url']?.toString();
    if (url == null || url.isEmpty) {
      throw const SecurityFunctionException(
        message: 'لم يُرجع الخادم رابطاً موقّعاً',
        code: 'missing_signed_url',
        status: 200,
      );
    }
    return url;
  }

  static Future<Map<String, dynamic>> verifyEvidence(String evidenceId) {
    return SecurityFunctionClient.invoke('security-evidence-vault', body: {
      'evidence_id': evidenceId,
      'action': 'verify',
    });
  }

  static Future<Map<String, dynamic>> healthCheck() {
    return SecurityFunctionClient.invoke(
      'security-health-check',
      method: HttpMethod.get,
    );
  }
}
