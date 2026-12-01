import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_brand.dart';
import '../../config/app_version.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/recipe.dart';
import '../../models/category.dart';
import '../../models/user.dart';
import '../../models/cooking_video.dart';
import '../../providers/auth_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/cooking_video_provider.dart';
import '../../widgets/recipe_card.dart';
import '../../widgets/enhanced_bottom_nav.dart';
import '../../widgets/shimmer_loading.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/app_footer.dart';
import '../../widgets/app_download_dialog.dart';
import '../../widgets/app_image.dart';
import '../../widgets/app_header.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/home/home_role_links.dart';
import '../../utils/responsive.dart';
import '../../services/platform_intelligence_service.dart';
import '../chefs/chefs_directory_view.dart';
import '../cooking/cooking_videos_screen.dart';
import '../meal_planner/meal_planner_screen.dart';
import '../cookbooks/cookbooks_screen.dart';
import '../recipes/for_sale_recipes_screen.dart';

class HomeScreen extends StatefulWidget {
  final int initialIndex;
  const HomeScreen({super.key, this.initialIndex = 0});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  int _currentNavIndex = 0;

  // Search state
  bool _isSearching = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  List<RecipeModel>? _searchResults;
  bool _searchLoading = false;

  // Category filter (for search/filter mode)
  String? _selectedCategoryId;

  // Hero carousel
  late PageController _heroPageCtrl;
  int _heroPage = 0;

  // Tab animation
  late AnimationController _tabAnimCtrl;
  late Animation<double> _tabFade;
  List<UserModel> _featuredChefs = [];

