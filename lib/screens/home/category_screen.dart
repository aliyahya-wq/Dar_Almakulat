import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/recipe.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/recipe_card.dart';
import '../../widgets/empty_state_widget.dart';

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  @override
  Widget build(BuildContext context) {
    final categoryId = AppRoutes.getCategoryId(context);
    final recipeProvider = context.read<RecipeProvider>();
    final category = recipeProvider.categories.where((c) => c.id == categoryId).firstOrNull;
    final recipes = recipeProvider.recipes.where((r) => r.categoryId == categoryId).toList();
    final categoryName = category?.name ?? 'التصنيف';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.primaryGreen,
          foregroundColor: Colors.white,
          title: Text(
            categoryName,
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
          child: recipes.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.6,
                      child: _buildEmptyState(categoryName),
                    ),
                  ],
                )
              : _buildRecipeGrid(recipes),
        ),
      ),
    );
  }

  Widget _buildRecipeGrid(List<RecipeModel> recipes) {
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(Responsive.padding(context, mobile: 8)),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: Responsive.gridCrossAxisCount(context),
        childAspectRatio: Responsive.gridChildAspectRatio(context, mobile: 0.68),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: recipes.length,
      itemBuilder: (context, index) {
        return RecipeCard(
          recipe: recipes[index],
          showCategory: false,
        );
      },
    );
  }

  Widget _buildEmptyState(String categoryName) {
    return EmptyStatePresets.noRecipes();
  }
}
