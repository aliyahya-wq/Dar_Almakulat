import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/recipe.dart';
import '../../models/category.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/responsive.dart';
import '../../widgets/recipe_card.dart';

enum SortOption { newest, highestRated, mostVisited, shortestTime }

class AdvancedSearchScreen extends StatefulWidget {
  final String? initialQuery;

  const AdvancedSearchScreen({super.key, this.initialQuery});

  @override
  State<AdvancedSearchScreen> createState() => _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  List<RecipeModel> _results = [];
  bool _hasSearched = false;
  bool _filtersExpanded = false;

  RangeValues _cookingTimeRange = const RangeValues(0, 240);
  int? _selectedServings;
  String? _selectedDifficulty;
  String? _selectedCountry;
  String? _selectedDishType;
  String? _selectedCategoryId;
  SortOption _sortOption = SortOption.newest;

  final List<String> _countries = [
    'السعودية',
    'مصر',
    'الأردن',
    'المغرب',
    'لبنان',
    'العراق',
    'الكويت',
    'الإمارات',
    'فلسطين',
    'سوريا',
    'تونس',
    'الجزائر',
    'اليمن',
    'البحرين',
    'عمان',
    'قطر',
  ];

  final List<String> _difficulties = ['سهل', 'متوسط', 'صعب'];

  final List<String> _dishTypes = [
    'رئيسي',
    'مقبلات',
    'حلويات',
    'سلط',
    'شوربات',
    'مشروبات',
    'وجبات خفيفة',
  ];

  late List<CategoryModel> _categories;

