import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../widgets/app_video_player.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/cooking_video.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cooking_video_provider.dart';
import '../../services/local_storage_service.dart';
import '../../utils/responsive.dart';

/// شاشة فيديوهات تعلم الطبخ — تُعرض من قاعدة البيانات وتدعم النشر من الشيف
class CookingVideosScreen extends StatefulWidget {
  final bool isEmbedded;
  const CookingVideosScreen({super.key, this.isEmbedded = false});

  @override
  State<CookingVideosScreen> createState() => _CookingVideosScreenState();
}

class _CookingVideosScreenState extends State<CookingVideosScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _savedIds = {};

  String _selectedCategory = 'الكل';

  static const List<String> _defaultCategories = [
    'أساسيات',
    'أطباق رئيسية',
    'مخبوزات',
    'حلويات',
    'نصائح',
  ];

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  void _loadSaved() {
    final raw = LocalStorageService.getString('saved_cooking_videos');
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      setState(() {
        _savedIds
          ..clear()
          ..addAll(list.map((e) => e.toString()));
      });
    } catch (_) {
      // تجاهل البيانات التالفة
    }
  }

  Future<void> _persistSaved() async {
    await LocalStorageService.saveString(
      'saved_cooking_videos',
      jsonEncode(_savedIds.toList()),
    );
  }

  void _toggleSaved(CookingVideoModel video) {
    setState(() {
      if (_savedIds.contains(video.id)) {
        _savedIds.remove(video.id);
      } else {
        _savedIds.add(video.id);
      }
    });
    _persistSaved();
  }

  List<String> _categoriesFor(List<CookingVideoModel> videos) {
    final set = <String>{..._defaultCategories};
    set.addAll(videos.map((v) => v.category));
    return ['الكل', ...set.toList()..sort()];
  }

  List<CookingVideoModel> _filter(List<CookingVideoModel> videos) {
    final query = _searchController.text.trim().toLowerCase();
    return videos.where((video) {
      final matchesCategory = _selectedCategory == 'الكل' ||
          video.category == _selectedCategory;
      if (!matchesCategory) return false;
      if (query.isEmpty) return true;
      return video.title.toLowerCase().contains(query) ||
          video.chefName.toLowerCase().contains(query) ||
          video.category.toLowerCase().contains(query) ||
          video.description.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openVideo(CookingVideoModel video) async {
    context.read<CookingVideoProvider>().incrementViews(video.id);
    _showInlinePlayer(video);
  }

  void _showInlinePlayer(CookingVideoModel video) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppVideoPlayer(
                videoUrl: video.videoUrl,
                title: video.title,
                chefName: video.chefName,
                onClose: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteVideo(CookingVideoModel video) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('حذف الفيديو', style: AppTheme.cairo(fontWeight: FontWeight.bold)),
        content: Text(
          'هل تريد حذف «${video.title}»؟ لا يمكن التراجع.',
          style: AppTheme.cairo(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('إلغاء', style: AppTheme.cairo()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'حذف',
              style: AppTheme.cairo(color: AppTheme.hardRed, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    if (!mounted) return;
    final provider = context.read<CookingVideoProvider>();
    final ok = await provider.deleteVideo(video.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'تم حذف الفيديو' : 'تعذّر حذف الفيديو'),
        backgroundColor: ok ? AppTheme.primaryGreen : AppTheme.error,
      ),
    );
  }

  bool _canManage(CookingVideoModel video, dynamic user) {
    if (user == null) return false;
    return user.id == video.chefId || user.isAdmin;
  }

  @override
  Widget build(BuildContext context) {
    final isSmall = Responsive.isSmallPhone(context);
    final horizontal = Responsive.padding(context);
    final videoProvider = context.watch<CookingVideoProvider>();
    final auth = context.watch<AuthProvider>();
    final canPublish = auth.isChef || auth.isAdmin;
    final allVideos = videoProvider.approvedVideos;
    final categories = _categoriesFor(allVideos);
    if (!categories.contains(_selectedCategory)) _selectedCategory = 'الكل';
    final filtered = _filter(allVideos);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground(context),
      appBar: widget.isEmbedded
          ? null
          : AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              foregroundColor: Colors.white,
              title: Text(
                'فيديوهات تعلم الطبخ',
                style: AppTheme.cairo(
                  fontSize: Responsive.fontSize(context, mobile: 18, tablet: 20),
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              flexibleSpace: Container(
                decoration: const BoxDecoration(gradient: AppTheme.oliveGradient),
              ),
            ),
      floatingActionButton: canPublish
          ? FloatingActionButton.extended(
              onPressed: () async {
                await Navigator.pushNamed(context, AppRoutes.addCookingVideo);
                if (mounted) await videoProvider.refresh();
              },
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(
                'فيديو جديد',
                style: AppTheme.cairo(fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: Responsive.maxContentWidth(context),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (videoProvider.schemaMissing)
                  _buildSetupBanner(
                    horizontal,
                    localMode: videoProvider.usingLocalFallback,
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      horizontal, 16, horizontal, 8),
                  child: _buildSearchField(),
                ),
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: horizontal),
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      final selected = category == _selectedCategory;
                      return ChoiceChip(
                        label: Text(
                          category,
                          style: AppTheme.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppTheme.textSecondary(context),
                          ),
                        ),
                        selected: selected,
                        onSelected: (_) {
                          setState(() => _selectedCategory = category);
                        },
                        backgroundColor: Colors.white,
                        selectedColor: AppTheme.primaryOrange,
                        side: BorderSide(
                          color: selected
                              ? AppTheme.primaryOrange
                              : AppTheme.sandBorder,
                        ),
                        showCheckmark: false,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: videoProvider.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : filtered.isEmpty
                          ? _buildEmptyState(
                              message: allVideos.isEmpty
                                  ? 'لا توجد فيديوهات منشورة بعد'
                                  : 'لا توجد دروس مطابقة',
                              hint: allVideos.isEmpty && canPublish
                                  ? 'كن أول من ينشر درساً للمجتمع'
                                  : 'جرّب كلمة بحث أخرى أو اختر تصنيفاً مختلفاً',
                            )
                          : RefreshIndicator(
                              onRefresh: videoProvider.refresh,
                              child: ListView.builder(
                                padding: EdgeInsets.fromLTRB(
                                    horizontal, 8, horizontal, 90),
                                itemCount: filtered.length + 1,
                                itemBuilder: (context, index) {
                                  if (index == 0) {
                                    return _buildHeaderBanner(
                                        filtered.length, isSmall);
                                  }
                                  final video = filtered[index - 1];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _buildVideoCard(
                                        video, isSmall, auth.currentUser),
                                  );
                                },
                              ),
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSetupBanner(double horizontal, {required bool localMode}) {
    return Container(
      margin: EdgeInsets.fromLTRB(horizontal, 12, horizontal, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.primaryOrange.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppTheme.primaryOrange),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              localMode
                  ? 'الفيديوهات محفوظة على هذا الجهاز فقط. لمشاركتها مع الجميع، شغّل ملف SQL المرفق في Supabase.'
                  : 'لتفعيل نشر الفيديوهات، شغّل ملف SQL المرفق '
                      '(supabase/migrations/20261124_for_sale_and_cooking_videos.sql) '
                      'في Supabase SQL Editor.',
              style: AppTheme.cairo(
                fontSize: 12,
                height: 1.5,
                color: AppTheme.primaryOrangeDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => FocusScope.of(context).unfocus(),
      textInputAction: TextInputAction.search,
      style: AppTheme.cairo(fontSize: 14),
      decoration: InputDecoration(
        hintText: 'ابحث عن درس أو شيف...',
        hintStyle:
            AppTheme.cairo(fontSize: 14, color: AppTheme.textSecondary(context)),
        prefixIcon: Icon(Icons.search, color: AppTheme.textSecondary(context)),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 20),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.sandBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.primaryOrange),
        ),
      ),
    );
  }

  Widget _buildHeaderBanner(int count, bool isSmall) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.orangeGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.play_circle_fill,
                color: Colors.white, size: 30),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تعلّم الطبخ خطوة بخطوة',
                  style: AppTheme.cairo(
                    fontSize: isSmall ? 15 : 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count درساً مصوّراً من طهاة التطبيق',
                  style: AppTheme.cairo(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoCard(CookingVideoModel video, bool isSmall, dynamic user) {
    final saved = _savedIds.contains(video.id);
    final manageable = _canManage(video, user);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showVideoSheet(video, user),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildThumbnail(video, isSmall),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildBadge(video.category, AppTheme.primaryOrangeSoft,
                            AppTheme.primaryOrangeDark),
                        const SizedBox(width: 6),
                        _buildBadge(video.level, _levelBackground(video.level),
                            _levelColor(video.level)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.cairo(
                        fontSize: isSmall ? 14 : 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _buildBadge(
                          VideoPlatform.label(video.provider),
                          const Color(0xFFF4F4F5),
                          AppTheme.textSecondary(context),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.visibility_outlined,
                            size: 14, color: AppTheme.textSecondary(context)),
                        const SizedBox(width: 3),
                        Text(
                          '${video.views}',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.person_outline,
                            size: 14, color: AppTheme.textSecondary(context)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            video.chefName.isEmpty ? 'شيف التطبيق' : video.chefName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.cairo(
                              fontSize: 12,
                              color: AppTheme.textSecondary(context),
                            ),
                          ),
                        ),
                        if (manageable) ...[
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.edit_outlined,
                                size: 18, color: AppTheme.primaryOrange),
                            onPressed: () => Navigator.pushNamed(
                              context,
                              AppRoutes.addCookingVideo,
                              arguments: {'video': video},
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            saved ? Icons.bookmark : Icons.bookmark_border,
                            size: 20,
                            color: saved
                                ? AppTheme.primaryOrange
                                : AppTheme.textSecondary(context),
                          ),
                          onPressed: () => _toggleSaved(video),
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

  Widget _buildThumbnail(CookingVideoModel video, bool isSmall) {
    final size = isSmall ? 92.0 : 104.0;
    final thumb = video.effectiveThumbnail;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppTheme.oliveGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (thumb != null)
            Positioned.fill(
              child: Image.network(
                thumb,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.restaurant_menu,
                  color: Colors.white24,
                  size: 44,
                ),
              ),
            )
          else
            const Icon(Icons.restaurant_menu, color: Colors.white24, size: 44),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.play_arrow_rounded,
                color: AppTheme.primaryOrangeDark, size: 24),
          ),
          Positioned(
            bottom: 6,
            left: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                video.durationMinutes > 0 ? '${video.durationMinutes} د' : 'فيديو',
                style: AppTheme.cairo(fontSize: 10, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: AppTheme.cairo(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }

  Color _levelColor(String level) {
    switch (level) {
      case 'متقدم':
        return AppTheme.hardRed;
      case 'متوسط':
        return AppTheme.mediumOrange;
      default:
        return AppTheme.easyGreen;
    }
  }

  Color _levelBackground(String level) {
    return _levelColor(level).withValues(alpha: 0.12);
  }

  Widget _buildEmptyState({required String message, required String hint}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.video_library_outlined,
                size: 64, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              message,
              style: AppTheme.cairo(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hint,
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

  void _showVideoSheet(CookingVideoModel video, dynamic user) {
    final saved = _savedIds.contains(video.id);
    final manageable = _canManage(video, user);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.sandBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    video.title,
                    style: AppTheme.cairo(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _buildBadge(video.category, AppTheme.primaryOrangeSoft,
                          AppTheme.primaryOrangeDark),
                      _buildBadge(video.level, _levelBackground(video.level),
                          _levelColor(video.level)),
                      if (video.durationMinutes > 0)
                        _buildBadge('${video.durationMinutes} دقيقة',
                            const Color(0xFFF4F4F5), AppTheme.textSecondary(context)),
                      _buildBadge(VideoPlatform.label(video.provider),
                          const Color(0xFFF4F4F5), AppTheme.textSecondary(context)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.person_outline,
                          size: 16, color: AppTheme.textSecondary(context)),
                      const SizedBox(width: 6),
                      Text(
                        video.chefName.isEmpty ? 'شيف التطبيق' : video.chefName,
                        style: AppTheme.cairo(
                          fontSize: 13,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.visibility_outlined,
                          size: 15, color: AppTheme.textSecondary(context)),
                      const SizedBox(width: 4),
                      Text(
                        '${video.views}',
                        style: AppTheme.cairo(
                          fontSize: 12,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    video.description.isEmpty ? 'لا يوجد وصف' : video.description,
                    style: AppTheme.cairo(
                      fontSize: 13,
                      height: 1.6,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _openVideo(video);
                          },
                          icon: const Icon(Icons.play_circle_outline,
                              color: Colors.white, size: 20),
                          label: Text(
                            video.canPlayInline ? 'تشغيل الفيديو' : 'شاهد الدرس',
                            style: AppTheme.cairo(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryOrange,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: () {
                          _toggleSaved(video);
                          Navigator.pop(ctx);
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: saved
                                ? AppTheme.primaryOrange
                                : AppTheme.sandBorder,
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Icon(
                          saved ? Icons.bookmark : Icons.bookmark_border,
                          color: saved
                              ? AppTheme.primaryOrange
                              : AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                  if (manageable) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              Navigator.pushNamed(
                                context,
                                AppRoutes.addCookingVideo,
                                arguments: {'video': video},
                              );
                            },
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: Text('تعديل', style: AppTheme.cairo()),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.primaryOrange,
                              side: const BorderSide(color: AppTheme.primaryOrange),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _deleteVideo(video);
                            },
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: Text('حذف', style: AppTheme.cairo()),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.hardRed,
                              side: BorderSide(color: AppTheme.hardRed),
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
        );
      },
    );
  }
}

/// مشغّل فيديو داخل التطبيق للروابط المباشرة والفيديوهات المرفوعة
class _InlineVideoPlayer extends StatefulWidget {
  final String url;
  const _InlineVideoPlayer({required this.url});

  @override
  State<_InlineVideoPlayer> createState() => _InlineVideoPlayerState();
}

class _InlineVideoPlayerState extends State<_InlineVideoPlayer> {
  late final VideoPlayerController _controller;
  bool _initialized = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final uri = Uri.tryParse(widget.url);
    if (uri != null && uri.hasScheme && uri.scheme != 'file') {
      _controller = VideoPlayerController.networkUrl(uri);
    } else {
      _controller = VideoPlayerController.file(File(widget.url));
    }
    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() => _initialized = true);
      _controller.play();
    }).catchError((_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const Center(
        child: Text(
          'تعذّر تشغيل الفيديو',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }
    if (!_initialized) {
      return const Center(child: CircularProgressIndicator());
    }
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        VideoPlayer(_controller),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: VideoProgressIndicator(
            _controller,
            allowScrubbing: true,
            colors: VideoProgressColors(
              playedColor: AppTheme.primaryOrange,
              bufferedColor: Colors.white54,
              backgroundColor: Colors.white24,
            ),
          ),
        ),
        Center(
          child: IconButton(
            icon: Icon(
              _controller.value.isPlaying ? Icons.pause_circle : Icons.play_circle,
              color: Colors.white,
              size: 48,
            ),
            onPressed: () {
              setState(() {
                _controller.value.isPlaying
                    ? _controller.pause()
                    : _controller.play();
              });
            },
          ),
        ),
      ],
    );
  }
}
