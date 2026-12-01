import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/trash_item.dart';
import '../../providers/admin_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

class ManageTrashScreen extends StatefulWidget {
  const ManageTrashScreen({super.key});

  @override
  State<ManageTrashScreen> createState() => _ManageTrashScreenState();
}

class _ManageTrashScreenState extends State<ManageTrashScreen> {
  List<TrashItemModel> _trashItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTrash();
  }

  Future<void> _loadTrash() async {
    setState(() => _isLoading = true);
    if (!mounted) return;
    try {
      _trashItems = await context.read<AdminProvider>().getTrashItems();
    } catch (e) {
      debugPrint('خطأ في تحميل سلة المحذوفات: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _restoreItem(TrashItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'استعادة العنصر',
          style: AppTheme.cairo(
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary(ctx),
          ),
        ),
        content: Text(
          'هل تريد استعادة "${item.name}"؟',
          style: AppTheme.cairo(
            fontSize: 13,
            color: AppTheme.textSecondary(ctx),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'استعادة',
              style: TextStyle(
                color: AppTheme.success,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;
    try {
      await context.read<AdminProvider>().restoreItem(item.itemType, item.originalId);
      await _loadTrash();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تمت استعادة العنصر'),
            backgroundColor: AppTheme.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  Future<void> _permanentDelete(TrashItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'حذف نهائي',
          style: AppTheme.cairo(
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary(ctx),
          ),
        ),
        content: Text(
          'هل أنت متأكد من الحذف النهائي؟\nلا يمكن التراجع عن هذا الإجراء.',
          style: AppTheme.cairo(
            fontSize: 13,
            color: AppTheme.textSecondary(ctx),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'حذف نهائي',
              style: TextStyle(color: AppTheme.error, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;
    try {
      await context.read<AdminProvider>().permanentDeleteItem(item.itemType, item.originalId);
      await _loadTrash();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم الحذف نهائياً'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  Future<void> _emptyTrash() async {
    if (_trashItems.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'تفريغ السلة',
          style: AppTheme.cairo(
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary(ctx),
          ),
        ),
        content: Text(
          'هل تريد حذف نهائياً جميع العناصر (${_trashItems.length})؟\nلا يمكن التراجع.',
          style: AppTheme.cairo(
            fontSize: 13,
            color: AppTheme.textSecondary(ctx),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'تفريغ',
              style: TextStyle(color: AppTheme.error, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;
    try {
      await context.read<AdminProvider>().emptyTrash();
      await _loadTrash();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تفريغ السلة'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      title: 'سلة المحذوفات',
      subtitle: 'استعادة العناصر المحذوفة أو حذفها نهائياً',
      titleIcon: Icons.delete_sweep_rounded,
      currentRoute: AppRoutes.manageTrash,
      breadcrumb: 'سلة المحذوفات',
      onRefresh: _loadTrash,
      actions: [
        AdminStatusPill(
          label: '${_trashItems.length} عنصر',
          status: AdminStatus.warning,
          icon: Icons.delete_outline,
        ),
        if (_trashItems.isNotEmpty)
          IconButton(
            tooltip: 'تفريغ السلة',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: _emptyTrash,
          ),
      ],
      child: Responsive.constrainWidth(
        context,
        child: _isLoading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child: CircularProgressIndicator(color: AppTheme.primaryGreen),
                ),
              )
            : _trashItems.isEmpty
                ? const AdminEmptyState(
                    icon: Icons.delete_outline,
                    title: 'السلة فارغة',
                    message: 'لا توجد عناصر محذوفة',
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryOrange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline,
                                color: AppTheme.secondaryOrange, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              '${_trashItems.length} عنصر في سلة المحذوفات',
                              style: AppTheme.cairo(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.secondaryOrange,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 8),
                        itemCount: _trashItems.length,
                        itemBuilder: (context, index) =>
                            _buildTrashCard(_trashItems[index]),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildTrashCard(TrashItemModel item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.error.withValues(alpha: 0.2)),
        boxShadow: AppTheme.isDark(context) ? null : AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _getTypeColor(item.itemType).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _getTypeIcon(item.itemType),
              color: _getTypeColor(item.itemType),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: AppTheme.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle ?? '',
                  style: AppTheme.cairo(
                    fontSize: 11,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'حُذف: ${item.deletedAt.day}/${item.deletedAt.month}/${item.deletedAt.year}',
                  style: AppTheme.cairo(
                    fontSize: 11,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.restore, color: AppTheme.success),
                onPressed: () => _restoreItem(item),
                tooltip: 'استعادة',
                padding: const EdgeInsets.all(6),
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.delete_forever, color: AppTheme.error),
                onPressed: () => _permanentDelete(item),
                tooltip: 'حذف نهائي',
                padding: const EdgeInsets.all(6),
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'recipe':
        return Icons.restaurant_menu;
      case 'user':
        return Icons.person;
      case 'category':
        return Icons.category;
      case 'comment':
        return Icons.comment;
      default:
        return Icons.delete;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'recipe':
        return AppTheme.secondaryOrange;
      case 'user':
        return const Color(0xFF1565C0);
      case 'category':
        return const Color(0xFF6A1B9A);
      case 'comment':
        return AppTheme.primaryGreen;
      default:
        return Colors.grey;
    }
  }
}
