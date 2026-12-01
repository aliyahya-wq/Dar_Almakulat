import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../config/routes.dart';
import '../models/recipe.dart';
import '../providers/auth_provider.dart';
import '../providers/recipe_provider.dart';
import '../services/currency_service.dart';
import 'app_image.dart';

// ═══════════════════════════════════════════════════════════════
// RecipeCard — البطاقة الرئيسية لعرض الوصفة
//   mode: RecipeCardMode.grid   → شبكة (افتراضي)
//   mode: RecipeCardMode.horizontal → شريط أفقي / كاروسيل
// ═══════════════════════════════════════════════════════════════

enum RecipeCardMode { grid, horizontal }

class RecipeCard extends StatefulWidget {
  final RecipeModel recipe;
  final bool showCategory;
  final VoidCallback? onLikeToggle;
  final RecipeCardMode mode;

  const RecipeCard({
    super.key,
    required this.recipe,
    this.showCategory = true,
    this.onLikeToggle,
    this.mode = RecipeCardMode.grid,
  });

  @override
  State<RecipeCard> createState() => _RecipeCardState();
}

class _RecipeCardState extends State<RecipeCard>
    with SingleTickerProviderStateMixin {
  late bool _isLiked;
  late int _likeCount;
  late AnimationController _likeAnimCtrl;
  late Animation<double> _likeScale;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    final userId = context.read<AuthProvider>().currentUser?.id;
    _isLiked = userId != null && widget.recipe.isLikedBy(userId);
    _likeCount = widget.recipe.likesCount;
    _likeAnimCtrl = AnimationController(
      duration: const Duration(milliseconds: 380),
      vsync: this,
    );
    _likeScale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 1.45)
              .chain(CurveTween(curve: Curves.easeOutCubic)),
          weight: 50),
      TweenSequenceItem(
          tween: Tween(begin: 1.45, end: 1.0)
              .chain(CurveTween(curve: Curves.elasticIn)),
          weight: 50),
    ]).animate(_likeAnimCtrl);
  }

  @override
  void dispose() {
    _likeAnimCtrl.dispose();
    super.dispose();
  }

  // ─── Like toggle ───
  void _toggleLike() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('يجب تسجيل الدخول أولاً',
              style: AppTheme.cairo(
                  color: Colors.white, fontWeight: FontWeight.w600)),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();
    setState(() {
      _isLiked = !_isLiked;
      _likeCount += _isLiked ? 1 : -1;
    });
    if (_isLiked) {
      _likeAnimCtrl.forward(from: 0);
      await context.read<RecipeProvider>().likeRecipe(widget.recipe.id, user.id);
    } else {
      await context
          .read<RecipeProvider>()
          .unlikeRecipe(widget.recipe.id, user.id);
    }
    widget.onLikeToggle?.call();
  }

  // ─── Helpers ───
  String _getChefName() {
    final authProv = context.read<AuthProvider>();
    if (authProv.currentUser?.id == widget.recipe.chefId) {
      return authProv.currentUser?.name ?? 'طاهٍ';
    }
    return 'طاهٍ';
  }

  String _getCategoryName() {
    final categories = context.read<RecipeProvider>().categories;
    try {
      return categories
          .firstWhere((c) => c.id == widget.recipe.categoryId)
          .name;
    } catch (_) {
      return '';
    }
  }

  String _getDifficultyLabel() {
    final d = widget.recipe.difficulty;
    if (d.isNotEmpty) return d;
    final avg = widget.recipe.averageRating;
    if (avg >= 4.5) return 'صعب';
    if (avg >= 3.5) return 'متوسط';
    return 'سهل';
  }

  Color _getDifficultyColor() {
    return AppTheme.getDifficultyColor(_getDifficultyLabel());
  }

  IconData _getCategoryIcon(String catName) {
    if (catName.contains('حلويات')) return Icons.cake_rounded;
    if (catName.contains('مقبلات')) return Icons.tapas;
    if (catName.contains('شوربات')) return Icons.soup_kitchen;
    if (catName.contains('مشروبات')) return Icons.local_cafe_rounded;
    if (catName.contains('سلط')) return Icons.eco_rounded;
    if (catName.contains('مشاوي') || catName.contains('لحوم')) {
      return Icons.outdoor_grill_rounded;
    }
    return Icons.restaurant_rounded;
  }

  // ═══════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return widget.mode == RecipeCardMode.horizontal
        ? _buildHorizontalCard()
        : _buildGridCard();
  }

  // ─────────────────────────────────────────
  // A) GRID CARD (Responsive 2-4 column grid)
  // ─────────────────────────────────────────
  Widget _buildGridCard() {
    final screenW = MediaQuery.of(context).size.width;
    final isSmall = screenW < 380;

    final isDark = AppTheme.isDark(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: _navigateToDetail,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _isHovered ? -4.0 : 0.0, 0),
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _isHovered
                  ? AppTheme.primaryOrange.withValues(alpha: 0.35)
                  : AppTheme.borderColor(context),
              width: 1,
            ),
            boxShadow: _isHovered
                ? [
                    BoxShadow(
                      color: AppTheme.primaryOrange.withValues(alpha: 0.16),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Image ──
              Expanded(
                flex: 56,
                child: _buildResponsiveImageSection(isSmall: isSmall),
              ),
              // ── Content ──
              Expanded(
                flex: 44,
                child: _buildGridContent(isSmall: isSmall),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResponsiveImageSection({required bool isSmall}) {
    final catName = _getCategoryName();
    final recipe = widget.recipe;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Photo
        AppImage(
          imagePath: recipe.displayImage,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
        ),
        // Gradient overlay
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.35),
                Colors.transparent,
                Colors.black.withValues(alpha: 0.65),
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
          ),
        ),
        // Top row: Category badge (right) & Like button (left)
        Positioned(
          top: 8,
          left: 8,
          right: 8,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildLikeButton(dark: true, compact: isSmall),
              if (widget.showCategory && catName.isNotEmpty)
                Flexible(
                  child: _buildGlassBadge(
                    icon: _getCategoryIcon(catName),
                    label: catName,
                    small: isSmall,
                  ),
                ),
            ],
          ),
        ),
        // Bottom row: Time + Difficulty unified pill
        Positioned(
          bottom: 8,
          left: 8,
          right: 8,
          child: Row(
            mainAxisSize: MainAxisSize.max,
            children: [
              _buildSolidBadge(
                icon: Icons.timer_outlined,
                label: '${recipe.cookingTime} د',
                color: Colors.black.withValues(alpha: 0.6),
                small: isSmall,
              ),
              const SizedBox(width: 5),
              _buildSolidBadge(
                icon: AppTheme.getDifficultyIcon(_getDifficultyLabel()),
                label: _getDifficultyLabel(),
                color: _getDifficultyColor().withValues(alpha: 0.9),
                small: isSmall,
              ),
              if (recipe.isForSale) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16A34A),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    CurrencyService.format(recipe.price, recipe.currency),
                    style: AppTheme.cairo(
                      fontSize: isSmall ? 9 : 10.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGridContent({required bool isSmall}) {
    final recipe = widget.recipe;
    final fs = isSmall ? 11.5 : 13.0;
    final chefName = _getChefName();

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? 8 : 10,
        vertical: isSmall ? 6 : 8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            recipe.title,
            style: AppTheme.cairo(
              fontSize: fs + 0.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary(context),
              height: 1.25,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 5),
          // Chef row
          Row(
            children: [
              CircleAvatar(
                radius: isSmall ? 8 : 9,
                backgroundColor: AppTheme.primaryOrange.withValues(alpha: 0.15),
                child: Text(
                  chefName.isNotEmpty ? chefName[0] : '؟',
                  style: AppTheme.cairo(
                    fontSize: isSmall ? 8 : 9,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryOrange,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  chefName,
                  style: AppTheme.cairo(
                    fontSize: fs - 1.5,
                    color: AppTheme.textSecondary(context),
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Rating + Servings row
          Row(
            children: [
              const Icon(Icons.star_rounded,
                  size: 14, color: AppTheme.starFilled),
              const SizedBox(width: 3),
              Text(
                recipe.averageRating.toStringAsFixed(1),
                style: AppTheme.cairo(
                  fontSize: fs - 1,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary(context),
                ),
              ),
              if (recipe.ratingCount > 0) ...[
                const SizedBox(width: 2),
                Text(
                  '(${recipe.ratingCount})',
                  style: AppTheme.cairo(
                    fontSize: fs - 2,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
              const Spacer(),
              Icon(Icons.people_outline_rounded,
                  size: 13, color: AppTheme.textSecondary(context)),
              const SizedBox(width: 3),
              Text(
                '${recipe.servings}',
                style: AppTheme.cairo(
                  fontSize: fs - 1,
                  color: AppTheme.textSecondary(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // B) HORIZONTAL CARD (Responsive Carousel)
  // ─────────────────────────────────────────
  Widget _buildHorizontalCard() {
    final recipe = widget.recipe;
    final catName = _getCategoryName();
    final screenW = MediaQuery.of(context).size.width;
    final cardW = screenW < 380 ? 215.0 : (screenW < 600 ? 245.0 : 270.0);
    final imageH = screenW < 380 ? 135.0 : 150.0;
    final isDark = AppTheme.isDark(context);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: _navigateToDetail,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: cardW,
          margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _isHovered
                  ? AppTheme.primaryOrange.withValues(alpha: 0.35)
                  : AppTheme.borderColor(context),
              width: 1,
            ),
            boxShadow: _isHovered
                ? [
                    BoxShadow(
                      color: AppTheme.primaryOrange.withValues(alpha: 0.16),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image Section
              SizedBox(
                height: imageH,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppImage(
                      imagePath: recipe.displayImage,
                      width: double.infinity,
                      height: imageH,
                      fit: BoxFit.cover,
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.35),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.65),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                    // Top: Like button (left) + Category (right)
                    Positioned(
                      top: 8,
                      left: 8,
                      right: 8,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildLikeButton(dark: true, compact: true),
                          if (widget.showCategory && catName.isNotEmpty)
                            Flexible(
                              child: _buildGlassBadge(
                                icon: _getCategoryIcon(catName),
                                label: catName,
                                small: true,
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Bottom: Time + Difficulty
                    Positioned(
                      bottom: 8,
                      left: 8,
                      right: 8,
                      child: Row(
                        children: [
                          _buildSolidBadge(
                            icon: Icons.timer_outlined,
                            label: '${recipe.cookingTime} د',
                            color: Colors.black.withValues(alpha: 0.6),
                            small: true,
                          ),
                          const SizedBox(width: 5),
                          _buildSolidBadge(
                            icon: AppTheme.getDifficultyIcon(_getDifficultyLabel()),
                            label: _getDifficultyLabel(),
                            color: _getDifficultyColor().withValues(alpha: 0.9),
                            small: true,
                          ),
                          if (recipe.isForSale) ...[
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF16A34A),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                CurrencyService.format(recipe.price, recipe.currency),
                                style: AppTheme.cairo(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Content Section
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.title,
                        style: AppTheme.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary(context),
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 13, color: AppTheme.starFilled),
                          const SizedBox(width: 3),
                          Text(
                            recipe.averageRating.toStringAsFixed(1),
                            style: AppTheme.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                          const Spacer(),
                          Icon(Icons.favorite_rounded,
                              size: 12,
                              color: _isLiked
                                  ? AppTheme.primaryOrange
                                  : AppTheme.textSecondary(context)
                                      .withValues(alpha: 0.5)),
                          const SizedBox(width: 3),
                          Text(
                            '$_likeCount',
                            style: AppTheme.cairo(
                              fontSize: 11,
                              color: AppTheme.textSecondary(context),
                              fontWeight: FontWeight.w600,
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
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SHARED WIDGETS
  // ═══════════════════════════════════════════════════════════════

  Widget _buildGlassBadge(
      {required IconData icon,
      required String label,
      bool small = false}) {
    final fs = small ? 9.5 : 10.5;
    final iconS = small ? 11.0 : 13.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          padding: EdgeInsets.symmetric(
              horizontal: small ? 7 : 9, vertical: small ? 4 : 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(20),
            border:
                Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: iconS, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                label,
                style: AppTheme.cairo(
                  fontSize: fs,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSolidBadge(
      {required IconData icon,
      required String label,
      required Color color,
      bool small = false}) {
    final fs = small ? 9.5 : 10.5;
    final iconS = small ? 11.0 : 13.0;
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: small ? 7 : 9, vertical: small ? 4 : 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconS, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTheme.cairo(
              fontSize: fs,
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLikeButton({bool dark = false, bool compact = false}) {
    final size = compact ? 30.0 : 34.0;
    final iconSize = compact ? 14.0 : 16.0;
    return GestureDetector(
      onTap: _toggleLike,
      behavior: HitTestBehavior.opaque,
      child: ScaleTransition(
        scale: _likeScale,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size / 2),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: _isLiked
                    ? AppTheme.primaryOrange.withValues(alpha: 0.88)
                    : Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isLiked
                      ? Colors.transparent
                      : Colors.white.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: Icon(
                _isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: iconSize,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToDetail() {
    Navigator.pushNamed(
      context,
      AppRoutes.recipeDetail,
      arguments: {'recipeId': widget.recipe.id},
    );
  }
}


