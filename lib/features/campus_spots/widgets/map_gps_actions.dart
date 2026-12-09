import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Dua tombol pintasan untuk memilih lokasi lewat GPS terkini atau pin pada Maps (FR-05).
class MapGpsActions extends StatelessWidget {
  const MapGpsActions({
    super.key,
    required this.isLocatingGps,
    required this.onUseGps,
    required this.onPickOnMap,
  });

  final bool isLocatingGps;
  final VoidCallback onUseGps;
  final VoidCallback onPickOnMap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            label: isLocatingGps ? 'Mendeteksi...' : 'Gunakan GPS',
            icon: Icons.my_location_rounded,
            backgroundColor: AppColors.purpleSoft,
            iconColor: AppColors.purpleDark,
            isLoading: isLocatingGps,
            onTap: isLocatingGps ? null : onUseGps,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _ActionTile(
            label: 'Pin di Maps',
            icon: Icons.map_outlined,
            backgroundColor: AppColors.peach,
            iconColor: AppColors.chipPeachText,
            onTap: onPickOnMap,
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    required this.onTap,
    this.isLoading = false,
  });

  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback? onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(AppRadius.input),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.input),
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.categoryChipPadding,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                SizedBox(
                  width: AppSizes.iconSm,
                  height: AppSizes.iconSm,
                  child: CircularProgressIndicator(
                    strokeWidth: AppSpacing.borderBadge,
                    color: iconColor,
                  ),
                )
              else
                Icon(icon, size: AppSizes.iconSm, color: iconColor),
              const SizedBox(width: AppSpacing.xs6),
              Flexible(
                child: Text(
                  label,
                  maxLines: AppSizes.singleLine,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.fieldLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
