import 'package:flutter/material.dart';

import '../../config/admin_navigation.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../services/supabase_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

/// إدارة التقييمات والمراجعات على مستوى المنصة.
class ManageRatingsScreen extends StatefulWidget {
  const ManageRatingsScreen({super.key});

  @override
  State<ManageRatingsScreen> createState() => _ManageRatingsScreenState();
}

class _ManageRatingsScreenState extends State<ManageRatingsScreen> {
  final TextEditingController _search = TextEditingController();
  List<Map<String, dynamic>> _ratings = [];
  String _filter = 'الكل';
  bool _isLoading = true;
  String? _error;

  static const List<String> _filters = [
    'الكل',
    'ممتازة (4+)',
    'متوسطة (3)',
    'منخفضة (أقل من 3)',
  ];

  Future<void> _loadRatings() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final rows = await SupabaseService.client
          .from('ratings')
          .select()
          .order('createdAt', ascending: false)
          .limit(300);
      final list = List<Map<String, dynamic>>.from(rows);
      if (!mounted) return;
      setState(() {
        _ratings = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadRatings();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _visible {
    final query = _search.text.trim().toLowerCase();
    return _ratings.where((r) {
      final value = (r['rating'] as num?)?.toDouble() ?? 0;
      final filterOk = _filter == 'الكل' ||
          (_filter == 'ممتازة (4+)' && value >= 4) ||
          (_filter == 'متوسطة (3)' && value >= 3 && value < 4) ||
          (_filter == 'منخفضة (أقل من 3)' && value < 3);
      final searchOk = query.isEmpty ||
          '${r['recipeId'] ?? ''}'.toLowerCase().contains(query) ||
          '${r['userId'] ?? ''}'.toLowerCase().contains(query) ||
          '${r['id'] ?? ''}'.toLowerCase().contains(query);
      return filterOk && searchOk;
    }).toList();
  }

  double get _average {
    if (_ratings.isEmpty) return 0;
    final total = _ratings.fold<double>(
      0,
      (sum, r) => sum + ((r['rating'] as num?)?.toDouble() ?? 0),
    );
    return total / _ratings.length;
  }

  Future<void> _deleteRating(Map<String, dynamic> rating) async {
    final confirmed = await adminConfirmDialog(
      context,
      title: 'حذف التقييم',
      message: 'سيتم حذف هذا التقييم نهائياً. هل تريد المتابعة؟',
      confirmLabel: 'حذف',
    );
    if (!confirmed) return;
    try {
      await SupabaseService.client
          .from('ratings')
          .delete()
          .eq('id', '${rating['id']}');
      if (!mounted) return;
      setState(() {
        _ratings.removeWhere((r) => r['id'] == rating['id']);
      });
      AppRoutes.showSuccess(context, 'تم حذف التقييم بنجاح');
    } catch (e) {
      if (!mounted) return;
      AppRoutes.showError(context, 'تعذر حذف التقييم: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return AdminShell(
      title: 'إدارة التقييمات',
      subtitle: 'مراقبة تقييمات الوصفات وتحليل الجودة',
      titleIcon: Icons.star_rate_rounded,
      currentRoute: AppRoutes.manageRatings,
      breadcrumb: 'التقييمات',
      onRefresh: _loadRatings,
      actions: [
        AdminStatusPill(
          label: '${_ratings.length} تقييم',
          icon: Icons.star_rounded,
          status: AdminStatus.info,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GridView.count(
            crossAxisCount: Responsive.gridCrossAxisCount(
              context,
              mobile: 2,
              tablet: 4,
              desktop: 4,
            ),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.6,
            children: [
              AdminStatCard(
                title: 'إجمالي التقييمات',
                value: '${_ratings.length}',
                icon: Icons.star_rate_rounded,
                color: AdminNavigation.amber,
              ),
              AdminStatCard(
                title: 'متوسط التقييم',
                value: _average.toStringAsFixed(1),
                icon: Icons.trending_up_rounded,
                color: AdminNavigation.green,
              ),
              AdminStatCard(
                title: 'تقييمات ممتازة',
                value: '${_ratings.where((r) => ((r['rating'] as num?)?.toDouble() ?? 0) >= 4).length}',
                icon: Icons.sentiment_satisfied_alt_rounded,
                color: AdminNavigation.teal,
              ),
              AdminStatCard(
                title: 'تقييمات منخفضة',
                value: '${_ratings.where((r) => ((r['rating'] as num?)?.toDouble() ?? 0) < 3).length}',
                icon: Icons.sentiment_dissatisfied_rounded,
                color: AdminNavigation.rose,
              ),
            ],
          ),
          const SizedBox(height: 18),
          AdminSectionCard(
            child: Column(
              children: [
                AdminSearchField(
                  controller: _search,
                  hint: 'ابحث بمعرّف الوصفة أو المستخدم...',
                  onChanged: (_) => setState(() {}),
                  onClear: () {
                    _search.clear();
                    setState(() {});
                  },
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _filters.map((f) {
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: AdminFilterChip(
                          label: f,
                          selected: _filter == f,
                          onTap: () => setState(() => _filter = f),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_error != null)
            AdminSectionCard(
              child: AdminEmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'تعذر تحميل التقييمات',
                message: _error,
                action: ElevatedButton.icon(
                  onPressed: _loadRatings,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text('إعادة المحاولة',
                      style: AppTheme.cairo(fontWeight: FontWeight.bold)),
                ),
              ),
            )
          else if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: AppTheme.primaryOrange),
              ),
            )
          else if (visible.isEmpty)
            const AdminSectionCard(
              child: AdminEmptyState(
                icon: Icons.star_border_rounded,
                title: 'لا توجد تقييمات مطابقة',
              ),
            )
          else
            AdminSectionCard(
              title: 'قائمة التقييمات',
              icon: Icons.list_alt_rounded,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: visible.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) =>
                    _RatingTile(rating: visible[index], onDelete: _deleteRating),
              ),
            ),
        ],
      ),
    );
  }
}

class _RatingTile extends StatelessWidget {
  final Map<String, dynamic> rating;
  final Future<void> Function(Map<String, dynamic>) onDelete;

  const _RatingTile({required this.rating, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final value = (rating['rating'] as num?)?.toDouble() ?? 0;
    final color = value >= 4
        ? AppTheme.success
        : value >= 3
            ? AppTheme.warning
            : AppTheme.error;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceRaised(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.14),
            child: Icon(Icons.star_rounded, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'وصفة: ${rating['recipeId'] ?? '—'}',
                  style: AppTheme.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'مستخدم: ${rating['userId'] ?? '—'}',
                  style: AppTheme.cairo(
                    fontSize: 10.5,
                    color: AppTheme.textSecondary(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          AdminStatusPill(
            label: value.toStringAsFixed(1),
            icon: Icons.star_rounded,
            status: value >= 4
                ? AdminStatus.success
                : value >= 3
                    ? AdminStatus.warning
                    : AdminStatus.danger,
          ),
          IconButton(
            tooltip: 'حذف',
            icon: Icon(Icons.delete_outline_rounded,
                color: AppTheme.error, size: 19),
            onPressed: () => onDelete(rating),
          ),
        ],
      ),
    );
  }
}
