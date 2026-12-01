import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../providers/theme_provider.dart';

/// ════════════════════════════════════════════════════════════════════════════
/// ألوان مركز العمليات الأمنية
/// كل لون له نسخة مناسبة للوضع النهاري وأخرى للوضع الليلي،
/// مع الاعتماد على [AppTheme.isDark] لدعم الوضع التلقائي أيضاً.
/// ════════════════════════════════════════════════════════════════════════════
class SocColors {
  SocColors._();

  static bool isDark(BuildContext context) => AppTheme.isDark(context);

  static Color accent(BuildContext context) =>
      isDark(context) ? const Color(0xFF00D4FF) : const Color(0xFF0284C7);
  static Color accentDim(BuildContext context) =>
      isDark(context) ? const Color(0xFF006E85) : const Color(0xFFBAE6FD);
  static Color onAccent(BuildContext context) =>
      isDark(context) ? const Color(0xFF06121A) : Colors.white;

  static Color success(BuildContext context) =>
      isDark(context) ? const Color(0xFF00E676) : const Color(0xFF15803D);
  static Color critical(BuildContext context) =>
      isDark(context) ? const Color(0xFFFF1744) : const Color(0xFFDC2626);
  static Color high(BuildContext context) =>
      isDark(context) ? const Color(0xFFFF6D00) : const Color(0xFFEA580C);
  static Color medium(BuildContext context) =>
      isDark(context) ? const Color(0xFFFFB300) : const Color(0xFFB45309);
  static Color low(BuildContext context) => success(context);
  static Color purple(BuildContext context) =>
      isDark(context) ? const Color(0xFF7C4DFF) : const Color(0xFF6D28D9);

  static Color severity(BuildContext context, String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
        return critical(context);
      case 'high':
        return high(context);
      case 'medium':
        return medium(context);
      default:
        return low(context);
    }
  }

  static Color muted(BuildContext context) =>
      AppTheme.textSecondary(context).withValues(alpha: 0.82);
  static Color faint(BuildContext context) =>
      AppTheme.textSecondary(context).withValues(alpha: 0.58);
}

/// منتقي المظهر الموحّد لصفحات مركز التحقيق.
/// يقرأ من [ThemeProvider] ويحفظ الاختيار، ويدعم نهاري / ليلي / تلقائي.
class SocThemeSelector extends StatelessWidget {
  final bool compact;

  const SocThemeSelector({super.key, this.compact = true});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final accent = SocColors.accent(context);

    return Tooltip(
      message: theme.themeModeNameArabic,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppTheme.surfaceRaised(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _modeButton(
              context: context,
              mode: ThemeMode.light,
              icon: Icons.light_mode_rounded,
              label: 'نهاري',
              selected: theme.isLight,
              accent: accent,
            ),
            _modeButton(
              context: context,
              mode: ThemeMode.dark,
              icon: Icons.dark_mode_rounded,
              label: 'ليلي',
              selected: theme.isDark,
              accent: accent,
            ),
            _modeButton(
              context: context,
              mode: ThemeMode.system,
              icon: Icons.auto_mode_rounded,
              label: 'تلقائي',
              selected: theme.isSystem,
              accent: accent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeButton({
    required BuildContext context,
    required ThemeMode mode,
    required IconData icon,
    required String label,
    required bool selected,
    required Color accent,
  }) {
    return InkWell(
      onTap: () => context.read<ThemeProvider>().setThemeMode(mode),
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 12,
          vertical: compact ? 5 : 7,
        ),
        decoration: BoxDecoration(
          color: selected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: compact ? 16 : 18,
              color: selected
                  ? SocColors.onAccent(context)
                  : SocColors.muted(context),
            ),
            if (!compact) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTheme.cairo(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? SocColors.onAccent(context)
                      : SocColors.muted(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// بطاقة إعدادات المظهر المستخدمة داخل قسم إعدادات الأمان.
class SocThemeSettingsCard extends StatelessWidget {
  const SocThemeSettingsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = SocColors.accent(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.palette_outlined, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مظهر لوحة التحقيق الأمني',
                      style: AppTheme.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    Text(
                      'نهاري، ليلي، أو تلقائي حسب إعدادات الجهاز',
                      style: AppTheme.cairo(
                        fontSize: 11.5,
                        color: SocColors.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const SocThemeSelector(compact: false),
        ],
      ),
    );
  }
}

/// رأس قسم موحّد لجميع واجهات مركز التحقيق.
class SocPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String? breadcrumb;
  final List<Widget>? actions;

  const SocPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.breadcrumb,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final accent = SocColors.accent(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (breadcrumb != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'مركز التحقيق  ›  $breadcrumb',
              style: AppTheme.cairo(
                fontSize: 11,
                color: SocColors.muted(context),
              ),
            ),
          ),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.28)),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppTheme.cairo(
                      fontSize: 11.5,
                      color: SocColors.muted(context),
                    ),
                  ),
                ],
              ),
            ),
            if (actions != null) ...[const SizedBox(width: 10), ...actions!],
          ],
        ),
      ],
    );
  }
}

/// بطاقة محتوى موحّدة بحدود وظلال متوافقة مع لوحة الإدارة.
class SocSectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accent;

  const SocSectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color:
              accent?.withValues(alpha: 0.3) ?? AppTheme.borderColor(context),
        ),
        boxShadow: SocColors.isDark(context) ? null : AppTheme.cardShadow,
      ),
      child: child,
    );
  }
}

/// بطاقة مقياس رقمي موحّدة للوحة Overview ولوحة القطع الأخرى.
class SocMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const SocMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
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
            boxShadow: SocColors.isDark(context) ? null : AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: AppTheme.cairo(
                        fontSize: 11.5,
                        color: SocColors.muted(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(icon, size: 18, color: color),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: AppTheme.cairo(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum SocStatus { info, success, warning, danger, neutral }

class SocStatusPill extends StatelessWidget {
  final String label;
  final SocStatus status;
  final IconData? icon;

  const SocStatusPill({
    super.key,
    required this.label,
    this.status = SocStatus.neutral,
    this.icon,
  });

  Color _color(BuildContext context) {
    switch (status) {
      case SocStatus.info:
        return SocColors.accent(context);
      case SocStatus.success:
        return SocColors.success(context);
      case SocStatus.warning:
        return SocColors.medium(context);
      case SocStatus.danger:
        return SocColors.critical(context);
      case SocStatus.neutral:
        return SocColors.muted(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.26)),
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

/// حالة فراغ موحّدة بدل البطاقات المكررة في كل قسم.
class SocEmptyState extends StatelessWidget {
  final String message;
  final IconData icon;

  const SocEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.verified_user_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final faint = SocColors.faint(context);
    return SocSectionCard(
      padding: const EdgeInsets.all(30),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 38, color: faint),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTheme.cairo(fontSize: 13, color: faint),
            ),
          ],
        ),
      ),
    );
  }
}
