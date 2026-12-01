import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_brand.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/comment.dart';
import '../../models/recipe.dart';
import '../../models/report.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../services/supabase_service.dart';
import '../../services/recipe_brochure_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_image.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/shimmer_loading.dart';

/// ============================================================================
/// صفحة تفاصيل الوصفة — التصميم العصري (v2)
/// ============================================================================
/// - واجهة سينمائية (Hero) بصور متعددة وتدرج داكن متناسق مع صفحة مجتمع الطهاة
/// - بطاقة ملخص عائمة (الطاهي + الإحصائيات) وأزرار إعجاب/تعليق/مشاركة
/// - مشاركة حقيقية عبر واتساب، فيسبوك، إكس، تيليجرام، لينكدإن، بينترست،
///   البريد الإلكتروني والرسائل النصية + نسخ الرابط
/// - مكونات قابلة للتحديد، خطوات مرقمة، تقييم تفاعلي، تعليقات وردود
/// - دعم فتح رابط الوصفة المشارك عبر `?recipe=<id>`
/// ============================================================================

const Color _espresso = Color(0xFF1C1310);

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen>
    with SingleTickerProviderStateMixin {
  Color get _bg => AppTheme.scaffoldBackground(context);
  Color get _cardBg => AppTheme.cardColor(context);
  Color get _cardBorder => AppTheme.borderColor(context);
  Color get _softSurface => AppTheme.isDark(context) ? const Color(0xFF1E1E24) : const Color(0xFFFAFAFA);
  Color get _textPrimary => AppTheme.textPrimary(context);
  Color get _textSecondary => AppTheme.textSecondary(context);
  bool get _isDark => AppTheme.isDark(context);
  late AnimationController _likeController;
  late Animation<double> _likeScale;
  bool _isLiked = false;
  int _likesCount = 0;
  double _userRatingTaste = 0;
  double _userRatingEase = 0;
  double _userRatingPresentation = 0;
  final _commentController = TextEditingController();
  final _replyController = TextEditingController();
  String? _replyingToCommentId;

  RecipeModel? _recipe;
  UserModel? _chef;
  List<CommentModel> _comments = [];
  bool _isLoadingData = true;
  bool _isFollowing = false;
  bool _dataLoaded = false;
  final Map<String, UserModel?> _userCache = {};

  // معرض الصور المتعددة
  final PageController _imagePageController = PageController();
  int _currentImageIndex = 0;

  // التمرير والعنوان المطوي
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _commentsKey = GlobalKey();
  final Set<int> _checkedIngredients = <int>{};
  bool _showCollapsedTitle = false;

  @override
  void initState() {
    super.initState();
    _likeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _likeScale = Tween<double>(begin: 1.0, end: 1.4).animate(
      CurvedAnimation(parent: _likeController, curve: Curves.elasticOut),
    );
    _scrollController.addListener(_handleScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dataLoaded) {
      _dataLoaded = true;
      _loadData();
    }
  }

  void _handleScroll() {
    final show =
        _scrollController.hasClients && _scrollController.offset > 280;
    if (show != _showCollapsedTitle) {
      setState(() => _showCollapsedTitle = show);
    }
  }

  Future<void> _loadData() async {
    final recipeId = AppRoutes.getRecipeId(context);
    final recipe = await context.read<RecipeProvider>().getRecipeById(recipeId);

    if (recipe == null) {
      if (mounted) {
        setState(() {
          _isLoadingData = false;
        });
      }
      return;
    }

    if (!mounted) return;
    final chef = await context.read<AuthProvider>().getUserById(recipe.chefId);
    if (!mounted) return;
    final comments =
        await context.read<RecipeProvider>().getCommentsByRecipe(recipe.id);

    if (!mounted) return;
    context.read<RecipeProvider>().incrementVisits(recipe.id);

    final cache = <String, UserModel?>{};
    for (final c in comments) {
      if (!cache.containsKey(c.userId)) {
        cache[c.userId] = await context.read<AuthProvider>().getUserById(c.userId);
        if (!mounted) return;
      }
      for (final r in c.replies) {
        if (!cache.containsKey(r.userId)) {
          cache[r.userId] =
              await context.read<AuthProvider>().getUserById(r.userId);
          if (!mounted) return;
        }
      }
    }

    bool following = false;
    if (context.read<AuthProvider>().currentUser != null) {
      following =
          await context.read<AuthProvider>().isFollowingChef(recipe.chefId);
    }

    if (!mounted) return;
    setState(() {
      _recipe = recipe;
      _chef = chef;
      _comments = comments;
      _userCache.addAll(cache);
      _isFollowing = following;
      _likesCount = recipe.likesCount;
      _isLiked = context.read<AuthProvider>().currentUser != null &&
          recipe.isLikedBy(context.read<AuthProvider>().currentUser!.id);
      _isLoadingData = false;
    });
  }

  @override
  void dispose() {
    _likeController.dispose();
    _imagePageController.dispose();
    _commentController.dispose();
    _replyController.dispose();
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // منطق التفاعل (إعجاب / تقييم / تعليقات / متابعة / مراسلة)
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _toggleLike(RecipeModel recipe) async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      _showLoginPrompt();
      return;
    }

    setState(() {
      _isLiked = !_isLiked;
      _likesCount += _isLiked ? 1 : -1;
    });

    if (_isLiked) {
      _likeController.forward(from: 0);
      await context.read<RecipeProvider>().likeRecipe(recipe.id, user.id);
    } else {
      await context.read<RecipeProvider>().unlikeRecipe(recipe.id, user.id);
    }
  }

  Future<void> _rateRecipe(RecipeModel recipe, double taste, double ease,
      double presentation) async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      _showLoginPrompt();
      return;
    }
    final avg = (taste + ease + presentation) / 3.0;
    await context.read<RecipeProvider>().rateRecipe(recipe.id, user.id, avg);
    if (!mounted) return;
    AppRoutes.showSuccess(context, 'تم تقييم الوصفة');
  }

  double get _averageRating {
    final ratings = [
      _userRatingTaste,
      _userRatingEase,
      _userRatingPresentation,
    ].where((r) => r > 0).toList();
    if (ratings.isEmpty) return 0;
    return ratings.reduce((a, b) => a + b) / ratings.length;
  }

  Future<void> _addComment(String recipeId) async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      _showLoginPrompt();
      return;
    }

    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final comment = CommentModel(
      id: 'comment_${DateTime.now().millisecondsSinceEpoch}',
      recipeId: recipeId,
      userId: user.id,
      text: text,
    );

    await context.read<RecipeProvider>().addComment(comment);
    _commentController.clear();
    if (!mounted) return;
    setState(() {});
    AppRoutes.showSuccess(context, 'تم إضافة التعليق');
  }

  Future<void> _replyToComment(String commentId) async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      _showLoginPrompt();
      return;
    }

    final text = _replyController.text.trim();
    if (text.isEmpty) return;

    final reply = ReplyModel(
      id: 'reply_${DateTime.now().millisecondsSinceEpoch}',
      userId: user.id,
      text: text,
    );

    await context.read<RecipeProvider>().addReply(commentId, reply);
    _replyController.clear();
    _replyingToCommentId = null;
    setState(() {});
  }

  void _deleteComment(String commentId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('حذف التعليق'),
        content: const Text('هل أنت متأكد من حذف هذا التعليق؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              await context.read<RecipeProvider>().deleteComment(commentId);
              if (!context.mounted) return;
              Navigator.pop(ctx);
              setState(() {});
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleFollow(UserModel chef) async {
    try {
      if (_isFollowing) {
        await context.read<AuthProvider>().unfollowChef(chef.id);
        if (!mounted) return;
        AppRoutes.showSuccess(context, 'تم إلغاء المتابعة');
      } else {
        await context.read<AuthProvider>().followChef(chef.id);
        if (!mounted) return;
        AppRoutes.showSuccess(context, 'تمت المتابعة');
      }
      if (mounted) {
        setState(() => _isFollowing = !_isFollowing);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _openOrRequestChat(UserModel chef) async {
    final currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) {
      _showLoginPrompt();
      return;
    }
    try {
      final chatProvider = context.read<ChatProvider>();
      final existingConv =
          await chatProvider.getAcceptedConversation(currentUser.id, chef.id);
      if (!mounted) return;
      if (existingConv != null) {
        Navigator.pushNamed(context, AppRoutes.chatDetail, arguments: {
          'chatId': existingConv.id,
          'userName': chef.name,
        });
        return;
      }
      final req = await chatProvider.sendChatRequest(currentUser.id, chef.id);
      if (!mounted) return;
      if (req?.isAccepted == true) {
        AppRoutes.showSuccess(context, 'المحادثة مفعلة بالفعل مع ${chef.name}');
      } else {
        AppRoutes.showSuccess(
            context, 'تم إرسال طلب المراسلة إلى ${chef.name} بنجاح');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('فشل إرسال طلب المراسلة: $e'),
            backgroundColor: Colors.red),
      );
    }
  }

  void _showLoginPrompt() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('تسجيل الدخول مطلوب'),
        content: const Text('يجب تسجيل الدخول أولاً لتنفيذ هذا الإجراء'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('لاحقاً'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushNamed(context, AppRoutes.login);
            },
            child: const Text('تسجيل الدخول'),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // المشاركة
  // ═══════════════════════════════════════════════════════════════════════════

  /// رابط الويب القابل للمشاركة (يفتح الوصفة مباشرة عبر ?recipe=ID)
  String _shareUrlFor(RecipeModel recipe) {
    if (kIsWeb) {
      final base = Uri.base;
      if (base.scheme == 'http' || base.scheme == 'https') {
        return base
            .removeFragment()
            .replace(queryParameters: {'recipe': recipe.id}).toString();
      }
    }
    return 'https://daralmakulat.netlify.app/?recipe=${Uri.encodeComponent(recipe.id)}';
  }

  String _shareTextFor(RecipeModel recipe) {
    final chefName = _chef?.name ?? 'طاهٍ في مجتمعنا';
    return '${recipe.title} — وصفة من $chefName على منصة «${AppBrand.name}» 🍽️';
  }

  void _showShareSheet(RecipeModel recipe) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => _ShareSheet(
        recipe: recipe,
        chefName: _chef?.name ?? AppBrand.name,
        shareUrl: _shareUrlFor(recipe),
        shareText: _shareTextFor(recipe),
      ),
    );
  }

  void _scrollToComments() {
    final ctx = _commentsKey.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData) {
      return Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          title: const Text('الوصفة'),
          backgroundColor: _espresso,
          foregroundColor: Colors.white,
        ),
        body: const ProfileShimmer(),
      );
    }

    final recipe = _recipe;

    if (recipe == null) {
      return Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          title: const Text('الوصفة'),
          backgroundColor: _espresso,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryOrangeSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.ramen_dining_rounded,
                      size: 40, color: AppTheme.primaryOrange),
                ),
                const SizedBox(height: 18),
                Text(
                  'الوصفة غير موجودة',
                  style: AppTheme.cairo(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'ربما تم حذفها أو أنها غير متاحة حالياً',
                  textAlign: TextAlign.center,
                  style: AppTheme.cairo(
                    fontSize: 13,
                    color: _textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () =>
                      Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.home,
                    (r) => false,
                  ),
                  icon: const Icon(Icons.home_rounded, size: 18),
                  label: const Text('العودة للرئيسية'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final comments = _comments;
    final pad = Responsive.padding(
      context,
      mobile: 16,
      tablet: 22,
      desktop: 28,
    );

    return Scaffold(
      backgroundColor: _bg,
      body: RefreshIndicator(
        color: AppTheme.primaryOrange,
        backgroundColor: _cardBg,
        onRefresh: _loadData,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            _buildHero(recipe),
            SliverToBoxAdapter(
              child: Responsive.constrainWidth(
                context,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSummaryCard(recipe, _chef, pad),
                    _buildActionBar(recipe, comments.length, pad),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: pad),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildDescription(recipe),
                          ..._buildCookingDetails(recipe),
                          _buildRatingSection(recipe),
                          KeyedSubtree(
                            key: _commentsKey,
                            child: _buildCommentsSection(recipe, comments),
                          ),
                        ],
                      ),
                    ),
                    _buildRelatedRecipes(recipe, pad),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── الواجهة السينمائية ───────────────────────────────────────────────────

  Widget _buildHero(RecipeModel recipe) {
    final images = recipe.allImages;
    final hasMultiple = images.length > 1;
    final heroHeight = Responsive.value<double>(
      context,
      mobile: 390,
      smallMobile: 360,
      tablet: 430,
      desktop: 450,
    );
    final category = _categoryName(recipe);

    return SliverAppBar(
      expandedHeight: heroHeight,
      pinned: true,
      stretch: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: _espresso,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leadingWidth: 64,
      leading: Center(
        child: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: _glassCircle(Icons.arrow_forward_rounded),
          ),
        ),
      ),
      title: AnimatedOpacity(
        opacity: _showCollapsedTitle ? 1 : 0,
        duration: const Duration(milliseconds: 220),
        child: Text(
          recipe.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.cairo(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
      actions: [
        GestureDetector(
          onTap: () => _showShareSheet(recipe),
          child: _glassCircle(Icons.share_rounded),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<String>(
          tooltip: 'خيارات',
          padding: EdgeInsets.zero,
          offset: const Offset(0, 48),
          color: Colors.white,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          onSelected: (value) {
            if (value == 'report') {
              _showReportBottomSheet();
            } else if (value == 'brochure') {
              _downloadBrochure(recipe);
            } else if (value == 'edit') {
              _navigateToEditRecipe(recipe);
            } else if (value == 'delete') {
              _confirmDeleteRecipe(recipe);
            }
          },
          itemBuilder: (context) {
            final user = currentUser;
            final canEdit = user != null && recipe.chefId == user.id;
            final canDelete =
                user != null && (recipe.chefId == user.id || user.isAdmin);

            return [
              if (!recipe.isForSale)
                PopupMenuItem<String>(
                  value: 'brochure',
                  child: Row(
                    children: [
                      const Icon(Icons.picture_as_pdf_rounded,
                          color: AppTheme.primaryOrange, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        'تحميل بروشور الوصفة (A4 PDF)',
                        style: AppTheme.cairo(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              if (canEdit)
                PopupMenuItem<String>(
                  value: 'edit',
                  child: Row(
                    children: [
                      const Icon(Icons.edit_rounded,
                          color: AppTheme.primaryOrange, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        'تعديل الوصفة',
                        style: AppTheme.cairo(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              if (canDelete)
                PopupMenuItem<String>(
                  value: 'delete',
                  child: Row(
                    children: [
                      const Icon(Icons.delete_outline_rounded,
                          color: AppTheme.error, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        'حذف الوصفة',
                        style: AppTheme.cairo(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.error,
                        ),
                      ),
                    ],
                  ),
                ),
              PopupMenuItem<String>(
                value: 'report',
                child: Row(
                  children: [
                    const Icon(Icons.flag_rounded,
                        color: AppTheme.error, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      'الإبلاغ عن الوصفة',
                      style: AppTheme.cairo(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ];
          },
          child: _glassCircle(Icons.more_horiz_rounded),
        ),
        const SizedBox(width: 12),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        stretchModes: const [StretchMode.zoomBackground],
        background: Stack(
          fit: StackFit.expand,
          children: [
            // الصور (متعددة أو مفردة)
            GestureDetector(
              onTap: images.isNotEmpty ? () => _openFullGallery(images) : null,
              child: hasMultiple
                  ? PageView.builder(
                      controller: _imagePageController,
                      itemCount: images.length,
                      onPageChanged: (i) =>
                          setState(() => _currentImageIndex = i),
                      itemBuilder: (context, i) => Hero(
                        tag: 'recipe_image_${recipe.id}_$i',
                        child: AppImage(
                          imagePath: images[i],
                          width: double.infinity,
                          height: heroHeight,
                          fit: BoxFit.cover,
                        ),
                      ),
                    )
                  : Hero(
                      tag: 'recipe_image_${recipe.id}',
                      child: AppImage(
                        imagePath: recipe.displayImage,
                        width: double.infinity,
                        height: heroHeight,
                        fit: BoxFit.cover,
                      ),
                    ),
            ),
            // تدرج داكن لقراءة النص + مزج مع الهوية
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.32, 0.6, 1.0],
                  colors: [
                    Color(0x99000000),
                    Color(0x00000000),
                    Color(0x33000000),
                    Color(0xF21C1310),
                  ],
                ),
              ),
            ),
            // المحتوى السفلي
            Positioned(
              left: 18,
              right: 18,
              bottom: 48,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (category != null) ...[
                        Flexible(
                          child: _heroChip(
                            icon: Icons.category_rounded,
                            label: category,
                            color: const Color(0xFFFFB25E),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      _heroChip(
                        icon: Icons.local_fire_department_rounded,
                        label: recipe.difficulty,
                        color: _difficultyColor(recipe.difficulty),
                      ),
                      const Spacer(),
                      if (hasMultiple)
                        _counterChip(_currentImageIndex + 1, images.length),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    recipe.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.cairo(
                      fontSize: Responsive.fontSize(context,
                          mobile: 25, tablet: 28, desktop: 30),
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: Color(0xFFFFC107), size: 18),
                      const SizedBox(width: 3),
                      Text(
                        recipe.averageRating.toStringAsFixed(1),
                        style: AppTheme.cairo(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        ' (${recipe.ratingCount})',
                        style: AppTheme.cairo(
                          fontSize: 11.5,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                      Container(
                        width: 3,
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                        ),
                      ),
                      Icon(Icons.visibility_rounded,
                          size: 15,
                          color: Colors.white.withValues(alpha: 0.72)),
                      const SizedBox(width: 4),
                      Text(
                        '${_formatCount(recipe.visitCount)} زيارة',
                        style: AppTheme.cairo(
                          fontSize: 11.5,
                          color: Colors.white.withValues(alpha: 0.72),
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
  }

  Widget _glassCircle(IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Icon(icon, color: Colors.white, size: 21),
    );
  }

  Widget _heroChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.cairo(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _counterChip(int current, int total) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo_camera_rounded,
              size: 13, color: Colors.white.withValues(alpha: 0.8)),
          const SizedBox(width: 5),
          Text(
            '$current/$total',
            style: AppTheme.cairo(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ─── بطاقة الملخص العائمة ─────────────────────────────────────────────────

  Widget _buildSummaryCard(RecipeModel recipe, UserModel? chef, double pad) {
    return Container(
      margin: EdgeInsets.fromLTRB(pad, 16, pad, 0),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: _buildChefRow(chef),
          ),
          Container(height: 1, color: _cardBorder),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            child: _buildStatsRow(recipe),
          ),
        ],
      ),
    );
  }

  Widget _buildChefRow(UserModel? chef) {
    if (chef == null) {
      return Row(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: AppTheme.primaryOrangeSoft,
            child: Icon(Icons.person_rounded,
                color: AppTheme.primaryOrange, size: 24),
          ),
          const SizedBox(width: 12),
          Text(
            'طاهٍ في مجتمع ${AppBrand.name}',
            style: AppTheme.cairo(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _textSecondary,
            ),
          ),
        ],
      );
    }

    final isSelf = currentUser?.id == chef.id;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _cardBg,
            border: Border.all(
              color: AppTheme.primaryOrange.withValues(alpha: 0.35),
              width: 2,
            ),
          ),
          child: AppAvatar(
            imageUrl: chef.profileImage,
            name: chef.name,
            radius: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: () => Navigator.pushNamed(
              context,
              AppRoutes.userProfile,
              arguments: {'userId': chef.id},
            ),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          chef.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _textPrimary,
                          ),
                        ),
                      ),
                      if (chef.isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified_rounded,
                          color: AppTheme.freshGreen,
                          size: 17,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _chefSubtitle(chef),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.cairo(
                      fontSize: 11.5,
                      color: _textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (isSelf)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primaryOrangeSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'وصفتك',
              style: AppTheme.cairo(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppTheme.primaryOrange,
              ),
            ),
          )
        else ...[
          if (chef.isChef) ...[
            _buildFollowButton(chef),
            const SizedBox(width: 8),
          ],
          _buildMessageButton(chef),
        ],
      ],
    );
  }

  String _chefSubtitle(UserModel chef) {
    final role = _getRoleName(chef.role);
    final followers = chef.followersIds.length;
    return '$role · $followers متابع';
  }

  Widget _buildFollowButton(UserModel chef) {
    return Material(
      color:
          _isFollowing ? AppTheme.primaryOrangeSoft : AppTheme.primaryOrange,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => _toggleFollow(chef),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _isFollowing
                  ? AppTheme.primaryOrange.withValues(alpha: 0.3)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _isFollowing
                    ? Icons.check_rounded
                    : Icons.person_add_alt_1_rounded,
                size: 15,
                color: _isFollowing ? AppTheme.primaryOrange : Colors.white,
              ),
              const SizedBox(width: 5),
              Text(
                _isFollowing ? 'أتابعه' : 'متابعة',
                style: AppTheme.cairo(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: _isFollowing ? AppTheme.primaryOrange : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageButton(UserModel chef) {
    return Tooltip(
      message: 'طلب مراسلة',
      child: Material(
        color: _isDark ? const Color(0xFF26262D) : AppTheme.primaryOrangeSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: _isDark ? const Color(0xFF383842) : Colors.transparent,
          ),
        ),
        child: InkWell(
          onTap: () => _openOrRequestChat(chef),
          borderRadius: BorderRadius.circular(12),
          child: const SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              Icons.mark_chat_unread_outlined,
              color: AppTheme.primaryOrange,
              size: 19,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow(RecipeModel recipe) {
    return Row(
      children: [
        _statCell(
          Icons.schedule_rounded,
          '${recipe.cookingTime}',
          'دقيقة',
          AppTheme.primaryOrange,
        ),
        _statDivider(),
        _statCell(
          Icons.people_alt_rounded,
          '${recipe.servings}',
          'أشخاص',
          const Color(0xFF2563EB),
        ),
        _statDivider(),
        _statCell(
          Icons.star_rounded,
          recipe.averageRating.toStringAsFixed(1),
          'التقييم',
          const Color(0xFFF59E0B),
        ),
        _statDivider(),
        _statCell(
          Icons.visibility_rounded,
          _formatCount(recipe.visitCount),
          'زيارة',
          AppTheme.freshGreen,
        ),
      ],
    );
  }

  Widget _statCell(IconData icon, String value, String label, Color color) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.cairo(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.cairo(
              fontSize: 10,
              color: _textSecondary,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statDivider() {
    return Container(
      width: 1,
      height: 38,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      color: _cardBorder,
    );
  }

  // ─── شريط الإجراءات ──────────────────────────────────────────────────────

  Widget _buildActionBar(RecipeModel recipe, int commentsCount, double pad) {
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 0, pad, 18),
      child: Row(
        children: [
          _actionPill(
            icon: _isLiked
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            count: _likesCount,
            color: _isLiked
                ? const Color(0xFFE11D48)
                : _textSecondary,
            background:
                _isLiked ? const Color(0xFFFFE4E6) : _cardBg,
            borderColor: _isLiked
                ? const Color(0xFFFECDD3)
                : _cardBorder,
            onTap: () => _toggleLike(recipe),
          ),
          const SizedBox(width: 6),
          _actionPill(
            icon: Icons.chat_bubble_outline_rounded,
            count: commentsCount,
            color: _textSecondary,
            background: _cardBg,
            borderColor: _cardBorder,
            onTap: _scrollToComments,
          ),
          if (!recipe.isForSale) ...[
            const SizedBox(width: 6),
            _brochureButton(recipe),
          ],
          const SizedBox(width: 6),
          Expanded(child: _buildShareButton(recipe, height: 44)),
          const SizedBox(width: 6),
          _reportButton(),
        ],
      ),
    );
  }

  Widget _brochureButton(RecipeModel recipe) {
    return Tooltip(
      message: 'تنزيل بروشور الوصفة (A4 PDF)',
      child: Material(
        color: _cardBg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => _downloadBrochure(recipe),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _cardBorder),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.picture_as_pdf_rounded,
                    size: 16, color: AppTheme.primaryOrange),
                SizedBox(width: 3),
                Text(
                  'A4',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryOrange,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _downloadBrochure(RecipeModel recipe) async {
    try {
      await RecipeBrochureService.downloadRecipeBrochure(
        recipe: recipe,
        chefName: _chef?.name,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم تنزيل بروشور الوصفة A4 بنجاح!',
                style: AppTheme.cairo(fontWeight: FontWeight.w700)),
            backgroundColor: AppTheme.primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر تنزيل البروشور: $e', style: AppTheme.cairo()),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  void _navigateToEditRecipe(RecipeModel recipe) {
    Navigator.pushNamed(context, AppRoutes.editRecipe, arguments: recipe.id);
  }

  void _confirmDeleteRecipe(RecipeModel recipe) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('حذف الوصفة',
            style: AppTheme.cairo(fontWeight: FontWeight.w800, color: _espresso)),
        content: Text(
          'هل تريد بالتأكيد حذف وصفة «${recipe.title}» نهائياً؟ لا يمكن التراجع.',
          style: AppTheme.cairo(color: _textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء',
                style: AppTheme.cairo(
                    fontWeight: FontWeight.w700, color: _textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await context.read<RecipeProvider>().deleteRecipe(recipe.id);
              if (mounted) {
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('تم حذف الوصفة بنجاح', style: AppTheme.cairo()),
                      backgroundColor: AppTheme.primaryGreen,
                    ),
                  );
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('تعذر حذف الوصفة', style: AppTheme.cairo()),
                      backgroundColor: AppTheme.error,
                    ),
                  );
                }
              }
            },
            child: Text('حذف', style: AppTheme.cairo(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _actionPill({
    required IconData icon,
    required int count,
    required Color color,
    required Color background,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _likeScale,
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 4),
              Text(
                _formatCount(count),
                style: AppTheme.cairo(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reportButton() {
    return Material(
      color: _cardBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: _showReportBottomSheet,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _cardBorder),
          ),
          child: const Icon(
            Icons.flag_outlined,
            size: 20,
            color: AppTheme.error,
          ),
        ),
      ),
    );
  }

  Widget _buildShareButton(RecipeModel recipe, {double height = 44}) {
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppTheme.orangeGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: AppTheme.buttonShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => _showShareSheet(recipe),
            borderRadius: BorderRadius.circular(14),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.share_rounded,
                      color: Colors.white, size: 17),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'مشاركة',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── البطاقات والأقسام ───────────────────────────────────────────────────

  Widget _sectionCard({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
  }) {
    return Container(
      margin: margin ?? const EdgeInsets.only(bottom: 16),
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _cardBorder),
        boxShadow: AppTheme.isDark(context)
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                )
              ]
            : AppTheme.cardShadow,
      ),
      child: child,
    );
  }

  Widget _sectionHeader({
    required IconData icon,
    required String title,
    Color color = AppTheme.primaryOrange,
    String? subtitle,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withValues(alpha: 0.16),
                color.withValues(alpha: 0.06),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.18)),
          ),
          child: Icon(icon, color: color, size: 21),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTheme.cairo(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary,
                  height: 1.2,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: AppTheme.cairo(
                    fontSize: 11,
                    color: _textSecondary,
                    height: 1.3,
                  ),
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }

  Widget _buildDescription(RecipeModel recipe) {
    final category = _categoryName(recipe);
    final tags = <Widget>[
      _tagChip(
        Icons.local_fire_department_rounded,
        recipe.difficulty,
        _difficultyColor(recipe.difficulty),
      ),
      if (category != null)
        _tagChip(Icons.category_rounded, category, AppTheme.primaryOrange),
      if (recipe.country.trim().isNotEmpty)
        _tagChip(Icons.public_rounded, recipe.country, const Color(0xFF2563EB)),
      if (recipe.dishType.trim().isNotEmpty)
        _tagChip(
            Icons.restaurant_rounded, recipe.dishType, AppTheme.freshGreen),
    ];

    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            icon: Icons.auto_stories_rounded,
            title: 'عن الوصفة',
            subtitle: 'حكاية هذا الطبق',
          ),
          const SizedBox(height: 14),
          Text(
            recipe.description.trim().isEmpty
                ? 'لم يُضف وصف لهذه الوصفة بعد.'
                : recipe.description,
            style: AppTheme.cairo(
              fontSize: 14.5,
              height: 1.85,
              color: _textSecondary,
            ),
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: tags),
          ],
        ],
      ),
    );
  }

  Widget _tagChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTheme.cairo(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  /// المكونات والخطوات للوصفات العادية، أو تنبيه للوصفات السرية المعروضة للبيع
  List<Widget> _buildCookingDetails(RecipeModel recipe) {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    final canSee = !recipe.isForSale ||
        recipe.showIngredientsAndSteps ||
        user?.id == recipe.chefId ||
        auth.isAdmin;

    if (canSee) {
      return [_buildIngredients(recipe), _buildSteps(recipe)];
    }
    return [_buildLockedRecipeNotice(recipe)];
  }

  Widget _buildLockedRecipeNotice(RecipeModel recipe) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primaryOrangeSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryOrange.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          const Icon(Icons.lock_outline,
              size: 42, color: AppTheme.primaryOrange),
          const SizedBox(height: 12),
          Text(
            'هذه الوصفة سرية ومعروضة للبيع',
            textAlign: TextAlign.center,
            style: AppTheme.cairo(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'المكونات وخطوات التحضير مخفية. تواصل مع الشيف لشراء الوصفة '
            'والحصول على طريقة التحضير كاملة.',
            textAlign: TextAlign.center,
            style: AppTheme.cairo(
              fontSize: 13,
              height: 1.6,
              color: _textSecondary,
            ),
          ),
          if (recipe.price > 0) ...[
            const SizedBox(height: 12),
            Text(
              'السعر: ${recipe.priceLabel}',
              style: AppTheme.cairo(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryOrangeDark,
              ),
            ),
          ],
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.userProfile,
              arguments: {'userId': recipe.chefId},
            ),
            icon: const Icon(Icons.person_outline),
            label: Text(
              'عرض صفحة الشيف',
              style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryOrange,
              side: const BorderSide(color: AppTheme.primaryOrange),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIngredients(RecipeModel recipe) {
    final total = recipe.ingredients.length;
    final checked =
        _checkedIngredients.where((i) => i < total).length;

    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            icon: Icons.shopping_basket_rounded,
            title: 'المكونات',
            color: AppTheme.freshGreen,
            subtitle: '$total مكوّن',
            trailing: checked > 0
                ? TextButton(
                    onPressed: () =>
                        setState(() => _checkedIngredients.clear()),
                    style: TextButton.styleFrom(
                      foregroundColor: _textSecondary,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 34),
                    ),
                    child: Text(
                      'إعادة ضبط',
                      style: AppTheme.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : null,
          ),
          if (total == 0)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                'لم تُضف مكونات لهذه الوصفة بعد.',
                style: AppTheme.cairo(
                  fontSize: 13,
                  color: _textSecondary,
                ),
              ),
            )
          else ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : checked / total,
                minHeight: 5,
                backgroundColor: _isDark
                    ? const Color(0xFF2E2E36)
                    : AppTheme.primaryOrangeSoft,
                valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.freshGreen),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              checked == 0
                  ? 'اضغط على المكوّن لتحديد ما توفر لديك'
                  : 'تم تحديد $checked من $total',
              style: AppTheme.cairo(
                fontSize: 10.5,
                color: _textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            ...recipe.ingredients.asMap().entries.map((entry) {
              final isChecked = _checkedIngredients.contains(entry.key);
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: isChecked
                      ? AppTheme.primaryOrangeSoft.withValues(alpha: 0.7)
                      : _softSurface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        if (isChecked) {
                          _checkedIngredients.remove(entry.key);
                        } else {
                          _checkedIngredients.add(entry.key);
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 11),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: isChecked
                                  ? AppTheme.freshGreen
                                  : _cardBg,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: isChecked
                                    ? AppTheme.freshGreen
                                    : AppTheme.sandBorder,
                                width: 1.5,
                              ),
                            ),
                            child: isChecked
                                ? const Icon(Icons.check_rounded,
                                    size: 15, color: Colors.white)
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              entry.value,
                              style: AppTheme.cairo(
                                fontSize: 14,
                                height: 1.5,
                                color: isChecked
                                    ? _textSecondary
                                    : _textPrimary,
                                decoration: isChecked
                                    ? TextDecoration.lineThrough
                                    : null,
                                
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildSteps(RecipeModel recipe) {
    final steps = recipe.steps;
    final totalMinutes = recipe.stepTimers
        .where((t) => t > 0)
        .fold<int>(0, (sum, t) => sum + t);

    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            icon: Icons.format_list_numbered_rounded,
            title: 'خطوات التحضير',
            subtitle: '${steps.length} خطوة'
                '${totalMinutes > 0 ? ' · $totalMinutes دقيقة توقيت' : ''}',
          ),
          if (steps.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                'لم تُضف خطوات لهذه الوصفة بعد.',
                style: AppTheme.cairo(
                  fontSize: 13,
                  color: _textSecondary,
                ),
              ),
            )
          else ...[
            const SizedBox(height: 18),
            ...steps.asMap().entries.map((entry) {
              final timer = entry.key < recipe.stepTimers.length
                  ? recipe.stepTimers[entry.key]
                  : 0;
              return _buildStep(
                entry.key,
                entry.value,
                isLast: entry.key == steps.length - 1,
                timer: timer,
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildStep(int index, String text,
      {required bool isLast, int timer = 0}) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: AppTheme.orangeGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryOrange.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: AppTheme.cairo(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryOrangeSoft,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: AppTheme.cairo(
                      fontSize: 14.5,
                      height: 1.75,
                      color: _textPrimary,
                    ),
                  ),
                  if (timer > 0) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.freshGreen.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.freshGreen.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.timer_outlined,
                              size: 14, color: AppTheme.freshGreen),
                          const SizedBox(width: 5),
                          Text(
                            '$timer دقيقة',
                            style: AppTheme.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.freshGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSection(RecipeModel recipe) {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            icon: Icons.star_rounded,
            title: 'تقييم الوصفة',
            color: const Color(0xFFF59E0B),
            subtitle: 'رأيك يساعد الطهاة على التطور',
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: Color(0xFFF59E0B), size: 22),
                    const SizedBox(width: 5),
                    Text(
                      recipe.averageRating.toStringAsFixed(1),
                      style: AppTheme.cairo(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _textPrimary,
                        height: 1,
                      ),
                    ),
                    Text(
                      '/5',
                      style: AppTheme.cairo(
                        fontSize: 11,
                        color: _textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(5, (i) {
                        final value = i + 1.0;
                        return Icon(
                          recipe.averageRating >= value
                              ? Icons.star_rounded
                              : (recipe.averageRating >= value - 0.5
                                  ? Icons.star_half_rounded
                                  : Icons.star_border_rounded),
                          size: 18,
                          color: const Color(0xFFF59E0B),
                        );
                      }),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${recipe.ratingCount} تقييم',
                      style: AppTheme.cairo(
                        fontSize: 11,
                        color: _textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_averageRating > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.freshGreen.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'تقييمك ${_averageRating.toStringAsFixed(1)}',
                    style: AppTheme.cairo(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.freshGreen,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: _cardBorder),
          const SizedBox(height: 14),
          _buildRatingRow(
            label: 'الطعم',
            icon: Icons.restaurant_rounded,
            rating: _userRatingTaste,
            onChanged: (val) {
              setState(() => _userRatingTaste = val);
              _rateRecipe(
                  recipe, val, _userRatingEase, _userRatingPresentation);
            },
          ),
          const SizedBox(height: 8),
          _buildRatingRow(
            label: 'سهولة التنفيذ',
            icon: Icons.accessibility_new_rounded,
            rating: _userRatingEase,
            onChanged: (val) {
              setState(() => _userRatingEase = val);
              _rateRecipe(
                  recipe, _userRatingTaste, val, _userRatingPresentation);
            },
          ),
          const SizedBox(height: 8),
          _buildRatingRow(
            label: 'شكل التقديم',
            icon: Icons.auto_awesome_rounded,
            rating: _userRatingPresentation,
            onChanged: (val) {
              setState(() => _userRatingPresentation = val);
              _rateRecipe(recipe, _userRatingTaste, _userRatingEase, val);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRatingRow({
    required String label,
    required IconData icon,
    required double rating,
    required ValueChanged<double> onChanged,
  }) {
    final isSmall = Responsive.isSmallPhone(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _softSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _cardBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppTheme.primaryOrange),
          const SizedBox(width: 8),
          SizedBox(
            width: isSmall ? 64 : 82,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.cairo(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _textPrimary,
              ),
            ),
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (index) {
                  final starValue = index + 1.0;
                  return GestureDetector(
                    onTap: () => onChanged(starValue),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Icon(
                        starValue <= rating
                            ? Icons.star_rounded
                            : (starValue - 0.5 <= rating
                                ? Icons.star_half_rounded
                                : Icons.star_border_rounded),
                        color: const Color(0xFFF59E0B),
                        size: 26,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          if (rating > 0) ...[
            const SizedBox(width: 4),
            Text(
              rating.toStringAsFixed(0),
              style: AppTheme.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFF59E0B),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCommentsSection(
      RecipeModel recipe, List<CommentModel> comments) {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            icon: Icons.forum_rounded,
            title: 'التعليقات',
            color: const Color(0xFF2563EB),
            subtitle: '${comments.length} تعليق',
          ),
          const SizedBox(height: 14),
          _buildCommentInput(recipe.id),
          if (comments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: EmptyStatePresets.noComments(),
            )
          else ...[
            const SizedBox(height: 14),
            ...comments.map((comment) => _buildCommentItem(comment)),
          ],
        ],
      ),
    );
  }

  Widget _buildCommentInput(String recipeId) {
    final user = currentUser;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (user != null) ...[
          AppAvatar(
            imageUrl: user.profileImage,
            name: user.name,
            radius: 18,
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: TextField(
            controller: _commentController,
            minLines: 1,
            maxLines: 4,
            textDirection: TextDirection.rtl,
            style: AppTheme.cairo(
              fontSize: 13.5,
              color: _textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'شارك رأيك أو اطرح سؤالاً...',
              hintStyle: AppTheme.cairo(
                fontSize: 12.5,
                color: _textSecondary.withValues(alpha: 0.7),
              ),
              filled: true,
              fillColor: _softSurface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: _cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: _cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppTheme.primaryOrange,
                  width: 1.6,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => _addComment(recipeId),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: AppTheme.orangeGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppTheme.buttonShadow,
              ),
              child: const Icon(Icons.send_rounded,
                  color: Colors.white, size: 19),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCommentItem(CommentModel comment) {
    final user = _userCache[comment.userId];
    final current = currentUser;
    final isOwnComment = current?.id == comment.userId;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppAvatar(
            imageUrl: user?.profileImage,
            name: user?.name ?? '؟',
            radius: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                  decoration: BoxDecoration(
                    color: _softSurface,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(4),
                      topLeft: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                    border: Border.all(color: _cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              user?.name ?? 'مستخدم',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.cairo(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                color: _textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            _formatDate(comment.createdAt),
                            style: AppTheme.cairo(
                              fontSize: 10,
                              color: _textSecondary,
                            ),
                          ),
                          if (isOwnComment)
                            GestureDetector(
                              onTap: () => _deleteComment(comment.id),
                              child: const Padding(
                                padding: EdgeInsets.only(right: 6),
                                child: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 17,
                                  color: AppTheme.error,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        comment.text,
                        style: AppTheme.cairo(
                          fontSize: 13.5,
                          height: 1.6,
                          color: _textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _replyingToCommentId =
                              _replyingToCommentId == comment.id
                                  ? null
                                  : comment.id;
                        });
                      },
                      icon: const Icon(Icons.reply_rounded, size: 15),
                      label: Text(
                        'رد',
                        style: AppTheme.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primaryOrange,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(0, 32),
                      ),
                    ),
                    if (comment.replies.isNotEmpty)
                      TextButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.forum_outlined, size: 14),
                        label: Text(
                          '${comment.repliesCount} ردود',
                          style: AppTheme.cairo(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: _textSecondary,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size(0, 32),
                        ),
                      ),
                  ],
                ),
                if (_replyingToCommentId == comment.id)
                  _buildReplyInput(comment.id),
                if (comment.replies.isNotEmpty)
                  ...comment.replies
                      .map((reply) => _buildReplyItem(reply, comment.id)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReplyItem(ReplyModel reply, String commentId) {
    final user = _userCache[reply.userId];
    final current = currentUser;
    final isOwnReply = current?.id == reply.userId;

    return Container(
      margin: const EdgeInsets.only(top: 6, right: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.primaryOrangeSoft.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.primaryOrange.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: AppTheme.primaryOrange.withValues(alpha: 0.12),
                child: Text(
                  (user?.name.isNotEmpty ?? false) ? user!.name[0] : '?',
                  style: AppTheme.cairo(
                    fontSize: 10,
                    color: AppTheme.primaryOrange,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  user?.name ?? 'مستخدم',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.cairo(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: _textPrimary,
                  ),
                ),
              ),
              Text(
                _formatDate(reply.createdAt),
                style: AppTheme.cairo(
                  fontSize: 9.5,
                  color: _textSecondary,
                ),
              ),
              if (isOwnReply)
                GestureDetector(
                  onTap: () async {
                    await context
                        .read<RecipeProvider>()
                        .deleteReply(commentId, reply.id);
                    if (mounted) setState(() {});
                  },
                  child: const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 15,
                      color: AppTheme.error,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            reply.text,
            style: AppTheme.cairo(
              fontSize: 12.5,
              height: 1.5,
              color: _textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReplyInput(String commentId) {
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 4, right: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _replyController,
              textDirection: TextDirection.rtl,
              style: AppTheme.cairo(fontSize: 12.5),
              decoration: InputDecoration(
                hintText: 'اكتب ردك...',
                hintStyle: AppTheme.cairo(
                  color: _textSecondary.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
                filled: true,
                fillColor: _softSurface,
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppTheme.primaryOrange,
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppTheme.primaryOrangeSoft,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () => _replyToComment(commentId),
              borderRadius: BorderRadius.circular(12),
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.send_rounded,
                  color: AppTheme.primaryOrange,
                  size: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRelatedRecipes(RecipeModel currentRecipe, double pad) {
    final related = context
        .read<RecipeProvider>()
        .recipes
        .where((r) =>
            r.categoryId == currentRecipe.categoryId &&
            r.id != currentRecipe.id)
        .take(6)
        .toList();

    if (related.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(pad, 6, pad, 12),
          child: Row(
            children: [
              Text(
                'وصفات قد تعجبك',
                style: AppTheme.cairo(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrangeSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${related.length}',
                  style: AppTheme.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryOrange,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 218,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: pad),
            itemCount: related.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final r = related[index];
              return _RelatedRecipeCard(
                recipe: r,
                onTap: () {
                  Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.recipeDetail,
                    arguments: {'recipeId': r.id},
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ─── أدوات مساعدة ─────────────────────────────────────────────────────────

  UserModel? get currentUser => context.read<AuthProvider>().currentUser;

  String? _categoryName(RecipeModel recipe) {
    if (recipe.categoryId.isEmpty) return null;
    for (final category in context.read<RecipeProvider>().categories) {
      if (category.id == recipe.categoryId && category.name.trim().isNotEmpty) {
        return category.name;
      }
    }
    return null;
  }

  Color _difficultyColor(String difficulty) {
    if (difficulty.contains('سهل')) return AppTheme.freshGreen;
    if (difficulty.contains('صعب')) return AppTheme.error;
    return AppTheme.primaryOrange;
  }

  String _formatCount(int value) {
    if (value >= 1000) {
      final thousands = value / 1000;
      if (thousands >= 10) return '${thousands.round()} ألف';
      return '${thousands.toStringAsFixed(1)} ألف';
    }
    return '$value';
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays < 30) return 'منذ ${diff.inDays} يوم';
    return '${date.day}/${date.month}/${date.year}';
  }

  String _getRoleName(String role) {
    switch (role) {
      case 'admin':
        return 'مدير';
      case 'chef':
        return 'شيف محترف';
      default:
        return 'عضو في المجتمع';
    }
  }

  /// فتح عارض الصور بشاشة كاملة
  void _openFullGallery(List<String> images) {
    if (images.isEmpty) return;
    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black87,
        pageBuilder: (_, _, _) => _FullGalleryViewer(
          images: images,
          initialIndex: _currentImageIndex,
        ),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // لوحة الإبلاغ
  // ═══════════════════════════════════════════════════════════════════════════

  void _showReportBottomSheet() {
    String? selectedReason;
    final descController = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: BoxDecoration(
            color: _cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: AppTheme.sandBorder,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppTheme.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.flag_rounded,
                            color: AppTheme.error, size: 21),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'الإبلاغ عن الوصفة',
                              style: AppTheme.cairo(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: _textPrimary,
                              ),
                            ),
                            Text(
                              'ساعدنا في الحفاظ على مجتمع آمن',
                              style: AppTheme.cairo(
                                fontSize: 11,
                                color: _textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(Icons.close_rounded,
                            color: _textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'سبب الإبلاغ',
                    style: AppTheme.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      'محتوى غير لائق',
                      'وصفة غير دقيقة',
                      'حقوق ملكية',
                      'محتوى مكرر',
                      'أخرى',
                    ].map((reason) {
                      final isSelected = selectedReason == reason;
                      return ChoiceChip(
                        label: Text(
                          reason,
                          style: AppTheme.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : _textPrimary,
                          ),
                        ),
                        selected: isSelected,
                        onSelected: (_) {
                          setModalState(() => selectedReason = reason);
                        },
                        selectedColor: AppTheme.error,
                        backgroundColor: _softSurface,
                        side: BorderSide(
                          color: isSelected ? AppTheme.error : _cardBorder,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        showCheckmark: false,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 3,
                    textDirection: TextDirection.rtl,
                    style: AppTheme.cairo(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'وصف المشكلة (اختياري)...',
                      hintStyle: AppTheme.cairo(
                        fontSize: 12.5,
                        color:
                            _textSecondary.withValues(alpha: 0.7),
                      ),
                      filled: true,
                      fillColor: _softSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: _cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: _cardBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppTheme.error, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: selectedReason == null
                          ? null
                          : () async {
                              final authProvider =
                                  context.read<AuthProvider>();
                              if (authProvider.currentUser == null) {
                                Navigator.pop(ctx);
                                _showLoginPrompt();
                                return;
                              }
                              final report = ReportModel(
                                id: '',
                                reporterId: authProvider.currentUser!.id,
                                target: ReportTarget.recipe,
                                targetId: _recipe?.id ?? '',
                                reason: selectedReason!,
                                description:
                                    descController.text.trim().isEmpty
                                        ? null
                                        : descController.text.trim(),
                              );
                              final messenger =
                                  ScaffoldMessenger.of(context);
                              final navigator = Navigator.of(context);
                              try {
                                await SupabaseService.addReport(report);
                                navigator.pop();
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'شكراً لإبلاغك. سنراجع المحتوى قريباً'),
                                    backgroundColor: AppTheme.success,
                                  ),
                                );
                              } catch (e) {
                                navigator.pop();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text('فشل في إرسال البلاغ: $e'),
                                    backgroundColor: AppTheme.error,
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.error,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'إرسال البلاغ',
                        style: AppTheme.cairo(
                          fontSize: 14,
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
        ),
      ),
    ).whenComplete(descController.dispose);
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// بطاقة وصفة ذات صلة
// ═════════════════════════════════════════════════════════════════════════════

class _RelatedRecipeCard extends StatelessWidget {
  final RecipeModel recipe;
  final VoidCallback onTap;

  const _RelatedRecipeCard({required this.recipe, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 172,
      child: Material(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.borderColor(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 120,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppImage(
                        imagePath: recipe.displayImage,
                        fit: BoxFit.cover,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x00000000), Color(0x66000000)],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.timer_outlined,
                                  size: 11, color: Colors.white),
                              const SizedBox(width: 3),
                              Text(
                                '${recipe.cookingTime} د',
                                style: AppTheme.cairo(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded,
                                  size: 12, color: Color(0xFFF59E0B)),
                              const SizedBox(width: 3),
                              Text(
                                recipe.averageRating.toStringAsFixed(1),
                                style: AppTheme.cairo(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.cairo(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          height: 1.35,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(Icons.local_fire_department_rounded,
                              size: 12, color: AppTheme.primaryOrange),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              recipe.difficulty,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.cairo(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryOrange,
                              ),
                            ),
                          ),
                          Icon(Icons.people_alt_rounded,
                              size: 12,
                              color: AppTheme.textSecondary(context)),
                          const SizedBox(width: 3),
                          Text(
                            '${recipe.servings}',
                            style: AppTheme.cairo(
                              fontSize: 10,
                              color: AppTheme.textSecondary(context),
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
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// لوحة المشاركة الاجتماعية
// ═════════════════════════════════════════════════════════════════════════════

class _ShareTarget {
  final String label;
  final Color color;
  final IconData icon;
  final String url;

  const _ShareTarget({
    required this.label,
    required this.color,
    required this.icon,
    required this.url,
  });
}

class _ShareSheet extends StatefulWidget {
  final RecipeModel recipe;
  final String chefName;
  final String shareUrl;
  final String shareText;

  const _ShareSheet({
    required this.recipe,
    required this.chefName,
    required this.shareUrl,
    required this.shareText,
  });

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  bool _copied = false;
  bool _launching = false;

  List<_ShareTarget> get _targets {
    final url = Uri.encodeComponent(widget.shareUrl);
    final text = Uri.encodeComponent(widget.shareText);
    final full = Uri.encodeComponent('${widget.shareText} ${widget.shareUrl}');
    final subject = Uri.encodeComponent(widget.recipe.title);
    final body = Uri.encodeComponent(
        '${widget.shareText}\n${widget.shareUrl}');
    final image = widget.recipe.displayImage ?? '';
    final isNetworkImage =
        image.startsWith('http://') || image.startsWith('https://');

    return [
      _ShareTarget(
        label: 'واتساب',
        color: const Color(0xFF25D366),
        icon: Icons.chat_bubble_rounded,
        url: 'https://wa.me/?text=$full',
      ),
      _ShareTarget(
        label: 'فيسبوك',
        color: const Color(0xFF1877F2),
        icon: Icons.facebook,
        url: 'https://www.facebook.com/sharer/sharer.php?u=$url',
      ),
      _ShareTarget(
        label: 'إكس',
        color: const Color(0xFF111111),
        icon: Icons.alternate_email_rounded,
        url:
            'https://twitter.com/intent/tweet?text=$text&url=$url',
      ),
      _ShareTarget(
        label: 'تيليجرام',
        color: const Color(0xFF229ED9),
        icon: Icons.send_rounded,
        url: 'https://t.me/share/url?url=$url&text=$text',
      ),
      _ShareTarget(
        label: 'لينكدإن',
        color: const Color(0xFF0A66C2),
        icon: Icons.work_rounded,
        url: 'https://www.linkedin.com/sharing/share-offsite/?url=$url',
      ),
      _ShareTarget(
        label: 'بينترست',
        color: const Color(0xFFE60023),
        icon: Icons.push_pin_rounded,
        url: 'https://pinterest.com/pin/create/button/?url=$url'
            '&description=$text'
            '${isNetworkImage ? '&media=${Uri.encodeComponent(image)}' : ''}',
      ),
      _ShareTarget(
        label: 'البريد',
        color: const Color(0xFFEA4335),
        icon: Icons.mail_rounded,
        url: 'mailto:?subject=$subject&body=$body',
      ),
      _ShareTarget(
        label: 'رسالة نصية',
        color: const Color(0xFF34C759),
        icon: Icons.sms_rounded,
        url: 'sms:?body=$full',
      ),
    ];
  }

  Future<void> _openTarget(_ShareTarget target) async {
    if (_launching) return;
    setState(() => _launching = true);

    var launched = false;
    try {
      launched = await launchUrl(
        Uri.parse(target.url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      launched = false;
    }

    if (!mounted) return;
    setState(() => _launching = false);

    if (launched) {
      Navigator.of(context).maybePop();
    } else {
      await _copyLink();
    }
  }

  Future<void> _copyLink() async {
    await Clipboard.setData(
      ClipboardData(text: '${widget.shareText}\n${widget.shareUrl}'),
    );
    if (!mounted) return;
    setState(() => _copied = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final columns = width >= 640 ? 6 : 4;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: AppTheme.sandBorder,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: AppTheme.orangeGradient,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppTheme.buttonShadow,
                    ),
                    child: const Icon(Icons.share_rounded,
                        color: Colors.white, size: 21),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'شارك الوصفة',
                          style: AppTheme.cairo(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary(context),
                          ),
                        ),
                        Text(
                          'انشرها مع أصدقائك على منصتك المفضلة',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: AppTheme.textSecondary(context)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // معاينة الوصفة
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (AppTheme.isDark(context) ? const Color(0xFF1E1E24) : const Color(0xFFFAFAFA)),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.borderColor(context)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 54,
                        height: 54,
                        child: AppImage(
                          imagePath: widget.recipe.displayImage,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.recipe.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'من ${widget.chefName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.cairo(
                              fontSize: 10.5,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryOrangeSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'وصفة',
                        style: AppTheme.cairo(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryOrange,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisExtent: 82,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 4,
                ),
                itemCount: _targets.length,
                itemBuilder: (context, index) {
                  final target = _targets[index];
                  return _buildTargetTile(target);
                },
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _copyLink,
                  icon: Icon(
                    _copied
                        ? Icons.check_circle_rounded
                        : Icons.link_rounded,
                    size: 19,
                    color: _copied
                        ? AppTheme.freshGreen
                        : AppTheme.primaryOrange,
                  ),
                  label: Text(
                    _copied ? 'تم نسخ رابط الوصفة' : 'نسخ رابط الوصفة',
                    style: AppTheme.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _copied
                          ? AppTheme.freshGreen
                          : AppTheme.primaryOrange,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: _copied
                        ? AppTheme.freshGreen.withValues(alpha: 0.08)
                        : AppTheme.primaryOrangeSoft,
                    side: BorderSide(
                      color: _copied
                          ? AppTheme.freshGreen.withValues(alpha: 0.4)
                          : AppTheme.primaryOrange.withValues(alpha: 0.35),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'قد يُطلب منك تسجيل الدخول في بعض المنصات',
                textAlign: TextAlign.center,
                style: AppTheme.cairo(
                  fontSize: 9.5,
                  color: AppTheme.textSecondary(context).withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTargetTile(_ShareTarget target) {
    return InkWell(
      onTap: () => _openTarget(target),
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: target.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: target.color.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(target.icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            target.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.cairo(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary(context),
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// عارض الصور بشاشة كاملة (Full Screen Image Gallery)
// ═════════════════════════════════════════════════════════════════════════════

class _FullGalleryViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const _FullGalleryViewer({
    required this.images,
    this.initialIndex = 0,
  });

  @override
  State<_FullGalleryViewer> createState() => _FullGalleryViewerState();
}

class _FullGalleryViewerState extends State<_FullGalleryViewer> {
  late final PageController _pageController;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.images.length - 1);
    _pageController = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.0,
              child: Center(
                child: AppImage(
                  imagePath: widget.images[i],
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Material(
                  color: Colors.black45,
                  shape: const CircleBorder(),
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ),
          ),
          if (widget.images.length > 1)
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  margin: const EdgeInsets.only(top: 18),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_index + 1} / ${widget.images.length}',
                    style: AppTheme.cairo(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
