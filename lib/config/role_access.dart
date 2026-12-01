import '../models/user.dart';

/// ════════════════════════════════════════════════════════════════════════════
/// قواعد الوصول الموحّدة للأدوار
/// - المدير العام: لوحة الإدارة + مركز التحقيق الأمني
/// - المدير الأمني / المحقق: مركز التحقيق فقط، دون لوحة الإدارة
/// ════════════════════════════════════════════════════════════════════════════

/// هل يحق لهذا الحساب فتح لوحة التحكم الإدارية؟
bool canAccessAdminDashboard(UserModel? user) =>
    user != null && user.isAdmin && !user.isSecurityAdmin;

/// هل يحق لهذا الحساب فتح مركز العمليات والتحقيق الأمني؟
/// يشمل ذلك المدير الأمني والمحققين، وكذلك المدير العام الذي يملك صلاحية الإشراف.
bool canAccessSoc(UserModel? user) =>
    user != null && user.isSecurityInvestigator;

/// هل هذا الحساب ينتمي إلى الدور الأمني تحديداً؟
bool isSecurityAccount(UserModel? user) => user != null && user.isSecurityAdmin;

/// تسمية عربية موحّدة للدور تُ عرض في الأشرطة الجانبية.
String roleLabelArabic(UserModel? user) {
  if (user == null) return 'ضيف';
  if (user.role == 'security_investigator') return 'محقق جنائي رقمي';
  if (user.isSecurityAdmin) return 'مدير أمني';
  if (user.isSuperAdmin) return 'مدير عام';
  if (user.isAdmin) return 'مدير نظام';
  if (user.isChef) return 'شيف';
  return 'مستخدم';
}
