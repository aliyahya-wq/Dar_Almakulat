import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/user.dart';
import '../../models/recipe.dart';
import '../../models/chat_request.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/shimmer_loading.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/placeholder_image.dart';
import '../../widgets/app_image.dart';
import '../../config/routes.dart';

class ChefDetailScreen extends StatefulWidget {
  final String chefId;

  const ChefDetailScreen({super.key, required this.chefId});

  @override
  State<ChefDetailScreen> createState() => _ChefDetailScreenState();
}

class _ChefDetailScreenState extends State<ChefDetailScreen> {
  UserModel? _chef;
  List<RecipeModel> _recipes = [];
  bool _isLoading = true;
  bool _isFollowing = false;
  bool _hasAcceptedConversation = false;
  ChatRequestModel? _acceptedConversation;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final authProvider = context.read<AuthProvider>();
    final recipeProvider = context.read<RecipeProvider>();
    final chatProvider = context.read<ChatProvider>();
    _chef = await authProvider.getUserById(widget.chefId);
    _recipes = await recipeProvider.getRecipesByChef(widget.chefId);
    if (_chef != null) {
      _isFollowing = await authProvider.isFollowingChef(_chef!.id);
      if (authProvider.currentUser != null) {
        _acceptedConversation = await chatProvider.getAcceptedConversation(authProvider.currentUser!.id, _chef!.id);
        _hasAcceptedConversation = _acceptedConversation != null;
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _onRefresh() async {
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: const Scaffold(
          body: ProfileShimmer(),
        ),
      );
    }

    if (_chef == null) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('الشيف', style: TextStyle(color: Colors.white)),
            backgroundColor: AppTheme.primaryGreen,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: const Center(
            child: Text('الشيف غير موجود', style: TextStyle(fontSize: 16)),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        body: RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppTheme.primaryGreen,
          child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            SliverAppBar(
              expandedHeight: 260,
              pinned: true,
              backgroundColor: AppTheme.primaryGreen,
              iconTheme: const IconThemeData(color: Colors.white),
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppTheme.primaryGreen,
                        const Color(0xFF1B5E20),
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        AppAvatar(
                          imageUrl: _chef!.profileImage,
                          name: _chef!.name,
                          radius: 50,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _chef!.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _chef!.bio ?? 'شيف متميز',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildHeaderStat('${_recipes.length}', 'وصفة'),
                            const SizedBox(width: 24),
                            _buildHeaderStat(
                                '${_chef!.followersIds.length}', 'متابع'),
                            const SizedBox(width: 24),
                            _buildHeaderStat(
                                '${_chef!.followingChefIds.length}', 'يتابع'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (context.read<AuthProvider>().currentUser?.id == _chef!.id) ...[
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.pushNamed(context, AppRoutes.editProfile),
                          icon: const Icon(Icons.edit, size: 20),
                          label: const Text(
                            'تعديل ملفي الشخصي',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          // زر المتابعة
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                final authProvider = context.read<AuthProvider>();
                                try {
                                  if (_isFollowing) {
                                    await authProvider.unfollowChef(_chef!.id);
                                  } else {
                                    await authProvider.followChef(_chef!.id);
                                  }
                                  if (mounted) _loadData();
                                } catch (e) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(e.toString().replaceAll('Exception: ', '')),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              },
                              icon: Icon(
                                _isFollowing ? Icons.person_remove : Icons.person_add,
                                size: 18,
                              ),
                              label: Text(
                                _isFollowing ? 'إلغاء المتابعة' : 'متابعة الشيف',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _isFollowing
                                    ? Colors.grey[300]
                                    : const Color(0xFFFF8F00),
                                foregroundColor:
                                    _isFollowing ? Colors.grey[700] : Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // زر طلب مراسلة جنب زر المتابعة
                          Expanded(
                            child: _hasAcceptedConversation && _acceptedConversation != null
                                ? ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.pushNamed(context, AppRoutes.chatDetail, arguments: {
                                        'chatId': _acceptedConversation!.id,
                                        'userName': _chef!.name,
                                      });
                                    },
                                    icon: const Icon(Icons.chat_rounded, size: 18),
                                    label: const Text(
                                      'مراسلة الشيف',
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.primaryGreen,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 0,
                                    ),
                                  )
                                : ElevatedButton.icon(
                                    onPressed: () async {
                                      final currentUser = context.read<AuthProvider>().currentUser;
                                      if (currentUser == null) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('يجب تسجيل الدخول أولاً لمراسلة الشيف')),
                                        );
                                        return;
                                      }
                                      final chatProvider = context.read<ChatProvider>();
                                      final messenger = ScaffoldMessenger.of(context);
                                      final chefName = _chef!.name;
                                      final req = await chatProvider.sendChatRequest(currentUser.id, _chef!.id);
                                      if (mounted) {
                                        if (req?.isAccepted == true) {
                                          _loadData();
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text('المحادثة مفعلة بالفعل مع $chefName'),
                                              backgroundColor: AppTheme.primaryGreen,
                                            ),
                                          );
                                        } else {
                                          messenger.showSnackBar(
                                            SnackBar(
                                              content: Text('تم إرسال طلب المراسلة إلى $chefName بنجاح'),
                                              backgroundColor: AppTheme.primaryGreen,
                                            ),
                                          );
                                        }
                                      }
                                    },
                                    icon: const Icon(Icons.mark_chat_unread_outlined, size: 18),
                                    label: const Text(
                                      'طلب مراسلة',
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF2E7D32),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 0,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    if (_chef!.email.isNotEmpty) ...[
                      _buildInfoRow(Icons.email, 'البريد الإلكتروني', _chef!.email),
                      const SizedBox(height: 10),
                    ],
                    if (_chef!.phone.isNotEmpty) ...[
                      _buildInfoRow(Icons.phone, 'الهاتف', _chef!.phone),
                      const SizedBox(height: 10),
                    ],
                    _buildInfoRow(
                      Icons.calendar_today,
                      'تاريخ الانضمام',
                      '${_chef!.createdAt.day}/${_chef!.createdAt.month}/${_chef!.createdAt.year}',
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Icon(Icons.restaurant_menu,
                            color: AppTheme.primaryGreen, size: 22),
                        const SizedBox(width: 8),
                        const Text(
                          'وصائف الشيف',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF333333),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_recipes.length} وصفة',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            _recipes.isEmpty
                ? SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: EmptyStatePresets.noChefRecipes(),
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverGrid(
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: Responsive.gridCrossAxisCount(context),
                        childAspectRatio: Responsive.gridChildAspectRatio(context),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) =>
                            _buildRecipeCard(_recipes[index]),
                        childCount: _recipes.length,
                      ),
                    ),
                  ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildHeaderStat(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryGreen, size: 20),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF333333),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeCard(RecipeModel recipe) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppRoutes.recipeDetail,
          arguments: {'recipeId': recipe.id},
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(14),
                  ),
                ),
                child: recipe.displayImage != null && recipe.displayImage!.isNotEmpty
                    ? ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(14),
                        ),
                        child: AppImage(
                          imagePath: recipe.displayImage,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      )
                    : const PlaceholderImage.recipe(width: double.infinity, height: double.infinity),
              ),
            ),
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.star, color: Color(0xFFFF8F00), size: 14),
                        const SizedBox(width: 2),
                        Text(
                          recipe.averageRating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFF8F00),
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.access_time, size: 12, color: Colors.grey),
                        const SizedBox(width: 2),
                        Text(
                          '${recipe.cookingTime} د',
                          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(Icons.favorite, size: 12, color: Colors.red[300]),
                        const SizedBox(width: 2),
                        Text(
                          '${recipe.likesCount}',
                          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                        ),
                        const Spacer(),
                        Icon(Icons.visibility, size: 12, color: Colors.grey[400]),
                        const SizedBox(width: 2),
                        Text(
                          '${recipe.visitCount}',
                          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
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
}
