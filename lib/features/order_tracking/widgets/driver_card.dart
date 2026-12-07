import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'status_chip.dart';

/// Kartu informasi pengemudi pada layar Pelacakan Pesanan (Layar 16).
class DriverCard extends StatelessWidget {
  const DriverCard({
    super.key,
    required this.name,
    required this.rating,
    required this.affiliation,
    required this.vehicle,
    required this.plate,
  });

  final String name;
  final double rating;
  final String affiliation;
  final String vehicle;
  final String plate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.driverCardPadding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.border,
          width: AppSpacing.borderThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: AppSizes.driverAvatarSize,
                height: AppSizes.driverAvatarSize,
                decoration: const BoxDecoration(
                  color: AppColors.purpleSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_rounded,
                  size: AppSizes.iconXl,
                  color: AppColors.purpleDark,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTextStyles.cardTitle),
                    const SizedBox(height: AppSpacing.xxs),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: AppSizes.iconXs,
                          color: AppColors.starOrange,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            '$rating • $affiliation',
                            style: AppTextStyles.driverMeta,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(
            height: AppSpacing.borderThin,
            thickness: AppSpacing.borderThin,
            color: AppColors.border,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$vehicle • $plate',
                  style: AppTextStyles.driverVehicle,
                ),
              ),
              const StatusChip(variant: StatusChipVariant.inProgress),
            ],
          ),
        ],
      ),
    );
  }
}
