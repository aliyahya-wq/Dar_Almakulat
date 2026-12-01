import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../providers/theme_provider.dart';

/// ════════════════════════════════════════════════════════════════════════════
/// مكتبة عناصر واجهة لوحة الإدارة
/// كل العناصر تتكيف تلقائياً مع الأوضاع الثلاثة: نهاري / ليلي / تلقائي
/// ════════════════════════════════════════════════════════════════════════════

class AdminPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<Widget>? actions;
  final String? breadcrumb;

  const AdminPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.actions,
    this.breadcrumb,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (breadcrumb != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'لوحة الإدارة  ›  $breadcrumb',
              style: AppTheme.cairo(
                fontSize: 11,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ),
        Row(
          children: [
            if (icon != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppTheme.primaryOrange, size: 22),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.cairo(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  if (subtitle != null)
                    const SizedBox(height: 3),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppTheme.cairo(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                ],
              ),
            ),
            if (actions != null) ...[
              const SizedBox(width: 12),
              ...actions!,
            ],
          ],
        ),
      ],
    );
  }
}

class AdminSectionCard extends StatelessWidget {
  final String? title;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final List<Widget>? actions;
  final IconData? icon;

  const AdminSectionCard({
    super.key,
    this.title,
    required this.child,
    this.padding,
    this.actions,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding:
          padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: AppTheme.isDark(context) ? null : AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 19, color: AppTheme.primaryOrange),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title!,
                    style: AppTheme.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                ),
                ...?actions,
              ],
            ),
            const SizedBox(height: 14),
          ],
          child,
        ],
      ),
    );
  }
}

class AdminStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final String? subtitle;

  const AdminStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderColor(context)),
            boxShadow: AppTheme.isDark(context) ? null : AppTheme.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      value,
                      style: AppTheme.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                    Text(
                      title,
                      style: AppTheme.cairo(
                        fontSize: 11,
                        color: AppTheme.textSecondary(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: AppTheme.cairo(
                          fontSize: 9.5,
                          color: AppTheme.textSecondary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
}

enum AdminStatus { success, warning, danger, info, neutral }

class AdminStatusPill extends StatelessWidget {
  final String label;
  final AdminStatus status;
  final IconData? icon;

  const AdminStatusPill({
    super.key,
    required this.label,
    this.status = AdminStatus.neutral,
    this.icon,
  });

  Color get _color {
    switch (status) {
      case AdminStatus.success:
        return AppTheme.success;
      case AdminStatus.warning:
        return AppTheme.warning;
      case AdminStatus.danger:
        return AppTheme.error;
      case AdminStatus.info:
        return AppTheme.info;
      case AdminStatus.neutral:
        return AppTheme.textSecondaryLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTheme.cairo(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class AdminEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  const AdminEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 64,
              color: AppTheme.textSecondary(context).withValues(alpha: 0.4),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: AppTheme.cairo(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary(context),
              ),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                style: AppTheme.cairo(
                  fontSize: 12,
                  color: AppTheme.textSecondary(context),
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

Future<bool> adminConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'تأكيد',
  String cancelLabel = 'إلغاء',
  bool isDanger = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Icon(
              isDanger ? Icons.warning_amber_rounded : Icons.help_outline_rounded,
              color: isDanger ? AppTheme.error : AppTheme.primaryOrange,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: AppTheme.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary(ctx),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: AppTheme.cairo(
            fontSize: 13,
            color: AppTheme.textSecondary(ctx),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel, style: AppTheme.cairo()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDanger ? AppTheme.error : AppTheme.primaryOrange,
              foregroundColor: Colors.white,
            ),
            child: Text(confirmLabel, style: AppTheme.cairo()),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

/// منتقي وضع المظهر: نهاري / ليلي / تلقائي.
class AdminThemeSelector extends StatelessWidget {
  final bool compact;

  const AdminThemeSelector({super.key, this.compact = true});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final mode = themeProvider.themeMode;
    final options = <ThemeMode, IconData>{
      ThemeMode.light: Icons.light_mode_rounded,
      ThemeMode.dark: Icons.dark_mode_rounded,
      ThemeMode.system: Icons.auto_mode_rounded,
    };
    final labels = <ThemeMode, String>{
      ThemeMode.light: 'نهاري',
      ThemeMode.dark: 'ليلي',
      ThemeMode.system: 'تلقائي',
    };

    return Tooltip(
      message: themeProvider.themeModeNameArabic,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppTheme.surfaceRaised(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: options.entries.map((entry) {
            final selected = mode == entry.key;
            return InkWell(
              onTap: () => themeProvider.setThemeMode(entry.key),
              borderRadius: BorderRadius.circular(9),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 7 : 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? AppTheme.primaryOrange
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  children: [
                    Icon(
                      entry.value,
                      size: 16,
                      color: selected
                          ? Colors.white
                          : AppTheme.textSecondary(context),
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 6),
                      Text(
                        labels[entry.key]!,
                        style: AppTheme.cairo(
                          fontSize: 12,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class AdminSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  const AdminSearchField({
    super.key,
    required this.controller,
    this.hint = 'بحث...',
    this.onChanged,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: AppTheme.cairo(
        fontSize: 13,
        color: AppTheme.textPrimary(context),
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTheme.cairo(
          fontSize: 13,
          color: AppTheme.textSecondary(context),
        ),
        prefixIcon: Icon(Icons.search_rounded,
            size: 19, color: AppTheme.textSecondary(context)),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                onPressed: onClear,
                icon: Icon(Icons.close_rounded,
                    size: 18, color: AppTheme.textSecondary(context)),
              )
            : null,
        filled: true,
        fillColor: AppTheme.inputFill(context),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppTheme.borderColor(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppTheme.borderColor(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.primaryOrange, width: 1.8),
        ),
      ),
    );
  }
}

class AdminFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  const AdminFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primaryOrange
              : AppTheme.surfaceRaised(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppTheme.primaryOrange
                : AppTheme.borderColor(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected
                    ? Colors.white
                    : AppTheme.textSecondary(context),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: AppTheme.cairo(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: selected
                    ? Colors.white
                    : AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
