import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Kartu alamat favorit dengan lingkaran pin peach dan ikon aksi titik tiga.
class AddressCard extends StatelessWidget {
  const AddressCard({
    super.key,
    required this.label,
    required this.fullAddress,
    this.onMoreTap,
    this.onTap,
  });

  final String label;
  final String fullAddress;
  final VoidCallback? onMoreTap;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.border,
          width: AppSpacing.borderThin,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: AppSpacing.cardInnerPadding,
          child: Row(
            children: [
              Container(
                width: AppSizes.pinCircleSm,
                height: AppSizes.pinCircleSm,
                decoration: const BoxDecoration(
                  color: AppColors.peach,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.purpleDark,
                  size: AppSizes.iconMd,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppTextStyles.cardTitle),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      fullAddress,
                      maxLines: AppSizes.addressMaxLines,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardSubtitle,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onMoreTap,
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.textMuted,
                  size: AppSizes.iconMd,
                ),
                visualDensity: VisualDensity.compact,
                tooltip: 'Menu alamat',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
