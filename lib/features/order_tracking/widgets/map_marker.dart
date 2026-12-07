import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';

/// Varian penanda lokasi pada peta pelacakan pesanan (Layar 16).
enum MapMarkerVariant { origin, destination }

/// Penanda asal (panah) dan tujuan (pin ungu) di atas peta ilustrasi.
class MapMarker extends StatelessWidget {
  const MapMarker({
    super.key,
    required this.variant,
  });

  final MapMarkerVariant variant;

  @override
  Widget build(BuildContext context) {
    final isOrigin = variant == MapMarkerVariant.origin;
    return Container(
      width: AppSizes.mapMarkerSize,
      height: AppSizes.mapMarkerSize,
      decoration: BoxDecoration(
        color: isOrigin ? AppColors.white : AppColors.peach,
        shape: BoxShape.circle,
        border: Border.all(
          color: isOrigin ? AppColors.peach : AppColors.white,
          width: AppSpacing.borderBadge,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.floatingShadow,
            blurRadius: AppSpacing.floatingShadowBlur,
            offset: Offset(0, AppSpacing.floatingShadowOffsetY),
          ),
        ],
      ),
      child: Icon(
        isOrigin ? Icons.arrow_forward_rounded : Icons.location_on_rounded,
        size: isOrigin ? AppSizes.mapOriginIconSize : AppSizes.iconLg,
        color: AppColors.purpleDark,
      ),
    );
  }
}