  @override
  void initState() {
    super.initState();
    _currentNavIndex = widget.initialIndex;
    _heroPageCtrl = PageController(viewportFraction: 0.92);
    _tabAnimCtrl = AnimationController(
        duration: const Duration(milliseconds: 280), vsync: this);
    _tabFade =
        CurvedAnimation(parent: _tabAnimCtrl, curve: Curves.easeInOut);
    _tabAnimCtrl.forward();
    // Auto-load recipes on start
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RecipeProvider>().init();
      _loadChefs();
    });
  }

  void _loadChefs() {
    context.read<AuthProvider>().getAllChefs().then((chefs) {
      if (mounted) {
        setState(() {
          _featuredChefs = chefs.take(12).toList();
        });
      }
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _searchController.dispose();
    _heroPageCtrl.dispose();
    _tabAnimCtrl.dispose();
    super.dispose();
  }

  // ─── Navigation ───
  void _onNavItemTapped(int index) {
    if (_currentNavIndex != index) {
      _tabAnimCtrl.forward(from: 0);
      setState(() {
        _currentNavIndex = index;
        _isSearching = false;
      });
    }
  }

  // ─── Search ───
  void _startSearch() {
    setState(() {
      _isSearching = true;
      _selectedCategoryId = null;
    });
  }

  void _clearSearch() {
    setState(() {
      _isSearching = false;
      _searchQuery = '';
      _searchResults = null;
      _searchLoading = false;
      _searchController.clear();
    });
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
    if (value.length < 2) {
      setState(() {
        _searchResults = null;
        _searchLoading = false;
      });
      return;
    }
    setState(() => _searchLoading = true);
    context.read<RecipeProvider>().searchRecipes(value).then((res) {
      if (mounted && _isSearching) {
        setState(() {
          _searchResults = res;
          _searchLoading = false;
        });
      }
    });
  }

  // ─── Category filter ───
  void _toggleCategory(String? categoryId) {
    setState(() {
      _selectedCategoryId =
          _selectedCategoryId == categoryId ? null : categoryId;
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        appBar: _buildAppBar(user),
        drawer: _buildDrawer(user),
        body: FadeTransition(
          opacity: _tabFade,
          child: Responsive.constrainWidth(
            context,
            child: _buildBody(),
          ),
        ),
        bottomNavigationBar: _buildBottomNavBar(),
      ),
    );
  }

  Widget _buildBody() {
    // Search active
    if (_isSearching) return _buildSearchResultsView();

    switch (_currentNavIndex) {
      case 1:
        return _buildChefsTab();
      case 2:
        return const CookingVideosScreen(isEmbedded: true);
      case 3:
        return const MealPlannerScreen(isEmbedded: true);
      case 4:
        return const CookbooksScreen(isEmbedded: true);
      case 5:
        return const ForSaleRecipesScreen(isEmbedded: true);
      case 0:
      default:
        return _buildHomeView();
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // HOME VIEW — multi-section reactive layout
  // ═══════════════════════════════════════════════════════════════
  Future<void> _onRefresh() async {
    await Future.wait([
      context.read<RecipeProvider>().init(),
      context.read<CookingVideoProvider>().refresh(),
    ]);
    _loadChefs();
  }

  Widget _buildHomeView() {
    return Consumer<RecipeProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const _HomeShimmer();
        }

        final recipes = provider.recipes;
        final videos = context.watch<CookingVideoProvider>().approvedVideos;

        // Section data
        final aiPredictions = provider.getSmartRecommendations(limit: 8);
        final featured = _getFeaturedRecipes(recipes);
        final trending = _getTrendingRecipes(recipes);
        final latest = _getLatestRecipes(recipes);
        final filtered = _selectedCategoryId != null
            ? recipes.where((r) => r.categoryId == _selectedCategoryId).toList()
            : <RecipeModel>[];

        return RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppTheme.primaryGreen,
          child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            // ── Search bar ──
            SliverToBoxAdapter(child: _buildSearchBar()),

            // ── Category rail (always visible) ──
            SliverToBoxAdapter(
              child: _buildCategoryRail(provider.categories),
            ),

            // ── Filtered view (when category selected) ──
            if (_selectedCategoryId != null) ...[
              SliverToBoxAdapter(
                child: _buildSectionHeader(
                  'نتائج التصنيف',
                  icon: Icons.filter_list_rounded,
                  count: filtered.length,
                ),
              ),
              if (filtered.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: EmptyStatePresets.noRecipes(
                        onRefresh: () => setState(
                            () => _selectedCategoryId = null)),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Responsive.padding(context, mobile: 10),
                    vertical: 4,
                  ),
                  sliver: _buildRecipeSliverGrid(filtered),
                ),
            ]

            // ── Normal home sections ──
            else ...[
              // 1) Hero Carousel
              if (featured.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _buildSectionHeader(
                    'أبرز أطباق اليوم',
                    icon: Icons.local_fire_department_rounded,
                    iconColor: AppTheme.primaryOrange,
                  ),
                ),
                SliverToBoxAdapter(
                  child: _buildHeroCarousel(featured),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 8)),
              ],

              // 1.5) AI Predictive Recommendations
              if (aiPredictions.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _buildSectionHeader(
                    'توصيات الذكاء الاصطناعي لك (تنبؤ فائق بالذوق)',
                    icon: Icons.auto_awesome_rounded,
                    iconColor: AppTheme.primaryOrange,
                  ),
                ),
                SliverToBoxAdapter(
                  child: _buildAIPredictionsCarousel(aiPredictions),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              ],

              // 2) Trending horizontal
              if (trending.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _buildSectionHeader(
                    'الأكثر شعبيةً وإعجاباً',
                    icon: Icons.trending_up_rounded,
                    iconColor: const Color(0xFFF59E0B),
                    action: _buildSeeAllButton(AppRoutes.search),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _buildTrendingCarousel(trending),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              ],

              // 2.5) Top Chefs
              if (_featuredChefs.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _buildSectionHeader(
                    'طهاة مميزون نوصي بمتابعتهم',
                    icon: Icons.stars_rounded,
                    iconColor: AppTheme.primaryOrange,
                    action: _buildSeeAllButton(AppRoutes.chefsList),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _buildChefsCarousel(_featuredChefs),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              ],

              // 2.7) Cooking Videos Preview
              if (videos.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _buildSectionHeader(
                    'فيديوهات الطهي الملهمة',
                    icon: Icons.play_circle_filled_rounded,
                    iconColor: const Color(0xFFEF4444),
                    action: _buildSeeAllButton(AppRoutes.cookingVideos),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _buildVideosCarousel(videos),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              ],

              // 3) Latest grid
              if (latest.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _buildSectionHeader(
                    'أحدث وصفات المجتمع',
                    icon: Icons.new_releases_rounded,
                    iconColor: AppTheme.freshGreen,
                    count: latest.length,
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Responsive.padding(context, mobile: 10),
                    vertical: 4,
                  ),
                  sliver: _buildRecipeSliverGrid(latest),
                ),
              ],

              // 4) Empty state
              if (recipes.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: EmptyStatePresets.noRecipes(
                        onRefresh: () =>
                            context.read<RecipeProvider>().init()),
                  ),
                ),
            ],

            // Footer
            const SliverToBoxAdapter(child: AppFooter()),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
          ),
        );
      },
    );
  }

  // ─── Section helpers ───
  List<RecipeModel> _getFeaturedRecipes(List<RecipeModel> all) {
    final sorted = List<RecipeModel>.from(all)
      ..sort((a, b) => b.averageRating.compareTo(a.averageRating));
    return sorted.take(7).toList();
  }

  List<RecipeModel> _getTrendingRecipes(List<RecipeModel> all) {
    return PlatformIntelligenceService.instance.predictTrendingVelocity(all, limit: 10);
  }

  Widget _buildAIPredictionsCarousel(List<RecipePredictionResult> predictions) {
    return SizedBox(
      height: 255,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
          horizontal: Responsive.padding(context, mobile: 12),
          vertical: 4,
        ),
        itemCount: predictions.length,
        itemBuilder: (context, index) {
          final item = predictions[index];
          return GestureDetector(
            onTap: () {
              context.read<RecipeProvider>().trackUserBehavior(
                recipeId: item.recipe.id,
                categoryId: item.recipe.categoryId,
                ingredients: item.recipe.ingredients,
                cookingTime: item.recipe.cookingTime,
                isLiked: false,
              );
              Navigator.pushNamed(
                context,
                AppRoutes.recipeDetail,
                arguments: item.recipe.id,
              );
            },
            child: Container(
              width: 175,
              margin: const EdgeInsets.only(left: 10),
              decoration: BoxDecoration(
                color: AppTheme.cardColor(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.borderColor(context),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius:
                            const BorderRadius.vertical(top: Radius.circular(16)),
                        child: SizedBox(
                          height: 100,
                          width: double.infinity,
                          child: AppImage(
                            imagePath: item.recipe.image,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.bolt_rounded,
                                  color: Colors.white, size: 12),
                              const SizedBox(width: 2),
                              Text(
                                '${item.matchPercentage.toStringAsFixed(0)}% تطابق',
                                style: AppTheme.cairo(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.recipe.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.cairo(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryOrange.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.predictionReason,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.cairo(
                              fontSize: 9.5,
                              color: AppTheme.primaryOrange,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.timer_outlined,
                                size: 12, color: Colors.grey),
                            const SizedBox(width: 3),
                            Text(
                              '${item.recipe.cookingTime} د',
                              style: AppTheme.cairo(
                                  fontSize: 10.5, color: Colors.grey),
                            ),
                            const Spacer(),
                            const Icon(Icons.star_rounded,
                                size: 13, color: Color(0xFFF59E0B)),
                            const SizedBox(width: 2),
                            Text(
                              item.recipe.averageRating.toStringAsFixed(1),
                              style: AppTheme.cairo(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary(context),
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
          );
        },
      ),
    );
  }

  List<RecipeModel> _getLatestRecipes(List<RecipeModel> all) {
    final sorted = List<RecipeModel>.from(all)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted.take(20).toList();
  }

  // ═══════════════════════════════════════════════════════════════
  // HERO CAROUSEL
  // ═══════════════════════════════════════════════════════════════
  Widget _buildHeroCarousel(List<RecipeModel> recipes) {
    return Column(
      children: [
        SizedBox(
          height: Responsive.value(context,
              mobile: 230.0, tablet: 290.0, desktop: 340.0),
          child: PageView.builder(
            controller: _heroPageCtrl,
            itemCount: recipes.length,
            onPageChanged: (i) => setState(() => _heroPage = i),
            itemBuilder: (context, index) {
              return _buildHeroCard(recipes[index]);
            },
          ),
        ),
        const SizedBox(height: 10),
        // Dots indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(recipes.length, (i) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _heroPage == i ? 20 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: _heroPage == i
                    ? AppTheme.primaryOrange
                    : AppTheme.sandBorder,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _buildHeroCard(RecipeModel recipe) {
    final catName = _getCategoryName(recipe.categoryId);
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.recipeDetail,
        arguments: {'recipeId': recipe.id},
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background image
            _buildHeroImage(recipe.displayImage),
            // Gradient
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.72),
                  ],
                  stops: const [0.45, 1.0],
                ),
              ),
            ),
            // Content overlay
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Category
                    if (catName.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryOrange.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          catName,
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    // Title
                    Text(
                      recipe.title,
                      style: AppTheme.cairo(
                        fontSize: Responsive.fontSize(context, mobile: 17),
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    // Meta row
                    Row(
                      children: [
                        _heroMeta(Icons.star_rounded, AppTheme.starFilled,
                            recipe.averageRating.toStringAsFixed(1)),
                        const SizedBox(width: 12),
                        _heroMeta(Icons.timer_outlined, Colors.white70,
                            '${recipe.cookingTime} دقيقة'),
                        const SizedBox(width: 12),
                        _heroMeta(
                            Icons.favorite_rounded,
                            AppTheme.primaryOrange,
                            '${recipe.likesCount}'),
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

  Widget _heroMeta(IconData icon, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTheme.cairo(
            fontSize: 12,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroImage(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return Container(
        color: AppTheme.primaryOrange.withValues(alpha: 0.15),
        child: const Center(
          child: Icon(Icons.restaurant_rounded,
              size: 60, color: AppTheme.primaryOrange),
        ),
      );
    }
    return Image.network(
      imagePath,
      fit: BoxFit.cover,
      errorBuilder: (_, e, s) => Container(
        color: AppTheme.primaryOrange.withValues(alpha: 0.15),
        child: const Center(
          child: Icon(Icons.restaurant_rounded,
              size: 60, color: AppTheme.primaryOrange),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // TRENDING CAROUSEL (horizontal)
  // ═══════════════════════════════════════════════════════════════
  Widget _buildTrendingCarousel(List<RecipeModel> recipes) {
    return SizedBox(
      height: 250,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
          horizontal: Responsive.padding(context, mobile: 12),
          vertical: 4,
        ),
        itemCount: recipes.length,
        itemBuilder: (context, index) => RecipeCard(
          recipe: recipes[index],
          mode: RecipeCardMode.horizontal,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // CHEFS CAROUSEL (horizontal)
  // ═══════════════════════════════════════════════════════════════
  Widget _buildChefsCarousel(List<UserModel> chefs) {
    return SizedBox(
      height: 125,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
          horizontal: Responsive.padding(context, mobile: 12),
        ),
        itemCount: chefs.length,
        itemBuilder: (context, index) {
          final chef = chefs[index];
          return GestureDetector(
            onTap: () => Navigator.pushNamed(
              context,
              AppRoutes.chefDetail,
              arguments: chef.id,
            ),
            child: Container(
              width: 90,
              margin: const EdgeInsets.only(left: 10),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [AppTheme.primaryOrange, AppTheme.freshGreen],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryOrange.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: AppAvatar(
                      imageUrl: chef.profileImage,
                      name: chef.name,
                      radius: 28,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    chef.name,
                    style: AppTheme.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    '${chef.followersIds.length} متابع',
                    style: AppTheme.cairo(
                      fontSize: 9.5,
                      color: AppTheme.textSecondary(context),
                    ),
                    maxLines: 1,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // COOKING VIDEOS CAROUSEL (horizontal)
  // ═══════════════════════════════════════════════════════════════
  Widget _buildVideosCarousel(List<CookingVideoModel> videos) {
    return SizedBox(
      height: 175,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
          horizontal: Responsive.padding(context, mobile: 12),
        ),
        itemCount: videos.length,
        itemBuilder: (context, index) {
          final video = videos[index];
          return GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.cookingVideos),
            child: Container(
              width: 140,
              margin: const EdgeInsets.only(left: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.black,
                boxShadow: AppTheme.cardShadow,
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (video.thumbnailUrl != null && video.thumbnailUrl!.isNotEmpty)
                    Image.network(
                      video.thumbnailUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: AppTheme.primaryOrange.withValues(alpha: 0.2),
                        child: const Icon(Icons.videocam, color: Colors.white, size: 36),
                      ),
                    )
                  else
                    Container(
                      color: const Color(0xFF1E293B),
                      child: const Icon(Icons.videocam, color: Colors.white, size: 36),
                    ),
                  // Dark gradient
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.8),
                        ],
                      ),
                    ),
                  ),
                  // Play button icon
                  const Center(
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.white54,
                      child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                    ),
                  ),
                  // Bottom title & chef name
                  Positioned(
                    bottom: 8,
                    left: 8,
                    right: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          video.title,
                          style: AppTheme.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          video.chefName,
                          style: AppTheme.cairo(
                            fontSize: 9.5,
                            color: Colors.white70,
                          ),
                          maxLines: 1,
                        ),
                      ],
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

  // ═══════════════════════════════════════════════════════════════
  // CATEGORY RAIL
  // ═══════════════════════════════════════════════════════════════
  Widget _buildCategoryRail(List<CategoryModel> categories) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
          horizontal: Responsive.padding(context, mobile: 12),
          vertical: 6,
        ),
        children: [
          _buildCatChip(null, Icons.grid_view_rounded, 'الكل'),
          ...categories.map(
            (cat) => _buildCatChip(cat.id, _catIcon(cat.name), cat.name),
          ),
        ],
      ),
    );
  }

  Widget _buildCatChip(String? id, IconData icon, String label) {
    final selected = _selectedCategoryId == id;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: GestureDetector(
        onTap: () => _toggleCategory(id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryOrange : AppTheme.cardColor(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppTheme.primaryOrange : AppTheme.borderColor(context),
              width: 1.5,
            ),
            boxShadow: selected ? AppTheme.buttonShadow : AppTheme.cardShadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 15,
                  color: selected
                      ? Colors.white
                      : AppTheme.textSecondary(context)),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppTheme.cairo(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppTheme.textPrimary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _catIcon(String name) {
    if (name.contains('حلويات')) return Icons.cake_rounded;
    if (name.contains('مقبلات')) return Icons.tapas;
    if (name.contains('شوربات')) return Icons.soup_kitchen;
    if (name.contains('مشروبات')) return Icons.local_cafe_rounded;
    if (name.contains('سلط')) return Icons.eco_rounded;
    if (name.contains('مشاوي') || name.contains('لحوم')) {
      return Icons.outdoor_grill_rounded;
    }
    return Icons.restaurant_rounded;
  }

  // ═══════════════════════════════════════════════════════════════
  // RECIPE SLIVER GRID
  // ═══════════════════════════════════════════════════════════════
  Widget _buildRecipeSliverGrid(List<RecipeModel> recipes) {
    final crossCount =
        Responsive.gridCrossAxisCount(context, mobile: 2, tablet: 3, desktop: 4);
    final childRatio = Responsive.gridChildAspectRatio(
        context, mobile: 0.72, tablet: 0.78, desktop: 0.85);
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossCount,
        childAspectRatio: childRatio,
        crossAxisSpacing: Responsive.padding(context, mobile: 10, tablet: 14),
        mainAxisSpacing: Responsive.padding(context, mobile: 10, tablet: 14),
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => RecipeCard(recipe: recipes[index]),
        childCount: recipes.length,
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SEARCH RESULTS VIEW
  // ═══════════════════════════════════════════════════════════════
  Widget _buildSearchResultsView() {
    return Column(
      children: [
        // Inline search field
        _buildInlineSearchField(),
        Expanded(child: _buildSearchResults()),
      ],
    );
  }

  Widget _buildInlineSearchField() {
    return Container(
      padding: EdgeInsets.fromLTRB(
          Responsive.padding(context), 8, Responsive.padding(context), 4),
      color: AppTheme.scaffoldBackground(context),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        onChanged: _onSearchChanged,
        style: AppTheme.cairo(
          fontSize: 15,
          color: AppTheme.textPrimary(context),
        ),
        decoration: InputDecoration(
          hintText: 'ابحث عن وصفة، طبق، أو مكوّن...',
          hintStyle: AppTheme.cairo(
              fontSize: 14, color: AppTheme.textSecondary(context)),
          prefixIcon:
              const Icon(Icons.search, color: AppTheme.primaryOrange, size: 22),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear,
                      color: AppTheme.textSecondary(context), size: 20),
                  onPressed: _clearSearch,
                )
              : null,
          filled: true,
          fillColor: AppTheme.inputFill(context),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide:
                BorderSide(color: AppTheme.borderColor(context), width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide:
                BorderSide(color: AppTheme.borderColor(context), width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide:
                const BorderSide(color: AppTheme.primaryOrange, width: 2),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_searchQuery.length < 2) {
      return _buildSearchPlaceholder();
    }
    if (_searchLoading) {
      return const GridShimmer(itemCount: 6);
    }
    final results = _searchResults ?? [];
    if (results.isEmpty) {
      return EmptyStatePresets.noSearchResults(
        _searchQuery,
        onClear: _clearSearch,
      );
    }
    final crossCount = Responsive.gridCrossAxisCount(context, mobile: 2, tablet: 3);
    final childRatio =
        Responsive.gridChildAspectRatio(context, mobile: 0.72, tablet: 0.78);
    return GridView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: Responsive.padding(context, mobile: 10),
        vertical: 8,
      ),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossCount,
        childAspectRatio: childRatio,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: results.length,
      itemBuilder: (context, index) => RecipeCard(recipe: results[index]),
    );
  }

  Widget _buildSearchPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_rounded,
              size: 64,
              color: AppTheme.textSecondaryLight.withValues(alpha: 0.35)),
          const SizedBox(height: 16),
          Text(
            'ابحث عن أي وصفة أو طبق',
            style: AppTheme.cairo(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondaryLight),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // CHEFS TAB
  // ═══════════════════════════════════════════════════════════════
  Widget _buildChefsTab() => const ChefsDirectoryView();

  // ═══════════════════════════════════════════════════════════════
  // SECTION HEADER
  // ═══════════════════════════════════════════════════════════════
  Widget _buildSectionHeader(
    String title, {
    IconData? icon,
    Color? iconColor,
    int? count,
    Widget? action,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Responsive.padding(context, mobile: 14),
        14,
        Responsive.padding(context, mobile: 14),
        6,
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: (iconColor ?? AppTheme.primaryOrange).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 18,
                color: iconColor ?? AppTheme.primaryOrange,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.cairo(
                    fontSize: Responsive.fontSize(context, mobile: 16),
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                if (count != null)
                  Text(
                    '$count وصفة',
                    style: AppTheme.cairo(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }

  Widget _buildSeeAllButton(String route) {
    return TextButton(
      onPressed: () => Navigator.pushNamed(context, route),
      style: TextButton.styleFrom(
        foregroundColor: AppTheme.primaryOrange,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        'عرض الكل',
        style: AppTheme.cairo(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppTheme.primaryOrange,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SEARCH BAR (tap to enter search mode)
  // ═══════════════════════════════════════════════════════════════
  Widget _buildSearchBar() {
    return GestureDetector(
      onTap: _startSearch,
      child: Container(
        margin: EdgeInsets.fromLTRB(
            Responsive.padding(context, mobile: 12),
            8,
            Responsive.padding(context, mobile: 12),
            0),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: AppTheme.borderColor(context), width: 1.2),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            const Icon(Icons.search,
                color: AppTheme.primaryOrange, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'ابحث عن وصفة، طبق، أو شيف...',
                style: AppTheme.cairo(
                  fontSize: 14,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primaryOrange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'بحث',
                style: AppTheme.cairo(
                  fontSize: 12,
                  color: AppTheme.primaryOrange,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // HELPERS
  // ═══════════════════════════════════════════════════════════════
  String _getCategoryName(String categoryId) {
    final cats = context.read<RecipeProvider>().categories;
    try {
      return cats.firstWhere((c) => c.id == categoryId).name;
    } catch (_) {
      return '';
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // APP BAR
  // ═══════════════════════════════════════════════════════════════
  PreferredSizeWidget _buildAppBar(dynamic user) {
    if (_isSearching) {
      return AppBar(
        centerTitle: true,
        backgroundColor: AppTheme.primaryOrange,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: _clearSearch,
        ),
        title: Text(
          'نتائج البحث',
          style: AppTheme.cairo(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      );
    }

    return AppHeader(
      currentNavIndex: _currentNavIndex,
      onNavTap: _onNavItemTapped,
      onSearchTap: _startSearch,
      title: _getHeaderTitle(),
    );
  }

  String _getHeaderTitle() {
    switch (_currentNavIndex) {
      case 1:
        return 'مجتمع الطهاة';
      case 2:
        return 'فيديوهات الطبخ';
      case 3:
        return 'مخطط الوجبات';
      case 4:
        return 'مكتبة الكتب';
      case 5:
        return 'سوق الوصفات';
      case 0:
      default:
        return AppBrand.name;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // BOTTOM NAV
  // ═══════════════════════════════════════════════════════════════
  Widget _buildBottomNavBar() {
    return EnhancedBottomNav(
      currentIndex: _currentNavIndex,
      onTap: _onNavItemTapped,
      items: const [
        EnhancedNavItem(
          activeIcon: Icons.home_rounded,
          inactiveIcon: Icons.home_outlined,
          label: 'الرئيسية',
        ),
        EnhancedNavItem(
          activeIcon: Icons.people_rounded,
          inactiveIcon: Icons.people_outline,
          label: 'الطهاة',
        ),
        EnhancedNavItem(
          activeIcon: Icons.play_circle_fill_rounded,
          inactiveIcon: Icons.play_circle_outline_rounded,
          label: 'الفيديوهات',
        ),
        EnhancedNavItem(
          activeIcon: Icons.calendar_month_rounded,
          inactiveIcon: Icons.calendar_month_outlined,
          label: 'الوجبات',
        ),
        EnhancedNavItem(
          activeIcon: Icons.menu_book_rounded,
          inactiveIcon: Icons.menu_book_outlined,
          label: 'الكتب',
        ),
        EnhancedNavItem(
          activeIcon: Icons.shopping_bag_rounded,
          inactiveIcon: Icons.shopping_bag_outlined,
          label: 'للبيع',
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // DRAWER
  // ═══════════════════════════════════════════════════════════════
  // ═══════════════════════════════════════════════════════════════
  // DRAWER (Ultra-modern culinary sidebar)
  // ═══════════════════════════════════════════════════════════════
  Widget _buildDrawer(dynamic user) {
    return Drawer(
      backgroundColor: AppTheme.cardColor(context),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          children: [
            // Drawer Header بخلفية وهوية دار المأكولات الفاخرة
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF000000), Color(0xFF1E150A), Color(0xFF000000)],
                ),
                border: Border(
                  bottom: BorderSide(color: AppBrand.goldPrimary, width: 1),
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: -24,
                    bottom: -24,
                    child: IgnorePointer(
                      child: ShaderMask(
                        shaderCallback: (rect) => const RadialGradient(
                          colors: [
                            Color(0x38FFFFFF),
                            Color(0x00FFFFFF),
                          ],
                          stops: [0.25, 0.92],
                        ).createShader(rect),
                        blendMode: BlendMode.dstIn,
                        child: ClipOval(
                          child: Image.asset(
                            AppBrand.logoAssetWebp,
                            width: 148,
                            height: 148,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 16,
                      bottom: 20,
                      right: 20,
                      left: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (user != null)
                              Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: AppBrand.goldPrimary, width: 2),
                                ),
                                child: AppAvatar(
                                  imageUrl: user.profileImage,
                                  name: user.name,
                                  radius: 28,
                                ),
                              )
                            else
                              const BrandLogo(
                                size: 58,
                                showGoldBorder: true,
                                borderWidth: 1.8,
                                showGlow: true,
                                glowColor: AppBrand.goldPrimary,
                              ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded,
                                  color: Colors.white70),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                user != null ? user.name : 'ضيف ${AppBrand.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.cairo(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            if (user != null && (user.isChef || user.isAdmin)) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.verified_rounded,
                                  color: AppBrand.goldBright, size: 16),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          user != null ? user.email : 'سجّل دخولك للمزيد من المزايا',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
            ),

            // Scrollable Menu Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  // App Download CTA Pill
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.pop(context);
                        AppDownloadDialog.show(context, source: 'drawer');
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryOrange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                AppTheme.primaryOrange.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.install_mobile_rounded,
                                color: AppTheme.primaryOrange, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'تحميل تطبيق الهاتف (APK)',
                                style: AppTheme.cairo(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primaryOrange,
                                ),
                              ),
                            ),
                            const Icon(Icons.download_rounded,
                                color: AppTheme.primaryOrange, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),

                  _drawerSectionHeader('استكشاف وتصفح'),
                  _drawerItem(
                    icon: Icons.home_rounded,
                    title: 'الرئيسية',
                    onTap: () {
                      Navigator.pop(context);
                      _onNavItemTapped(0);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.people_rounded,
                    title: 'مجتمع الطهاة',
                    onTap: () {
                      Navigator.pop(context);
                      _onNavItemTapped(1);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.play_circle_fill_rounded,
                    title: 'فيديوهات الطبخ',
                    onTap: () {
                      Navigator.pop(context);
                      _onNavItemTapped(2);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.calendar_month_rounded,
                    title: 'مخطط الوجبات الأسبوعي',
                    onTap: () {
                      Navigator.pop(context);
                      _onNavItemTapped(3);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.menu_book_rounded,
                    title: 'كتب الطبخ الإلكترونية',
                    onTap: () {
                      Navigator.pop(context);
                      _onNavItemTapped(4);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.shopping_bag_rounded,
                    title: 'وصفات معروضة للبيع',
                    onTap: () {
                      Navigator.pop(context);
                      _onNavItemTapped(5);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.category_rounded,
                    title: 'التصنيفات الغذائية',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, AppRoutes.allCategories);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.manage_search_rounded,
                    title: 'البحث المتقدم',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, AppRoutes.advancedSearch);
                    },
                  ),

                  Divider(height: 18, color: AppTheme.borderColor(context)),

                  if (user == null) ...[
                    _drawerSectionHeader('الحساب'),
                    _drawerItem(
                      icon: Icons.login_rounded,
                      title: 'تسجيل الدخول',
                      iconColor: AppTheme.primaryOrange,
                      textColor: AppTheme.primaryOrange,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, AppRoutes.login);
                      },
                    ),
                    _drawerItem(
                      icon: Icons.person_add_rounded,
                      title: 'إنشاء حساب جديد',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, AppRoutes.register);
                      },
                    ),
                  ] else ...[
                    _drawerSectionHeader('خدماتي'),
                    _drawerItem(
                      icon: Icons.person_rounded,
                      title: 'الملف الشخصي',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, AppRoutes.profile);
                      },
                    ),
                    _drawerItem(
                      icon: Icons.favorite_rounded,
                      title: 'المفضلة',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, AppRoutes.favoriteRecipes);
                      },
                    ),
                    _drawerItem(
                      icon: Icons.restaurant_menu_rounded,
                      title: 'وصفاتي المنشورة',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, AppRoutes.myRecipes);
                      },
                    ),
                    _drawerItem(
                      icon: Icons.collections_bookmark_rounded,
                      title: 'مجموعاتي',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(
                            context, AppRoutes.recipeCollections);
                      },
                    ),
                    _drawerItem(
                      icon: Icons.chat_bubble_rounded,
                      title: 'المحادثات والرسائل',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, AppRoutes.chatList);
                      },
                    ),

                    if (user.isChef || user.isAdmin) ...[
                      Divider(height: 18, color: AppTheme.borderColor(context)),
                      _drawerSectionHeader('أدوات الشيف'),
                      _drawerItem(
                        icon: Icons.add_circle_rounded,
                        title: 'نشر وصفة جديدة',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, AppRoutes.addRecipe);
                        },
                      ),
                      _drawerItem(
                        icon: Icons.edit_note_rounded,
                        title: 'المسودات',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, AppRoutes.drafts);
                        },
                      ),
                      _drawerItem(
                        icon: Icons.video_call_rounded,
                        title: 'نشر فيديو طبخ',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(
                              context, AppRoutes.addCookingVideo);
                        },
                      ),
                    ],

                    HomeRoleLinks(
                      user: user,
                      onNavigate: (route) {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, route);
                      },
                    ),
                  ],

                  Divider(height: 18, color: AppTheme.borderColor(context)),
                  _drawerSectionHeader('الدعم والإعدادات'),
                  _drawerItem(
                    icon: Icons.settings_rounded,
                    title: 'الإعدادات',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, AppRoutes.settings);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.help_outline_rounded,
                    title: 'مركز المساعدة',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, AppRoutes.helpCenter);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.privacy_tip_outlined,
                    title: 'سياسة الخصوصية',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, AppRoutes.privacyPolicy);
                    },
                  ),

                  if (user != null) ...[
                    Divider(height: 18, color: AppTheme.borderColor(context)),
                    _drawerItem(
                      icon: Icons.logout_rounded,
                      title: 'تسجيل الخروج',
                      iconColor: AppTheme.error,
                      textColor: AppTheme.error,
                      onTap: () async {
                        final navigator = Navigator.of(context);
                        final confirmed =
                            await AppRoutes.confirmLogout(context);
                        if (confirmed && mounted) {
                          navigator.pop();
                          if (mounted) AppRoutes.performLogout(context);
                        }
                      },
                    ),
                  ],

                  const SizedBox(height: 20),
                  Center(
                    child: Text(
                      '${AppBrand.name} ${AppVersion.displayVersion}',
                      style: AppTheme.cairo(
                        fontSize: 11,
                        color: AppTheme.textSecondary(context).withValues(alpha: 0.6),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Text(
        title,
        style: AppTheme.cairo(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: AppTheme.primaryOrange,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _drawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
  }) {
    final isDark = AppTheme.isDark(context);
    return ListTile(
      dense: true,
      horizontalTitleGap: 12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 1),
      leading: Icon(icon,
          color: iconColor ?? (isDark ? const Color(0xFFD4D4D8) : const Color(0xFF352013)), size: 21),
      title: Text(
        title,
        style: AppTheme.cairo(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: textColor ?? AppTheme.textPrimary(context),
        ),
      ),
      onTap: onTap,
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// HOME SHIMMER (loading placeholder)
// ═══════════════════════════════════════════════════════════════
class _HomeShimmer extends StatelessWidget {
  const _HomeShimmer();

  @override
  Widget build(BuildContext context) {
    return const GridShimmer(itemCount: 6);
  }
}
