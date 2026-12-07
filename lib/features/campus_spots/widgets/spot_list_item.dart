import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Baris titik populer kampus dengan state normal dan terpilih (09b-1 s.d. 09b-4).
class SpotListItem extends StatelessWidget {
  const SpotListItem({
    super.key,
    required this.icon,
    required this.name,
    required this.subtitle,
    required this.distanceLabel,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String name;
  final String subtitle;
  final String distanceLabel;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.spotHighlightPeach : AppColors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: AppSpacing.spotItemPadding,
          child: Row(
            children: [
              Container(
                width: AppSizes.spotIconBoxSize,
                height: AppSizes.spotIconBoxSize,
                decoration: BoxDecoration(
                  color: AppColors.peach,
                  borderRadius: BorderRadius.circular(AppRadius.spotIcon),
                ),
                child: Icon(
                  icon,
                  color: AppColors.purpleDark,
                  size: AppSizes.iconMd,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTextStyles.cardTitle),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      subtitle,
                      style: AppTextStyles.cardSubtitle,
                      maxLines: AppSizes.singleLine,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(distanceLabel, style: AppTextStyles.spotDistance),
              if (isSelected) ...[
                const SizedBox(width: AppSpacing.xs),
                const Icon(
                  Icons.check_rounded,
                  color: AppColors.purpleDark,
                  size: AppSizes.iconSm,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
