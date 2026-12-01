import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/category.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/responsive.dart';

class AllCategoriesScreen extends StatefulWidget {
  const AllCategoriesScreen({super.key});

  @override
  State<AllCategoriesScreen> createState() => _AllCategoriesScreenState();
}

class _AllCategoriesScreenState extends State<AllCategoriesScreen> {
  List<CategoryModel> get _categories => context.read<RecipeProvider>().categories;

  IconData _getCategoryIcon(String? iconName) {
    switch (iconName) {
      case 'main_dish':
        return Icons.restaurant;
      case 'dessert':
        return Icons.cake;
      case 'appetizer':
        return Icons.tapas;
      case 'soup':
        return Icons.soup_kitchen;
      case 'drink':
        return Icons.local_cafe;
      case 'salad':
        return Icons.eco;
      default:
        return Icons.restaurant_menu;
    }
  }

  Color _getCategoryColor(int index) {
    const colors = [
      AppTheme.primaryGreen,
      AppTheme.secondaryOrange,
      Color(0xFF5C6BC0),
      Color(0xFFEF5350),
      Color(0xFF26A69A),
      Color(0xFFAB47BC),
      Color(0xFF42A5F5),
      Color(0xFF66BB6A),
    ];
    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.primaryGreen,
          foregroundColor: Colors.white,
          title: Text(
            'التصنيفات',
            style: AppTheme.cairo(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: RefreshIndicator(
          color: AppTheme.primaryGreen,
          onRefresh: () async {
            await context.read<RecipeProvider>().refresh();
            if (mounted) setState(() {});
          },
          child: Responsive.constrainWidth(
            context,
            child: _categories.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.55,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.category_outlined,
                                  size: 80, color: Colors.grey[300]),
                              const SizedBox(height: 16),
                              const Text(
                                'لا توجد تصنيفات',
                                style: TextStyle(
                                    fontSize: 18,
                                    color: Color(0xFF555555),
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'لم يتم إضافة أي تصنيفات بعد\nاسحب للأسفل لتحديث الصفحة',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 14, color: Colors.grey[400]),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : _buildCategoriesGrid(),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoriesGrid() {
    final categories = _categories;
    final crossCount = Responsive.gridCrossAxisCount(context, mobile: 2, tablet: 3, desktop: 4);
    final aspectRatio = Responsive.gridChildAspectRatio(context, mobile: 1.05, tablet: 1.15, desktop: 1.25);
    final pad = Responsive.padding(context, mobile: 12, tablet: 16);

    return Padding(
      padding: EdgeInsets.all(pad),
      child: GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossCount,
          childAspectRatio: aspectRatio,
          crossAxisSpacing: pad,
          mainAxisSpacing: pad,
        ),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final color = _getCategoryColor(index);
          final recipeCount =
              context.read<RecipeProvider>().recipes.where((r) => r.categoryId == cat.id).length;

          return GestureDetector(
            onTap: () {
              Navigator.pushNamed(
                context,
                AppRoutes.category,
                arguments: {'categoryId': cat.id},
              );
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getCategoryIcon(cat.icon),
                      size: 28,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    cat.name,
                    style: AppTheme.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$recipeCount وصفة',
                    style: AppTheme.cairo(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
