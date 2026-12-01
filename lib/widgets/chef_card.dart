import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../config/routes.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/recipe_provider.dart';
import 'app_image.dart';

class ChefCard extends StatefulWidget {
  final UserModel chef;
  final VoidCallback? onTap;
  final VoidCallback? onFollowChanged;

  const ChefCard({
    super.key,
    required this.chef,
    this.onTap,
    this.onFollowChanged,
  });

  @override
  State<ChefCard> createState() => _ChefCardState();
}

class _ChefCardState extends State<ChefCard> {
  late bool _isFollowing;

  @override
  void initState() {
    super.initState();
    _isFollowing = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isFollowing = context.read<AuthProvider>().isFollowing(widget.chef.id);
  }

  void _toggleFollow() async {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب تسجيل الدخول أولاً')),
      );
      return;
    }
    if (user.id == widget.chef.id) return;

    final willFollow = !_isFollowing;
    setState(() => _isFollowing = willFollow);

    try {
      if (willFollow) {
        await auth.followChef(widget.chef.id);
      } else {
        await auth.unfollowChef(widget.chef.id);
      }
      widget.onFollowChanged?.call();
    } catch (e) {
      if (mounted) {
        setState(() => _isFollowing = !willFollow);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  int get _recipeCount {
    return context.read<RecipeProvider>().recipes.where((r) => r.chefId == widget.chef.id).length;
  }

  @override
  Widget build(BuildContext context) {
    final chef = widget.chef;
    final currentUserId = context.watch<AuthProvider>().currentUser?.id;

    return GestureDetector(
      onTap: widget.onTap,
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 2,
        shadowColor: Colors.black12,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _buildAvatar(chef),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            chef.name,
                            style: AppTheme.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimaryLight,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.secondaryOrange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'شيف',
                            style: AppTheme.cairo(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.secondaryOrange,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (chef.bio != null && chef.bio!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        chef.bio!,
                        style: AppTheme.cairo(
                          fontSize: 12,
                          color: AppTheme.textSecondaryLight,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 14,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${chef.followersIds.length} متابع',
                          style: AppTheme.cairo(
                            fontSize: 12,
                            color: AppTheme.textSecondaryLight,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.restaurant_menu,
                          size: 14,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$_recipeCount وصفة',
                          style: AppTheme.cairo(
                            fontSize: 12,
                            color: AppTheme.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // زرا المتابعة والمراسلة جنباً إلى جنب
              if (currentUserId != widget.chef.id)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildFollowButton(),
                    const SizedBox(width: 6),
                    _buildChatButton(),
                  ],
                )
              else
                _buildFollowButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(UserModel chef) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppTheme.primaryGreen.withValues(alpha: 0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryGreen.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: AppAvatar(
        imageUrl: chef.profileImage,
        name: chef.name,
        radius: 28,
      ),
    );
  }

  /// فتح محادثة قائمة أو إرسال طلب مراسلة للطاهي
  void _openOrRequestChat() async {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يجب تسجيل الدخول أولاً لمراسلة الطاهي'),
          backgroundColor: AppTheme.primaryOrange,
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    try {
      final chatProvider = context.read<ChatProvider>();
      final existing =
          await chatProvider.getAcceptedConversation(user.id, widget.chef.id);
      if (existing != null) {
        if (!mounted) return;
        Navigator.pushNamed(context, AppRoutes.chatDetail, arguments: {
          'chatId': existing.id,
          'userName': widget.chef.name,
        });
        return;
      }
      final req = await chatProvider.sendChatRequest(user.id, widget.chef.id);
      if (!mounted) return;
      if (req?.isAccepted == true) {
        Navigator.pushNamed(context, AppRoutes.chatDetail, arguments: {
          'chatId': req!.id,
          'userName': widget.chef.name,
        });
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
                'تم إرسال طلب المراسلة إلى ${widget.chef.name} بنجاح'),
            backgroundColor: AppTheme.primaryGreen,
          ),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content:
              Text('فشل إرسال طلب المراسلة: $e'.replaceAll('Exception: ', '')),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  Widget _buildFollowButton() {
    final currentUserId = context.read<AuthProvider>().currentUser?.id;
    if (currentUserId == widget.chef.id) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.oliveGreen.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          'أنت',
          style: AppTheme.cairo(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.oliveGreen,
          ),
        ),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: ElevatedButton(
        onPressed: _toggleFollow,
        style: ElevatedButton.styleFrom(
          backgroundColor:
              _isFollowing ? Colors.grey.shade200 : AppTheme.primaryGreen,
          foregroundColor:
              _isFollowing ? AppTheme.primaryGreen : Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          _isFollowing ? 'متابَع' : 'متابعة',
          style: AppTheme.cairo(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _isFollowing ? AppTheme.primaryGreen : Colors.white,
          ),
        ),
      ),
    );
  }

  /// زر طلب المراسلة المدمج (أيقونة مدمجة بجانب زر المتابعة)
  Widget _buildChatButton() {
    return Tooltip(
      message: 'طلب مراسلة',
      child: InkWell(
        onTap: _openOrRequestChat,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.primaryOrange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppTheme.primaryOrange.withValues(alpha: 0.35),
            ),
          ),
          child: const Icon(
            Icons.chat_bubble_outline_rounded,
            size: 17,
            color: AppTheme.primaryOrange,
          ),
        ),
      ),
    );
  }
}
