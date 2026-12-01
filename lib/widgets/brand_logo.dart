import 'package:flutter/material.dart';
import '../config/app_brand.dart';

/// شعار منصة «دار المأكولات» بتصميم متكامل يحافظ على نقاء الشعار الذهبي وخلفيته الداكنة
class BrandLogo extends StatelessWidget {
  final double size;
  final bool showGoldBorder;
  final double borderWidth;
  final bool showGlow;
  final Color? glowColor;
  final BoxShape shape;
  final double borderRadius;

  const BrandLogo({
    super.key,
    this.size = 42,
    this.showGoldBorder = true,
    this.borderWidth = 1.6,
    this.showGlow = false,
    this.glowColor,
    this.shape = BoxShape.circle,
    this.borderRadius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveGlow = glowColor ?? AppBrand.goldPrimary;
    final img = Image.asset(
      AppBrand.logoAssetWebp,
      fit: BoxFit.contain,
      width: size,
      height: size,
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppBrand.obsidianBlack,
        shape: shape,
        borderRadius:
            shape == BoxShape.rectangle ? BorderRadius.circular(borderRadius) : null,
        border: showGoldBorder
            ? Border.all(
                color: AppBrand.goldPrimary.withValues(alpha: 0.85),
                width: borderWidth,
              )
            : null,
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: effectiveGlow.withValues(alpha: 0.35),
                  blurRadius: size * 0.28,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: shape == BoxShape.circle
          ? ClipOval(child: img)
          : ClipRRect(
              borderRadius: BorderRadius.circular(
                (borderRadius - borderWidth).clamp(0.0, borderRadius),
              ),
              child: img,
            ),
    );
  }
}
