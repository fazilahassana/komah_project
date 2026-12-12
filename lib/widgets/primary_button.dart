import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Tombol utama KOMah: tinggi 52, radius 26, gradasi oranye.
/// Status: normal, nonaktif (abu-abu), dan memuat (spinner).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
    this.isLoading = false,
    this.enabled = true,
  });

  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final active = enabled && !isLoading;
    final style = AppTextStyles.buttonText.copyWith(
      color: enabled ? AppColors.white : AppColors.disabledText,
    );

    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: enabled ? AppColors.buttonGradient : null,
        color: enabled ? null : AppColors.disabled,
        borderRadius: BorderRadius.circular(26),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: AppColors.orange.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: active ? onPressed : null,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLoading) ...[
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: AppColors.white),
                  ),
                  const SizedBox(width: 10),
                ],
                Text(text, style: style),
                if (!isLoading && icon != null) ...[
                  const SizedBox(width: 8),
                  Icon(icon, size: 20, color: style.color),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}