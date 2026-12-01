import 'package:flutter/material.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/recipe.dart';
import '../../providers/auth_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/responsive.dart';
import 'package:provider/provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/app_image.dart';

class FavoriteRecipesScreen extends StatefulWidget {
  const FavoriteRecipesScreen({super.key});

  @override
  State<FavoriteRecipesScreen> createState() => _FavoriteRecipesScreenState();
}

class _FavoriteRecipesScreenState extends State<FavoriteRecipesScreen> {
  List<RecipeModel> _favorites = [];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  void _loadFavorites() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final allRecipes = context.read<RecipeProvider>().recipes;
    _favorites = allRecipes
        .where((r) => r.likedByUserIds.contains(user.id))
        .toList();
  }

  void _removeFromFavorites(RecipeModel recipe) async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    await context.read<RecipeProvider>().unlikeRecipe(recipe.id, user.id);
    setState(() {
      _favorites.removeWhere((r) => r.id == recipe.id);
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تمت إزالة "${recipe.title}" من المفضلة'),
        backgroundColor: const Color(0xFFFF8F00),
        action: SnackBarAction(
          label: 'تراجع',
          textColor: Colors.white,
          onPressed: () async {
            await context.read<RecipeProvider>().likeRecipe(recipe.id, user.id);
            if (mounted) {
              setState(() {
                _loadFavorites();
              });
            }
          },
        ),
      ),
    );
  }

  void _navigateToRecipeDetail(String recipeId) {
    Navigator.pushNamed(context, AppRoutes.recipeDetail,
        arguments: {'recipeId': recipeId});
  }

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('المفضلة'),
        centerTitle: true,
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        actions: [
          if (_favorites.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_favorites.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Responsive.constrainWidth(
        context,
        child: user == null
            ? _buildLoginPrompt()
            : _favorites.isEmpty
                ? _buildEmptyState()
                : _buildFavoritesList(),
      ),
    );
  }

  Widget _buildLoginPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 24),
            const Text(
              'سجّل الدخول لعرض المفضلة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'أضف وصفاتك المفضلة للوصول إليها بسرعة',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.login),
              icon: const Icon(Icons.login),
              label: const Text('تسجيل الدخول'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return EmptyStatePresets.noFavorites();
  }

  Widget _buildFavoritesList() {
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _loadFavorites());
      },
      color: AppTheme.primaryGreen,
      child: ListView.builder(
      padding: EdgeInsets.all(Responsive.padding(context, mobile: 12)),
      itemCount: _favorites.length,
      itemBuilder: (context, index) {
        final recipe = _favorites[index];
        final chefFuture = context.read<AuthProvider>().getUserById(recipe.chefId);

        return Dismissible(
          key: Key(recipe.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(left: 20),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.delete, color: Colors.white),
                SizedBox(width: 8),
                Text('حذف',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          onDismissed: (_) => _removeFromFavorites(recipe),
          child: Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 2,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _navigateToRecipeDetail(recipe.id),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 95,
                        height: 95,
                        child: AppImage(
                          imagePath: recipe.displayImage,
                          width: 95,
                          height: 95,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            recipe.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          FutureBuilder<dynamic>(
                              future: chefFuture,
                              builder: (context, snapshot) {
                                final chef = snapshot.data;
                                if (chef == null) return const SizedBox.shrink();
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                            Text(
                                      chef.name,
                                      style: TextStyle(
                                          fontSize: 13, color: Colors.grey[600]),
                                    ),
                                  ],
                                );
                              },
                            ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.star,
                                    color: Color(0xFFFF8F00), size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  recipe.averageRating.toStringAsFixed(1),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                const SizedBox(width: 12),
                                Icon(Icons.access_time,
                                    color: Colors.grey[400], size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  '${recipe.cookingTime} دقيقة',
                                  style: TextStyle(
                                      fontSize: 13, color: Colors.grey[600]),
                                ),
                                const SizedBox(width: 12),
                                Icon(Icons.favorite,
                                    color: Colors.red[400], size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  '${recipe.likesCount}',
                                  style: TextStyle(
                                      fontSize: 13, color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _removeFromFavorites(recipe),
                      icon: const Icon(
                        Icons.favorite,
                        color: Colors.red,
                        size: 28,
                      ),
                      tooltip: 'إزالة من المفضلة',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      ),
    );
  }
}
