import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_brand.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/user.dart';
import '../../models/recipe.dart';
import '../../providers/auth_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/responsive.dart';
import 'package:image_picker/image_picker.dart';
import '../../widgets/app_image.dart';
import '../../widgets/brand_logo.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  List<RecipeModel> _myRecipes = [];
  bool _isLoading = true;
  bool _isUpdatingImage = false;
  late TabController _tabController;

  static const Color _espresso = Color(0xFF1C1310);
  static const Color _cardBorder = Color(0xFFF1E7DF);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    _isLoading = true;
    if (mounted) setState(() {});
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    final recipes = await context
        .read<RecipeProvider>()
        .getRecipesByChef(user.id, onlyApproved: false);
    if (mounted) {
      setState(() {
        _myRecipes = recipes;
        _isLoading = false;
      });
    }
  }

  Future<void> _onRefresh() async {
    await _loadData();
  }

  void _navigateToEdit() {
    Navigator.pushNamed(context, AppRoutes.editProfile).then((_) => _loadData());
  }

  void _navigateToFavorites() {
    Navigator.pushNamed(context, AppRoutes.favoriteRecipes);
  }

  void _navigateToFollowing() {
    Navigator.pushNamed(context, AppRoutes.following);
  }

  void _navigateToCreateRecipe() {
    Navigator.pushNamed(context, AppRoutes.addRecipe).then((_) => _loadData());
  }

  void _navigateToRecipeDetail(String recipeId) {
    Navigator.pushNamed(context, AppRoutes.recipeDetail,
        arguments: {'recipeId': recipeId});
  }

  void _navigateToLogin() {
    Navigator.pushNamed(context, AppRoutes.login);
  }

  void _editRecipe(RecipeModel recipe) {
    Navigator.pushNamed(context, AppRoutes.editRecipe,
        arguments: {'recipeId': recipe.id}).then((_) => _loadData());
  }

  void _deleteRecipe(RecipeModel recipe) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'حذف الوصفة',
          style: AppTheme.cairo(fontWeight: FontWeight.w800, color: AppTheme.textPrimary(context)),
        ),
        content: Text(
          'هل أنت متأكد من حذف "${recipe.title}" نهائياً؟',
          style: AppTheme.cairo(color: AppTheme.textSecondary(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء',
                style: AppTheme.cairo(
                    color: AppTheme.textSecondary(context),
                    fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<RecipeProvider>().deleteRecipe(recipe.id);
              if (!mounted) return;
              setState(() {
                _myRecipes.removeWhere((r) => r.id == recipe.id);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('تم حذف الوصفة بنجاح',
                      style: AppTheme.cairo(color: Colors.white)),
                  backgroundColor: AppTheme.error,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              );
            },
            child: Text('حذف',
                style: AppTheme.cairo(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Future<void> _changeProfileImage(UserModel user) async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                'تغيير الصورة الشخصية',
                style: AppTheme.cairo(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary(context),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryOrange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.camera_alt_rounded,
                      color: AppTheme.primaryOrange),
                ),
                title: Text('التقاط بالكاميرا',
                    style: AppTheme.cairo(
                        fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context))),
                subtitle: Text('التقط صورة شخصية جديدة الآن',
                    style: AppTheme.cairo(
                        fontSize: 12, color: AppTheme.textSecondary(context))),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadImage(user, ImageSource.camera);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.photo_library_rounded,
                      color: AppTheme.primaryGreen),
                ),
                title: Text('اختيار من الاستوديو',
                    style: AppTheme.cairo(
                        fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context))),
                subtitle: Text('اختر من الصور المحفوظة في جهازك',
                    style: AppTheme.cairo(
                        fontSize: 12, color: AppTheme.textSecondary(context))),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadImage(user, ImageSource.gallery);
                },
              ),
              if (user.profileImage != null && user.profileImage!.isNotEmpty)
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: Colors.red),
                  ),
                  title: Text('إزالة الصورة الحالية',
                      style: AppTheme.cairo(
                          fontWeight: FontWeight.w700, color: Colors.red)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _removeProfileImage(user);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndUploadImage(UserModel user, ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
          source: source, maxWidth: 800, maxHeight: 800, imageQuality: 82);
      if (picked == null) return;

      setState(() => _isUpdatingImage = true);

      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final ext = picked.name.split('.').last;
      final fileName =
          '${user.id}_${DateTime.now().millisecondsSinceEpoch}.$ext';

      final authProvider = context.read<AuthProvider>();
      final url = await authProvider.uploadProfileImage(bytes, fileName);
      if (url != null) {
        await authProvider.updateProfile(user.copyWith(profileImage: url));
        if (mounted) {
          AppRoutes.showSuccess(context, 'تم تحديث الصورة الشخصية بنجاح');
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('فشل رفع الصورة، يرجى المحاولة لاحقاً'),
                backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('خطأ أثناء اختيار الصورة: $e'),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdatingImage = false);
    }
  }

  Future<void> _removeProfileImage(UserModel user) async {
    setState(() => _isUpdatingImage = true);
    try {
      final authProvider = context.read<AuthProvider>();
      await authProvider.updateProfile(user.copyWith(clearProfileImage: true));
      if (mounted) {
        AppRoutes.showSuccess(context, 'تمت إزالة الصورة الشخصية بنجاح');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('فشل إزالة الصورة: $e'),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdatingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground(context),
      body: user == null
          ? _buildLoginPrompt()
          : _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                      color: AppTheme.primaryOrange))
              : _buildProfileContent(user),
    );
  }

  Widget _buildLoginPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const BrandLogo(
              size: 100,
              showGoldBorder: true,
              borderWidth: 2.0,
              showGlow: true,
            ),
            const SizedBox(height: 24),
            Text(
              'مرحباً بك في ${AppBrand.name}!',
              style: AppTheme.cairo(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'سجّل الدخول لعرض ملفك الشخصي وإدارة وصفاتك ومتابعة طهاتك المفضلين',
              textAlign: TextAlign.center,
              style: AppTheme.cairo(
                fontSize: 14,
                color: AppTheme.textSecondary(context),
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: _navigateToLogin,
              icon: const Icon(Icons.login_rounded),
              label: Text(
                'تسجيل الدخول',
                style: AppTheme.cairo(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileContent(UserModel user) {
    final recipesCount = _myRecipes.length;
    final followersCount = user.followersIds.length;
    final followingCount = user.followingChefIds.length;
    final totalLikes = _myRecipes.fold<int>(0, (sum, r) => sum + r.likesCount);

    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: AppTheme.primaryOrange,
      backgroundColor: AppTheme.cardColor(context),
      child: CustomScrollView(
        slivers: [
          // Cover & Avatar Sliver AppBar
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            elevation: 0,
            backgroundColor: _espresso,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                tooltip: 'تعديل البيانات',
                icon: const Icon(Icons.edit_note_rounded, color: Colors.white),
                onPressed: _navigateToEdit,
              ),
              IconButton(
                tooltip: 'تسجيل الخروج',
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                onPressed: () => AppRoutes.logoutWithConfirm(context),
              ),
              const SizedBox(width: 6),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Gradient banner background
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [_espresso, Color(0xFF352013), _espresso],
                      ),
                    ),
                  ),
                  // Culinary motif circles
                  Positioned(
                    top: -40,
                    right: -40,
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.primaryOrange.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                  // User info inside hero
                  Positioned(
                    bottom: 24,
                    left: 20,
                    right: 20,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Avatar
                        GestureDetector(
                          onTap: () => _changeProfileImage(user),
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppTheme.primaryOrange,
                                      Color(0xFFFFB25E),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.3),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: _isUpdatingImage
                                    ? const SizedBox(
                                        width: 80,
                                        height: 80,
                                        child: Center(
                                          child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2),
                                        ),
                                      )
                                    : AppAvatar(
                                        imageUrl: user.profileImage,
                                        name: user.name,
                                        radius: 40,
                                      ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryOrange,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 2),
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Name and role
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      user.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTheme.cairo(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  if (user.isChef || user.isAdmin) ...[
                                    const SizedBox(width: 6),
                                    const Icon(Icons.verified_rounded,
                                        color: AppTheme.primaryOrange,
                                        size: 18),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  _getRoleName(user.role),
                                  style: AppTheme.cairo(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Main Body
          SliverToBoxAdapter(
            child: Responsive.constrainWidth(
              context,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Bio if present
                    if (user.bio != null && user.bio!.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _cardBorder),
                        ),
                        child: Text(
                          user.bio!,
                          style: AppTheme.cairo(
                            fontSize: 13,
                            color: AppTheme.textSecondary(context),
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Stats Bar
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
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
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildStatItem('الوصفات', recipesCount, Icons.restaurant_menu_rounded),
                          _buildDivider(),
                          _buildStatItem(
                            'المتابعون',
                            followersCount,
                            Icons.people_alt_rounded,
                            onTap: () =>
                                Navigator.pushNamed(context, AppRoutes.followers),
                          ),
                          _buildDivider(),
                          _buildStatItem(
                            'يتابع',
                            followingCount,
                            Icons.person_add_alt_1_rounded,
                            onTap: _navigateToFollowing,
                          ),
                          _buildDivider(),
                          _buildStatItem(
                            'الإعجابات',
                            totalLikes,
                            Icons.favorite_rounded,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Quick Actions Row
                    _buildQuickActionButtons(user),

                    const SizedBox(height: 20),

                    // Segmented Tabs header
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _cardBorder),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        indicator: BoxDecoration(
                          color: AppTheme.primaryOrange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        labelColor: Colors.white,
                        unselectedLabelColor: AppTheme.textSecondary(context),
                        labelStyle: AppTheme.cairo(
                            fontWeight: FontWeight.w800, fontSize: 13.5),
                        unselectedLabelStyle: AppTheme.cairo(
                            fontWeight: FontWeight.w600, fontSize: 13),
                        tabs: [
                          Tab(text: 'وصفاتي ($recipesCount)'),
                          const Tab(text: 'إجراءات الحساب'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Tab View content
                    SizedBox(
                      height: 520,
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildRecipesListTab(),
                          _buildServicesListTab(user),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, int count, IconData icon,
      {VoidCallback? onTap}) {
    final content = Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppTheme.primaryOrange),
            const SizedBox(width: 4),
            Text(
              count.toString(),
              style: AppTheme.cairo(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTheme.cairo(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );

    if (onTap == null) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: content,
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 32,
      width: 1,
      color: _cardBorder,
    );
  }

  Widget _buildQuickActionButtons(UserModel user) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _navigateToEdit,
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: Text('تعديل البيانات',
                style: AppTheme.cairo(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _navigateToCreateRecipe,
            icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
            label: Text('إضافة وصفة',
                style: AppTheme.cairo(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecipesListTab() {
    if (_myRecipes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primaryOrange.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.restaurant_menu_rounded,
                  size: 48, color: AppTheme.primaryOrange),
            ),
            const SizedBox(height: 14),
            Text(
              'لم تنشر أي وصفات بعد',
              style: AppTheme.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary(context)),
            ),
            const SizedBox(height: 6),
            Text(
              'شارك أطباقك اللذيذة مع مجتمع الطهاة الآن!',
              style: AppTheme.cairo(
                  fontSize: 12, color: AppTheme.textSecondary(context)),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _navigateToCreateRecipe,
              icon: const Icon(Icons.add_rounded),
              label: Text('أضف وصفتك الأولى',
                  style: AppTheme.cairo(fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      itemCount: _myRecipes.length,
      itemBuilder: (context, i) => _buildRecipeCard(_myRecipes[i]),
    );
  }

  Widget _buildRecipeCard(RecipeModel recipe) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _navigateToRecipeDetail(recipe.id),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 84,
                  height: 84,
                  child: AppImage(
                    imagePath: recipe.displayImage,
                    width: 84,
                    height: 84,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      style: AppTheme.cairo(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      recipe.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.cairo(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            color: Color(0xFFFFC107), size: 16),
                        const SizedBox(width: 3),
                        Text(
                          recipe.averageRating.toStringAsFixed(1),
                          style: AppTheme.cairo(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Icon(Icons.favorite_rounded,
                            color: Colors.red.shade400, size: 14),
                        const SizedBox(width: 3),
                        Text(
                          '${recipe.likesCount}',
                          style: AppTheme.cairo(
                            fontSize: 12,
                            color: AppTheme.textSecondary(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Icon(Icons.timer_outlined,
                            color: AppTheme.textSecondary(context), size: 14),
                        const SizedBox(width: 3),
                        Text(
                          '${recipe.cookingTime} د',
                          style: AppTheme.cairo(
                            fontSize: 12,
                            color: AppTheme.textSecondary(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                onSelected: (value) {
                  if (value == 'edit') _editRecipe(recipe);
                  if (value == 'delete') _deleteRecipe(recipe);
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(Icons.edit_rounded,
                            size: 18, color: AppTheme.primaryOrange),
                        const SizedBox(width: 8),
                        Text('تعديل',
                            style: AppTheme.cairo(
                                fontWeight: FontWeight.w700, color: AppTheme.textPrimary(context))),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(Icons.delete_outline_rounded,
                            size: 18, color: AppTheme.error),
                        const SizedBox(width: 8),
                        Text('حذف',
                            style: AppTheme.cairo(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.error)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServicesListTab(UserModel user) {
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        _buildServiceTile(
          icon: Icons.favorite_rounded,
          title: 'الوصفات المفضلة',
          subtitle: 'الوصفات التي قمت بحفظها للإعجاب بها لاحقاً',
          color: const Color(0xFFE11D48),
          onTap: _navigateToFavorites,
        ),
        _buildServiceTile(
          icon: Icons.people_rounded,
          title: 'الطهاة المتابعون',
          subtitle: 'قائمة الطهاة الذين تتابع إبداعاتهم',
          color: const Color(0xFF0284C7),
          onTap: _navigateToFollowing,
        ),
        _buildServiceTile(
          icon: Icons.calendar_month_rounded,
          title: 'مخطط الوجبات الأسبوعي',
          subtitle: 'جدول وجبات الإفطار والغداء والعشاء',
          color: const Color(0xFF7C3AED),
          onTap: () => Navigator.pushNamed(context, AppRoutes.mealPlanner),
        ),
        _buildServiceTile(
          icon: Icons.menu_book_rounded,
          title: 'كتب الطبخ والوصفات',
          subtitle: 'تصفح الكتب المجانية والمعروضة للبيع',
          color: const Color(0xFFD97706),
          onTap: () => Navigator.pushNamed(context, AppRoutes.cookbooks),
        ),
        _buildServiceTile(
          icon: Icons.shopping_bag_rounded,
          title: 'وصفات معروضة للبيع',
          subtitle: 'الوصفات الحصرية المدفوعة',
          color: const Color(0xFF16A34A),
          onTap: () => Navigator.pushNamed(context, AppRoutes.forSaleRecipes),
        ),
        _buildServiceTile(
          icon: Icons.play_circle_fill_rounded,
          title: 'فيديوهات الطبخ التعليمية',
          subtitle: 'مقاطع مرئية لتعلم أسرار الطهي الاحترافي',
          color: AppTheme.primaryOrange,
          onTap: () => Navigator.pushNamed(context, AppRoutes.cookingVideos),
        ),
        _buildServiceTile(
          icon: Icons.chat_rounded,
          title: 'المحادثات والرسائل',
          subtitle: 'التواصل المباشر مع الطهاة والعملاء',
          color: const Color(0xFF0D9488),
          onTap: () => Navigator.pushNamed(context, AppRoutes.chatList),
        ),
      ],
    );
  }

  Widget _buildServiceTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: AppTheme.cairo(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary(context),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: AppTheme.cairo(
            fontSize: 11.5,
            color: AppTheme.textSecondary(context),
          ),
        ),
        trailing: Icon(Icons.arrow_forward_ios_rounded,
            size: 14, color: AppTheme.textSecondary(context)),
        onTap: onTap,
      ),
    );
  }

  String _getRoleName(String role) {
    switch (role) {
      case 'admin':
        return 'مدير المنصة';
      case 'chef':
        return 'شيف محترف';
      default:
        return 'عضو نشط';
    }
  }
}
