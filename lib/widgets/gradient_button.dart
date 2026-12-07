import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Tombol gradient reusable — digunakan pada Modul 1, Landing, Login, dan Alamat Favorit.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.text,
    this.textStyle,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.height = AppSpacing.buttonHeight,
    this.radius = AppSpacing.buttonRadius,
    this.enabled = true,
    this.softShadow = false,
  });

  final String text;
  final TextStyle? textStyle;
  final VoidCallback onPressed;
  final bool isLoading;
  final IconData? icon;
  final double height;
  final double radius;
  final bool enabled;
  final bool softShadow;

  @override
  Widget build(BuildContext context) {
    final style = textStyle ?? AppTextStyles.kmButton;
    final canTap = enabled && !isLoading;

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Container(
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            if (softShadow)
              BoxShadow(
                color: AppColors.buttonShadow.withValues(alpha: 0.35),
                offset: const Offset(0, 6),
                blurRadius: 14,
              )
            else
              const BoxShadow(
                color: AppColors.buttonShadow,
                offset: Offset(0, 6),
                blurRadius: 4,
              ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: canTap ? onPressed : null,
            borderRadius: BorderRadius.circular(radius),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppColors.white,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(text, style: style),
                        if (icon != null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Icon(
                            icon,
                            color: style.color ?? AppColors.white,
                            size: 22,
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
