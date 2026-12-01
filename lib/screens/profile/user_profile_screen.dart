import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/recipe.dart';
import '../../models/chat_request.dart';
import '../../providers/auth_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/chat_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/shimmer_loading.dart';
import '../../widgets/app_image.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  bool _initialized = false;
  dynamic _user;
  List<RecipeModel> _recipes = [];
  dynamic _currentUser;
  ChatRequestModel? _acceptedConversation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadData();
    }
  }

  Future<void> _loadData() async {
    final userId = AppRoutes.getUserId(context);
    final authProvider = context.read<AuthProvider>();
    final recipeProvider = context.read<RecipeProvider>();
    final chatProvider = context.read<ChatProvider>();

    final user = await authProvider.getUserById(userId);
    if (!mounted) return;
    setState(() {
      _user = user;
      _currentUser = authProvider.currentUser;
    });
    if (user != null) {
      final recipes = await recipeProvider.getRecipesByChef(user.id);
      ChatRequestModel? conv;
      if (_currentUser != null && _currentUser!.id != user.id) {
        conv = await chatProvider.getAcceptedConversation(
            _currentUser!.id, user.id);
      }
      if (!mounted) return;
      setState(() {
        _recipes = recipes;
        _acceptedConversation = conv;
      });
    }
  }

  Future<void> _onRefresh() async {
    _initialized = false;
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null && _initialized) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('الملف الشخصي'),
          backgroundColor: AppTheme.primaryGreen,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: Text('المستخدم غير موجود')),
      );
    }

    final user = _user;
    if (user == null) {
      return const Scaffold(
        body: ProfileShimmer(),
      );
    }

    final recipes = _recipes;
    final currentUser = _currentUser;
    final isFollowing =
        currentUser != null && currentUser.followingChefIds.contains(user.id);
    final isOwnProfile = currentUser?.id == user.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(user.name),
        centerTitle: true,
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Responsive.constrainWidth(
        context,
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppTheme.primaryGreen,
          child: ListView(
          padding: EdgeInsets.all(Responsive.padding(context)),
          children: [
            Card(
            elevation: 3,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: EdgeInsets.all(Responsive.padding(context, mobile: 24)),
              child: Column(
                children: [
                  AppAvatar(
                    imageUrl: user.profileImage,
                    name: user.name,
                    radius: Responsive.avatarRadius(context, mobile: 50),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user.name,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  if (user.bio != null && user.bio!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      user.bio!,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color:
                          _getRoleColor(user.role).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getRoleName(user.role),
                      style: TextStyle(
                        color: _getRoleColor(user.role),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStat('الوصفات', recipes.length),
                      Container(height: 40, width: 1, color: Colors.grey[300]),
                      _buildStat('المتابعون', user.followersIds.length),
                      Container(height: 40, width: 1, color: Colors.grey[300]),
                      _buildStat('يتابع', user.followingChefIds.length),
                    ],
                  ),
                  if (!isOwnProfile && currentUser != null) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        // زر المتابعة
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              try {
                                if (isFollowing) {
                                  await context
                                      .read<AuthProvider>()
                                      .unfollowChef(user.id);
                                } else {
                                  await context
                                      .read<AuthProvider>()
                                      .followChef(user.id);
                                }
                                if (mounted) _loadData();
                              } catch (e) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(e
                                        .toString()
                                        .replaceAll('Exception: ', '')),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                            icon: Icon(
                              isFollowing
                                  ? Icons.person_remove_rounded
                                  : Icons.person_add_rounded,
                              size: 18,
                            ),
                            label: Text(
                              isFollowing ? 'يتابع' : 'متابعة',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isFollowing
                                  ? Colors.grey.shade400
                                  : const Color(0xFFFF8F00),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        // زر طلب مراسلة جنب زر المتابعة
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              if (_acceptedConversation != null) {
                                Navigator.pushNamed(
                                    context, AppRoutes.chatDetail,
                                    arguments: {
                                      'chatId': _acceptedConversation!.id,
                                      'userName': user.name,
                                    });
                                return;
                              }
                              try {
                                final req = await context
                                    .read<ChatProvider>()
                                    .sendChatRequest(
                                        currentUser.id, user.id);
                                if (!context.mounted) return;
                                if (req?.isAccepted == true) {
                                  _loadData();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'المحادثة مفعلة بالفعل مع ${user.name}'),
                                      backgroundColor: AppTheme.freshGreen,
                                    ),
                                  );
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'تم إرسال طلب المراسلة إلى ${user.name} بنجاح'),
                                      backgroundColor: AppTheme.freshGreen,
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content:
                                        Text('فشل إرسال طلب المراسلة: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                            icon: Icon(
                              _acceptedConversation != null
                                  ? Icons.chat_rounded
                                  : Icons.mark_chat_unread_outlined,
                              size: 18,
                            ),
                            label: Text(
                              _acceptedConversation != null
                                  ? 'مراسلة'
                                  : 'طلب مراسلة',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _acceptedConversation != null
                                  ? AppTheme.primaryGreen
                                  : const Color(0xFF2E7D32),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (recipes.isNotEmpty) ...[
            Text(
              'وصفات ${user.name}',
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...recipes.map((recipe) => _buildRecipeCard(recipe)),
          ],
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildStat(String label, int count) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryGreen),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildRecipeCard(RecipeModel recipe) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.pushNamed(context, AppRoutes.recipeDetail,
            arguments: {'recipeId': recipe.id}),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 80,
                  height: 80,
                  color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                  child: recipe.displayImage != null
                      ? AppImage(
                          imagePath: recipe.displayImage,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        )
                      : const Icon(Icons.restaurant,
                          color: AppTheme.primaryGreen, size: 36),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(recipe.title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star,
                              color: Color(0xFFFF8F00), size: 16),
                          const SizedBox(width: 4),
                          Text(recipe.averageRating.toStringAsFixed(1)),
                          const SizedBox(width: 12),
                          Icon(Icons.favorite,
                              color: Colors.red[400], size: 16),
                          const SizedBox(width: 4),
                          Text('${recipe.likesCount}'),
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
    );
  }

  String _getRoleName(String role) {
    switch (role) {
      case 'admin':
        return 'مدير';
      case 'chef':
        return 'شيف';
      default:
        return 'مستخدم';
    }
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return Colors.red;
      case 'chef':
        return const Color(0xFFFF8F00);
      default:
        return AppTheme.primaryGreen;
    }
  }
}
