import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/category.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

class ManageCategoriesScreen extends StatefulWidget {
  const ManageCategoriesScreen({super.key});

  @override
  State<ManageCategoriesScreen> createState() => _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState extends State<ManageCategoriesScreen> {
  List<CategoryModel> _categories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshFromDb();
  }

  Future<void> _refreshFromDb() async {
    setState(() => _isLoading = true);
    try {
      await context.read<RecipeProvider>().init();
      if (!mounted) return;
      _categories = context.read<RecipeProvider>().categories;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  int _getRecipesCount(String categoryId) {
    return context
        .read<RecipeProvider>()
        .recipes
        .where((r) => r.categoryId == categoryId)
        .length;
  }

  void _showAddDialog() {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    String? selectedIcon;

    final iconOptions = {
      'main_dish': '🍲',
      'dessert': '🍰',
      'appetizer': '🍟',
      'soup': '🥣',
      'drink': '🥤',
      'salad': '🥗',
      'bread': '🍞',
      'meat': '🥩',
    };

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.cardColor(ctx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'إضافة تصنيف جديد',
            style: AppTheme.cairo(
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary(ctx),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'اسم التصنيف',
                    hintText: 'مثال: حلويات',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppTheme.primaryGreen,
                        width: 2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'الوصف (اختياري)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppTheme.primaryGreen,
                        width: 2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'اختر الأيقونة:',
                    style: AppTheme.cairo(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(ctx),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: iconOptions.entries.map((entry) {
                    final isSelected = selectedIcon == entry.key;
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() => selectedIcon = entry.key);
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primaryGreen.withValues(alpha: 0.15)
                              : AppTheme.surfaceRaised(ctx),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.primaryGreen
                                : AppTheme.borderColor(ctx),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            entry.value,
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('يرجى إدخال اسم التصنيف'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                final category = CategoryModel(
                  id: 'cat_${DateTime.now().millisecondsSinceEpoch}',
                  name: nameController.text.trim(),
                  description: descController.text.trim().isNotEmpty
                      ? descController.text.trim()
                      : null,
                  icon: selectedIcon,
                );
                Navigator.pop(ctx);
                try {
                  await context.read<RecipeProvider>().addCategory(category);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم إضافة التصنيف بنجاح'),
                      backgroundColor: AppTheme.primaryGreen,
                    ),
                  );
                  await _refreshFromDb();
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString().replaceFirst('Exception: ', '')),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text(
                'إضافة',
                style: TextStyle(
                  color: AppTheme.primaryGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(CategoryModel category) {
    final nameController = TextEditingController(text: category.name);
    final descController = TextEditingController(text: category.description ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'تعديل التصنيف',
          style: AppTheme.cairo(
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary(ctx),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'اسم التصنيف',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppTheme.primaryGreen,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'الوصف',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppTheme.primaryGreen,
                    width: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('يرجى إدخال اسم التصنيف'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              category.name = nameController.text.trim();
              category.description = descController.text.trim().isNotEmpty
                  ? descController.text.trim()
                  : null;
              Navigator.pop(ctx);
              try {
                await context.read<RecipeProvider>().updateCategory(category);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تم تعديل التصنيف بنجاح'),
                    backgroundColor: AppTheme.primaryGreen,
                  ),
                );
                await _refreshFromDb();
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(e.toString().replaceFirst('Exception: ', '')),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text(
              'حفظ',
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

  void _deleteCategory(CategoryModel category) {
    final recipesCount = _getRecipesCount(category.id);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'حذف التصنيف',
          style: AppTheme.cairo(
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary(ctx),
          ),
        ),
        content: Text(
          'هل أنت متأكد من حذف تصنيف "${category.name}"؟\n'
          'سيؤثر هذا على $recipesCount وصفة.',
          style: AppTheme.cairo(
            fontSize: 13,
            color: AppTheme.textSecondary(ctx),
          ),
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
                await context.read<RecipeProvider>().deleteCategory(category.id);
                if (!mounted) return;
                await _refreshFromDb();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تم حذف التصنيف بنجاح'),
                    backgroundColor: AppTheme.primaryGreen,
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(e.toString().replaceFirst('Exception: ', '')),
                    backgroundColor: Colors.red,
                  ),
                );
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

  IconData _getCategoryIcon(String? iconKey) {
    switch (iconKey) {
      case 'main_dish':
        return Icons.restaurant;
      case 'dessert':
        return Icons.cake;
      case 'appetizer':
        return Icons.lunch_dining;
      case 'soup':
        return Icons.soup_kitchen;
      case 'drink':
        return Icons.local_cafe;
      case 'salad':
        return Icons.eco;
      case 'bread':
        return Icons.bakery_dining;
      case 'meat':
        return Icons.set_meal;
      default:
        return Icons.category;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      title: 'إدارة التصنيفات',
      subtitle: 'تنظيم تصنيفات الوصفات وإضافتها وتعديلها',
      titleIcon: Icons.category_rounded,
      currentRoute: AppRoutes.manageCategories,
      breadcrumb: 'التصنيفات',
      onRefresh: _refreshFromDb,
      actions: [
        IconButton(
          tooltip: 'إضافة تصنيف',
          icon: const Icon(Icons.add_circle_outline),
          onPressed: _showAddDialog,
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
            : _categories.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 8),
                    itemCount: _categories.length,
                    itemBuilder: (context, index) =>
                        _buildCategoryCard(_categories[index]),
                  ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return AdminEmptyState(
      icon: Icons.category_outlined,
      title: 'لا توجد تصنيفات',
      message: 'ابدأ بإضافة تصنيف جديد لتنظيم الوصفات',
      action: ElevatedButton.icon(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('إضافة تصنيف',
            style: TextStyle(color: Colors.white)),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryGreen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryCard(CategoryModel category) {
    final recipesCount = _getRecipesCount(category.id);

    return AdminSectionCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _getCategoryIcon(category.icon),
              color: AppTheme.primaryGreen,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  style: AppTheme.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                if (category.description != null &&
                    category.description!.isNotEmpty)
                  Text(
                    category.description!,
                    style: AppTheme.cairo(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.restaurant_menu,
                        size: 14, color: AppTheme.textSecondary(context)),
                    const SizedBox(width: 4),
                    Text(
                      '$recipesCount وصفة',
                      style: AppTheme.cairo(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: category.isActive ? Colors.green : Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      category.isActive ? 'نشط' : 'غير نشط',
                      style: AppTheme.cairo(
                        fontSize: 11,
                        color: category.isActive ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _buildActionChip(
            icon: Icons.edit,
            label: 'تعديل',
            color: AppTheme.primaryGreen,
            onTap: () => _showEditDialog(category),
          ),
          const SizedBox(width: 6),
          _buildActionChip(
            icon: Icons.delete,
            label: 'حذف',
            color: Colors.red,
            onTap: () => _deleteCategory(category),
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                style: AppTheme.cairo(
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
