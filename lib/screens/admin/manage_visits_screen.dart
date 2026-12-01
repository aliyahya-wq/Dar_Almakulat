import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/recipe.dart';
import '../../models/user.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

class ManageVisitsScreen extends StatefulWidget {
  const ManageVisitsScreen({super.key});

  @override
  State<ManageVisitsScreen> createState() => _ManageVisitsScreenState();
}

class _ManageVisitsScreenState extends State<ManageVisitsScreen> {
  List<Map<String, dynamic>> _dailyVisits = [];
  List<RecipeModel> _allRecipes = [];
  int _totalVisits = 0;
  bool _isLoading = true;
  final Map<String, UserModel?> _userCache = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final adminProvider = context.read<AdminProvider>();
      final authProvider = context.read<AuthProvider>();
      _dailyVisits = await adminProvider.getVisitsStats();
      _totalVisits = await SupabaseService.getTotalVisits();
      _allRecipes = await adminProvider.getAllRecipes();
      for (final recipe in _allRecipes) {
        if (!_userCache.containsKey(recipe.chefId)) {
          _userCache[recipe.chefId] = await authProvider.getUserById(recipe.chefId);
        }
      }
    } catch (e) {
      debugPrint('خطأ في تحميل إحصائيات الزيارات: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      title: 'إحصائيات الزيارات',
      subtitle: 'متابعة الزيارات اليومية والوصفات الأكثر مشاهدة',
      titleIcon: Icons.insights_rounded,
      currentRoute: AppRoutes.manageVisits,
      breadcrumb: 'الزيارات',
      onRefresh: _loadData,
      actions: [
        AdminStatusPill(
          label: '$_totalVisits زيارة',
          status: AdminStatus.info,
          icon: Icons.visibility_outlined,
        ),
      ],
      child: Responsive.constrainWidth(
        context,
        child: _isLoading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child: CircularProgressIndicator(color: AppTheme.primaryGreen),
                ),
              )
            : ListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 8),
                children: [
                  _buildTotalVisitsCard(),
                  const SizedBox(height: 16),
                  _buildTrendCard(),
                  const SizedBox(height: 20),
                  _buildChartSection(),
                  const SizedBox(height: 20),
                  _buildTopRecipesSection(),
                ],
              ),
      ),
    );
  }

  Widget _buildTotalVisitsCard() {
    final avgDaily = _dailyVisits.isNotEmpty
        ? (_dailyVisits.fold<int>(0, (sum, v) => sum + (v['count'] as int)) /
                _dailyVisits.length)
            .toStringAsFixed(1)
        : '0';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryGreen, Color(0xFF4A7C20)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryGreen.withValues(alpha: 0.4),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'إجمالي الزيارات',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$_totalVisits',
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.calendar_today, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Text(
                  'متوسط $avgDaily زيارة/يوم',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendCard() {
    if (_dailyVisits.length < 2) {
      return const SizedBox.shrink();
    }

    final recent = _dailyVisits.takeLast(3).toList();
    final older = _dailyVisits.length > 3
        ? _dailyVisits.toList().sublist(
            0, _dailyVisits.length > 6 ? _dailyVisits.length - 3 : 3)
        : [];

    final recentTotal =
        recent.fold<int>(0, (sum, v) => sum + (v['count'] as int));
    final olderTotal =
        older.fold<int>(0, (sum, v) => sum + (v['count'] as int));

    final trend = olderTotal > 0
        ? ((recentTotal - olderTotal) / olderTotal * 100)
        : 100.0;
    final isPositive = trend >= 0;

    return AdminSectionCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (isPositive ? AppTheme.primaryGreen : AppTheme.error)
                  .withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPositive ? Icons.trending_up : Icons.trending_down,
              color: isPositive ? AppTheme.primaryGreen : AppTheme.error,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اتجاه الزيارات',
                  style: AppTheme.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${isPositive ? "زيادة" : "انخفاض"} ${trend.abs().toStringAsFixed(1)}% مقارنة بالفترة السابقة',
                  style: AppTheme.cairo(
                    fontSize: 13,
                    color: isPositive ? AppTheme.primaryGreen : AppTheme.error,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.bar_chart, color: AppTheme.primaryGreen, size: 22),
            const SizedBox(width: 8),
            Text(
              'الزيارات اليومية',
              style: AppTheme.cairo(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AdminSectionCard(
          padding: const EdgeInsets.all(16),
          child: _dailyVisits.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'لا توجد بيانات',
                      style: AppTheme.cairo(
                        fontSize: 14,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ),
                )
              : _buildBarChart(),
        ),
      ],
    );
  }

  Widget _buildBarChart() {
    final maxCount = _dailyVisits.fold<int>(
        0, (max, v) => (v['count'] as int) > max ? (v['count'] as int) : max);

    return SizedBox(
      height: 200,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(_dailyVisits.length, (index) {
          final visit = _dailyVisits[index];
          final count = visit['count'] as int;
          final date = visit['date'] as String;
          final height = maxCount > 0 ? (count / maxCount * 150) : 0.0;

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: height.clamp(4.0, 150.0),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryGreen.withValues(alpha: 0.8),
                          AppTheme.primaryGreen.withValues(alpha: 0.4),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  RotatedBox(
                    quarterTurns: -1,
                    child: Text(
                      date.length >= 10
                          ? '${date.substring(8, 10)}/${date.substring(5, 7)}'
                          : date,
                      style: AppTheme.cairo(
                        fontSize: 8,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTopRecipesSection() {
    final sortedRecipes = List.of(_allRecipes)
      ..sort((a, b) => b.visitCount.compareTo(a.visitCount));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.leaderboard,
                color: AppTheme.secondaryOrange, size: 22),
            const SizedBox(width: 8),
            Text(
              'أكثر الوصفات زيارة',
              style: AppTheme.cairo(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (sortedRecipes.isEmpty)
          AdminSectionCard(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                'لا توجد وصفات',
                style: AppTheme.cairo(
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ),
          )
        else
          ...sortedRecipes.asMap().entries.map((entry) {
            final recipe = entry.value;
            final chef = _userCache[recipe.chefId];
            final chefName = chef?.name ?? 'غير معروف';
            final rank = entry.key + 1;

            return AdminSectionCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: rank <= 3
                          ? AppTheme.secondaryOrange.withValues(alpha: 0.15)
                          : AppTheme.surfaceRaised(context),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$rank',
                        style: AppTheme.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: rank <= 3
                              ? AppTheme.secondaryOrange
                              : AppTheme.textSecondary(context),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recipe.title,
                          style: AppTheme.cairo(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'الشيف: $chefName',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.visibility,
                            color: AppTheme.primaryGreen, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          '${recipe.visitCount}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

extension _ListTakeLast<T> on List<T> {
  List<T> takeLast(int count) {
    if (count >= length) return toList();
    return sublist(length - count);
  }
}
