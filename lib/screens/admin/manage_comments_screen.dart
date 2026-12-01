import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/comment.dart';
import '../../models/recipe.dart';
import '../../models/user.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

class ManageCommentsScreen extends StatefulWidget {
  const ManageCommentsScreen({super.key});

  @override
  State<ManageCommentsScreen> createState() => _ManageCommentsScreenState();
}

class _ManageCommentsScreenState extends State<ManageCommentsScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<CommentModel> _comments = [];
  List<CommentModel> _filteredComments = [];
  bool _isLoading = true;
  final Map<String, UserModel?> _userCache = {};
  final Map<String, RecipeModel?> _recipeCache = {};

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  Future<void> _loadComments() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final adminProvider = context.read<AdminProvider>();
      final authProvider = context.read<AuthProvider>();
      final recipeProvider = context.read<RecipeProvider>();
      _comments = await adminProvider.getAllComments();
      for (final comment in _comments) {
        if (!_userCache.containsKey(comment.userId)) {
          _userCache[comment.userId] = await authProvider.getUserById(comment.userId);
        }
        if (!_recipeCache.containsKey(comment.recipeId)) {
          _recipeCache[comment.recipeId] = await recipeProvider.getRecipeById(comment.recipeId);
        }
      }
    } catch (e) {
      debugPrint('خطأ في تحميل التعليقات: $e');
    }
    _applyFilters();
    if (mounted) setState(() => _isLoading = false);
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredComments = _comments.where((comment) {
        final textMatch = comment.text.toLowerCase().contains(query);
        final user = _userCache[comment.userId];
        final userMatch = (user?.name ?? '').toLowerCase().contains(query);
        final recipe = _recipeCache[comment.recipeId];
        final recipeMatch = (recipe?.title ?? '').toLowerCase().contains(query);
        return textMatch || userMatch || recipeMatch;
      }).toList();
    });
  }

  void _deleteComment(CommentModel comment) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('حذف التعليق'),
        content: const Text('هل أنت متأكد من حذف هذا التعليق؟ لا يمكن التراجع عن هذا الإجراء.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await context.read<AdminProvider>().deleteComment(comment.id);
                await _loadComments();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم حذف التعليق'),
                      backgroundColor: AppTheme.primaryGreen,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString()),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text(
              'حذف',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      title: 'إدارة التعليقات',
      subtitle: 'مراجعة تعليقات المستخدمين وإدارتها',
      titleIcon: Icons.comment_outlined,
      currentRoute: AppRoutes.manageComments,
      breadcrumb: 'التعليقات',
      onRefresh: _loadComments,
      actions: [
        AdminStatusPill(
          label: '${_filteredComments.length} تعليق',
          status: AdminStatus.info,
          icon: Icons.comment_outlined,
        ),
      ],
      child: Responsive.constrainWidth(
        context,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminSectionCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              child: AdminSearchField(
                controller: _searchController,
                hint: 'ابحث في التعليقات...',
                onChanged: (_) => _applyFilters(),
                onClear: () {
                  _searchController.clear();
                  _applyFilters();
                },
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
                : _filteredComments.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 8),
                        itemCount: _filteredComments.length,
                        itemBuilder: (context, index) =>
                            _buildCommentCard(_filteredComments[index]),
                      ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const AdminEmptyState(
      icon: Icons.comment_outlined,
      title: 'لا توجد تعليقات',
    );
  }

  Widget _buildCommentCard(CommentModel comment) {
    final user = _userCache[comment.userId];
    final recipe = _recipeCache[comment.recipeId];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor(context)),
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
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.15),
                backgroundImage: user?.profileImage != null
                    ? NetworkImage(user!.profileImage!) as ImageProvider
                    : null,
                child: user?.profileImage == null
                    ? const Icon(Icons.person, color: AppTheme.primaryGreen, size: 18)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.name ?? 'مجهول',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    Text(
                      'عن وصفة: ${recipe?.title ?? 'وصفة محذوفة'}',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              _buildActionChip(
                icon: Icons.delete,
                label: 'حذف',
                color: AppTheme.error,
                onTap: () => _deleteComment(comment),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.surfaceRaised(context),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              comment.text,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textPrimary(context),
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.access_time,
                  size: 12, color: AppTheme.textSecondary(context)),
              const SizedBox(width: 4),
              Text(
                '${comment.createdAt.day}/${comment.createdAt.month}/${comment.createdAt.year}',
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary(context),
                ),
              ),
              if (comment.replies.isNotEmpty) ...[
                const Spacer(),
                Icon(Icons.reply,
                    size: 14, color: AppTheme.textSecondary(context)),
                const SizedBox(width: 4),
                Text(
                  '${comment.replies.length} رد',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: color.withValues(alpha: 0.4)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
