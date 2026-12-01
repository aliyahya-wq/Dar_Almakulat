import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../config/routes.dart';
import '../../models/recipe.dart';
import '../../providers/recipe_provider.dart';
import '../../services/local_storage_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/app_image.dart';

class MealSlot {
  final String day;
  final String mealType;
  List<RecipeModel> recipes;

  MealSlot({
    required this.day,
    required this.mealType,
    List<RecipeModel>? recipes,
  }) : recipes = recipes ?? [];
}

class MealPlannerScreen extends StatefulWidget {
  final bool isEmbedded;
  const MealPlannerScreen({super.key, this.isEmbedded = false});

  @override
  State<MealPlannerScreen> createState() => _MealPlannerScreenState();
}

class _MealPlannerScreenState extends State<MealPlannerScreen> {
  final List<String> _days = [
    'السبت',
    'الأحد',
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
  ];

  final List<String> _mealTypes = [
    'فطور',
    'غداء',
    'عشاء',
    'وجبة خفيفة / سناك',
  ];

  late List<List<MealSlot>> _weeklyPlan;
  int _selectedDayIndex = 0;

  static const Color _espresso = Color(0xFF1C1310);
  static const Color _cardBorder = Color(0xFFF1E7DF);

  @override
  void initState() {
    super.initState();
    // Default today's day index
    final weekday = DateTime.now().weekday; // 1 = Mon, 7 = Sun
    // Our array: 0 = Sat, 1 = Sun, 2 = Mon, 3 = Tue, 4 = Wed, 5 = Thu, 6 = Fri
    _selectedDayIndex = (weekday + 1) % 7;

    _weeklyPlan = List.generate(
      7,
      (dayIndex) => List.generate(
        _mealTypes.length,
        (mealIndex) => MealSlot(
          day: _days[dayIndex],
          mealType: _mealTypes[mealIndex],
        ),
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSavedPlan();
    });
  }

  void _savePlan() {
    final map = <String, List<String>>{};
    for (int d = 0; d < _weeklyPlan.length; d++) {
      for (int m = 0; m < _weeklyPlan[d].length; m++) {
        final slotRecipes = _weeklyPlan[d][m].recipes;
        if (slotRecipes.isNotEmpty) {
          map['${d}_$m'] = slotRecipes.map((r) => r.id).toList();
        }
      }
    }
    LocalStorageService.saveString('weekly_meal_plan_v2', jsonEncode(map));
  }

