import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Tombol sekunder berlatar ungu muda untuk aksi Batal / Mengerti.
class SoftButton extends StatelessWidget {
  const SoftButton({
    super.key,
    required this.text,
    required this.onTap,
  });

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppSizes.smallButtonHeight,
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: AppColors.purpleSoft,
          foregroundColor: AppColors.purpleDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        onPressed: onTap,
        child: Text(text, style: AppTextStyles.buttonSoft),
      ),
    );
  }
}
