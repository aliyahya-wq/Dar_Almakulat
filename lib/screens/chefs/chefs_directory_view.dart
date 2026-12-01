import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/responsive.dart';
import '../../services/supabase_service.dart';
import '../../widgets/app_footer.dart';
import '../../widgets/app_image.dart';

/// ترتيب قائمة الطهاة
enum ChefSort { featured, mostRecipes, mostFollowers, newest }

extension _ChefSortX on ChefSort {
  String get label => switch (this) {
        ChefSort.featured => 'مميز',
        ChefSort.mostRecipes => 'الأكثر وصفات',
        ChefSort.mostFollowers => 'الأكثر متابعة',
        ChefSort.newest => 'الأحدث',
      };

  IconData get icon => switch (this) {
        ChefSort.featured => Icons.auto_awesome_rounded,
        ChefSort.mostRecipes => Icons.restaurant_menu_rounded,
        ChefSort.mostFollowers => Icons.people_alt_rounded,
        ChefSort.newest => Icons.fiber_new_rounded,
      };
}

/// ============================================================================
/// دليل الطهاة العصري (Chefs Directory) — v1 (النسخة العاملة)
/// ============================================================================
class ChefsDirectoryView extends StatefulWidget {
  /// إظهار تذييل الموقع أسفل القائمة
  final bool showFooter;

  const ChefsDirectoryView({
    super.key,
    this.showFooter = true,
  });

  @override
  State<ChefsDirectoryView> createState() => _ChefsDirectoryViewState();
}

class _ChefsDirectoryViewState extends State<ChefsDirectoryView> {
  static const Color _espresso = Color(0xFF1C1310);
  static const Color _cardBorder = Color(0xFFF1E7DF);

  final TextEditingController _searchController = TextEditingController();

  List<UserModel> _chefs = const [];
  bool _isLoading = true;
  String? _error;
  String _query = '';
  ChefSort _sort = ChefSort.featured;
  bool _onlyFollowing = false;

