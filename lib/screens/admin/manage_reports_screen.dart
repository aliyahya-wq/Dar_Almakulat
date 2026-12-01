import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/report.dart';
import '../../models/user.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

class ManageReportsScreen extends StatefulWidget {
  const ManageReportsScreen({super.key});

  @override
  State<ManageReportsScreen> createState() => _ManageReportsScreenState();
}

class _ManageReportsScreenState extends State<ManageReportsScreen> {
  List<ReportModel> _reports = [];
  List<ReportModel> _filteredReports = [];
  String _statusFilter = 'الكل';
  bool _isLoading = true;
  final Map<String, UserModel?> _userCache = {};

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final adminProvider = context.read<AdminProvider>();
      final authProvider = context.read<AuthProvider>();
      _reports = await adminProvider.getReports();
      for (final report in _reports) {
        if (!_userCache.containsKey(report.reporterId)) {
          _userCache[report.reporterId] = await authProvider.getUserById(report.reporterId);
        }
      }
    } catch (e) {
      debugPrint('خطأ في تحميل البلاغات: $e');
    }
    _applyFilters();
    if (mounted) setState(() => _isLoading = false);
  }

  void _applyFilters() {
    setState(() {
      _filteredReports = _reports.where((report) {
        if (_statusFilter == 'الكل') return true;
        if (_statusFilter == 'قيد المراجعة') return report.isPending;
        if (_statusFilter == 'تم الحل') return report.isResolved;
        if (_statusFilter == 'تم الرفض') return report.isDismissed;
        return true;
      }).toList();
    });
  }

  void _resolveReport(ReportModel report) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('حل البلاغ'),
        content: const Text('هل تريد تعليم هذا البلاغ كـ "تم الحل"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await context.read<AdminProvider>().resolveReport(report.id);
                await _loadReports();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم حل البلاغ'),
                      backgroundColor: AppTheme.primaryGreen,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text(
              'حل',
              style: TextStyle(
                color: AppTheme.primaryGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _dismissReport(ReportModel report) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('رفض البلاغ'),
        content: const Text('هل تريد رفض هذا البلاغ؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await context.read<AdminProvider>().dismissReport(report.id);
                await _loadReports();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم رفض البلاغ'),
                      backgroundColor: Color(0xFFFF8F00),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text(
              'رفض',
              style: TextStyle(
                color: Color(0xFFFF8F00),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getTargetLabel(ReportTarget target) {
    switch (target) {
      case ReportTarget.recipe:
        return 'وصفة';
      case ReportTarget.comment:
        return 'تعليق';
      case ReportTarget.user:
        return 'مستخدم';
    }
  }

  IconData _getTargetIcon(ReportTarget target) {
    switch (target) {
      case ReportTarget.recipe:
        return Icons.restaurant_menu;
      case ReportTarget.comment:
        return Icons.comment;
      case ReportTarget.user:
        return Icons.person;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      title: 'صفحة البلاغات',
      subtitle: 'مراجعة بلاغات المستخدمين وحلها أو رفضها',
      titleIcon: Icons.flag_outlined,
      currentRoute: AppRoutes.manageReports,
      breadcrumb: 'البلاغات',
      onRefresh: _loadReports,
      actions: [
        AdminStatusPill(
          label: '${_filteredReports.length} بلاغ',
          status: AdminStatus.info,
          icon: Icons.flag_outlined,
        ),
      ],
      child: Responsive.constrainWidth(
        context,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminSectionCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              child: SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _buildFilterChip('الكل', _reports.length),
                    const SizedBox(width: 8),
                    _buildFilterChip('قيد المراجعة',
                        _reports.where((r) => r.isPending).length),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                        'تم الحل', _reports.where((r) => r.isResolved).length),
                    const SizedBox(width: 8),
                    _buildFilterChip('تم الرفض',
                        _reports.where((r) => r.isDismissed).length),
                  ],
                ),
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
                : _filteredReports.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 8),
                        itemCount: _filteredReports.length,
                        itemBuilder: (context, index) =>
                            _buildReportCard(_filteredReports[index]),
                      ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, int count) {
    return AdminFilterChip(
      label: '$label ($count)',
      selected: _statusFilter == label,
      onTap: () {
        setState(() => _statusFilter = label);
        _applyFilters();
      },
    );
  }

  Widget _buildEmptyState() {
    return const AdminEmptyState(
      icon: Icons.flag_outlined,
      title: 'لا توجد بلاغات',
    );
  }

  Widget _buildReportCard(ReportModel report) {
    final reporter = _userCache[report.reporterId];
    final statusColor = report.isPending
        ? const Color(0xFFFF8F00)
        : report.isResolved
            ? AppTheme.primaryGreen
            : AppTheme.textSecondary(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: report.isPending
              ? const Color(0xFFFF8F00).withValues(alpha: 0.3)
              : AppTheme.borderColor(context),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _getTargetColor(report.target).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getTargetIcon(report.target),
                  color: _getTargetColor(report.target),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'بلاغ: ${_getTargetLabel(report.target)}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            report.statusArabic,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'المبلّغ: ${reporter?.name ?? 'غير معروف'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceRaised(context),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'السبب: ${report.reason}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                if (report.description != null &&
                    report.description!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    report.description!,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.access_time,
                  size: 12, color: AppTheme.textSecondary(context)),
              const SizedBox(width: 4),
              Text(
                '${report.createdAt.day}/${report.createdAt.month}/${report.createdAt.year}',
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary(context),
                ),
              ),
              const Spacer(),
              if (report.isPending) ...[
                TextButton.icon(
                  onPressed: () => _resolveReport(report),
                  icon: const Icon(Icons.check_circle_outline,
                      color: AppTheme.primaryGreen, size: 18),
                  label: const Text(
                    'حل',
                    style: TextStyle(
                      color: AppTheme.primaryGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => _dismissReport(report),
                  icon: const Icon(Icons.cancel_outlined,
                      color: Color(0xFFFF8F00), size: 18),
                  label: const Text(
                    'رفض',
                    style: TextStyle(
                      color: Color(0xFFFF8F00),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Color _getTargetColor(ReportTarget target) {
    switch (target) {
      case ReportTarget.recipe:
        return const Color(0xFFFF8F00);
      case ReportTarget.comment:
        return const Color(0xFF1565C0);
      case ReportTarget.user:
        return const Color(0xFF6A1B9A);
    }
  }
}
