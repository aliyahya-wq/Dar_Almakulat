import 'package:flutter/material.dart';
import '../config/theme.dart';

class CategoryChip extends StatelessWidget {
  final String name;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryChip({
    super.key,
    required this.name,
    this.icon,
    this.isSelected = false,
    required this.onTap,
  });

  IconData _getDefaultIcon(String catName) {
    if (catName.contains('الكل')) return Icons.grid_view_rounded;
    if (catName.contains('حلويات')) return Icons.cake_rounded;
    if (catName.contains('مقبلات')) return Icons.tapas;
    if (catName.contains('شوربات')) return Icons.soup_kitchen;
    if (catName.contains('مشروبات')) return Icons.local_cafe_rounded;
    if (catName.contains('سلط')) return Icons.eco_rounded;
    if (catName.contains('رئيسية') || catName.contains('الأطباق')) {
      return Icons.restaurant_rounded;
    }
    return Icons.food_bank_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final displayIcon = icon ?? _getDefaultIcon(name);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryOrange
              : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryOrange
                : const Color(0xFFE4E4E7),
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primaryOrange.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              displayIcon,
              size: 17,
              color: isSelected
                  ? Colors.white
                  : AppTheme.primaryOrange,
            ),
            const SizedBox(width: 6),
            Text(
              name,
              style: AppTheme.cairo(
                fontSize: 13,
                fontWeight:
                    isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : AppTheme.textPrimaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
