import 'package:flutter/material.dart';
import '../config/theme.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;
  final IconData? icon;
  final double? width;
  final double? height;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;

  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
    this.icon,
    this.width,
    this.height,
    this.backgroundColor,
    this.foregroundColor,
    this.borderRadius = 12,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;

    if (isOutlined) {
      return _buildOutlinedButton(effectiveOnPressed);
    }

    return _buildElevatedButton(effectiveOnPressed);
  }

  Widget _buildElevatedButton(VoidCallback? effectiveOnPressed) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height ?? 50),
      child: SizedBox(
        width: width,
        child: ElevatedButton(
          onPressed: effectiveOnPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: backgroundColor ?? AppTheme.primaryGreen,
            foregroundColor: foregroundColor ?? Colors.white,
            disabledBackgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.5),
            disabledForegroundColor: Colors.white70,
            elevation: 2,
            shadowColor: (backgroundColor ?? AppTheme.primaryGreen).withValues(alpha: 0.3),
            padding: padding ??
                const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
          ),
          child: _buildChild(),
        ),
      ),
    );
  }

  Widget _buildOutlinedButton(VoidCallback? effectiveOnPressed) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height ?? 50),
      child: SizedBox(
        width: width,
        child: OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: foregroundColor ?? AppTheme.primaryGreen,
            side: BorderSide(
              color: backgroundColor ?? AppTheme.primaryGreen,
              width: 1.5,
            ),
            padding: padding ??
                const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
          ),
          child: _buildChild(),
        ),
      ),
    );
  }

  Widget _buildChild() {
    if (isLoading) {
      return SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(
            foregroundColor ?? Colors.white,
          ),
        ),
      );
    }

    if (icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Text(
            text,
            style: AppTheme.cairo(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    return Text(
      text,
      style: AppTheme.cairo(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