  @override
  void initState() {
    super.initState();
    _categories = context.read<RecipeProvider>().categories;
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _searchController.text = widget.initialQuery!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _performSearch();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters {
    return _cookingTimeRange.start > 0 ||
        _cookingTimeRange.end < 240 ||
        _selectedServings != null ||
        _selectedDifficulty != null ||
        _selectedCountry != null ||
        _selectedDishType != null ||
        _selectedCategoryId != null;
  }

  int get _activeFilterCount {
    int count = 0;
    if (_cookingTimeRange.start > 0 || _cookingTimeRange.end < 240) count++;
    if (_selectedServings != null) count++;
    if (_selectedDifficulty != null) count++;
    if (_selectedCountry != null) count++;
    if (_selectedDishType != null) count++;
    if (_selectedCategoryId != null) count++;
    return count;
  }

  void _performSearch() {
    final query = _searchController.text.trim().toLowerCase();
    List<RecipeModel> allRecipes = context.read<RecipeProvider>().recipes;

    if (query.isNotEmpty) {
      allRecipes = allRecipes.where((r) {
        final matchTitle = r.title.toLowerCase().contains(query);
        final matchDesc = r.description.toLowerCase().contains(query);
        final matchIngredients =
            r.ingredients.any((i) => i.toLowerCase().contains(query));
        return matchTitle || matchDesc || matchIngredients;
      }).toList();
    }

    if (_cookingTimeRange.start > 0 || _cookingTimeRange.end < 240) {
      allRecipes = allRecipes.where((r) {
        return r.cookingTime >= _cookingTimeRange.start.round() &&
            r.cookingTime <= _cookingTimeRange.end.round();
      }).toList();
    }

    if (_selectedServings != null) {
      allRecipes = allRecipes.where((r) => r.servings == _selectedServings).toList();
    }

    if (_selectedDifficulty != null) {
      allRecipes = allRecipes.where((r) => r.difficulty == _selectedDifficulty).toList();
    }

    if (_selectedCountry != null) {
      allRecipes = allRecipes.where((r) => r.country == _selectedCountry).toList();
    }

    if (_selectedDishType != null) {
      allRecipes = allRecipes.where((r) => r.dishType == _selectedDishType).toList();
    }

    if (_selectedCategoryId != null) {
      allRecipes = allRecipes.where((r) => r.categoryId == _selectedCategoryId).toList();
    }

    switch (_sortOption) {
      case SortOption.newest:
        allRecipes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case SortOption.highestRated:
        allRecipes.sort((a, b) => b.averageRating.compareTo(a.averageRating));
        break;
      case SortOption.mostVisited:
        allRecipes.sort((a, b) => b.visitCount.compareTo(a.visitCount));
        break;
      case SortOption.shortestTime:
        allRecipes.sort((a, b) => a.cookingTime.compareTo(b.cookingTime));
        break;
    }

    setState(() {
      _results = allRecipes;
      _hasSearched = true;
    });
  }

  void _clearAllFilters() {
    setState(() {
      _cookingTimeRange = const RangeValues(0, 240);
      _selectedServings = null;
      _selectedDifficulty = null;
      _selectedCountry = null;
      _selectedDishType = null;
      _selectedCategoryId = null;
      _sortOption = SortOption.newest;
    });
    _performSearch();
  }

  String _sortOptionLabel(SortOption option) {
    switch (option) {
      case SortOption.newest:
        return 'الأحدث';
      case SortOption.highestRated:
        return 'الأعلى تقييماً';
      case SortOption.mostVisited:
        return 'الأكثر زيارة';
      case SortOption.shortestTime:
        return 'الأقصر وقتاً';
    }
  }

  IconData _sortOptionIcon(SortOption option) {
    switch (option) {
      case SortOption.newest:
        return Icons.access_time_rounded;
      case SortOption.highestRated:
        return Icons.star_rounded;
      case SortOption.mostVisited:
        return Icons.visibility_rounded;
      case SortOption.shortestTime:
        return Icons.timer_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppTheme.scaffoldBackground(context),
        appBar: _buildAppBar(),
        body: Column(
          children: [
            _buildSearchBar(),
            _buildSortBar(),
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.oliveGreen,
                onRefresh: () async {
                  await context.read<RecipeProvider>().refresh();
                  if (!mounted) return;
                  if (_hasSearched) {
                    _performSearch();
                  } else {
                    setState(() {});
                  }
                },
                child: _hasSearched
                    ? (_results.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(
                                height:
                                    MediaQuery.of(context).size.height * 0.55,
                                child: _buildEmptyState(),
                              ),
                            ],
                          )
                        : _buildResults())
                    : _buildInitialSuggestions(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.isDark(context) ? AppTheme.surfaceDark : const Color(0xFF4A3B2A),
      foregroundColor: Colors.white,
      centerTitle: true,
      title: Text(
        'البحث المتقدم',
        style: AppTheme.cairo(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_forward_ios, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        if (_hasActiveFilters)
          TextButton.icon(
            onPressed: _clearAllFilters,
            icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
            label: Text(
              'مسح الفلاتر',
              style: AppTheme.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            focusNode: _focusNode,
            onChanged: (_) => _performSearch(),
            style: AppTheme.cairo(
              fontSize: 15,
              color: AppTheme.textPrimary(context),
            ),
            decoration: InputDecoration(
              hintText: 'ابحث بالاسم أو المكونات...',
              hintStyle: AppTheme.cairo(
                fontSize: 15,
                color: AppTheme.textSecondary(context).withValues(alpha: 0.6),
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppTheme.primaryOrange,
                size: 24,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear_rounded,
                        size: 20,
                      ),
                      color: AppTheme.textSecondary(context),
                      onPressed: () {
                        _searchController.clear();
                        _performSearch();
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppTheme.inputFill(context),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: AppTheme.primaryOrange.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: AppTheme.primaryOrange.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppTheme.primaryOrange,
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildFilterToggle(),
        ],
      ),
    );
  }

  Widget _buildFilterToggle() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _filtersExpanded = !_filtersExpanded;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: _hasActiveFilters
              ? AppTheme.primaryOrange.withValues(alpha: 0.1)
              : AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _hasActiveFilters
                ? AppTheme.primaryOrange.withValues(alpha: 0.4)
                : AppTheme.textSecondary(context).withValues(alpha: 0.2),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.tune_rounded,
              size: 20,
              color: _hasActiveFilters
                  ? AppTheme.primaryOrange
                  : AppTheme.textSecondary(context),
            ),
            const SizedBox(width: 8),
            Text(
              'الفلاتر المتقدمة',
              style: AppTheme.cairo(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _hasActiveFilters
                    ? AppTheme.primaryOrange
                    : AppTheme.textPrimary(context),
              ),
            ),
            if (_hasActiveFilters) ...[
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$_activeFilterCount',
                  style: AppTheme.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
            const Spacer(),
            AnimatedRotation(
              turns: _filtersExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 300),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 22,
                color: _hasActiveFilters
                    ? AppTheme.primaryOrange
                    : AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFiltersSection() {
    return AnimatedCrossFade(
      firstChild: const SizedBox.shrink(),
      secondChild: _buildFiltersContent(),
      crossFadeState: _filtersExpanded
          ? CrossFadeState.showSecond
          : CrossFadeState.showFirst,
      duration: const Duration(milliseconds: 300),
    );
  }

  Widget _buildFiltersContent() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.textSecondary(context).withValues(alpha: 0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A3B2A).withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCookingTimeFilter(),
          const SizedBox(height: 20),
          _buildServingsFilter(),
          const SizedBox(height: 20),
          _buildDifficultyFilter(),
          const SizedBox(height: 20),
          _buildCountryFilter(),
          const SizedBox(height: 20),
          _buildDishTypeFilter(),
          const SizedBox(height: 20),
          _buildCategoryFilter(),
          const SizedBox(height: 16),
          _buildApplyFiltersButton(),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: AppTheme.oliveGreen,
        ),
        const SizedBox(width: 6),
        Text(
          title,
          style: AppTheme.cairo(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildCookingTimeFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('وقت الطبخ (دقيقة)', Icons.timer_outlined),
        const SizedBox(height: 8),
        RangeSlider(
          values: _cookingTimeRange,
          min: 0,
          max: 240,
          divisions: 24,
          activeColor: AppTheme.primaryOrange,
          inactiveColor: AppTheme.primaryOrange.withValues(alpha: 0.15),
          labels: RangeLabels(
            '${_cookingTimeRange.start.round()}',
            '${_cookingTimeRange.end.round()}',
          ),
          onChanged: (values) {
            setState(() {
              _cookingTimeRange = values;
            });
            _performSearch();
          },
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${_cookingTimeRange.start.round()} دقيقة',
              style: AppTheme.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryOrange,
              ),
            ),
            Text(
              '${_cookingTimeRange.end.round()} دقيقة',
              style: AppTheme.cairo(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryOrange,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildServingsFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('عدد الأشخاص', Icons.people_outline_rounded),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppTheme.inputFill(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _selectedServings != null
                  ? AppTheme.primaryOrange.withValues(alpha: 0.4)
                  : AppTheme.textSecondary(context).withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int?>(
              value: _selectedServings,
              isExpanded: true,
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: _selectedServings != null
                    ? AppTheme.primaryOrange
                    : AppTheme.textSecondary(context),
              ),
              style: AppTheme.cairo(
                fontSize: 14,
                color: AppTheme.textPrimary(context),
              ),
              hint: Text(
                'اختر عدد الأشخاص',
                style: AppTheme.cairo(
                  fontSize: 14,
                  color: AppTheme.textSecondary(context).withValues(alpha: 0.6),
                ),
              ),
              items: [
                DropdownMenuItem<int?>(
                  value: null,
                  child: Text(
                    'الكل',
                    style: AppTheme.cairo(
                      fontSize: 14,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ),
                ...List.generate(12, (index) => index + 1).map((val) {
                  return DropdownMenuItem<int?>(
                    value: val,
                    child: Text('$val ${val == 1 ? 'شخص' : 'أشخاص'}'),
                  );
                }),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedServings = value;
                });
                _performSearch();
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDifficultyFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('مستوى الصعوبة', Icons.signal_cellular_alt_rounded),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _difficulties.map((diff) {
            final isSelected = _selectedDifficulty == diff;
            final color = AppTheme.getDifficultyColor(diff);
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedDifficulty = isSelected ? null : diff;
                });
                _performSearch();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withValues(alpha: 0.15)
                      : AppTheme.inputFill(context),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? color
                        : AppTheme.textSecondary(context).withValues(alpha: 0.2),
                    width: isSelected ? 2 : 1.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppTheme.getDifficultyIcon(diff),
                      size: 16,
                      color: isSelected
                          ? color
                          : AppTheme.textSecondary(context),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      diff,
                      style: AppTheme.cairo(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected
                            ? color
                            : AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCountryFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('البلد', Icons.flag_outlined),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppTheme.inputFill(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _selectedCountry != null
                  ? AppTheme.primaryOrange.withValues(alpha: 0.4)
                  : AppTheme.textSecondary(context).withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: _selectedCountry,
              isExpanded: true,
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: _selectedCountry != null
                    ? AppTheme.primaryOrange
                    : AppTheme.textSecondary(context),
              ),
              style: AppTheme.cairo(
                fontSize: 14,
                color: AppTheme.textPrimary(context),
              ),
              hint: Text(
                'اختر البلد',
                style: AppTheme.cairo(
                  fontSize: 14,
                  color: AppTheme.textSecondary(context).withValues(alpha: 0.6),
                ),
              ),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(
                    'الكل',
                    style: AppTheme.cairo(
                      fontSize: 14,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ),
                ..._countries.map((country) {
                  return DropdownMenuItem<String?>(
                    value: country,
                    child: Text(country),
                  );
                }),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedCountry = value;
                });
                _performSearch();
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDishTypeFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(
            'نوع الطبق', Icons.restaurant_menu_rounded),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _dishTypes.map((type) {
            final isSelected = _selectedDishType == type;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedDishType = isSelected ? null : type;
                });
                _performSearch();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.oliveGreen.withValues(alpha: 0.15)
                      : AppTheme.inputFill(context),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.oliveGreen
                        : AppTheme.textSecondary(context).withValues(alpha: 0.2),
                    width: isSelected ? 2 : 1.5,
                  ),
                ),
                child: Text(
                  type,
                  style: AppTheme.cairo(
                    fontSize: 13,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected
                        ? AppTheme.oliveGreen
                        : AppTheme.textSecondary(context),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCategoryFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('التصنيف', Icons.category_outlined),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppTheme.inputFill(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _selectedCategoryId != null
                  ? AppTheme.primaryOrange.withValues(alpha: 0.4)
                  : AppTheme.textSecondary(context).withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: _selectedCategoryId,
              isExpanded: true,
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: _selectedCategoryId != null
                    ? AppTheme.primaryOrange
                    : AppTheme.textSecondary(context),
              ),
              style: AppTheme.cairo(
                fontSize: 14,
                color: AppTheme.textPrimary(context),
              ),
              hint: Text(
                'اختر التصنيف',
                style: AppTheme.cairo(
                  fontSize: 14,
                  color: AppTheme.textSecondary(context).withValues(alpha: 0.6),
                ),
              ),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(
                    'الكل',
                    style: AppTheme.cairo(
                      fontSize: 14,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ),
                ..._categories.map((cat) {
                  return DropdownMenuItem<String>(
                    value: cat.id,
                    child: Text(cat.name),
                  );
                }),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedCategoryId = value;
                });
                _performSearch();
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildApplyFiltersButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          _performSearch();
          setState(() {
            _filtersExpanded = false;
          });
        },
        icon: const Icon(Icons.check_rounded, size: 20),
        label: Text(
          'تطبيق الفلاتر',
          style: AppTheme.cairo(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryOrange,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildSortBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Icon(
            Icons.sort_rounded,
            size: 18,
            color: AppTheme.textSecondary(context),
          ),
          const SizedBox(width: 6),
          Text(
            'ترتيب حسب:',
            style: AppTheme.cairo(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Row(
                children: SortOption.values.map((option) {
                  final isSelected = _sortOption == option;
                  return Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _sortOption = option;
                        });
                        _performSearch();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primaryOrange
                              : AppTheme.inputFill(context),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.primaryOrange
                                : AppTheme.textSecondary(context)
                                    .withValues(alpha: 0.15),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _sortOptionIcon(option),
                              size: 14,
                              color: isSelected
                                  ? Colors.white
                                  : AppTheme.textSecondary(context),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _sortOptionLabel(option),
                              style: AppTheme.cairo(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : AppTheme.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.oliveGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_results.length} نتيجة',
                  style: AppTheme.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.oliveGreen,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildFiltersSection(),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: Responsive.gridCrossAxisCount(context),
              childAspectRatio: Responsive.gridChildAspectRatio(context, mobile: 0.68),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: _results.length,
            itemBuilder: (context, index) {
              return RecipeCard(recipe: _results[index]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInitialSuggestions() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        _buildFiltersSection(),
        const SizedBox(height: 20),
        Text(
          'اقتراحات البحث',
          style: AppTheme.cairo(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary(context),
          ),
        ),
        const SizedBox(height: 12),
        _buildSuggestionChips(),
        const SizedBox(height: 24),
        Text(
          'الأكثر زيارة',
          style: AppTheme.cairo(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary(context),
          ),
        ),
        const SizedBox(height: 8),
        ..._buildPopularRecipes(),
      ],
    );
  }

  Widget _buildSuggestionChips() {
    final suggestions = [
      'كبسة',
      'كنافة',
      'فلافل',
      'سلط',
      'شوربة',
      'حلويات',
      'معكرونة',
      'فتوش',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: suggestions.map((suggestion) {
        return GestureDetector(
          onTap: () {
            _searchController.text = suggestion;
            _performSearch();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.cardColor(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.primaryOrange.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.search_rounded,
                  size: 14,
                  color: AppTheme.primaryOrange.withValues(alpha: 0.6),
                ),
                const SizedBox(width: 4),
                Text(
                  suggestion,
                  style: AppTheme.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  List<Widget> _buildPopularRecipes() {
    final popular = context.read<RecipeProvider>().recipes
      ..sort((a, b) => b.visitCount.compareTo(a.visitCount));
    final top = popular.take(4).toList();

    return top.map((recipe) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4A3B2A).withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ListTile(
          onTap: () {
            Navigator.pushNamed(
              context,
              AppRoutes.recipeDetail,
              arguments: {'recipeId': recipe.id},
            );
          },
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: CircleAvatar(
            radius: 22,
            backgroundColor: AppTheme.primaryOrange.withValues(alpha: 0.1),
            child: Icon(
              Icons.trending_up_rounded,
              color: AppTheme.primaryOrange,
              size: 20,
            ),
          ),
          title: Text(
            recipe.title,
            style: AppTheme.cairo(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary(context),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Row(
            children: [
              Icon(
                Icons.timer_outlined,
                size: 12,
                color: AppTheme.textSecondary(context),
              ),
              const SizedBox(width: 3),
              Text(
                '${recipe.cookingTime} دقيقة',
                style: AppTheme.cairo(
                  fontSize: 11,
                  color: AppTheme.textSecondary(context),
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                Icons.star_rounded,
                size: 14,
                color: AppTheme.starFilled,
              ),
              const SizedBox(width: 2),
              Text(
                recipe.averageRating.toStringAsFixed(1),
                style: AppTheme.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary(context),
                ),
              ),
            ],
          ),
          trailing: Icon(
            Icons.arrow_forward_ios_rounded,
            size: 14,
            color: AppTheme.textSecondary(context).withValues(alpha: 0.5),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primaryOrange.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 64,
                color: AppTheme.primaryOrange.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'لا توجد نتائج',
              style: AppTheme.cairo(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'جرّب تغيير الفلاتر أو كلمات البحث',
              textAlign: TextAlign.center,
              style: AppTheme.cairo(
                fontSize: 14,
                color: AppTheme.textSecondary(context),
              ),
            ),
            const SizedBox(height: 24),
            if (_hasActiveFilters)
              OutlinedButton.icon(
                onPressed: _clearAllFilters,
                icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                label: Text(
                  'مسح جميع الفلاتر',
                  style: AppTheme.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryOrange,
                  side: const BorderSide(
                    color: AppTheme.primaryOrange,
                    width: 1.5,
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
