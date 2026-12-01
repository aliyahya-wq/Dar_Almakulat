import 'package:flutter/material.dart';

import '../../config/admin_navigation.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../utils/responsive.dart';
import '../../widgets/admin/admin_shell.dart';
import '../../widgets/admin/admin_widgets.dart';

/// دليل تحكم شامل بكل صفحات الموقع: صفحات المستخدم + أقسام الإدارة.
class AdminSitePagesScreen extends StatefulWidget {
  const AdminSitePagesScreen({super.key});

  @override
  State<AdminSitePagesScreen> createState() => _AdminSitePagesScreenState();
}

class _AdminSitePagesScreenState extends State<AdminSitePagesScreen> {
  final TextEditingController _search = TextEditingController();
  String _group = 'الكل';

  static const List<String> _groups = [
    'الكل',
    'نظرة عامة',
    'إدارة المحتوى',
    'المجتمع والجودة',
    'إعدادات المنصة',
    'صفحات المستخدم',
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<AdminNavItem> _filter(List<AdminNavItem> source) {
    final query = _search.text.trim().toLowerCase();
    return source.where((item) {
      final groupOk = _group == 'الكل' || item.group == _group;
      final searchOk = query.isEmpty ||
          item.title.toLowerCase().contains(query) ||
          item.subtitle.toLowerCase().contains(query) ||
          (item.route ?? '').toLowerCase().contains(query);
      return groupOk && searchOk;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final management = _filter(AdminNavigation.items);
    final publicPages = _filter(AdminNavigation.publicPages);

    return AdminShell(
      title: 'دليل صفحات الموقع',
      subtitle: 'تحكم شامل ومفصل في كل صفحات المنصة وإعداداتها',
      titleIcon: Icons.language_rounded,
      currentRoute: AppRoutes.adminSitePages,
      breadcrumb: 'دليل الصفحات',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminSectionCard(
            child: Column(
              children: [
                AdminSearchField(
                  controller: _search,
                  hint: 'ابحث باسم الصفحة أو المسار...',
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
                    children: _groups.map((g) {
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: AdminFilterChip(
                          label: g,
                          selected: _group == g,
                          onTap: () => setState(() => _group = g),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _buildSection(
            context,
            title: 'أقسام الإدارة والتحكم',
            icon: Icons.admin_panel_settings_rounded,
            items: management,
          ),
          const SizedBox(height: 22),
          _buildSection(
            context,
            title: 'صفحات المستخدم (معاينة مباشرة)',
            icon: Icons.people_alt_outlined,
            items: publicPages,
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<AdminNavItem> items,
  }) {
    return AdminSectionCard(
      title: title,
      icon: icon,
      actions: [
        Text(
          '${items.length} صفحة',
          style: AppTheme.cairo(
            fontSize: 11,
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
      child: items.isEmpty
          ? const AdminEmptyState(
              icon: Icons.search_off_rounded,
              title: 'لا توجد صفحات مطابقة',
            )
          : GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: Responsive.gridCrossAxisCount(
                  context,
                  mobile: 1,
                  tablet: 2,
                  desktop: 3,
                ),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.6,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) =>
                  _PageTile(item: items[index]),
            ),
    );
  }
}

class _PageTile extends StatelessWidget {
  final AdminNavItem item;

  const _PageTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => AdminNavigation.open(context, item),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.surfaceRaised(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderColor(context)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(item.icon, color: item.color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.title,
                      style: AppTheme.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      item.isPublicPage
                          ? (item.route ?? '')
                          : item.subtitle,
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
              Icon(
                item.isPublicPage
                    ? Icons.open_in_new_rounded
                    : Icons.arrow_back_ios_new_rounded,
                size: 15,
                color: AppTheme.textSecondary(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
