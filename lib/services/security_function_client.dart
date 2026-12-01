import 'package:supabase_flutter/supabase_flutter.dart';

/// استثناء موحّد لكل الدوال الطرفية الأمنية.
/// يحمل رمزاً قابلاً للعرض مثل mfa_required / reauth_required / rate_limit_exceeded
/// بدلاً من إخفاء الخطأ داخل debugPrint.
class SecurityFunctionException implements Exception {
  final String message;
  final String code;
  final int status;

  const SecurityFunctionException({
    required this.message,
    required this.code,
    required this.status,
  });

  bool get requiresMfa => code == 'mfa_required';
  bool get requiresReauth => code == 'reauth_required';
  bool get isRateLimited => code == 'rate_limit_exceeded' || status == 429;

  @override
  String toString() => 'SecurityFunctionException($code, $status): $message';
}

/// عميل رقيق فوق Supabase Functions: يفشل بوضوح ولا يخفي الاستجابة.
class SecurityFunctionClient {
  static final SupabaseClient _client = Supabase.instance.client;

  static Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {'raw': data};
  }

  static String _extractMessage(dynamic details, int status) {
    final map = _asMap(details);
    final error = map['error']?.toString() ?? map['message']?.toString();
    if (error != null && error.isNotEmpty) return error;
    if (details is String && details.isNotEmpty) return details;
    return 'فشل استدعاء الخدمة الأمنية (HTTP $status)';
  }

  static Future<Map<String, dynamic>> invoke(
    String functionName, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    HttpMethod method = HttpMethod.post,
  }) async {
    try {
      final response = await _client.functions.invoke(
        functionName,
        body: body,
        queryParameters: queryParameters,
        method: method,
      );
      if (response.status < 200 || response.status >= 300) {
        throw SecurityFunctionException(
          message: _extractMessage(response.data, response.status),
          code: _asMap(response.data)['code']?.toString() ??
              'http_${response.status}',
          status: response.status,
        );
      }
      return _asMap(response.data);
    } on FunctionException catch (e) {
      throw SecurityFunctionException(
        message: _extractMessage(e.details, e.status),
        code: _asMap(e.details)['code']?.toString() ?? 'http_${e.status}',
        status: e.status,
      );
    } on SecurityFunctionException {
      rethrow;
    } catch (e) {
      throw SecurityFunctionException(
        message: 'تعذر الاتصال بالخدمة الأمنية: ${e.toString().replaceAll('Exception: ', '')}',
        code: 'network_error',
        status: 0,
      );
    }
  }
}
