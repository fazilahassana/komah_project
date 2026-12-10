import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/features/driver_selection/models/driver_profile.dart';

/// Kartu putih berborder tipis, mengikuti gaya kartu di fitur lain.
class DriverPanel extends StatelessWidget {
  const DriverPanel({
    super.key,
    required this.child,
    this.padding = AppSpacing.driverCardPadding,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.border,
          width: AppSpacing.borderThin,
        ),
      ),
      child: child,
    );
  }
}

class DriverAvatar extends StatelessWidget {
  const DriverAvatar({super.key, this.size = AppSizes.driverAvatarSize});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.purpleSoft,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.person_rounded,
        size: AppSizes.iconXl,
        color: AppColors.purpleDark,
      ),
    );
  }
}

class DriverRatingLine extends StatelessWidget {
  const DriverRatingLine({super.key, required this.driver});

  final DriverProfile driver;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.star_rounded,
          size: AppSizes.iconXs,
          color: AppColors.starOrange,
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            driver.ratingLine,
            style: AppTextStyles.driverMeta,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Chip pill generik.
class DriverChip extends StatelessWidget {
  const DriverChip({
    super.key,
    required this.label,
    required this.background,
    required this.textStyle,
  });

  final String label;
  final Color background;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.chipPadding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(label, style: textStyle),
    );
  }
}

/// "Tersedia" (hijau) atau "Sedang Mengantar" (peach).
class DriverStatusChip extends StatelessWidget {
  const DriverStatusChip({super.key, required this.driver});

  final DriverProfile driver;

  @override
  Widget build(BuildContext context) {
    if (driver.isAvailable) {
      return DriverChip(
        label: 'Tersedia',
        background: AppColors.greenSoft,
        textStyle: AppTextStyles.chipGreen,
      );
    }
    return DriverChip(
      label: 'Sedang Mengantar',
      background: AppColors.peach,
      textStyle: AppTextStyles.chipPeach.copyWith(
        color: AppColors.chipPeachText,
      ),
    );
  }
}

/// Tile info kecil (Motor, Nomor Polisi, dst).
class DriverInfoTile extends StatelessWidget {
  const DriverInfoTile({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.purpleSoft,
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.summaryLabel),
          const SizedBox(height: AppSpacing.xxs),
          Text(value, style: AppTextStyles.summaryValue),
        ],
      ),
    );
  }
}

/// Baris "label ........ nilai".
class DriverKeyValueRow extends StatelessWidget {
  const DriverKeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: emphasized
                ? AppTextStyles.totalLabel
                : AppTextStyles.cardSubtitle,
          ),
          Text(
            value,
            style: emphasized
                ? AppTextStyles.totalValue
                : AppTextStyles.summaryValue,
          ),
        ],
      ),
    );
  }
}
