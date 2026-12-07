import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Chip kategori berbentuk pill: aktif oranye + teks putih, nonaktif peach + teks gelap.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive ? AppColors.chipActiveOrange : AppColors.peach,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Padding(
          padding: AppSpacing.categoryChipPadding,
          child: Text(
            label,
            style: isActive
                ? AppTextStyles.categoryChipActive
                : AppTextStyles.categoryChipInactive,
          ),
        ),
      ),
    );
  }
}
