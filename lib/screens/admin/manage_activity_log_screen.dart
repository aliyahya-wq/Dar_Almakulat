import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/activity_log.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

class ManageActivityLogScreen extends StatefulWidget {
  const ManageActivityLogScreen({super.key});

  @override
  State<ManageActivityLogScreen> createState() => _ManageActivityLogScreenState();
}

class _ManageActivityLogScreenState extends State<ManageActivityLogScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<ActivityLogModel> _logs = [];
  List<ActivityLogModel> _filteredLogs = [];
  String _actionFilter = 'الكل';
  bool _isLoading = true;
  final Map<String, String> _userNameCache = {};

  final List<String> _actionTypes = [
    'الكل',
    'تسجيل الدخول',
    'تسجيل الخروج',
    'إنشاء حساب',
    'إضافة وصفة',
    'تعديل وصفة',
    'حذف وصفة',
    'إعجاب بوصفة',
    'تعليق',
    'متابعة مستخدم',
    'إبلاغ',
    'تحديث الملف الشخصي',
  ];

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);
    final adminProvider = context.read<AdminProvider>();
    final authProvider = context.read<AuthProvider>();
    try {
      _logs = await adminProvider.getActivityLogs();
      for (final log in _logs) {
        if (!_userNameCache.containsKey(log.userId)) {
          final user = await authProvider.getUserById(log.userId);
          _userNameCache[log.userId] = user?.name ?? 'مستخدم غير معروف';
        }
      }
    } catch (e) {
      debugPrint('خطأ في تحميل السجل: $e');
    }
    _applyFilters();
    if (mounted) setState(() => _isLoading = false);
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredLogs = _logs.where((log) {
        final details = (log.details ?? '').toLowerCase();
        final searchMatch = log.userId.toLowerCase().contains(query) || details.contains(query);
        final actionMatch = _actionFilter == 'الكل' || log.actionLabel == _actionFilter;
        return searchMatch && actionMatch;
      }).toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      title: 'سجل النشاطات',
      subtitle: 'متابعة جميع أنشطة المستخدمين داخل المنصة',
      titleIcon: Icons.history_rounded,
      currentRoute: AppRoutes.manageActivityLog,
      breadcrumb: 'سجل النشاطات',
      onRefresh: _loadLogs,
      actions: [
        AdminStatusPill(
          label: '${_filteredLogs.length} نشاط',
          status: AdminStatus.info,
          icon: Icons.history_rounded,
        ),
      ],
      child: Responsive.constrainWidth(
        context,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminSectionCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              child: Column(
                children: [
                  AdminSearchField(
                    controller: _searchController,
                    hint: 'بحث في النشاطات...',
                    onChanged: (_) => _applyFilters(),
                    onClear: () {
                      _searchController.clear();
                      _applyFilters();
                    },
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _actionTypes.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) =>
                          _buildFilterChip(_actionTypes[index]),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(48),
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  )
                : _filteredLogs.isEmpty
                    ? const AdminEmptyState(
                        icon: Icons.history,
                        title: 'لا توجد نشاطات',
                        message: 'لم يتم تسجيل أي نشاط بعد',
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 8),
                        itemCount: _filteredLogs.length,
                        itemBuilder: (context, index) =>
                            _buildLogCard(_filteredLogs[index]),
                      ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    return AdminFilterChip(
      label: label,
      selected: _actionFilter == label,
      onTap: () {
        setState(() => _actionFilter = label);
        _applyFilters();
      },
    );
  }

  Widget _buildLogCard(ActivityLogModel log) {
    final color = _getActionColor(log.action);
    final icon = _getActionIcon(log.action);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _userNameCache[log.userId] ?? 'مستخدم غير معروف',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        log.actionLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (log.details != null && log.details!.isNotEmpty)
                  Text(
                    log.details!,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.access_time,
                        size: 12, color: AppTheme.textSecondary(context)),
                    const SizedBox(width: 4),
                    Text(
                      '${log.createdAt.day}/${log.createdAt.month}/${log.createdAt.year} '
                      '${log.createdAt.hour}:${log.createdAt.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getActionColor(String action) {
    switch (action) {
      case 'login':
        return AppTheme.primaryGreen;
      case 'logout':
        return Colors.grey;
      case 'register':
        return const Color(0xFF1565C0);
      case 'add_recipe':
        return AppTheme.secondaryOrange;
      case 'edit_recipe':
        return AppTheme.secondaryOrange;
      case 'delete_recipe':
        return AppTheme.error;
      case 'like_recipe':
        return Colors.red;
      case 'comment':
        return const Color(0xFF1565C0);
      case 'follow':
      case 'unfollow':
        return const Color(0xFF6A1B9A);
      case 'report':
        return const Color(0xFFEF6C00);
      case 'update_profile':
        return const Color(0xFF00838F);
      default:
        return Colors.grey;
    }
  }

  IconData _getActionIcon(String action) {
    switch (action) {
      case 'login':
        return Icons.login;
      case 'logout':
        return Icons.logout;
      case 'register':
        return Icons.person_add;
      case 'add_recipe':
        return Icons.add_circle;
      case 'edit_recipe':
        return Icons.edit;
      case 'delete_recipe':
        return Icons.delete;
      case 'like_recipe':
        return Icons.favorite;
      case 'comment':
        return Icons.comment;
      case 'follow':
        return Icons.person_add;
      case 'unfollow':
        return Icons.person_remove;
      case 'report':
        return Icons.flag;
      case 'update_profile':
        return Icons.person;
      default:
        return Icons.info;
    }
  }
}
