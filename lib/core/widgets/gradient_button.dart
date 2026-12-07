import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Tombol utama bergradasi koral-amber dengan bentuk pill dan state disabled.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.text,
    this.onTap,
    this.trailingIcon = Icons.arrow_forward_rounded,
    this.enabled = true,
  });

  final String text;
  final VoidCallback? onTap;
  final IconData? trailingIcon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isInteractive = enabled && onTap != null;
    return Container(
      width: double.infinity,
      height: AppSizes.buttonHeight,
      decoration: BoxDecoration(
        gradient: isInteractive ? AppColors.primaryButtonGradient : null,
        color: isInteractive ? null : AppColors.disabledBg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: isInteractive
            ? const [
                BoxShadow(
                  color: AppColors.buttonShadow,
                  offset: Offset(0, AppSpacing.shadowOffsetY),
                  blurRadius: AppSpacing.shadowBlur,
                ),
              ]
            : null,
      ),
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: isInteractive ? onTap : null,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  style: isInteractive
                      ? AppTextStyles.buttonPrimary
                      : AppTextStyles.buttonDisabled,
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    trailingIcon,
                    color: isInteractive
                        ? AppColors.white
                        : AppColors.disabledText,
                    size: AppSizes.iconMd,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
