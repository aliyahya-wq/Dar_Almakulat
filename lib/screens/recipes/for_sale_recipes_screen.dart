import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/recipe.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/responsive.dart';
import '../../services/currency_service.dart';
import '../../widgets/app_image.dart';

class ForSaleRecipesScreen extends StatefulWidget {
  final bool isEmbedded;
  const ForSaleRecipesScreen({super.key, this.isEmbedded = false});

  @override
  State<ForSaleRecipesScreen> createState() => _ForSaleRecipesScreenState();
}

class _ForSaleRecipesScreenState extends State<ForSaleRecipesScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  String? _error;
  List<RecipeModel> _recipes = [];
  final String _selectedCategory = 'الكل';

  static const Color _espresso = Color(0xFF1C1310);
  static const Color _cardBorder = Color(0xFFF1E7DF);

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  Future<void> _loadRecipes() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final provider = context.read<RecipeProvider>();
      final authProvider = context.read<AuthProvider>();
      final recipes =
          await provider.getForSaleRecipes(authProvider.currentUser?.id);
      if (mounted) {
        setState(() {
          _recipes = recipes;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<RecipeModel> get _filteredRecipes {
    final q = _searchController.text.trim().toLowerCase();
    return _recipes.where((r) {
      final matchesQuery = q.isEmpty ||
          r.title.toLowerCase().contains(q) ||
          r.description.toLowerCase().contains(q);
      final matchesCategory = _selectedCategory == 'الكل' ||
          r.categoryId == _selectedCategory;
      return matchesQuery && matchesCategory;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isChefOrAdmin = authProvider.isChef || authProvider.isAdmin;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground(context),
      appBar: widget.isEmbedded
          ? null
          : AppBar(
              title: Text(
                'سوق الوصفات الحصرية',
                style: AppTheme.cairo(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              centerTitle: true,
              backgroundColor: _espresso,
              elevation: 0,
              actions: [
                if (isChefOrAdmin)
                  IconButton(
                    tooltip: 'إضافة وصفة للبيع',
                    icon: const Icon(Icons.add_circle_outline_rounded,
                        color: Colors.white),
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.addRecipe)
                            .then((_) => _loadRecipes()),
                  ),
                const SizedBox(width: 8),
              ],
            ),
      body: RefreshIndicator(
        onRefresh: _loadRecipes,
        color: AppTheme.primaryOrange,
        backgroundColor: Colors.white,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: _buildHeaderHero(),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: Responsive.padding(context, mobile: 16),
                  vertical: 12,
                ),
                child: _buildSearchBar(),
              ),
            ),
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(
                      color: AppTheme.primaryOrange),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                child: _buildErrorState(),
              )
            else if (_filteredRecipes.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(),
              )
            else
              _buildRecipesGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderHero() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [_espresso, Color(0xFF352013), _espresso],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.storefront_rounded,
                    color: Color(0xFF4ADE80), size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أشهى الوصفات الاحترافية',
                      style: AppTheme.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'اكتشف وصفات حصرية بأسعار رمزية تدعم الطهاة المبدعين',
                      style: AppTheme.cairo(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        style: AppTheme.cairo(
          fontSize: 13.5,
          color: _espresso,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: 'ابحث بالاسم، المكونات، أو الطاهي...',
          hintStyle: AppTheme.cairo(
            color: AppTheme.textSecondary(context).withValues(alpha: 0.7),
            fontSize: 12.5,
          ),
          prefixIcon: const Icon(Icons.search_rounded,
              color: AppTheme.primaryOrange, size: 20),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear_rounded,
                      color: AppTheme.textSecondary(context), size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildRecipesGrid() {
    final screenW = MediaQuery.of(context).size.width;
    final crossAxisCount = screenW < 600 ? 1 : (screenW < 960 ? 2 : 3);
    final pad = Responsive.padding(context, mobile: 16);

    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: pad, vertical: 8),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisExtent: crossAxisCount == 1 ? 160 : 330,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final recipe = _filteredRecipes[i];
            return crossAxisCount == 1
                ? _buildHorizontalSaleCard(recipe)
                : _buildVerticalSaleCard(recipe);
          },
          childCount: _filteredRecipes.length,
        ),
      ),
    );
  }

  Widget _buildHorizontalSaleCard(RecipeModel recipe) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.recipeDetail,
          arguments: {'recipeId': recipe.id},
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 130,
                  height: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppImage(
                        imagePath: recipe.displayImage,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            CurrencyService.format(recipe.price, recipe.currency),
                            style: AppTheme.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      recipe.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.cairo(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: _espresso,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      recipe.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.cairo(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            color: Color(0xFFFFC107), size: 16),
                        const SizedBox(width: 3),
                        Text(
                          recipe.averageRating.toStringAsFixed(1),
                          style: AppTheme.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _espresso,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryOrange,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.shopping_bag_outlined,
                                  color: Colors.white, size: 13),
                              const SizedBox(width: 4),
                              Text(
                                'عرض الوصفة',
                                style: AppTheme.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerticalSaleCard(RecipeModel recipe) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.recipeDetail,
          arguments: {'recipeId': recipe.id},
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 55,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppImage(
                    imagePath: recipe.displayImage,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16A34A),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${recipe.price.toStringAsFixed(0)} ر.س',
                        style: AppTheme.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 45,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _espresso,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            color: Color(0xFFFFC107), size: 16),
                        const SizedBox(width: 3),
                        Text(
                          recipe.averageRating.toStringAsFixed(1),
                          style: AppTheme.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _espresso,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryOrange,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'شراء الآن',
                            style: AppTheme.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF16A34A).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.shopping_bag_outlined,
                  size: 64, color: Color(0xFF16A34A)),
            ),
            const SizedBox(height: 18),
            Text(
              'لا توجد وصفات معروضة للبيع حالياً',
              style: AppTheme.cairo(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _espresso,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'تابع الطهاة المفضلين لديك لتصلك إشعارات بالوصفات الحصرية الجديدة فور نشرها',
              textAlign: TextAlign.center,
              style: AppTheme.cairo(
                fontSize: 13,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 48, color: AppTheme.error),
          const SizedBox(height: 12),
          Text(
            'حدث خطأ أثناء تحميل الوصفات',
            style: AppTheme.cairo(
                fontSize: 16, fontWeight: FontWeight.w700, color: _espresso),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadRecipes,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('إعادة المحاولة',
                style: AppTheme.cairo(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