  void _loadSavedPlan() {
    final raw = LocalStorageService.getString('weekly_meal_plan_v2') ??
        LocalStorageService.getString('weekly_meal_plan');
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      final recipes = context.read<RecipeProvider>().recipes;
      final recipeMap = {for (final r in recipes) r.id: r};

      if (decoded is Map) {
        for (final entry in decoded.entries) {
          final parts = entry.key.toString().split('_');
          if (parts.length == 2) {
            final d = int.tryParse(parts[0]);
            final m = int.tryParse(parts[1]);
            if (d != null && m != null && d < 7 && m < _mealTypes.length) {
              if (entry.value is List) {
                final list = entry.value as List;
                _weeklyPlan[d][m].recipes.clear();
                for (final id in list) {
                  final rec = recipeMap[id];
                  if (rec != null) {
                    _weeklyPlan[d][m].recipes.add(rec);
                  }
                }
              } else if (entry.value is String) {
                // backward compatibility with v1
                final rec = recipeMap[entry.value];
                if (rec != null) {
                  _weeklyPlan[d][m].recipes = [rec];
                }
              }
            }
          }
        }
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  void _addRecipeToSlot(int dayIndex, int mealIndex) {
    final recipes = context.read<RecipeProvider>().recipes;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _RecipeSelectionSheet(
        recipes: recipes,
        alreadySelectedIds:
            _weeklyPlan[dayIndex][mealIndex].recipes.map((r) => r.id).toSet(),
        onRecipeSelected: (recipe) {
          setState(() {
            _weeklyPlan[dayIndex][mealIndex].recipes.add(recipe);
          });
          _savePlan();
        },
      ),
    );
  }

  void _removeRecipeFromSlot(int dayIndex, int mealIndex, RecipeModel recipe) {
    setState(() {
      _weeklyPlan[dayIndex][mealIndex]
          .recipes
          .removeWhere((r) => r.id == recipe.id);
    });
    _savePlan();
  }

  void _clearWeeklyPlan() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('مسح خطة الأسبوع',
            style: AppTheme.cairo(
                fontWeight: FontWeight.w800, color: _espresso)),
        content: Text(
          'هل أنت متأكد من مسح جميع الوجبات المخططة لهذا الأسبوع؟',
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
                for (final dayPlan in _weeklyPlan) {
                  for (final slot in dayPlan) {
                    slot.recipes.clear();
                  }
                }
              });
              _savePlan();
            },
            child: Text('مسح الكل',
                style: AppTheme.cairo(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  List<RecipeModel> get _allPlannedRecipes {
    final list = <RecipeModel>[];
    for (final dayPlan in _weeklyPlan) {
      for (final slot in dayPlan) {
        list.addAll(slot.recipes);
      }
    }
    return list;
  }

  void _showShoppingList() {
    final allRecipes = _allPlannedRecipes;
    final ingredients = <String>{};
    for (final r in allRecipes) {
      ingredients.addAll(r.ingredients);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Container(
          height: MediaQuery.of(ctx).size.height * 0.75,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.shopping_cart_outlined,
                        color: AppTheme.primaryGreen),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'قائمة المكونات والتسوق',
                          style: AppTheme.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _espresso,
                          ),
                        ),
                        Text(
                          '${ingredients.length} مكون لـ ${allRecipes.length} طبق مخطط',
                          style: AppTheme.cairo(
                            fontSize: 12,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(height: 24),
              if (ingredients.isEmpty)
                Expanded(
                  child: Center(
                    child: Text(
                      'لا توجد مكونات، أضف وصفات لخطتك أولاً',
                      style: AppTheme.cairo(color: AppTheme.textSecondary(context)),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: ingredients.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final item = ingredients.elementAt(i);
                      return ListTile(
                        leading: const Icon(Icons.check_circle_outline_rounded,
                            color: AppTheme.primaryGreen, size: 20),
                        title: Text(
                          item,
                          style: AppTheme.cairo(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: _espresso),
                        ),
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
    final totalDishes = _allPlannedRecipes.length;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground(context),
      appBar: widget.isEmbedded
          ? null
          : AppBar(
              title: Text(
                'مخطط الوجبات الأسبوعي',
                style: AppTheme.cairo(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              centerTitle: true,
              backgroundColor: _espresso,
              elevation: 0,
              actions: [
                IconButton(
                  tooltip: 'قائمة التسوق',
                  icon: const Icon(Icons.shopping_bag_outlined, color: Colors.white),
                  onPressed: _showShoppingList,
                ),
                IconButton(
                  tooltip: 'مسح الخطة',
                  icon: const Icon(Icons.delete_sweep_outlined, color: Colors.white),
                  onPressed: totalDishes > 0 ? _clearWeeklyPlan : null,
                ),
                const SizedBox(width: 6),
              ],
            ),
      body: RefreshIndicator(
        color: AppTheme.primaryOrange,
        backgroundColor: AppTheme.cardColor(context),
        onRefresh: () async {
          await context.read<RecipeProvider>().refresh();
          if (mounted) _loadSavedPlan();
        },
        child: Responsive.constrainWidth(
          context,
          child: Column(
            children: [
              _buildTopSummaryBar(totalDishes),
              _buildDaysPillBar(),
              Expanded(
                child: _buildDaySlotsView(_selectedDayIndex),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopSummaryBar(int totalDishes) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_espresso, Color(0xFF2C1910)],
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primaryOrange.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.restaurant_rounded,
                color: AppTheme.primaryOrange, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'خطة الأسبوع المتوازنة',
                  style: AppTheme.cairo(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                Text(
                  '$totalDishes طبق مخطط للأسبوع • يمكنك إضافة عدة أطباق لكل وجبة',
                  style: AppTheme.cairo(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (widget.isEmbedded && totalDishes > 0) ...[
            IconButton(
              tooltip: 'مسح الخطة',
              icon: const Icon(Icons.delete_sweep_outlined, color: Colors.white70, size: 20),
              onPressed: _clearWeeklyPlan,
            ),
            const SizedBox(width: 4),
          ],
          ElevatedButton.icon(
            onPressed: _showShoppingList,
            icon: const Icon(Icons.list_alt_rounded, size: 16),
            label: Text('المقادير',
                style:
                    AppTheme.cairo(fontWeight: FontWeight.w700, fontSize: 12)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDaysPillBar() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 8),
      color: Colors.white,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _days.length,
        itemBuilder: (context, i) {
          final isSelected = _selectedDayIndex == i;
          final dayDishesCount = _weeklyPlan[i]
              .fold<int>(0, (sum, slot) => sum + slot.recipes.length);

          return GestureDetector(
            onTap: () => setState(() => _selectedDayIndex = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryOrange
                    : const Color(0xFFFAFAFA),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? AppTheme.primaryOrange : _cardBorder,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppTheme.primaryOrange.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  Text(
                    _days[i],
                    style: AppTheme.cairo(
                      fontSize: 12.5,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? Colors.white : _espresso,
                    ),
                  ),
                  if (dayDishesCount > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.25)
                            : AppTheme.primaryOrange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$dayDishesCount',
                        style: AppTheme.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? Colors.white
                              : AppTheme.primaryOrange,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDaySlotsView(int dayIndex) {
    final dayPlan = _weeklyPlan[dayIndex];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      itemCount: dayPlan.length,
      itemBuilder: (context, mealIndex) {
        final slot = dayPlan[mealIndex];
        return _buildMealSlotCard(dayIndex, mealIndex, slot);
      },
    );
  }

  Widget _buildMealSlotCard(int dayIndex, int mealIndex, MealSlot slot) {
    final mealColor = _getMealColor(mealIndex);
    final mealIcon = _getMealIcon(mealIndex);
    final recipes = slot.recipes;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header of Slot
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: mealColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(mealIcon, color: mealColor, size: 18),
                ),
                const SizedBox(width: 10),
                Text(
                  slot.mealType,
                  style: AppTheme.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _espresso,
                  ),
                ),
                if (recipes.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: mealColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${recipes.length} أطباق',
                      style: AppTheme.cairo(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: mealColor,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _addRecipeToSlot(dayIndex, mealIndex),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text('إضافة طبق',
                      style: AppTheme.cairo(
                          fontWeight: FontWeight.w700, fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryOrange,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _cardBorder),

          // Content of Slot: Multiple Recipes
          if (recipes.isEmpty)
            InkWell(
              onTap: () => _addRecipeToSlot(dayIndex, mealIndex),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_circle_outline_rounded,
                        size: 20,
                        color:
                            AppTheme.textSecondary(context).withValues(alpha: 0.6)),
                    const SizedBox(width: 8),
                    Text(
                      'لم يتم إضافة وصفات بعد، اضغط للإضافة',
                      style: AppTheme.cairo(
                        fontSize: 12.5,
                        color:
                            AppTheme.textSecondary(context).withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: recipes.map((recipe) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _cardBorder),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 52,
                            height: 52,
                            child: AppImage(
                              imagePath: recipe.displayImage,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRoutes.recipeDetail,
                              arguments: {'recipeId': recipe.id},
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  recipe.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.cairo(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: _espresso,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Icon(Icons.timer_outlined,
                                        size: 13,
                                        color: AppTheme.textSecondary(context)),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${recipe.cookingTime} د',
                                      style: AppTheme.cairo(
                                        fontSize: 11,
                                        color: AppTheme.textSecondary(context),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Icon(Icons.people_outline_rounded,
                                        size: 13,
                                        color: AppTheme.textSecondary(context)),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${recipe.servings} أشخاص',
                                      style: AppTheme.cairo(
                                        fontSize: 11,
                                        color: AppTheme.textSecondary(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'إزالة الطبق',
                          icon: const Icon(Icons.remove_circle_outline_rounded,
                              size: 20, color: Colors.redAccent),
                          onPressed: () => _removeRecipeFromSlot(
                              dayIndex, mealIndex, recipe),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Color _getMealColor(int mealIndex) {
    switch (mealIndex) {
      case 0:
        return const Color(0xFFF59E0B); // Morning Sun
      case 1:
        return AppTheme.primaryOrange; // Lunch
      case 2:
        return const Color(0xFF6366F1); // Dinner
      default:
        return const Color(0xFF10B981); // Snack / Greens
    }
  }

  IconData _getMealIcon(int mealIndex) {
    switch (mealIndex) {
      case 0:
        return Icons.wb_sunny_rounded;
      case 1:
        return Icons.restaurant_rounded;
      case 2:
        return Icons.nightlight_round;
      default:
        return Icons.apple_rounded;
    }
  }
}

class _RecipeSelectionSheet extends StatefulWidget {
  final List<RecipeModel> recipes;
  final Set<String> alreadySelectedIds;
  final Function(RecipeModel) onRecipeSelected;

  const _RecipeSelectionSheet({
    required this.recipes,
    required this.alreadySelectedIds,
    required this.onRecipeSelected,
  });

  @override
  State<_RecipeSelectionSheet> createState() => _RecipeSelectionSheetState();
}

class _RecipeSelectionSheetState extends State<_RecipeSelectionSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.recipes.where((r) {
      if (_query.isEmpty) return true;
      return r.title.toLowerCase().contains(_query.toLowerCase()) ||
          r.description.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFF1E7DF))),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'اختر وصفة لإضافتها',
                      style: AppTheme.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1C1310),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFA),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFF1E7DF)),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: AppTheme.cairo(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'ابحث عن طبق أو وصفة...',
                      hintStyle: AppTheme.cairo(
                          fontSize: 12, color: AppTheme.textSecondary(context)),
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: AppTheme.primaryOrange, size: 20),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 11),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text('لا توجد نتائج مطابقة',
                        style: AppTheme.cairo(
                            color: AppTheme.textSecondary(context))),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 6),
                    itemBuilder: (context, i) {
                      final recipe = filtered[i];
                      final isAlreadyAdded =
                          widget.alreadySelectedIds.contains(recipe.id);

                      return ListTile(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        tileColor: isAlreadyAdded
                            ? const Color(0xFFF5F5F5)
                            : Colors.white,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: AppImage(
                              imagePath: recipe.displayImage,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        title: Text(
                          recipe.title,
                          style: AppTheme.cairo(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1C1310),
                          ),
                        ),
                        subtitle: Text(
                          '${recipe.cookingTime} دقيقة • ${recipe.servings} أشخاص',
                          style: AppTheme.cairo(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                        trailing: isAlreadyAdded
                            ? const Icon(Icons.check_circle_rounded,
                                color: AppTheme.primaryGreen, size: 22)
                            : const Icon(Icons.add_circle_outline_rounded,
                                color: AppTheme.primaryOrange, size: 22),
                        onTap: () {
                          widget.onRecipeSelected(recipe);
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
