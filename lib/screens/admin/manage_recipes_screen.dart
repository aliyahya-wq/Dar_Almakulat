import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/recipe.dart';
import '../../models/user.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

class ManageRecipesScreen extends StatefulWidget {
  const ManageRecipesScreen({super.key});

  @override
  State<ManageRecipesScreen> createState() => _ManageRecipesScreenState();
}

class _ManageRecipesScreenState extends State<ManageRecipesScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<RecipeModel> _recipes = [];
  List<RecipeModel> _filteredRecipes = [];
  String _statusFilter = 'الكل';
  bool _isLoading = true;
  final Map<String, UserModel?> _userCache = {};

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  Future<void> _loadRecipes() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final adminProvider = context.read<AdminProvider>();
      final authProvider = context.read<AuthProvider>();
      _recipes = await adminProvider.getAllRecipes();
      for (final recipe in _recipes) {
        if (!_userCache.containsKey(recipe.chefId)) {
          _userCache[recipe.chefId] = await authProvider.getUserById(recipe.chefId);
        }
      }
    } catch (e) {
      debugPrint('خطأ في تحميل الوصفات: $e');
    }
    _applyFilters();
    if (mounted) setState(() => _isLoading = false);
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredRecipes = _recipes.where((recipe) {
        final titleMatch = recipe.title.toLowerCase().contains(query);
        final chef = _userCache[recipe.chefId];
        final chefMatch = (chef?.name ?? '').toLowerCase().contains(query);
        final statusMatch = _statusFilter == 'الكل' ||
            (_statusFilter == 'مقبولة' && recipe.isApproved) ||
            (_statusFilter == 'قيد الانتظار' && !recipe.isApproved);
        return (titleMatch || chefMatch) && statusMatch;
      }).toList();
    });
  }

  Future<void> _toggleApproval(RecipeModel recipe) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          recipe.isApproved ? 'إلغاء قبول الوصفة' : 'قبول الوصفة',
        ),
        content: Text(
          recipe.isApproved
              ? 'هل تريد إلغاء قبول وصفة "${recipe.title}"؟'
              : 'هل تريد قبول وصفة "${recipe.title}"؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              recipe.isApproved ? 'إلغاء القبول' : 'قبول',
              style: const TextStyle(
                color: AppTheme.primaryGreen,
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
      await context.read<AdminProvider>().toggleRecipeApproval(recipe.id);
      await _loadRecipes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              recipe.isApproved ? 'تم إلغاء القبول' : 'تم قبول الوصفة',
            ),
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
  }

  void _deleteRecipe(RecipeModel recipe) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('حذف الوصفة'),
        content: Text(
          'هل أنت متأكد من حذف وصفة "${recipe.title}"؟ لا يمكن التراجع عن هذا الإجراء.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await context.read<AdminProvider>().deleteRecipe(recipe.id);
                await _loadRecipes();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم حذف الوصفة'),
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
      title: 'إدارة الوصفات',
      subtitle: 'مراجعة الوصفات واعتمادها وإدارتها',
      titleIcon: Icons.restaurant_menu_rounded,
      currentRoute: AppRoutes.manageRecipes,
      breadcrumb: 'الوصفات',
      onRefresh: _loadRecipes,
      actions: [
        AdminStatusPill(
          label: '${_filteredRecipes.length} وصفة',
          status: AdminStatus.info,
          icon: Icons.restaurant_menu_rounded,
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
                    hint: 'ابحث في الوصفات...',
                    onChanged: (_) => _applyFilters(),
                    onClear: () {
                      _searchController.clear();
                      _applyFilters();
                    },
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _buildFilterChip('الكل'),
                        const SizedBox(width: 8),
                        _buildFilterChip('مقبولة'),
                        const SizedBox(width: 8),
                        _buildFilterChip('قيد الانتظار'),
                      ],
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
                : _filteredRecipes.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadRecipes,
                        color: AppTheme.primaryGreen,
                        child: ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 8),
                          itemCount: _filteredRecipes.length,
                          itemBuilder: (context, index) =>
                              _buildRecipeCard(_filteredRecipes[index]),
                        ),
                      ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    return AdminFilterChip(
      label: label,
      selected: _statusFilter == label,
      onTap: () {
        setState(() => _statusFilter = label);
        _applyFilters();
      },
    );
  }

  Widget _buildEmptyState() {
    return AdminEmptyState(
      icon: Icons.restaurant_menu,
      title: 'لا توجد وصفات',
    );
  }

  Widget _buildRecipeCard(RecipeModel recipe) {
    final chef = _userCache[recipe.chefId];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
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
        children: [
          Row(
            children: [
              Container(
                width: 65,
                height: 65,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: recipe.displayImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(recipe.displayImage!, fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.restaurant,
                                    color: AppTheme.primaryGreen, size: 30)),
                      )
                    : const Icon(
                        Icons.restaurant,
                        color: AppTheme.primaryGreen,
                        size: 30,
                      ),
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
                            recipe.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: recipe.isApproved
                                ? AppTheme.primaryGreen.withValues(alpha: 0.1)
                                : const Color(0xFFFF8F00).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            recipe.isApproved ? 'مقبولة' : 'قيد الانتظار',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: recipe.isApproved
                                  ? AppTheme.primaryGreen
                                  : const Color(0xFFFF8F00),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'الشيف: ${chef?.name ?? 'غير معروف'}',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary(context)),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.star, color: Color(0xFFFF8F00), size: 14),
                        const SizedBox(width: 2),
                        Text(
                          recipe.averageRating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFF8F00),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(Icons.favorite, size: 14, color: Colors.red[300]),
                        const SizedBox(width: 2),
                        Text(
                          '${recipe.likesCount}',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary(context)),
                        ),
                        const SizedBox(width: 12),
                        Icon(Icons.visibility,
                            size: 14, color: AppTheme.textSecondary(context)),
                        const SizedBox(width: 2),
                        Text(
                          '${recipe.visitCount}',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary(context)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildActionChip(
                icon: recipe.isApproved ? Icons.unpublished : Icons.check_circle,
                label: recipe.isApproved ? 'إلغاء القبول' : 'قبول',
                color: recipe.isApproved ? const Color(0xFFFF8F00) : AppTheme.primaryGreen,
                onTap: () => _toggleApproval(recipe),
              ),
              const SizedBox(width: 8),
              _buildActionChip(
                icon: Icons.delete,
                label: 'حذف',
                color: Colors.red,
                onTap: () => _deleteRecipe(recipe),
              ),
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
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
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
