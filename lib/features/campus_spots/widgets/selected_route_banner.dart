import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Ringkasan singkat Lokasi Jemput & Tujuan yang sedang tersimpan di state.
class SelectedRouteBanner extends StatelessWidget {
  const SelectedRouteBanner({
    super.key,
    this.pickupLabel,
    this.destinationLabel,
  });

  final String? pickupLabel;
  final String? destinationLabel;

  @override
  Widget build(BuildContext context) {
    final hasPickup = pickupLabel != null && pickupLabel!.trim().isNotEmpty;
    final hasDest = destinationLabel != null && destinationLabel!.trim().isNotEmpty;
    if (!hasPickup && !hasDest) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: AppSpacing.infoBoxPadding,
      decoration: BoxDecoration(
        color: AppColors.roleTileBg,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(
          color: AppColors.border,
          width: AppSpacing.borderThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RouteLine(
            dotColor: AppColors.coral,
            roleTitle: 'Jemput',
            value: hasPickup ? pickupLabel! : 'Belum dipilih',
          ),
          const SizedBox(height: AppSpacing.xs),
          _RouteLine(
            dotColor: AppColors.purpleDark,
            roleTitle: 'Tujuan',
            value: hasDest ? destinationLabel! : 'Belum dipilih',
          ),
        ],
      ),
    );
  }
}

class _RouteLine extends StatelessWidget {
  const _RouteLine({
    required this.dotColor,
    required this.roleTitle,
    required this.value,
  });

  final Color dotColor;
  final String roleTitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: AppSizes.routeDotSize,
          height: AppSizes.routeDotSize,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          '$roleTitle: ',
          style: AppTextStyles.statLabel,
        ),
        Expanded(
          child: Text(
            value,
            maxLines: AppSizes.singleLine,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.fieldLabel,
          ),
        ),
      ],
    );
  }
}
