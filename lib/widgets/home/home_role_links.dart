import 'package:flutter/material.dart';

import '../../config/role_access.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/user.dart';

/// ════════════════════════════════════════════════════════════════════════════
/// روابط القائمة الجانبية الخاصة بالأدوار في الصفحة الرئيسية
/// - المدير العام: لوحة التحكم + مركز التحقيق الأمني
/// - المدير الأمني: مركز التحقيق فقط (لا يظهر زر لوحة التحكم)
/// - بقية الأدوار: لا تظهر روابط إدارية أو أمنية
/// ════════════════════════════════════════════════════════════════════════════
class HomeRoleLinks extends StatelessWidget {
  final UserModel? user;
  final ValueChanged<String> onNavigate;

  const HomeRoleLinks({
    super.key,
    required this.user,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final showAdmin = canAccessAdminDashboard(user);
    final showSoc = canAccessSoc(user);

    if (!showAdmin && !showSoc) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 18, color: AppTheme.borderColor(context)),
        _header('الوصول الإداري والأمني', context),
        if (showAdmin)
          _tile(
            context,
            icon: Icons.admin_panel_settings_rounded,
            title: 'لوحة التحكم',
            subtitle: 'إدارة المنصة والمحتوى',
            color: AppTheme.primaryOrange,
            route: AppRoutes.adminDashboard,
          ),
        if (showSoc)
          _tile(
            context,
            icon: Icons.shield_rounded,
            title: 'مركز التحقيق الأمني',
            subtitle: 'العمليات والتحقيق الجنائي الرقمي',
            color: const Color(0xFF0284C7),
            route: AppRoutes.socDashboard,
          ),
      ],
    );
  }

  Widget _header(String title, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Text(
        title,
        style: AppTheme.cairo(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppTheme.textSecondary(context),
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required String route,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: AppTheme.cairo(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppTheme.textPrimary(context),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTheme.cairo(
          fontSize: 10.5,
          color: AppTheme.textSecondary(context),
        ),
      ),
      onTap: () => onNavigate(route),
    );
  }
}
