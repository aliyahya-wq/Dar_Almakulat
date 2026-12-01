import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/cookbook.dart';
import '../../providers/auth_provider.dart';
import '../../services/currency_service.dart';
import '../../utils/responsive.dart';

class AddCookbookScreen extends StatefulWidget {
  final CookbookModel? existingCookbook;

  const AddCookbookScreen({super.key, this.existingCookbook});

  @override
  State<AddCookbookScreen> createState() => _AddCookbookScreenState();
}

class _AddCookbookScreenState extends State<AddCookbookScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late TextEditingController _categoryController;
  late TextEditingController _priceController;
  late TextEditingController _pageCountController;
  late TextEditingController _urlController;

  bool _isForSale = false;
  bool _hideContentIfForSale = false;
  bool _preventDownload = false;
  String _currency = CurrencyService.defaultCurrencyCode;
  String _uploadType = 'url'; // 'url' or 'local'
  String? _localFileName;
  int? _localFileSize;

  bool _isLoading = false;
  String? _coverImageUrl;
  Uint8List? _coverBytes;

  final List<CookbookChapter> _chapters = [];

  static const Color _espresso = Color(0xFF1C1310);
  static const Color _cardBorder = Color(0xFFF1E7DF);

  @override
  void initState() {
    super.initState();
    final book = widget.existingCookbook;
    _titleController = TextEditingController(text: book?.title ?? '');
    _descController = TextEditingController(text: book?.description ?? '');
    _categoryController =
        TextEditingController(text: book?.category ?? 'أطباق رئيسية');
    _priceController = TextEditingController(
        text: book != null && book.price > 0 ? book.price.toString() : '2500');
    _pageCountController = TextEditingController(
        text: book != null ? book.pageCount.toString() : '45');
    _urlController = TextEditingController(text: book?.pdfUrl ?? '');

    _isForSale = book?.isForSale ?? false;
    _hideContentIfForSale = book?.hideContentIfForSale ?? false;
    _preventDownload = book?.preventDownload ?? false;
    _currency = book?.currency ?? CurrencyService.defaultCurrencyCode;
    _uploadType = book?.uploadType ?? 'url';
    _localFileName = book?.localFileName;
    _coverImageUrl = book?.coverImage;

    if (book != null && book.chapters.isNotEmpty) {
      _chapters.addAll(book.chapters);
    } else {
      _chapters.add(
        const CookbookChapter(
          id: 'chap_1',
          title: 'الفصل الأول: الأساسيات والتوابل',
          content: 'اكتب هنا محتوى الفصل بالتفصيل مع ذكر المقادير والخطوات وأسرار الطهي...',
          tips: ['احرص على المكونات الطازجة دائماً للحصول على أفضل نكهة.'],
        ),
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    _pageCountController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pickCoverImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 900,
      maxHeight: 1200,
      imageQuality: 82,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _coverBytes = bytes;
      });
    }
  }

  Future<void> _pickLocalDocument() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'epub'],
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        setState(() {
          _localFileName = file.name;
          _localFileSize = file.size;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر اختيار الملف: $e', style: AppTheme.cairo()),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  void _addChapterDialog({CookbookChapter? chapterToEdit, int? editIndex}) {
    final titleCtrl =
        TextEditingController(text: chapterToEdit?.title ?? '');
    final contentCtrl =
        TextEditingController(text: chapterToEdit?.content ?? '');
    final tipCtrl = TextEditingController();
    final tips = List<String>.from(chapterToEdit?.tips ?? []);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            chapterToEdit != null ? 'تعديل الفصل' : 'إضافة فصل جديد',
            style: AppTheme.cairo(
                fontWeight: FontWeight.w800, color: _espresso, fontSize: 16),
          ),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    style: AppTheme.cairo(fontSize: 14, color: _espresso),
                    decoration: _inputDecoration(
                      label: 'عنوان الفصل',
                      icon: Icons.title_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: contentCtrl,
                    maxLines: 5,
                    style: AppTheme.cairo(fontSize: 13, color: _espresso),
                    decoration: _inputDecoration(
                      label: 'محتوى الفصل والشرح',
                      icon: Icons.article_outlined,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'نصائح سريعة لهذا الفصل',
                    style: AppTheme.cairo(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: _espresso),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: tipCtrl,
                          style: AppTheme.cairo(fontSize: 12),
                          decoration: _inputDecoration(
                            label: 'أدخل نصيحة واضغط إضافة',
                            icon: Icons.lightbulb_outline,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor:
                              AppTheme.primaryOrange.withValues(alpha: 0.15),
                        ),
                        icon: const Icon(Icons.add_rounded,
                            color: AppTheme.primaryOrange),
                        onPressed: () {
                          if (tipCtrl.text.trim().isNotEmpty) {
                            setDialogState(() {
                              tips.add(tipCtrl.text.trim());
                              tipCtrl.clear();
                            });
                          }
                        },
                      ),
                    ],
                  ),
                  if (tips.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: tips
                          .asMap()
                          .entries
                          .map(
                            (e) => Chip(
                              label: Text(e.value,
                                  style: AppTheme.cairo(fontSize: 11)),
                              backgroundColor: AppTheme.primaryOrangeSoft,
                              deleteIcon: const Icon(Icons.close, size: 14),
                              onDeleted: () {
                                setDialogState(() => tips.removeAt(e.key));
                              },
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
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
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                if (titleCtrl.text.trim().isNotEmpty) {
                  final newChap = CookbookChapter(
                    id: chapterToEdit?.id ??
                        'chap_${DateTime.now().millisecondsSinceEpoch}',
                    title: titleCtrl.text.trim(),
                    content: contentCtrl.text.trim(),
                    tips: tips,
                  );
                  setState(() {
                    if (editIndex != null) {
                      _chapters[editIndex] = newChap;
                    } else {
                      _chapters.add(newChap);
                    }
                  });
                  Navigator.pop(ctx);
                }
              },
              child: Text('حفظ الفصل',
                  style: AppTheme.cairo(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitCookbook() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final user = context.read<AuthProvider>().currentUser;
    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final pageCount = int.tryParse(_pageCountController.text.trim()) ?? 30;

    final newBook = CookbookModel(
      id: widget.existingCookbook?.id ??
          'book_${DateTime.now().millisecondsSinceEpoch}',
      title: _titleController.text.trim(),
      authorName: user?.name ?? 'شيف معتمد',
      authorId: user?.id ?? '',
      coverImage: _coverImageUrl ??
          'https://images.unsplash.com/photo-1544947950-fa07a98d237f?w=600',
      description: _descController.text.trim(),
      category: _categoryController.text.trim(),
      pageCount: pageCount,
      isForSale: _isForSale,
      price: _isForSale ? price : 0.0,
      currency: _currency,
      hideContentIfForSale: _hideContentIfForSale,
      preventDownload: _preventDownload,
      uploadType: _uploadType,
      pdfUrl: _uploadType == 'url' ? _urlController.text.trim() : null,
      localFileName: _uploadType == 'local' ? _localFileName : null,
      rating: widget.existingCookbook?.rating ?? 4.8,
      ratingCount: widget.existingCookbook?.ratingCount ?? 1,
      readCount: widget.existingCookbook?.readCount ?? 120,
      createdAt: widget.existingCookbook?.createdAt ?? DateTime.now(),
      chapters: _chapters,
      reviews: widget.existingCookbook?.reviews ?? const [],
    );

    await Future.delayed(const Duration(milliseconds: 600));

    if (mounted) {
      setState(() => _isLoading = false);
      Navigator.pop(context, newBook);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final isEditing = widget.existingCookbook != null;

    // فحص صلاحية التعديل (الناشر فقط)
    if (isEditing && widget.existingCookbook!.authorId.isNotEmpty &&
        widget.existingCookbook!.authorId != user?.id) {
      return Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        appBar: AppBar(
          title: Text('تعديل الكتاب', style: AppTheme.cairo(color: Colors.white)),
          backgroundColor: _espresso,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_rounded, size: 64, color: AppTheme.error),
                const SizedBox(height: 16),
                Text(
                  'صلاحية غير متاحة',
                  style: AppTheme.cairo(fontSize: 18, fontWeight: FontWeight.bold, color: _espresso),
                ),
                const SizedBox(height: 8),
                Text(
                  'عذراً، صلاحية تعديل هذا الكتاب متاحة للناشر الأصلي للكتاب فقط.',
                  textAlign: TextAlign.center,
                  style: AppTheme.cairo(color: AppTheme.textSecondary(context)),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryOrange),
                  child: Text('الرجوع للخلف', style: AppTheme.cairo(color: Colors.white)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground(context),
      appBar: AppBar(
        title: Text(
          isEditing ? 'تعديل الكتاب' : 'نشر كتاب طبخ جديد',
          style: AppTheme.cairo(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: _espresso,
        elevation: 0,
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.padding(context, mobile: 16, tablet: 28),
            vertical: 18,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cover Image Picker
                _buildCoverPicker(),
                const SizedBox(height: 20),

                // Book Basic Info Card
                _buildCard(
                  title: 'البيانات الأساسية للكتاب',
                  icon: Icons.menu_book_rounded,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      style: AppTheme.cairo(fontSize: 14, color: _espresso),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'عنوان الكتاب مطلوب' : null,
                      decoration: _inputDecoration(
                        label: 'عنوان الكتاب الكامل',
                        icon: Icons.title_rounded,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descController,
                      maxLines: 3,
                      style: AppTheme.cairo(fontSize: 13, color: _espresso),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'وصف الكتاب مطلوب' : null,
                      decoration: _inputDecoration(
                        label: 'نبذة ومقدمة عن الكتاب',
                        icon: Icons.description_outlined,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _categoryController,
                            style: AppTheme.cairo(fontSize: 14, color: _espresso),
                            decoration: _inputDecoration(
                              label: 'التصنيف',
                              icon: Icons.category_outlined,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _pageCountController,
                            keyboardType: TextInputType.number,
                            style: AppTheme.cairo(fontSize: 14, color: _espresso),
                            decoration: _inputDecoration(
                              label: 'عدد الصفحات التقديري',
                              icon: Icons.auto_stories_outlined,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Pricing and Currency Card
                _buildCard(
                  title: 'خيارات النشر، التسعير، والعملات',
                  icon: Icons.monetization_on_outlined,
                  children: [
                    SwitchListTile(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      tileColor: const Color(0xFFFAFAFA),
                      title: Text(
                        'كتاب معروض للبيع',
                        style: AppTheme.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _espresso,
                        ),
                      ),
                      subtitle: Text(
                        _isForSale
                            ? 'الكتاب مخصص للبيع والشراء بالعملة المحددة'
                            : 'الكتاب متاح مجاناً لجميع قراء ومستخدمي المنصة',
                        style: AppTheme.cairo(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                      value: _isForSale,
                      activeThumbColor: AppTheme.primaryOrange,
                      onChanged: (val) => setState(() => _isForSale = val),
                    ),
                    if (_isForSale) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _priceController,
                              keyboardType: TextInputType.number,
                              style: AppTheme.cairo(fontSize: 14, color: _espresso),
                              validator: (v) {
                                if (_isForSale) {
                                  final p = double.tryParse(v ?? '');
                                  if (p == null || p <= 0) {
                                    return 'الرجاء إدخال سعر صالح';
                                  }
                                }
                                return null;
                              },
                              decoration: _inputDecoration(
                                label: 'سعر الكتاب',
                                icon: Icons.price_change_outlined,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 3,
                            child: DropdownButtonFormField<String>(
                              initialValue: _currency,
                              decoration: _inputDecoration(
                                label: 'العملة',
                                icon: Icons.currency_exchange_rounded,
                              ),
                              items: CurrencyService.currencies.map((c) {
                                return DropdownMenuItem(
                                  value: c.code,
                                  child: Text(
                                    '${c.flag} ${c.symbol} (${c.nameAr})',
                                    style: AppTheme.cairo(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _currency = val);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SwitchListTile(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        tileColor: const Color(0xFFFAFAFA),
                        title: Text(
                          'إخفاء محتوى الكتاب إذا كان للبيع',
                          style: AppTheme.cairo(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: _espresso,
                          ),
                        ),
                        subtitle: Text(
                          'إقفال الفصول وإتاحة معاينة الغلاف والملخص فقط حتى الشراء',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                        value: _hideContentIfForSale,
                        activeThumbColor: AppTheme.primaryOrange,
                        onChanged: (val) =>
                            setState(() => _hideContentIfForSale = val),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SwitchListTile(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      tileColor: const Color(0xFFFAFAFA),
                      title: Text(
                        'منع تنزيل الكتاب كـ PDF',
                        style: AppTheme.cairo(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _espresso,
                        ),
                      ),
                      subtitle: Text(
                        'تعطيل زر التنزيل والطباعة للحفاظ على حقوق الملكية الفكرية',
                        style: AppTheme.cairo(
                          fontSize: 11,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                      value: _preventDownload,
                      activeThumbColor: AppTheme.primaryOrange,
                      onChanged: (val) =>
                          setState(() => _preventDownload = val),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Book Upload Method Card (URL vs Local File)
                _buildCard(
                  title: 'طريقة رفع وتوفير الكتاب',
                  icon: Icons.cloud_upload_outlined,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _uploadType = 'url'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                              decoration: BoxDecoration(
                                color: _uploadType == 'url'
                                    ? AppTheme.primaryOrange.withValues(alpha: 0.12)
                                    : const Color(0xFFF7F5F2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _uploadType == 'url'
                                      ? AppTheme.primaryOrange
                                      : _cardBorder,
                                  width: _uploadType == 'url' ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.link_rounded,
                                      size: 16,
                                      color: _uploadType == 'url'
                                          ? AppTheme.primaryOrange
                                          : _espresso),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'رابط خارجي',
                                      style: AppTheme.cairo(
                                        fontSize: 12,
                                        fontWeight: _uploadType == 'url'
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: _uploadType == 'url'
                                            ? AppTheme.primaryOrange
                                            : _espresso,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _uploadType = 'local'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                              decoration: BoxDecoration(
                                color: _uploadType == 'local'
                                    ? AppTheme.primaryOrange.withValues(alpha: 0.12)
                                    : const Color(0xFFF7F5F2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _uploadType == 'local'
                                      ? AppTheme.primaryOrange
                                      : _cardBorder,
                                  width: _uploadType == 'local' ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.file_upload_outlined,
                                      size: 16,
                                      color: _uploadType == 'local'
                                          ? AppTheme.primaryOrange
                                          : _espresso),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'ملف محلي (PDF)',
                                      style: AppTheme.cairo(
                                        fontSize: 12,
                                        fontWeight: _uploadType == 'local'
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: _uploadType == 'local'
                                            ? AppTheme.primaryOrange
                                            : _espresso,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_uploadType == 'url') ...[
                      TextFormField(
                        controller: _urlController,
                        style: AppTheme.cairo(fontSize: 13, color: _espresso),
                        decoration: _inputDecoration(
                          label: 'رابط ملف الكتاب الإلكتروني (Google Drive, PDF URL)',
                          icon: Icons.link_rounded,
                        ),
                      ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _cardBorder),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryOrange.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.picture_as_pdf_rounded,
                                  color: AppTheme.primaryOrange, size: 24),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _localFileName ?? 'لم يتم تحديد ملف محلي',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.cairo(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: _espresso,
                                    ),
                                  ),
                                  Text(
                                    _localFileSize != null
                                        ? '${(_localFileSize! / (1024 * 1024)).toStringAsFixed(2)} ميجابايت'
                                        : 'يدعم ملفات PDF و EPUB',
                                    style: AppTheme.cairo(
                                      fontSize: 11,
                                      color: AppTheme.textSecondary(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: _pickLocalDocument,
                              icon: const Icon(Icons.folder_open_rounded, size: 16),
                              label: Text('اختيار ملف', style: AppTheme.cairo(fontSize: 12)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryOrange,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 18),

                // Chapters Card
                _buildCard(
                  title: 'فصول ومحتويات الكتاب',
                  icon: Icons.list_alt_rounded,
                  trailing: TextButton.icon(
                    onPressed: () => _addChapterDialog(),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text('إضافة فصل',
                        style: AppTheme.cairo(
                            fontSize: 12, fontWeight: FontWeight.w700)),
                    style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primaryOrange),
                  ),
                  children: [
                    if (_chapters.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            'لم تتم إضافة أي فصول بعد، اضغط لإضافة فصل',
                            style: AppTheme.cairo(
                                color: AppTheme.textSecondary(context)),
                          ),
                        ),
                      )
                    else
                      ..._chapters.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final chap = entry.value;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFAFA),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _cardBorder),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              radius: 14,
                              backgroundColor: AppTheme.primaryOrange,
                              child: Text(
                                '${idx + 1}',
                                style: AppTheme.cairo(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800),
                              ),
                            ),
                            title: Text(
                              chap.title,
                              style: AppTheme.cairo(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: _espresso,
                              ),
                            ),
                            subtitle: Text(
                              chap.content,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.cairo(
                                fontSize: 11,
                                color: AppTheme.textSecondary(context),
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 18, color: AppTheme.primaryOrange),
                                  onPressed: () => _addChapterDialog(
                                    chapterToEdit: chap,
                                    editIndex: idx,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      size: 18, color: AppTheme.error),
                                  onPressed: () {
                                    setState(() => _chapters.removeAt(idx));
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
                const SizedBox(height: 28),

                // Submit Button
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryOrange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 4,
                  ),
                  onPressed: _isLoading ? null : _submitCookbook,
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          isEditing ? 'حفظ التعديلات' : 'نشر الكتاب في المكتبة',
                          style: AppTheme.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCoverPicker() {
    return Center(
      child: GestureDetector(
        onTap: _pickCoverImage,
        child: Container(
          width: 170,
          height: 230,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.primaryOrange.withValues(alpha: 0.4),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: _coverBytes != null
              ? Image.memory(_coverBytes!, fit: BoxFit.cover)
              : _coverImageUrl != null
                  ? Image.network(_coverImageUrl!, fit: BoxFit.cover)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryOrangeSoft,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_photo_alternate_rounded,
                            color: AppTheme.primaryOrange,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'إضافة غلاف الكتاب',
                          style: AppTheme.cairo(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _espresso,
                          ),
                        ),
                        Text(
                          'انقر للاختيار من المعرض',
                          style: AppTheme.cairo(
                            fontSize: 10,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    Widget? trailing,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppTheme.primaryOrange, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.cairo(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: _espresso,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: AppTheme.cairo(fontSize: 12.5, color: AppTheme.textSecondary(context)),
      prefixIcon: Icon(icon, color: AppTheme.primaryOrange, size: 20),
      filled: true,
      fillColor: const Color(0xFFFAFAFA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppTheme.primaryOrange, width: 1.5),
      ),
    );
  }
}
