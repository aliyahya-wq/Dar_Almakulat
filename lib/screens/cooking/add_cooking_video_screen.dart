import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../models/cooking_video.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cooking_video_provider.dart';
import '../../utils/responsive.dart';

/// شاشة نشر فيديو تعلم الطبخ (رابط خارجي أو ملف من الجهاز)
class AddCookingVideoScreen extends StatefulWidget {
  const AddCookingVideoScreen({super.key});

  @override
  State<AddCookingVideoScreen> createState() => _AddCookingVideoScreenState();
}

class _AddCookingVideoScreenState extends State<AddCookingVideoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController(text: '10');
  final _urlController = TextEditingController();
  final _thumbnailController = TextEditingController();

  String _category = 'أساسيات';
  String _level = 'مبتدئ';
  String _sourceType = 'link';
  XFile? _pickedVideo;
  int _pickedVideoSize = 0;
  bool _isLoading = false;
  CookingVideoModel? _editing;

  static const List<String> _categories = [
    'أساسيات',
    'أطباق رئيسية',
    'مخبوزات',
    'حلويات',
    'نصائح',
  ];

  static const List<String> _levels = ['مبتدئ', 'متوسط', 'متقدم'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadExisting());
  }

  void _loadExisting() {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! Map<String, dynamic>) return;
    final video = args['video'];
    if (video is! CookingVideoModel) return;

    setState(() {
      _editing = video;
      _titleController.text = video.title;
      _descriptionController.text = video.description;
      _durationController.text =
          video.durationMinutes > 0 ? video.durationMinutes.toString() : '';
      _urlController.text = video.videoUrl;
      _thumbnailController.text = video.thumbnailUrl ?? '';
      _category = _categories.contains(video.category)
          ? video.category
          : _categories.first;
      _level = _levels.contains(video.level) ? video.level : _levels.first;
      _sourceType = video.isUploaded ? 'upload' : 'link';
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _urlController.dispose();
    _thumbnailController.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.sandBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: AppTheme.primaryOrange),
                title: Text(
                  'اختيار من المعرض',
                  style: AppTheme.cairo(fontSize: 15),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              if (!kIsWeb)
                ListTile(
                  leading: const Icon(Icons.videocam_outlined,
                      color: AppTheme.primaryOrange),
                  title: Text(
                    'تصوير فيديو جديد',
                    style: AppTheme.cairo(fontSize: 15),
                  ),
                  onTap: () => Navigator.pop(ctx, ImageSource.camera),
                ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;

    try {
      final file = await ImagePicker().pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 10),
      );
      if (file == null) return;
      int size = 0;
      try {
        size = await file.length();
      } catch (_) {}
      setState(() {
        _pickedVideo = file;
        _pickedVideoSize = size;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذّر اختيار الفيديو: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;

    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('سجّل الدخول أولاً لنشر فيديو'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    final provider = context.read<CookingVideoProvider>();
    final messenger = ScaffoldMessenger.of(context);

    String videoUrl;
    String sourceType;
    String? thumbnailUrl = _thumbnailController.text.trim().isEmpty
        ? null
        : _thumbnailController.text.trim();
    bool usedLocalFallback = false;

    try {
      if (_sourceType == 'link') {
        videoUrl = _urlController.text.trim();
        if (!VideoPlatform.isValidUrl(videoUrl)) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('الرابط غير صحيح — يجب أن يبدأ بـ https:// أو http://'),
              backgroundColor: AppTheme.error,
            ),
          );
          setState(() => _isLoading = false);
          return;
        }
        sourceType = 'link';
        thumbnailUrl ??= VideoPlatform.youtubeThumbnail(videoUrl);
      } else {
        final file = _pickedVideo;
        if (file == null) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text('اختر ملف فيديو أولاً'),
              backgroundColor: AppTheme.error,
            ),
          );
          setState(() => _isLoading = false);
          return;
        }

        final ext = _fileExtension(file);
        final path =
            'videos/${user.id}_${DateTime.now().millisecondsSinceEpoch}.$ext';
        try {
          final bytes = await file.readAsBytes();
          videoUrl = await provider.uploadLocalVideo(bytes, path);
          sourceType = 'upload';
        } catch (_) {
          // تعذّر الرفع — احتفظ بالملف محلياً على هذا الجهاز
          videoUrl = file.path;
          sourceType = 'local';
          usedLocalFallback = true;
        }
      }

      final now = DateTime.now();
      final video = CookingVideoModel(
        id: _editing?.id ?? '',
        chefId: user.id,
        chefName: user.name,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _category,
        level: _level,
        durationMinutes: int.tryParse(_durationController.text) ?? 0,
        sourceType: sourceType,
        videoUrl: videoUrl,
        thumbnailUrl: thumbnailUrl,
        isApproved: _editing?.isApproved ?? true,
        views: _editing?.views ?? 0,
        createdAt: _editing?.createdAt ?? now,
        updatedAt: now,
      );

      if (_editing == null) {
        await provider.addVideo(video);
      } else {
        await provider.updateVideo(video);
      }

      if (!mounted) return;
      setState(() => _isLoading = false);

      final localOnly = usedLocalFallback || provider.usingLocalFallback;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            localOnly
                ? 'تم حفظ الفيديو على هذا الجهاز فقط. شغّل ملف SQL في Supabase لمشاركته.'
                : _editing == null
                    ? 'تم نشر الفيديو بنجاح'
                    : 'تم تحديث الفيديو بنجاح',
          ),
          backgroundColor:
              localOnly ? const Color(0xFFFF8F00) : AppTheme.primaryGreen,
          duration: Duration(seconds: localOnly ? 6 : 3),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  String _fileExtension(XFile file) {
    final name = file.name;
    if (name.contains('.')) return name.split('.').last.toLowerCase();
    final path = file.path;
    if (path.contains('.')) return path.split('.').last.toLowerCase();
    return 'mp4';
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return '';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} ك.ب';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} م.ب';
  }

  @override
  Widget build(BuildContext context) {
    final pad = Responsive.padding(context);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground(context),
      appBar: AppBar(
        backgroundColor: AppTheme.primaryOrange,
        foregroundColor: Colors.white,
        title: Text(
          _editing == null ? 'نشر فيديو تعليمي' : 'تعديل الفيديو',
          style: AppTheme.cairo(
            fontSize: Responsive.fontSize(context, mobile: 18, tablet: 20),
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      body: Responsive.constrainWidth(
        context,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.all(pad),
            children: [
              _buildInfoBanner(),
              const SizedBox(height: 20),
              _buildField(
                controller: _titleController,
                label: 'عنوان الفيديو',
                hint: 'مثال: طريقة تحضير الكبسة خطوة بخطوة',
                icon: Icons.title,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'الرجاء إدخال العنوان';
                  if (v.trim().length < 5) return 'العنوان قصير جداً';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _buildField(
                controller: _descriptionController,
                label: 'وصف الدرس',
                hint: 'اشرح ما سيتعلمه المشاهد من هذا الفيديو',
                icon: Icons.description_outlined,
                maxLines: 4,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'الرجاء إدخال الوصف';
                  if (v.trim().length < 10) return 'الوصف قصير جداً';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildCategoryField()),
                  const SizedBox(width: 12),
                  Expanded(child: _buildLevelField()),
                ],
              ),
              const SizedBox(height: 16),
              _buildField(
                controller: _durationController,
                label: 'المدة بالدقائق',
                icon: Icons.schedule,
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'مطلوب';
                  final n = int.tryParse(v);
                  if (n == null || n <= 0) return 'أدخل رقماً صحيحاً';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              Text(
                'مصدر الفيديو',
                style: AppTheme.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary(context),
                ),
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'link',
                    icon: Icon(Icons.link),
                    label: Text('رابط'),
                  ),
                  ButtonSegment(
                    value: 'upload',
                    icon: Icon(Icons.upload_file),
                    label: Text('ملف من الجهاز'),
                  ),
                ],
                selected: <String>{_sourceType},
                onSelectionChanged: (selection) {
                  setState(() => _sourceType = selection.first);
                },
              ),
              const SizedBox(height: 16),
              if (_sourceType == 'link') _buildLinkFields() else _buildFileField(),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _publish,
                  icon: _isLoading
                      ? const SizedBox.shrink()
                      : const Icon(Icons.publish, color: Colors.white),
                  label: _isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : Text(
                          _editing == null ? 'نشر الفيديو' : 'حفظ التعديلات',
                          style: AppTheme.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryOrange,
                    disabledBackgroundColor: AppTheme.primaryOrange.withValues(
                      alpha: 0.6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.orangeGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.school_outlined, color: Colors.white, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'شارك خبرتك مع المجتمع — يمكنك إدخال رابط من أي موقع (يوتيوب، فيسبوك، تيك توك...) أو رفع فيديو من جهازك.',
              style: AppTheme.cairo(
                fontSize: 13,
                height: 1.5,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkFields() {
    final url = _urlController.text.trim();
    final detected = url.isEmpty ? null : VideoPlatform.detect(url);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildField(
          controller: _urlController,
          label: 'رابط الفيديو',
          hint: 'https://www.youtube.com/watch?v=...',
          icon: Icons.link,
          keyboardType: TextInputType.url,
          onChanged: (_) => setState(() {}),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'الرجاء إدخال الرابط';
            if (!VideoPlatform.isValidUrl(v)) return 'رابط غير صحيح';
            return null;
          },
        ),
        if (detected != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.check_circle_outline,
                  size: 16, color: AppTheme.success),
              const SizedBox(width: 6),
              Text(
                'المنصة المكتشفة: ${VideoPlatform.label(detected)}',
                style: AppTheme.cairo(
                  fontSize: 12,
                  color: AppTheme.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        _buildField(
          controller: _thumbnailController,
          label: 'رابط الصورة المصغّرة (اختياري)',
          hint: 'يُستخرج تلقائياً من يوتيوب إن تُرك فارغاً',
          icon: Icons.image_outlined,
          keyboardType: TextInputType.url,
        ),
      ],
    );
  }

  Widget _buildFileField() {
    final file = _pickedVideo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.sandBorder),
          ),
          child: Column(
            children: [
              Icon(
                Icons.video_file_outlined,
                size: 46,
                color: file == null
                    ? Colors.grey.shade400
                    : AppTheme.primaryOrange,
              ),
              const SizedBox(height: 8),
              Text(
                file == null ? 'لم يتم اختيار فيديو' : file.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.cairo(
                  fontSize: 14,
                  fontWeight:
                      file == null ? FontWeight.normal : FontWeight.bold,
                  color: file == null
                      ? AppTheme.textSecondary(context)
                      : AppTheme.textPrimary(context),
                ),
              ),
              if (file != null && _pickedVideoSize > 0) ...[
                const SizedBox(height: 4),
                Text(
                  _formatSize(_pickedVideoSize),
                  style: AppTheme.cairo(
                    fontSize: 12,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _pickVideo,
                icon: const Icon(Icons.attach_file),
                label: Text(
                  file == null ? 'اختر فيديو' : 'تغيير الفيديو',
                  style: AppTheme.cairo(fontSize: 13),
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
        ),
        const SizedBox(height: 10),
        Text(
          'سيتم رفع الفيديو إلى خادم التطبيق. إن تعذّر الرفع سيُحفظ على جهازك فقط مع إشعار بذلك.',
          style: AppTheme.cairo(
            fontSize: 11,
            height: 1.5,
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryField() {
    return DropdownButtonFormField<String>(
      initialValue: _category,
      decoration: InputDecoration(
        labelText: 'التصنيف',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: _categories
          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
          .toList(),
      onChanged: (v) => setState(() => _category = v ?? _categories.first),
    );
  }

  Widget _buildLevelField() {
    return DropdownButtonFormField<String>(
      initialValue: _level,
      decoration: InputDecoration(
        labelText: 'المستوى',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: _levels
          .map((l) => DropdownMenuItem(value: l, child: Text(l)))
          .toList(),
      onChanged: (v) => setState(() => _level = v ?? _levels.first),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    String? hint,
    required IconData icon,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      onChanged: onChanged,
      validator: validator,
      style: AppTheme.cairo(fontSize: 14, color: AppTheme.textPrimary(context)),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: AppTheme.cairo(
          fontSize: 12,
          color: AppTheme.textSecondary(context),
        ),
        prefixIcon: Icon(icon, color: AppTheme.primaryOrange, size: 20),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.sandBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryOrange),
        ),
      ),
    );
  }
}
