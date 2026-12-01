import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/recipe.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/app_image.dart';
import '../../utils/responsive.dart';

class FollowingFeedScreen extends StatefulWidget {
  const FollowingFeedScreen({super.key});

  @override
  State<FollowingFeedScreen> createState() => _FollowingFeedScreenState();
}

class _FollowingFeedScreenState extends State<FollowingFeedScreen> {
  String? _selectedChefId;
  List<UserModel> _followedChefs = [];
  Map<String, UserModel> _chefMap = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;
    final chefs = <UserModel>[];
    final map = <String, UserModel>{};
    for (final id in user.followingChefIds) {
      final chef = await context.read<AuthProvider>().getUserById(id);
      if (chef != null) {
        chefs.add(chef);
        map[id] = chef;
      }
    }
    if (mounted) {
      setState(() {
        _followedChefs = chefs;
        _chefMap = map;
      });
    }
  }

  List<RecipeModel> get _filteredRecipes {
    final followedIds =
        _followedChefs.map((c) => c.id).toSet();
    final allRecipes = context.read<RecipeProvider>().recipes;
    final followedRecipes =
        allRecipes.where((r) => followedIds.contains(r.chefId)).toList();

    if (_selectedChefId == null) {
      followedRecipes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return followedRecipes;
    }

    return followedRecipes
        .where((r) => r.chefId == _selectedChefId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> _onRefresh() async {
    await _loadData();
    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) setState(() {});
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inSeconds < 60) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعات';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} أيام';
    if (diff.inDays < 30) return 'منذ ${(diff.inDays / 7).floor()} أسابيع';
    return 'منذ ${(diff.inDays / 30).floor()} أشهر';
  }

  void _toggleLike(RecipeModel recipe) {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      _showLoginPrompt();
      return;
    }
    setState(() {
      if (recipe.isLikedBy(user.id)) {
        context.read<RecipeProvider>().unlikeRecipe(recipe.id, user.id);
      } else {
        context.read<RecipeProvider>().likeRecipe(recipe.id, user.id);
      }
    });
  }

  void _showLoginPrompt() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'يجب تسجيل الدخول أولاً',
          style: AppTheme.cairo(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: AppTheme.primaryOrange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        action: SnackBarAction(
          label: 'دخول',
          textColor: Colors.white,
          onPressed: () =>
              Navigator.pushNamed(context, AppRoutes.login),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final followedChefs = _followedChefs;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        appBar: AppBar(
          backgroundColor: const Color(0xFF4A3B2A),
          foregroundColor: Colors.white,
          centerTitle: true,
          title: Text(
            'وصفات الطهاة المتابَعين',
            style: AppTheme.cairo(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        body: Responsive.constrainWidth(
          context,
          child: followedChefs.isEmpty
              ? _buildEmptyState()
              : Column(
                  children: [
                    _buildChefFilterChips(followedChefs),
                    const SizedBox(height: 4),
                    Expanded(child: _buildRecipeFeed()),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return EmptyStatePresets.noFollowedChefs();
  }

  Widget _buildChefFilterChips(List<UserModel> chefs) {
    return Container(
      height: 64,
      color: AppTheme.cardColor(context),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        children: [
          _buildChefChip(
            label: 'الكل',
            avatarLetter: null,
            isSelected: _selectedChefId == null,
            onTap: () => setState(() => _selectedChefId = null),
            isAll: true,
          ),
          const SizedBox(width: 8),
          ...chefs.map((chef) => Padding(
                padding: const EdgeInsets.only(left: 8),
                child: _buildChefChip(
                  label: chef.name,
                  avatarLetter:
                      chef.name.isNotEmpty ? chef.name[0] : '?',
                  isSelected: _selectedChefId == chef.id,
                  onTap: () => setState(() {
                    _selectedChefId =
                        _selectedChefId == chef.id ? null : chef.id;
                  }),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildChefChip({
    required String label,
    String? avatarLetter,
    required bool isSelected,
    required VoidCallback onTap,
    bool isAll = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryOrange
              : AppTheme.primaryOrange.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryOrange
                : AppTheme.primaryOrange.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isAll && avatarLetter != null)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.25)
                      : AppTheme.primaryOrange.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    avatarLetter,
                    style: AppTheme.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? Colors.white
                          : AppTheme.primaryOrange,
                    ),
                  ),
                ),
              ),
            if (!isAll && avatarLetter != null) const SizedBox(width: 6),
            if (isAll)
              Icon(
                Icons.grid_view_rounded,
                size: 16,
                color: isSelected
                    ? Colors.white
                    : AppTheme.primaryOrange,
              ),
            if (isAll) const SizedBox(width: 6),
            Text(
              label,
              style: AppTheme.cairo(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : AppTheme.primaryOrange,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipeFeed() {
    final recipes = _filteredRecipes;

    if (recipes.isEmpty) {
      return EmptyStatePresets.noChefRecipes();
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: AppTheme.primaryOrange,
      backgroundColor: AppTheme.cardColor(context),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
        itemCount: recipes.length,
        itemBuilder: (context, index) {
          return _buildRecipeCard(recipes[index]);
        },
      ),
    );
  }

  Widget _buildRecipeCard(RecipeModel recipe) {
    final chef = _chefMap[recipe.chefId];
    final user = context.read<AuthProvider>().currentUser;
    final isLiked =
        user != null && recipe.isLikedBy(user.id);

    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.recipeDetail,
          arguments: {'recipeId': recipe.id},
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderColor(context)),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildRecipeImage(recipe),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    style: AppTheme.cairo(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  if (chef != null) _buildChefRow(chef),
                  const SizedBox(height: 10),
                  _buildRecipeMetaRow(recipe),
                  const SizedBox(height: 10),
                  _buildActionRow(recipe, isLiked),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipeImage(RecipeModel recipe) {
    return Container(
      height: 180,
      width: double.infinity,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      clipBehavior: Clip.antiAlias,
      child: recipe.displayImage != null && recipe.displayImage!.isNotEmpty
          ? Image.network(
              recipe.displayImage!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  _buildImagePlaceholder(),
            )
          : _buildImagePlaceholder(),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF0DC), Color(0xFFFFF8F0)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant_menu,
            size: 40,
            color: AppTheme.primaryOrange.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 8),
          Text(
            'وصفة شهية',
            style: AppTheme.cairo(
              fontSize: 13,
              color: AppTheme.textSecondaryLight.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChefRow(UserModel chef) {
    return Row(
      children: [
        AppAvatar(
          imageUrl: chef.profileImage,
          name: chef.name,
          radius: 14,
        ),
        const SizedBox(width: 8),
        Text(
          chef.name,
          style: AppTheme.cairo(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary(context),
          ),
        ),
        if (chef.isVerified) ...[
          const SizedBox(width: 3),
          const Icon(
            Icons.verified,
            size: 16,
            color: Color(0xFF2196F3),
          ),
        ],
      ],
    );
  }

  Widget _buildRecipeMetaRow(RecipeModel recipe) {
    return Row(
      children: [
        _buildMetaItem(
          Icons.access_time_rounded,
          '${recipe.cookingTime} دقيقة',
        ),
        const SizedBox(width: 14),
        _buildMetaItem(
          Icons.restaurant_outlined,
          '${recipe.servings} أشخاص',
        ),
        const SizedBox(width: 14),
        _buildStars(recipe.averageRating),
        if (recipe.ratingCount > 0) ...[
          const SizedBox(width: 4),
          Text(
            '(${recipe.ratingCount})',
            style: AppTheme.cairo(
              fontSize: 11,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
        const Spacer(),
        Text(
          _timeAgo(recipe.createdAt),
          style: AppTheme.cairo(
            fontSize: 11,
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildMetaItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.oliveGreen),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTheme.cairo(
            fontSize: 12,
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildStars(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < rating.floor()) {
          return const Icon(
            Icons.star_rounded,
            size: 16,
            color: AppTheme.starFilled,
          );
        } else if (index < rating) {
          return const Icon(
            Icons.star_half_rounded,
            size: 16,
            color: AppTheme.starFilled,
          );
        }
        return const Icon(
          Icons.star_outline_rounded,
          size: 16,
          color: AppTheme.starEmpty,
        );
      }),
    );
  }

  Widget _buildActionRow(RecipeModel recipe, bool isLiked) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: AppTheme.borderColor(context),
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              _toggleLike(recipe);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isLiked
                    ? AppTheme.primaryOrange.withValues(alpha: 0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    size: 18,
                    color: isLiked
                        ? AppTheme.primaryOrange
                        : AppTheme.textSecondaryLight,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${recipe.likesCount}',
                    style: AppTheme.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isLiked
                          ? AppTheme.primaryOrange
                          : AppTheme.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'تم نسخ رابط الوصفة',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                    ),
                  ),
                  duration: Duration(seconds: 1),
                ),
              );
            },
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.share_outlined,
                    size: 18,
                    color: AppTheme.textSecondaryLight,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'مشاركة',
                    style: AppTheme.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