  @override
  void initState() {
    super.initState();
    _loadChefs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadChefs({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final chefs = await context.read<AuthProvider>().getAllChefs();
      if (!mounted) return;
      setState(() {
        _chefs = chefs;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceAll('Exception: ', '');
      if (silent && _chefs.isNotEmpty) {
        _showSnack(message, isError: true);
      } else {
        setState(() {
          _isLoading = false;
          _error = message;
        });
      }
    }
  }

  // Show snack bar helper
  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: AppTheme.cairo(fontWeight: FontWeight.bold),
        ),
        backgroundColor: isError ? Colors.red : AppTheme.primaryOrange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════

  // عمليات البحث والترتيب

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
    });
  }

  void _toggleOnlyFollowing() {
    setState(() {
      _onlyFollowing = !_onlyFollowing;
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final recipes = context.watch<RecipeProvider>().recipes;

    final recipeCounts = <String, int>{};
    for (final recipe in recipes) {
      recipeCounts[recipe.chefId] = (recipeCounts[recipe.chefId] ?? 0) + 1;
    }
    final totalRecipes = _chefs.fold<int>(
      0,
      (sum, chef) => sum + (recipeCounts[chef.id] ?? 0),
    );

    if (_isLoading) return _buildLoading(context);
    if (_error != null) return _buildError(context);

    final visible = _visibleChefs(auth, recipeCounts);
    final pad = Responsive.padding(context);
    final crossCount = Responsive.gridCrossAxisCount(
      context,
      mobile: 2,
      tablet: 3,
      desktop: 4,
    );
    final extent = Responsive.value<double>(
      context,
      mobile: 230,
      smallMobile: 226,
      tablet: 242,
      desktop: 248,
    );
    final spacing = Responsive.value<double>(
      context,
      mobile: 12,
      tablet: 16,
      desktop: 18,
    );

    return RefreshIndicator(
      onRefresh: () => _loadChefs(silent: true),
      color: AppTheme.primaryOrange,
      backgroundColor: AppTheme.cardColor(context),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: _buildHero(context, totalRecipes, pad),
          ),
          SliverToBoxAdapter(
            child: _buildResultsHeader(context, visible.length, totalRecipes, pad),
          ),
          if (visible.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _buildEmptyState(auth),
            )
          else
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossCount,
                  mainAxisExtent: extent,
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: spacing,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final chef = visible[index];
                    return _buildChefProfileCard(
                      chef: chef,
                      recipeCount: recipeCounts[chef.id] ?? 0,
                      isFollowing: auth.isFollowing(chef.id),
                      isSelf: auth.currentUser?.id == chef.id,
                      isLoggedIn: auth.isLoggedIn,
                      onTap: () => _openChef(chef),
                      onFollow: () => _toggleFollow(chef),
                      onMessage: () => _openOrRequestChat(chef),
                    );
                  },
                  childCount: visible.length,
                ),
              ),
            ),
          if (widget.showFooter)
            const SliverToBoxAdapter(child: AppFooter()),
          // مساحة سفلية حتى لا يغطي الشريط العائم المحتوى
          SliverToBoxAdapter(
            child: SizedBox(
              height: 96 + MediaQuery.of(context).padding.bottom,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════

  List<UserModel> _visibleChefs(
    AuthProvider auth,
    Map<String, int> recipeCounts,
  ) {
    final query = _query.trim().toLowerCase();
    final followingActive = _onlyFollowing && auth.currentUser != null;

    final list = _chefs.where((chef) {
      if (followingActive && !auth.isFollowing(chef.id)) return false;
      if (query.isEmpty) return true;
      return chef.name.toLowerCase().contains(query) ||
          (chef.bio ?? '').toLowerCase().contains(query);
    }).toList();

    list.sort((a, b) {
      switch (_sort) {
        case ChefSort.mostRecipes:
          final byRecipes =
              (recipeCounts[b.id] ?? 0).compareTo(recipeCounts[a.id] ?? 0);
          if (byRecipes != 0) return byRecipes;
          return b.followersIds.length.compareTo(a.followersIds.length);
        case ChefSort.mostFollowers:
          final byFollowers =
              b.followersIds.length.compareTo(a.followersIds.length);
          if (byFollowers != 0) return byFollowers;
          return (recipeCounts[b.id] ?? 0).compareTo(recipeCounts[a.id] ?? 0);
        case ChefSort.newest:
          return b.createdAt.compareTo(a.createdAt);
        case ChefSort.featured:
          if (a.isVerified != b.isVerified) return a.isVerified ? -1 : 1;
          final byRecipes =
              (recipeCounts[b.id] ?? 0).compareTo(recipeCounts[a.id] ?? 0);
          if (byRecipes != 0) return byRecipes;
          return b.followersIds.length.compareTo(a.followersIds.length);
      }
    });

    return list;
  }

  // ══════════════════════════════════════════════════════════════════════════

  // Sort dropdown button
  Widget _buildSortDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ChefSort>(
          value: _sort,
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: AppTheme.primaryOrange, size: 18),
          style: AppTheme.cairo(
            color: AppTheme.textPrimary(context),
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
          dropdownColor: AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(16),
          onChanged: (ChefSort? newSort) {
            if (newSort != null) {
              setState(() => _sort = newSort);
            }
          },
          items:
              ChefSort.values.map<DropdownMenuItem<ChefSort>>((ChefSort value) {
            return DropdownMenuItem<ChefSort>(
              value: value,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(value.icon, size: 15, color: AppTheme.primaryOrange),
                  const SizedBox(width: 6),
                  Text(
                    value.label,
                    style: AppTheme.cairo(
                      color: AppTheme.textPrimary(context),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════

  // Header with search and filters (Responsive)
  Widget _buildResultsHeader(
      BuildContext context, int chefCount, int totalRecipes, double pad) {
    final isSmall = MediaQuery.of(context).size.width < 500;

    final searchField = Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor(context)),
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
        onChanged: (value) => setState(() => _query = value),
        style: AppTheme.cairo(
          fontSize: 13.5,
          color: AppTheme.textPrimary(context),
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: 'ابحث عن شيف أو تخصص...',
          hintStyle: AppTheme.cairo(
            color: AppTheme.textSecondary(context).withValues(alpha: 0.7),
            fontSize: 12.5,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppTheme.primaryOrange,
            size: 20,
          ),
          suffixIcon: _query.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear_rounded,
                      color: AppTheme.textSecondary(context), size: 18),
                  onPressed: _clearFilters,
                )
              : null,
          filled: false,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 11,
          ),
        ),
        minLines: 1,
        maxLines: 1,
      ),
    );

    final filtersRow = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _buildSortDropdown(),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(
              _onlyFollowing ? 'متابَعون فقط' : 'جميع الطهاة',
              style: AppTheme.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _onlyFollowing ? Colors.white : AppTheme.textPrimary(context),
              ),
            ),
            avatar: Icon(
              _onlyFollowing
                  ? Icons.check_rounded
                  : Icons.people_outline_rounded,
              size: 14,
              color: _onlyFollowing ? Colors.white : AppTheme.primaryOrange,
            ),
            selected: _onlyFollowing,
            onSelected: (_) => _toggleOnlyFollowing(),
            selectedColor: AppTheme.primaryOrange,
            backgroundColor: AppTheme.cardColor(context),
            checkmarkColor: Colors.white,
            showCheckmark: false,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            side: BorderSide(
              color: _onlyFollowing ? AppTheme.primaryOrange : _cardBorder,
              width: 1,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primaryOrange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$chefCount طاهٍ',
              style: AppTheme.cairo(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryOrange,
              ),
            ),
          ),
        ],
      ),
    );

    return Container(
      margin: EdgeInsets.fromLTRB(pad, 4, pad, 12),
      child: isSmall
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                searchField,
                const SizedBox(height: 10),
                filtersRow,
              ],
            )
          : Row(
              children: [
                Expanded(child: searchField),
                const SizedBox(width: 12),
                _buildSortDropdown(),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(
                    _onlyFollowing ? 'متابَعون فقط' : 'جميع الطهاة',
                    style: AppTheme.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _onlyFollowing ? Colors.white : AppTheme.textPrimary(context),
                    ),
                  ),
                  selected: _onlyFollowing,
                  onSelected: (_) => _toggleOnlyFollowing(),
                  selectedColor: AppTheme.primaryOrange,
                  backgroundColor: AppTheme.cardColor(context),
                  showCheckmark: false,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  side: BorderSide(
                    color:
                        _onlyFollowing ? AppTheme.primaryOrange : _cardBorder,
                    width: 1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ],
            ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════

  // Hero widget
  Widget _buildHero(BuildContext context, int totalRecipes, double pad) {
    final heroHeight = Responsive.value(context, mobile: 160.0, tablet: 180.0, desktop: 200.0);
    return Container(
      height: heroHeight,
      margin: EdgeInsets.fromLTRB(pad, 16, pad, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [_espresso, Color(0xFF352013), _espresso],
        ),
        boxShadow: [
          BoxShadow(
            color: _espresso.withValues(alpha: 0.18),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // توهجات ضوئية
            Positioned(
              top: -70,
              right: -50,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.primaryOrange.withValues(alpha: 0.38),
                      AppTheme.primaryOrange.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -90,
              left: -30,
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Color(0xFF352013),
                      AppTheme.primaryOrange.withValues(alpha: 0.2),
                    ],
                  ),
                ),
              ),
            ),
            // محتوى الهيرو
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مجتمع الطهاة',
                      style: AppTheme.cairo(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'اكتشف شيفين جدد ${_chefs.length}',
                      style: AppTheme.cairo(
                        fontSize: 18,
                        color: Colors.white70,
                      ),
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

  // ══════════════════════════════════════════════════════════════════════════

  // Chef profile card
  Widget _buildChefProfileCard({
    required UserModel chef,
    required int recipeCount,
    required bool isFollowing,
    required bool isSelf,
    required bool isLoggedIn,
    required VoidCallback onTap,
    required VoidCallback onFollow,
    required VoidCallback onMessage,
  }) {
    final isSmall = Responsive.isSmallPhone(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isFollowing
                ? AppTheme.primaryOrange.withValues(alpha: 0.4)
                : _cardBorder,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(isSmall ? 10 : 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Avatar with status indicators
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  AppAvatar(
                    imageUrl: chef.profileImage,
                    name: chef.name,
                    radius: isSmall ? 28 : 34,
                  ),
                  if (chef.isVerified)
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor(context),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: AppTheme.primaryOrange,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              // Chef name and bio
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    chef.name,
                    style: AppTheme.cairo(
                      fontSize: isSmall ? 13 : 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  if (chef.bio != null && chef.bio!.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      chef.bio!.trim(),
                      style: AppTheme.cairo(
                        fontSize: isSmall ? 10 : 11,
                        color: AppTheme.textSecondary(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
              // Stats
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.inputFill(context),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatChip(
                      Icons.restaurant_menu_rounded,
                      '$recipeCount',
                      AppTheme.primaryOrange,
                    ),
                    Container(width: 1, height: 12, color: AppTheme.borderColor(context)),
                    _buildStatChip(
                      Icons.people_outline_rounded,
                      '${chef.followersIds.length}',
                      AppTheme.freshGreen,
                    ),
                  ],
                ),
              ),
              // Action buttons
              if (!isSelf)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 32,
                        child: ElevatedButton(
                          onPressed: onFollow,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isFollowing
                                ? AppTheme.inputFill(context)
                                : AppTheme.primaryOrange,
                            foregroundColor: isFollowing
                                ? AppTheme.textSecondary(context)
                                : Colors.white,
                            elevation: isFollowing ? 0 : 1,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: isFollowing
                                    ? AppTheme.sandBorder
                                    : Colors.transparent,
                              ),
                            ),
                          ),
                          child: Text(
                            isFollowing ? 'متابَع' : 'متابعة',
                            style: AppTheme.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: IconButton(
                        onPressed: onMessage,
                        tooltip: 'طلب مراسلة',
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 16,
                          color: AppTheme.primaryOrange,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor:
                              AppTheme.primaryOrange.withValues(alpha: 0.1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.freshGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'أنت',
                    textAlign: TextAlign.center,
                    style: AppTheme.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.freshGreen,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Small stat chip widget
  Widget _buildStatChip(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTheme.cairo(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary(context),
          ),
        ),
      ],
    );
  }

  // Empty state widget
  Widget _buildEmptyState(AuthProvider auth) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.restaurant_menu_outlined,
              size: 64,
              color: Colors.grey.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'لا يوجد طهاة حالياً',
              style: AppTheme.cairo(
                  fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'جرّب تغيير معايير البحث أو الترتيب',
              style: AppTheme.cairo(
                  fontSize: 14, color: Colors.grey.withValues(alpha: 0.7),
                  height: 1.5),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Navigate to chef detail
  void _openChef(UserModel chef) {
    Navigator.pushNamed(context, AppRoutes.chefDetail,
        arguments: chef.id);
  }

  // Toggle follow
  Future<void> _toggleFollow(UserModel chef) async {
    final auth = context.read<AuthProvider>();
    if (auth.currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'سجّل الدخول أولاً لمتابعة الشيف',
              style: AppTheme.cairo(fontWeight: FontWeight.bold),
            ),
            backgroundColor: AppTheme.primaryOrange,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            action: SnackBarAction(
              label: 'تسجيل الدخول',
              textColor: Colors.white,
              onPressed: () => Navigator.pushNamed(context, AppRoutes.login),
            ),
          ),
        );
      }
      return;
    }
    try {
      if (auth.isFollowing(chef.id)) {
        await auth.unfollowChef(chef.id);
        if (mounted) {
          _showSnack('تم إلغاء متابعة ${chef.name}');
          _loadChefs(silent: true);
        }
      } else {
        await auth.followChef(chef.id);
        if (mounted) {
          _showSnack('بدأت متابعة ${chef.name} بنجاح');
          _loadChefs(silent: true);
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnack(e.toString().replaceAll('Exception: ', ''), isError: true);
      }
    }
  }

  // Open or request chat
  Future<void> _openOrRequestChat(UserModel chef) async {
    final auth = context.read<AuthProvider>();
    if (auth.currentUser == null) {
      if (mounted) {
        Navigator.pushNamed(context, AppRoutes.login);
      }
      return;
    }
    try {
      final existing = await SupabaseService.getPendingChatRequest(
        auth.currentUser!.id,
        chef.id,
      );
      if (!mounted) return;
      if (existing != null) {
        _showSnack('لديك طلب محادثة قيد المراجعة مع هذا الشيف');
      } else {
        await context.read<ChatProvider>().sendChatRequest(
          auth.currentUser!.id,
          chef.id,
        );
        if (mounted) {
          _showSnack('تم إرسال طلب المحادثة إلى ${chef.name} بنجاح');
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnack('حدث خطأ أثناء إرسال طلب المحادثة', isError: true);
      }
    }
  }

  // Loading builder
  Widget _buildLoading(BuildContext context) {
    final isSmall = Responsive.isSmallPhone(context);
    return Center(
      child: Shimmer.fromColors(
        baseColor: const Color(0xFF1E2125),
        highlightColor: const Color(0xFF2A2D32),
        child: Container(
          width: double.infinity,
          height: isSmall ? 200 : 300,
          color: Colors.amber,
        ),
      ),
    );
  }

  // Error builder
  Widget _buildError(BuildContext context) {
    final isSmall = Responsive.isSmallPhone(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'حدث خطأ',
              style: AppTheme.cairo(
                  fontSize: isSmall ? 18 : 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.red),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'حدث مشكلة غير متوقعة',
              style: AppTheme.cairo(
                  fontSize: 14, color: Colors.grey.withValues(alpha: 0.7)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _loadChefs(),
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                padding:
                    EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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
}