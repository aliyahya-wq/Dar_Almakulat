import 'package:flutter/material.dart';
import '../config/theme.dart';

class PlaceholderImage extends StatelessWidget {
  final double? width;
  final double? height;
  final double? borderRadius;
  final IconData icon;
  final Color? backgroundColor;
  final Color? iconColor;
  final String? text;

  const PlaceholderImage({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.icon = Icons.restaurant_rounded,
    this.backgroundColor,
    this.iconColor,
    this.text,
  });

  const PlaceholderImage.chef({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 30,
    this.text,
  })  : icon = Icons.person_rounded,
        backgroundColor = null,
        iconColor = null;

  const PlaceholderImage.recipe({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 16,
    this.text,
  })  : icon = Icons.restaurant_menu_rounded,
        backgroundColor = null,
        iconColor = null;

  const PlaceholderImage.category({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.text,
  })  : icon = Icons.category_rounded,
        backgroundColor = null,
        iconColor = null;

  @override
  Widget build(BuildContext context) {
    final fgColor = iconColor ?? _getGradientColors().last;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: borderRadius != null ? BorderRadius.circular(borderRadius!) : null,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _getGradientColors(),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: _getIconSize(),
            color: fgColor.withValues(alpha: 0.7),
          ),
          if (text != null) ...[
            const SizedBox(height: 4),
            Text(
              text!,
              style: AppTheme.cairo(
                fontSize: 10,
                color: fgColor.withValues(alpha: 0.8),
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  List<Color> _getGradientColors() {
    if (backgroundColor != null) {
      return [backgroundColor!, backgroundColor!.withValues(alpha: 0.7)];
    }
    return [
      AppTheme.primaryOrange.withValues(alpha: 0.2),
      AppTheme.oliveGreen.withValues(alpha: 0.2),
    ];
  }

  double _getIconSize() {
    if (height != null && height! < 60) return 24;
    if (height != null && height! < 100) return 32;
    return 48;
  }
}
