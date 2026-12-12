import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/features/driver_selection/models/driver_profile.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_panel.dart';

/// Kartu driver di layar "Pilih driver".
class DriverListCard extends StatelessWidget {
  const DriverListCard({
    super.key,
    required this.driver,
    required this.isFavorite,
    required this.onDetail,
    required this.onToggleFavorite,
  });

  final DriverProfile driver;
  final bool isFavorite;
  final VoidCallback onDetail;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    return DriverPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const DriverAvatar(),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(driver.name, style: AppTextStyles.cardTitle),
                    const SizedBox(height: AppSpacing.xxs),
                    DriverRatingLine(driver: driver),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onToggleFavorite,
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: isFavorite
                        ? AppColors.redSoft
                        : AppColors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: AppSizes.iconMd,
                    color: AppColors.red,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  driver.vehicleLine,
                  style: AppTextStyles.driverVehicle,
                ),
              ),
              GestureDetector(
                onTap: onDetail,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: Text(
                    'Lihat Detail ›',
                    style: AppTextStyles.serviceType,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.smd),
          DriverStatusChip(driver: driver),
        ],
      ),
    );
  }
}

/// Kartu di bagian "Tersimpan" pada layar Driver Favorit.
class FavoriteDriverCard extends StatelessWidget {
  const FavoriteDriverCard({
    super.key,
    required this.driver,
    required this.onRemove,
    required this.onChoose,
  });

  final DriverProfile driver;
  final VoidCallback onRemove;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    return DriverPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const DriverAvatar(),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(driver.name, style: AppTextStyles.cardTitle),
                    const SizedBox(height: AppSpacing.xxs),
                    DriverRatingLine(driver: driver),
                  ],
                ),
              ),
              DriverStatusChip(driver: driver),
            ],
          ),
          const SizedBox(height: AppSpacing.smd),
          Text(driver.vehicleLine, style: AppTextStyles.driverVehicle),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _PillButton(
                label: 'Hapus Favorit',
                icon: Icons.favorite_rounded,
                color: AppColors.red,
                onTap: onRemove,
              ),
              _PillButton(
                label: 'Pilih Driver',
                icon: Icons.arrow_forward_rounded,
                color: AppColors.purpleMid,
                onTap: onChoose,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu ringkas di bagian "Tambah Driver Favorit".
class SuggestionDriverCard extends StatelessWidget {
  const SuggestionDriverCard({
    super.key,
    required this.driver,
    required this.onAdd,
  });

  final DriverProfile driver;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return DriverPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          const DriverAvatar(size: 38),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(driver.name, style: AppTextStyles.summaryValue),
                Text(
                  '${driver.rating} • ${driver.vehicle}',
                  style: AppTextStyles.driverMeta,
                ),
              ],
            ),
          ),
          _PillButton(
            label: 'Tambah',
            icon: Icons.add_rounded,
            color: AppColors.coral,
            filled: true,
            onTap: onAdd,
          ),
        ],
      ),
    );
  }
}

/// Tombol kecil berbentuk pil.
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.onTap,
    required this.color,
    this.icon,
    this.filled = false,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? AppColors.white : color;
    return Material(
      color: filled ? color : AppColors.transparent,
      shape: StadiumBorder(side: BorderSide(color: color)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.chipPadding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppSizes.iconXs, color: fg),
                const SizedBox(width: AppSpacing.xs),
              ],
              Text(
                label,
                style: AppTextStyles.buttonSoft.copyWith(
                  fontSize: 12,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
