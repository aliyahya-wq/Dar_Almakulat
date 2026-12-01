import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/cookbook.dart';
import '../../providers/auth_provider.dart';
import '../../services/cookbook_pdf_service.dart';
import '../../services/currency_service.dart';
import '../../services/local_storage_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_image.dart';
import 'cookbook_reader_screen.dart';
import 'add_cookbook_screen.dart';

class CookbooksScreen extends StatefulWidget {
  final bool isEmbedded;
  const CookbooksScreen({super.key, this.isEmbedded = false});

  @override
  State<CookbooksScreen> createState() => _CookbooksScreenState();
}

class _CookbooksScreenState extends State<CookbooksScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedFilter = 'الكل';
  bool _isLoading = false;
  List<CookbookModel> _cookbooks = [];

  static const Color _espresso = Color(0xFF1C1310);
  static const Color _cardBorder = Color(0xFFF1E7DF);

  static const List<String> _filters = [
    'الكل',
    'مجانية',
    'معروضة للبيع',
    'أطباق رئيسية',
    'حلويات ومعجنات',
    'مقبلات وسلطات',
  ];

  @override
  void initState() {
    super.initState();
    _loadCookbooks();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _loadCookbooks() {
    setState(() => _isLoading = true);
    final raw = LocalStorageService.getString('cookbooks_library');
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        _cookbooks = list.map((item) => CookbookModel.fromJson(item)).toList();
      } catch (_) {
        _cookbooks = _defaultCookbooks();
      }
    } else {
      _cookbooks = _defaultCookbooks();
      _saveCookbooks();
    }
    if (mounted) setState(() => _isLoading = false);
  }

  void _saveCookbooks() {
    final list = _cookbooks.map((b) => b.toJson()).toList();
    LocalStorageService.saveString('cookbooks_library', jsonEncode(list));
  }

  List<CookbookModel> _defaultCookbooks() {
    return [
      CookbookModel(
        id: 'book_1',
        title: 'أسرار الطهي المنزلي الأصيل',
        authorName: 'الشيف منى العبدلي',
        authorId: 'chef_mona',
        category: 'أطباق رئيسية',
        currency: 'YER',
        coverImage:
            'https://images.unsplash.com/photo-1544947950-fa07a98d237f?w=600',
        description:
            'دليل شامل لتعلم أسرار الطبخ الشرقي واليمني الأصيل من توازن البهارات وطهي اللحوم حتى الخبز البلدي المحموس.',
        pageCount: 52,
        isForSale: false,
        price: 0,
        rating: 4.9,
        ratingCount: 18,
        readCount: 240,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
        chapters: [
          const CookbookChapter(
            id: 'c1_1',
            title: 'فن تتبيل اللحوم والدواجن',
            content:
                'السر الحقيقي لأي طبق هو التتبيلة المتوازنة. الملح، الحامض الطبيعي (ليمون أو خل تفاح)، وتناغم الكزبرة والكمون مع فصوص الثوم المهروسة وزيت الزيتون.',
            tips: [
              'اترك الدجاج في التتبيلة لمدة ساعتين على الأقل داخل الثلاجة.',
              'لا تفرط في استخدام الملح أثناء التتبيل الأولي.',
            ],
          ),
          const CookbookChapter(
            id: 'c1_2',
            title: 'أسرار الأرز النثري حبة وحبة',
            content:
                'غسل الأرز جيداً ونقعه بالماء الفاتر لمدة 20 دقيقة مع استخدام مرق اللحم أو الدجاج المغلي يضمن نضوج حبات الأرز مفلفلة ولذيذة دون أن تتعجن.',
            tips: [
              'نسبة الماء للأرز البسمتي المنقوع هي 1.5 كوب ماء لكل كوب أرز.',
              'اترك الأرز مغطى ومطفأ عليه النار لمدة 10 دقائق بعد النضج ليرتاح.',
            ],
          ),
        ],
      ),
      CookbookModel(
        id: 'book_2',
        title: 'موسوعة الحلويات الشرقية والغربية',
        authorName: 'الشيف حلا التميمي',
        authorId: 'chef_hala',
        category: 'حلويات ومعجنات',
        currency: 'YER',
        coverImage:
            'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=600',
        description:
            'أكثر من 40 وصفة احترافية للحلويات الفاخرة من البقلاوة والكنافة وحتى التشيزكيك والكرواسون الفرنسي بأدق المقاييس.',
        pageCount: 68,
        isForSale: true,
        price: 3500.0,
        hideContentIfForSale: true,
        preventDownload: false,
        rating: 4.95,
        ratingCount: 24,
        readCount: 180,
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
        chapters: [
          const CookbookChapter(
            id: 'c2_1',
            title: 'أسرار الشيرة والقطر المثالي',
            content:
                'القطر المتوازن ذو القوام المخملي هو سر نجاح أي حلوى شرقية. نسبة 2 سكر إلى 1 ماء مع عصرة ليمون خفيفة بعد الغليان تمنع التسكير تماماً.',
            tips: [
              'لا تحرك السكر بعد وضعه على النار حتى يذوب تلقائياً.',
              'أضف ماء الزهر في آخر دقيقة قبل إطفاء النار لحفظ الرائحة العطرية.',
            ],
          ),
        ],
      ),
      CookbookModel(
        id: 'book_3',
        title: 'وجبات صحية سريعة في 15 دقيقة',
        authorName: 'أخصائية التغذية ريم',
        authorId: 'diet_reem',
        category: 'مقبلات وسلطات',
        currency: 'YER',
        coverImage:
            'https://images.unsplash.com/photo-1490645935967-10de6ba17061?w=600',
        description:
            'أطباق متوازنة قليلة السعرات وغنية بالبروتين والألياف تناسب نمط الحياة العصري والدايت الصحي بدون حرمان.',
        pageCount: 38,
        isForSale: false,
        price: 0,
        rating: 4.8,
        ratingCount: 12,
        readCount: 310,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
        chapters: [
          const CookbookChapter(
            id: 'c3_1',
            title: 'قواعد التغذية المتوازنة السريعة',
            content:
                'تناول الطعام الصحي لا يتطلب قضاء ساعات في المطبخ. استخدام الشواء السريع والطهي بالبخار يحافظ على الفيتامينات ويعطي نكهات مقرمشة ولذيذة.',
            tips: [
              'استبدل المايونيز بالزبادي اليوناني في التتبيلات.',
              'جهّز الخضار المغسولة مسبقاً في علب محكمة الإغلاق.',
            ],
          ),
        ],
      ),
    ];
  }

  List<CookbookModel> get _filteredCookbooks {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _cookbooks.where((book) {
      final matchesQuery = q.isEmpty ||
          book.title.toLowerCase().contains(q) ||
          book.description.toLowerCase().contains(q) ||
          book.authorName.toLowerCase().contains(q);

      bool matchesFilter = true;
      if (_selectedFilter == 'مجانية') {
        matchesFilter = !book.isForSale;
      } else if (_selectedFilter == 'معروضة للبيع') {
        matchesFilter = book.isForSale;
      } else if (_selectedFilter != 'الكل') {
        matchesFilter = book.category == _selectedFilter;
      }

      return matchesQuery && matchesFilter;
    }).toList();
  }

  void _openReader(CookbookModel book) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CookbookReaderScreen(
          cookbook: book,
          onCookbookUpdated: (updated) {
            setState(() {
              final idx = _cookbooks.indexWhere((b) => b.id == updated.id);
              if (idx != -1) _cookbooks[idx] = updated;
            });
            _saveCookbooks();
          },
        ),
      ),
    );
  }

  Future<void> _navigateToAddCookbook({CookbookModel? toEdit}) async {
    final result = await Navigator.push<CookbookModel>(
      context,
      MaterialPageRoute(
        builder: (_) => AddCookbookScreen(existingCookbook: toEdit),
      ),
    );

    if (result != null) {
      setState(() {
        if (toEdit != null) {
          final index = _cookbooks.indexWhere((b) => b.id == toEdit.id);
          if (index != -1) _cookbooks[index] = result;
        } else {
          _cookbooks.insert(0, result);
        }
      });
      _saveCookbooks();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              toEdit != null
                  ? 'تم تحديث الكتاب بنجاح!'
                  : 'تم نشر الكتاب في المكتبة بنجاح!',
              style: AppTheme.cairo(
                  color: Colors.white, fontWeight: FontWeight.w700),
            ),
            backgroundColor: AppTheme.primaryGreen,
          ),
        );
      }
    }
  }

  void _deleteCookbook(CookbookModel book) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('حذف الكتاب',
            style: AppTheme.cairo(
                fontWeight: FontWeight.w800, color: _espresso)),
        content: Text(
          'هل تريد حذف «${book.title}» نهائياً من المكتبة؟',
          style: AppTheme.cairo(color: AppTheme.textSecondary(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء',
                style: AppTheme.cairo(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary(context))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _cookbooks.removeWhere((b) => b.id == book.id);
              });
              _saveCookbooks();
            },
            child: Text('حذف',
                style: AppTheme.cairo(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final isChefOrAdmin = user != null && (user.isChef || user.isAdmin);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground(context),
      appBar: widget.isEmbedded
          ? null
          : AppBar(
              title: Text(
                'مكتبة كتب الطبخ',
                style: AppTheme.cairo(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              centerTitle: true,
              backgroundColor: _espresso,
              elevation: 0,
              actions: [
                if (isChefOrAdmin)
                  IconButton(
                    tooltip: 'نشر كتاب جديد',
                    icon: const Icon(Icons.add_circle_outline_rounded,
                        color: Colors.white),
                    onPressed: () => _navigateToAddCookbook(),
                  ),
                const SizedBox(width: 8),
              ],
            ),
      body: RefreshIndicator(
        color: AppTheme.primaryOrange,
        backgroundColor: AppTheme.cardColor(context),
        onRefresh: () async => _loadCookbooks(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: _buildHeaderBanner(isChefOrAdmin),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: Responsive.padding(context, mobile: 16),
                  vertical: 12,
                ),
                child: Column(
                  children: [
                    _buildSearchBar(),
                    const SizedBox(height: 12),
                    _buildFilterPills(),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(
                      color: AppTheme.primaryOrange),
                ),
              )
            else if (_filteredCookbooks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(),
              )
            else
              _buildCookbooksList(user),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderBanner(bool isChefOrAdmin) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [_espresso, Color(0xFF352013), _espresso],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.auto_stories_rounded,
                    color: AppTheme.primaryOrange, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أكبر مكتبة للوصفات والكتب',
                      style: AppTheme.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'تصفح الكتب المجانية والمدفوعة واقرأها أو حملها PDF فوراً',
                      style: AppTheme.cairo(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              if (isChefOrAdmin)
                ElevatedButton.icon(
                  onPressed: () => _navigateToAddCookbook(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text('نشر كتاب',
                      style: AppTheme.cairo(
                          fontWeight: FontWeight.w800, fontSize: 13)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryOrange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 3,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (_) => setState(() {}),
        style: AppTheme.cairo(fontSize: 14, color: _espresso),
        decoration: InputDecoration(
          hintText: 'ابحث عن كتاب، مؤلف، أو موضوع طبخ...',
          hintStyle: AppTheme.cairo(
              fontSize: 13, color: AppTheme.textSecondary(context)),
          prefixIcon: const Icon(Icons.search_rounded,
              color: AppTheme.primaryOrange, size: 22),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() {});
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildFilterPills() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final filter = _filters[i];
          final isSelected = _selectedFilter == filter;

          return FilterChip(
            label: Text(
              filter,
              style: AppTheme.cairo(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : _espresso,
              ),
            ),
            selected: isSelected,
            onSelected: (_) => setState(() => _selectedFilter = filter),
            selectedColor: AppTheme.primaryOrange,
            backgroundColor: Colors.white,
            showCheckmark: false,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            side: BorderSide(
              color: isSelected ? AppTheme.primaryOrange : _cardBorder,
            ),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          );
        },
      ),
    );
  }

  Widget _buildCookbooksList(dynamic currentUser) {
    final pad = Responsive.padding(context, mobile: 16);
    final books = _filteredCookbooks;

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(pad, 4, pad, 40),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, i) => _buildCookbookCard(books[i], currentUser),
          childCount: books.length,
        ),
      ),
    );
  }

  Widget _buildCookbookCard(CookbookModel book, dynamic currentUser) {
    // فحص الصلاحيات بدقة:
    // التعديل: للناشر الأصلي فقط!
    // الحذف: للناشر الأصلي أو مدير النظام فقط!
    final canEdit = currentUser != null && book.canEdit(currentUser.id);
    final canDelete = currentUser != null &&
        book.canDelete(currentUser.id, currentUser.isAdmin ?? false);
    final showMenu = canEdit || canDelete;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Book 3D Cover
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 100,
                height: 140,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppImage(
                      imagePath: book.coverImage,
                      width: 100,
                      height: 140,
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: book.isForSale
                              ? const Color(0xFFD97706)
                              : const Color(0xFF16A34A),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          book.isForSale
                              ? CurrencyService.format(book.price, book.currency)
                              : 'مجاني',
                          style: AppTheme.cairo(
                            fontSize: 10,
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
            const SizedBox(width: 14),

            // Book Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _espresso,
                            height: 1.25,
                          ),
                        ),
                      ),
                      if (showMenu)
                        PopupMenuButton<String>(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          onSelected: (val) {
                            if (val == 'edit') {
                              _navigateToAddCookbook(toEdit: book);
                            } else if (val == 'delete') {
                              _deleteCookbook(book);
                            }
                          },
                          itemBuilder: (context) => [
                            if (canEdit)
                              PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    const Icon(Icons.edit_rounded,
                                        size: 18, color: AppTheme.primaryOrange),
                                    const SizedBox(width: 8),
                                    Text('تعديل الكتاب',
                                        style: AppTheme.cairo(
                                            fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            if (canDelete)
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    const Icon(Icons.delete_outline_rounded,
                                        size: 18, color: AppTheme.error),
                                    const SizedBox(width: 8),
                                    Text('حذف الكتاب',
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
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.person_outline_rounded,
                          size: 13, color: AppTheme.textSecondary(context)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          book.authorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.cairo(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryOrange,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    book.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.cairo(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary(context),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _bookMetaPill(Icons.star_rounded,
                          book.rating.toStringAsFixed(1), Colors.amber.shade800),
                      _bookMetaPill(Icons.menu_book_rounded,
                          '${book.pageCount} ص', AppTheme.textSecondary(context)),
                      _bookMetaPill(Icons.category_outlined, book.category,
                          AppTheme.primaryGreen),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _openReader(book),
                          icon: const Icon(Icons.chrome_reader_mode_rounded,
                              size: 16),
                          label: Text(
                            book.isForSale && book.hideContentIfForSale
                                ? 'معاينة وشراء'
                                : 'قراءة الكتاب',
                            style: AppTheme.cairo(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryOrange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                      if (book.canDownload) ...[
                        const SizedBox(width: 8),
                        Tooltip(
                          message: 'تنزيل PDF',
                          child: OutlinedButton(
                            onPressed: () =>
                                CookbookPdfService.downloadCookbookPdf(book),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.primaryGreen,
                              side: const BorderSide(color: AppTheme.primaryGreen),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                            ),
                            child: const Icon(Icons.download_rounded, size: 18),
                          ),
                        ),
                      ],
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

  Widget _bookMetaPill(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: AppTheme.cairo(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.primaryOrangeSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.menu_book_rounded,
                size: 50, color: AppTheme.primaryOrange),
          ),
          const SizedBox(height: 16),
          Text(
            'لا توجد كتب تطابق بحثك حالياً',
            style: AppTheme.cairo(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _espresso,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'جرّب تغيير كلمات البحث أو تغيير التصنيف المحدد',
            style: AppTheme.cairo(
              fontSize: 12.5,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }
}
