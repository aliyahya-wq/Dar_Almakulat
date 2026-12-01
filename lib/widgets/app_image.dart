import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../config/theme.dart';
import 'placeholder_image.dart';

/// ويدجت ذكي وموحد لعرض الصور في جميع أنحاء التطبيق
/// يدعم تلقائياً الروابط الشبكية (Supabase/Internet) ومسارات الـ Assets والعناصر البديلة
class AppImage extends StatelessWidget {
  final String? imagePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;
  final Widget? errorWidget;

  const AppImage({
    super.key,
    required this.imagePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
  });

  /// باني مخصص لصور الوصفات
  const AppImage.recipe({
    super.key,
    required this.imagePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  })  : placeholder = null,
        errorWidget = null;

  bool get _isNetworkUrl {
    if (imagePath == null || imagePath!.isEmpty) return false;
    final path = imagePath!.toLowerCase().trim();
    return path.startsWith('http://') || path.startsWith('https://');
  }

  @override
  Widget build(BuildContext context) {
    final effectiveFallback = errorWidget ??
        PlaceholderImage.recipe(
          width: width,
          height: height,
        );

    if (imagePath == null || imagePath!.trim().isEmpty) {
      return _applyClip(effectiveFallback);
    }

    Widget imageWidget;
    if (_isNetworkUrl) {
      imageWidget = CachedNetworkImage(
        imageUrl: imagePath!.trim(),
        width: width,
        height: height,
        fit: fit,
        placeholder: (context, url) =>
            placeholder ??
            Container(
              width: width,
              height: height,
              color: Colors.grey[200],
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.primaryGreen,
                  ),
                ),
              ),
            ),
        errorWidget: (context, url, error) => effectiveFallback,
      );
    } else {
      imageWidget = Image.asset(
        imagePath!.trim(),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => effectiveFallback,
      );
    }

    return _applyClip(imageWidget);
  }

  Widget _applyClip(Widget child) {
    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: child,
      );
    }
    return child;
  }
}

/// ويدجت موحد للصور الشخصية والأفاتار (Avatars)
class AppAvatar extends StatelessWidget {
  final String? imageUrl;
  final String name;
  final double radius;
  final Color? backgroundColor;
  final Color? textColor;
  final VoidCallback? onTap;

  const AppAvatar({
    super.key,
    required this.imageUrl,
    this.name = '',
    this.radius = 24,
    this.backgroundColor,
    this.textColor,
    this.onTap,
  });

  bool get _isNetworkUrl {
    if (imageUrl == null || imageUrl!.isEmpty) return false;
    final path = imageUrl!.toLowerCase().trim();
    return path.startsWith('http://') || path.startsWith('https://');
  }

  @override
  Widget build(BuildContext context) {
    final effectiveBg = backgroundColor ?? AppTheme.primaryGreen.withValues(alpha: 0.15);
    final effectiveTextColor = textColor ?? AppTheme.primaryGreen;
    final initial = name.trim().isNotEmpty ? name.trim()[0] : '؟';

    Widget fallback = CircleAvatar(
      radius: radius,
      backgroundColor: effectiveBg,
      child: Text(
        initial,
        style: TextStyle(
          color: effectiveTextColor,
          fontSize: radius * 0.8,
          fontWeight: FontWeight.bold,
          fontFamily: 'Cairo',
        ),
      ),
    );

    Widget avatarWidget;

    if (imageUrl == null || imageUrl!.trim().isEmpty) {
      avatarWidget = fallback;
    } else if (_isNetworkUrl) {
      avatarWidget = CachedNetworkImage(
        imageUrl: imageUrl!.trim(),
        imageBuilder: (context, imageProvider) => CircleAvatar(
          radius: radius,
          backgroundImage: imageProvider,
        ),
        placeholder: (context, url) => CircleAvatar(
          radius: radius,
          backgroundColor: Colors.grey[200],
          child: SizedBox(
            width: radius * 0.8,
            height: radius * 0.8,
            child: const CircularProgressIndicator(
              strokeWidth: 2,
              color: AppTheme.primaryGreen,
            ),
          ),
        ),
        errorWidget: (context, url, error) => fallback,
      );
    } else {
      avatarWidget = CircleAvatar(
        radius: radius,
        backgroundImage: AssetImage(imageUrl!.trim()),
        onBackgroundImageError: (_, _) {},
        child: null,
      );
    }

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        child: avatarWidget,
      );
    }

    return avatarWidget;
  }
}
