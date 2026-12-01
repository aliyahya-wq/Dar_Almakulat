import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/theme.dart';

/// ============================================================================
/// شريط التنقل السفلي العصري (Modern Floating Bottom Navigation) — v2
/// ============================================================================
/// تصميم جديد بالكامل:
/// - شريط عائم بحواف دائرية وظل ناعم وحدود فاتحة
/// - زر إضافة مركزي متدرج بارز مع حلقة بيضاء
/// - عناصر تنقل بحبة (Pill) متحركة حول الأيقونة النشطة + تسمية ملوّنة
/// - احترام المساحة الآمنة السفلية (Android gesture bar / iPhone notch)
/// - بدون أي تداخل مع محتوى الصفحة أو ازدحام في الشاشات الصغيرة
/// ============================================================================
class EnhancedBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<EnhancedNavItem> items;

  /// فهرس زر الإضافة المركزي داخل القائمة (اختياري)
  final int? centerIndex;

  /// أيقونة زر الإضافة المركزي
  final IconData centerIcon;

  const EnhancedBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.centerIndex,
    this.centerIcon = Icons.add_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final isSmallPhone = screenW < 360;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        8,
        0,
        8,
        bottomInset > 0 ? 6 : 8,
      ),
      child: Container(
        height: isSmallPhone ? 62 : 66,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E22) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDark ? const Color(0xFF2C2C34) : const Color(0xFFF1E7DF),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.35)
                  : const Color(0xFF7A3E12).withValues(alpha: 0.12),
              blurRadius: 24,
              spreadRadius: -4,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: items.asMap().entries.map((entry) {
            final index = entry.key;
            if (centerIndex != null && index == centerIndex) {
              return _buildCenterButton(isSmallPhone, isDark);
            }
            return _buildNavItem(
              index: index,
              item: entry.value,
              isSmallPhone: isSmallPhone,
              isDark: isDark,
            );
          }).toList(),
        ),
      ),
    );
  }

  // ─── زر الإضافة المركزي ───
  Widget _buildCenterButton(bool isSmallPhone, bool isDark) {
    final size = isSmallPhone ? 48.0 : 54.0;
    return SizedBox(
      width: isSmallPhone ? 64 : 72,
      child: Center(
        child: Transform.translate(
          offset: const Offset(0, -1),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              if (centerIndex != null) {
                onTap(centerIndex!);
              }
            },
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.primaryOrangeLight,
                    AppTheme.primaryOrange,
                    AppTheme.primaryOrangeDark,
                  ],
                ),
                border: Border.all(
                  color: isDark ? const Color(0xFF1E1E22) : Colors.white,
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryOrange.withValues(alpha: 0.42),
                    blurRadius: 16,
                    spreadRadius: 1,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                centerIcon,
                color: Colors.white,
                size: isSmallPhone ? 26 : 30,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── عنصر تنقل عادي ───
  Widget _buildNavItem({
    required int index,
    required EnhancedNavItem item,
    required bool isSmallPhone,
    required bool isDark,
  }) {
    final isActive = index == currentIndex;
    final activeColor = item.activeColor;
    final inactiveColor = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF9A8F87);
    final iconSize = isSmallPhone ? 19.0 : 21.0;
    final labelSize = isSmallPhone ? 8.5 : 9.5;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap(index);
        },
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: isSmallPhone ? 4 : 6,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: isActive
                    ? activeColor.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    isActive ? item.activeIcon : item.inactiveIcon,
                    size: iconSize,
                    color: isActive ? activeColor : inactiveColor,
                  ),
                  if (item.badgeCount != null && item.badgeCount! > 0)
                    Positioned(
                      top: -5,
                      left: -7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Text(
                          item.badgeCount! > 99 ? '99+' : '${item.badgeCount}',
                          style: const TextStyle(
                            fontSize: 9,
                            height: 1.1,
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'Cairo',
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              style: AppTheme.cairo(
                fontSize: labelSize,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                color: isActive ? activeColor : inactiveColor,
              ),
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EnhancedNavItem {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;
  final Color activeColor;
  final int? badgeCount;

  const EnhancedNavItem({
    required this.activeIcon,
    required this.inactiveIcon,
    required this.label,
    this.activeColor = AppTheme.primaryOrange,
    this.badgeCount,
  });
}
