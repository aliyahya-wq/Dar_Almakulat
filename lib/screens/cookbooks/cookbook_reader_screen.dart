import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/cookbook.dart';
import '../../providers/auth_provider.dart';
import '../../services/cookbook_pdf_service.dart';
import '../../services/currency_service.dart';
import '../../widgets/app_image.dart';

class CookbookReaderScreen extends StatefulWidget {
  final CookbookModel cookbook;
  final ValueChanged<CookbookModel>? onCookbookUpdated;

  const CookbookReaderScreen({
    super.key,
    required this.cookbook,
    this.onCookbookUpdated,
  });

  @override
  State<CookbookReaderScreen> createState() => _CookbookReaderScreenState();
}

class _CookbookReaderScreenState extends State<CookbookReaderScreen> {
  int _currentChapterIndex = 0;
  double _fontSize = 15.0;
  bool _isDarkMode = false;
  bool _isDownloadingPdf = false;
  late CookbookModel _currentBook;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _currentBook = widget.cookbook;
  }

  List<CookbookChapter> get _chapters => _currentBook.chapters.isNotEmpty
      ? _currentBook.chapters
      : [
          CookbookChapter(
            id: 'intro',
            title: 'المقدمة والترحيب',
            content:
                'مرحباً بك في كتاب «${_currentBook.title}».\n\nيسرنا أن نقدم لك هذا الدليل العملي المليء بأسرار فنون الطهي وأشهى الوصفات المنزلية والعالمية. لقد قمنا بتجميع هذه الوصفات بعناية لتمكنك من تحضير وجبات استثنائية لجميع أفراد عائلتك وضيوفك.',
            tips: [
              'احرص دائماً على تجهيز المكونات مسبقاً (Mise en place) لتوفير الوقت.',
              'استخدم المكونات الطازجة دائماً للحصول على أزكى نكهة.',
            ],
          ),
        ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _goToChapter(int index) {
    if (index >= 0 && index < _chapters.length) {
      setState(() => _currentChapterIndex = index);
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _downloadPdf() async {
    setState(() => _isDownloadingPdf = true);
    try {
      await CookbookPdfService.downloadCookbookPdf(_currentBook);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم تنزيل كتاب «${_currentBook.title}» كـ PDF بنجاح!',
                style: AppTheme.cairo(color: Colors.white, fontWeight: FontWeight.w700)),
            backgroundColor: AppTheme.primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ أثناء تنزيل الكتاب: $e',
                style: AppTheme.cairo(color: Colors.white)),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloadingPdf = false);
    }
  }

  void _showRatingDialog() {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('يرجى تسجيل الدخول أولاً لتتمكن من تقييم الكتاب',
              style: AppTheme.cairo(color: Colors.white)),
          backgroundColor: AppTheme.primaryOrange,
        ),
      );
      return;
    }

    double selectedRating = 5.0;
    final commentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'تقييم كتاب «${_currentBook.title}»',
            style: AppTheme.cairo(
                fontWeight: FontWeight.w800, fontSize: 16, color: const Color(0xFF1C1310)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'اختر تقييمك من 1 إلى 5 نجوم:',
                style: AppTheme.cairo(
                    fontSize: 13, color: AppTheme.textSecondaryLight),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starVal = index + 1.0;
                  return IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: Icon(
                      starVal <= selectedRating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: Colors.amber,
                      size: 34,
                    ),
                    onPressed: () {
                      setDialogState(() => selectedRating = starVal);
                    },
                  );
                }),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                style: AppTheme.cairo(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'اكتب رأيك أو ملاحظاتك حول هذا الكتاب (اختياري)...',
                  hintStyle: AppTheme.cairo(
                      fontSize: 12, color: AppTheme.textSecondaryLight),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء',
                  style: AppTheme.cairo(color: AppTheme.textSecondaryLight)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                final newReview = CookbookReview(
                  userId: user.id,
                  userName: user.name,
                  rating: selectedRating,
                  comment: commentCtrl.text.trim().isNotEmpty
                      ? commentCtrl.text.trim()
                      : null,
                  createdAt: DateTime.now(),
                );

                final updatedReviews = List<CookbookReview>.from(_currentBook.reviews)
                  ..add(newReview);

                // حساب متوسط التقييم الجديد
                final total =
                    updatedReviews.fold<double>(0.0, (sum, r) => sum + r.rating);
                final newAvg = total / updatedReviews.length;

                final updatedBook = _currentBook.copyWith(
                  reviews: updatedReviews,
                  rating: double.parse(newAvg.toStringAsFixed(1)),
                  ratingCount: updatedReviews.length,
                );

                setState(() {
                  _currentBook = updatedBook;
                });

                if (widget.onCookbookUpdated != null) {
                  widget.onCookbookUpdated!(updatedBook);
                }

                Navigator.pop(ctx);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('شكراً لتقييمك! تم حفظ تقييمك بنجاح',
                        style: AppTheme.cairo(
                            color: Colors.white, fontWeight: FontWeight.w700)),
                    backgroundColor: AppTheme.primaryGreen,
                  ),
                );
              },
              child: Text('إرسال التقييم',
                  style: AppTheme.cairo(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  void _showTableOfContents() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _isDarkMode ? const Color(0xFF1F1D1B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'فهرس الفصول والمحتويات',
                    style: AppTheme.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _isDarkMode ? Colors.white : const Color(0xFF1C1310),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded,
                        color: _isDarkMode ? Colors.white70 : Colors.black54),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _chapters.length,
                  itemBuilder: (context, i) {
                    final chapter = _chapters[i];
                    final isCurrent = i == _currentChapterIndex;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      tileColor: isCurrent
                          ? AppTheme.primaryOrange.withValues(alpha: 0.12)
                          : null,
                      leading: CircleAvatar(
                        radius: 14,
                        backgroundColor: isCurrent
                            ? AppTheme.primaryOrange
                            : (_isDarkMode ? Colors.white24 : Colors.grey.shade200),
                        child: Text(
                          '${i + 1}',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isCurrent
                                ? Colors.white
                                : (_isDarkMode ? Colors.white : Colors.black87),
                          ),
                        ),
                      ),
                      title: Text(
                        chapter.title,
                        style: AppTheme.cairo(
                          fontSize: 13.5,
                          fontWeight:
                              isCurrent ? FontWeight.w800 : FontWeight.w600,
                          color: isCurrent
                              ? AppTheme.primaryOrange
                              : (_isDarkMode ? Colors.white : const Color(0xFF1C1310)),
                        ),
                      ),
                      trailing: isCurrent
                          ? const Icon(Icons.bookmark_rounded,
                              color: AppTheme.primaryOrange, size: 18)
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        _goToChapter(i);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final isAuthorOrAdmin = user != null &&
        (user.id == _currentBook.authorId || user.isAdmin);

    // فحص قفل المحتوى إذا كان الكتاب للبيع ومحدد إخفاء المحتوى
    final isLocked = _currentBook.isForSale &&
        _currentBook.hideContentIfForSale &&
        !isAuthorOrAdmin;

    final bgColor =
        _isDarkMode ? const Color(0xFF181514) : const Color(0xFFFAF7F2);
    final cardColor = _isDarkMode ? const Color(0xFF231F1D) : Colors.white;
    final textColor = _isDarkMode ? const Color(0xFFEDE8E3) : const Color(0xFF1C1310);
    final currentChapter = _chapters[_currentChapterIndex];

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor:
            _isDarkMode ? const Color(0xFF1F1B19) : const Color(0xFF1C1310),
        elevation: 0,
        title: Text(
          _currentBook.title,
          style: AppTheme.cairo(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        actions: [
          // زر تقييم الكتاب
          IconButton(
            tooltip: 'تقييم الكتاب',
            icon: const Icon(Icons.star_rounded, color: Colors.amber),
            onPressed: _showRatingDialog,
          ),

          // زر تنزيل PDF (إذا لم يكن ممنوعاً)
          if (_currentBook.canDownload)
            _isDownloadingPdf
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  )
                : IconButton(
                    tooltip: 'تنزيل كـ PDF',
                    icon: const Icon(Icons.download_rounded, color: Colors.white),
                    onPressed: _downloadPdf,
                  ),

          if (!isLocked) ...[
            IconButton(
              tooltip: 'فهرس الكتاب',
              icon: const Icon(Icons.menu_book_rounded, color: Colors.white),
              onPressed: _showTableOfContents,
            ),
            IconButton(
              tooltip: 'حجم الخط',
              icon: const Icon(Icons.format_size_rounded, color: Colors.white),
              onPressed: () {
                setState(() {
                  if (_fontSize >= 20.0) {
                    _fontSize = 13.0;
                  } else {
                    _fontSize += 2.0;
                  }
                });
              },
            ),
          ],
          IconButton(
            tooltip: _isDarkMode ? 'الوضع الفاتح' : 'الوضع الليلي',
            icon: Icon(
              _isDarkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_outlined,
              color: Colors.white,
            ),
            onPressed: () => setState(() => _isDarkMode = !_isDarkMode),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: isLocked
            ? _buildLockedScreen()
            : Column(
                children: [
                  // Reading progress indicator
                  LinearProgressIndicator(
                    value: (_currentChapterIndex + 1) / _chapters.length,
                    backgroundColor:
                        _isDarkMode ? Colors.white10 : Colors.black12,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.primaryOrange),
                    minHeight: 3.5,
                  ),

                  // Reading Content
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Chapter badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.primaryOrange.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'الفصل ${_currentChapterIndex + 1} من ${_chapters.length}',
                              style: AppTheme.cairo(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryOrange,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Chapter Title
                          Text(
                            currentChapter.title,
                            style: AppTheme.cairo(
                              fontSize: _fontSize + 6,
                              fontWeight: FontWeight.w800,
                              color: textColor,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Image if available
                          if (currentChapter.imageUrl != null ||
                              _currentBook.coverImage != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: SizedBox(
                                height: 200,
                                width: double.infinity,
                                child: AppImage(
                                  imagePath: currentChapter.imageUrl ??
                                      _currentBook.coverImage,
                                  width: double.infinity,
                                  height: 200,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],

                          // Text Content
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                      alpha: _isDarkMode ? 0.2 : 0.04),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Text(
                              currentChapter.content,
                              style: AppTheme.cairo(
                                fontSize: _fontSize,
                                color: textColor.withValues(alpha: 0.9),
                                height: 1.8,
                              ),
                            ),
                          ),

                          // Tips Box if any
                          if (currentChapter.tips.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _isDarkMode
                                    ? const Color(0xFF2C2419)
                                    : const Color(0xFFFFF9EE),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFFFB020)
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.lightbulb_rounded,
                                          color: Color(0xFFFFB020), size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        'نصائح وإرشادات الشيف',
                                        style: AppTheme.cairo(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: _isDarkMode
                                              ? const Color(0xFFFFD480)
                                              : const Color(0xFFB45309),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  ...currentChapter.tips.map(
                                    (tip) => Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text('• ',
                                              style: TextStyle(
                                                  color: AppTheme.primaryOrange,
                                                  fontWeight: FontWeight.bold)),
                                          Expanded(
                                            child: Text(
                                              tip,
                                              style: AppTheme.cairo(
                                                fontSize: _fontSize - 1.5,
                                                color: textColor.withValues(
                                                    alpha: 0.85),
                                                height: 1.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 30),

                          // تقييمات ومراجعات القراء
                          _buildRatingSummaryCard(cardColor, textColor),

                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Chapter Navigation Bar
                  _buildBottomNavigationBar(),
                ],
              ),
      ),
    );
  }

  Widget _buildLockedScreen() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primaryOrangeSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_person_rounded,
                  size: 64, color: AppTheme.primaryOrange),
            ),
            const SizedBox(height: 20),
            Text(
              'محتوى هذا الكتاب حصري ومعروض للبيع',
              textAlign: TextAlign.center,
              style: AppTheme.cairo(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1C1310),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'قام الناشر بقفل محتوى الفصول. يمكنك شراء الكتاب بقيمة:',
              textAlign: TextAlign.center,
              style: AppTheme.cairo(fontSize: 13, color: AppTheme.textSecondaryLight),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.primaryOrange.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.primaryOrange.withValues(alpha: 0.3)),
              ),
              child: Text(
                CurrencyService.format(_currentBook.price, _currentBook.currency),
                style: AppTheme.cairo(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.primaryOrange,
                ),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'طلب شراء كتاب «${_currentBook.title}» - جارٍ التواصل مع الشيف',
                      style: AppTheme.cairo(fontWeight: FontWeight.w700),
                    ),
                    backgroundColor: AppTheme.primaryGreen,
                  ),
                );
              },
              icon: const Icon(Icons.shopping_cart_checkout_rounded),
              label: Text('شراء الكتاب الآن', style: AppTheme.cairo(fontWeight: FontWeight.w800)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingSummaryCard(Color cardColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1E7DF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: Colors.amber, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    'تقييمات القراء (${_currentBook.rating.toStringAsFixed(1)})',
                    style: AppTheme.cairo(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '• ${_currentBook.reviews.length} مراجعة',
                    style: AppTheme.cairo(
                        fontSize: 12, color: AppTheme.textSecondaryLight),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: _showRatingDialog,
                icon: const Icon(Icons.rate_review_outlined, size: 16),
                label: Text('أضف تقييمك', style: AppTheme.cairo(fontSize: 12)),
                style: TextButton.styleFrom(foregroundColor: AppTheme.primaryOrange),
              ),
            ],
          ),
          if (_currentBook.reviews.isNotEmpty) ...[
            const Divider(height: 20),
            ..._currentBook.reviews.take(3).map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleAvatar(
                        radius: 12,
                        backgroundColor: AppTheme.primaryOrangeSoft,
                        child: Icon(Icons.person,
                            size: 14, color: AppTheme.primaryOrange),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(r.userName,
                                    style: AppTheme.cairo(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: textColor)),
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded,
                                        color: Colors.amber, size: 14),
                                    Text(r.rating.toStringAsFixed(1),
                                        style: AppTheme.cairo(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.amber.shade800)),
                                  ],
                                ),
                              ],
                            ),
                            if (r.comment != null && r.comment!.isNotEmpty)
                              Text(r.comment!,
                                  style: AppTheme.cairo(
                                      fontSize: 11.5,
                                      color: textColor.withValues(alpha: 0.8))),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    final hasPrev = _currentChapterIndex > 0;
    final hasNext = _currentChapterIndex < _chapters.length - 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF1F1B19) : Colors.white,
        border: Border(
          top: BorderSide(
            color: _isDarkMode ? Colors.white10 : const Color(0xFFF1E7DF),
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: hasPrev
                    ? () => _goToChapter(_currentChapterIndex - 1)
                    : null,
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: Text('السابق',
                    style: AppTheme.cairo(
                        fontSize: 12, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  backgroundColor:
                      _isDarkMode ? Colors.white12 : const Color(0xFFF1E7DF),
                  foregroundColor:
                      _isDarkMode ? Colors.white : const Color(0xFF1C1310),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                '${_currentChapterIndex + 1} / ${_chapters.length}',
                style: AppTheme.cairo(
                  fontWeight: FontWeight.w800,
                  color: _isDarkMode ? Colors.white70 : const Color(0xFF1C1310),
                ),
              ),
            ),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: hasNext
                    ? () => _goToChapter(_currentChapterIndex + 1)
                    : null,
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: Text('التالي',
                    style: AppTheme.cairo(
                        fontSize: 12, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  backgroundColor: AppTheme.primaryOrange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
