import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'role_option_tile.dart';

/// Bottom sheet "Pilih Sebagai" untuk menentukan lokasi jemput atau tujuan (09c).
class RolePickerSheet extends StatelessWidget {
  const RolePickerSheet({
    super.key,
    required this.spotName,
    required this.onPickupTap,
    required this.onDestinationTap,
  });

  final String spotName;
  final VoidCallback onPickupTap;
  final VoidCallback onDestinationTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: AppSpacing.sheetPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: AppSizes.dragHandleWidth,
                height: AppSizes.dragHandleHeight,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Pilih Sebagai', style: AppTextStyles.sheetTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(spotName, style: AppTextStyles.roleSheetSubtitle),
            const SizedBox(height: AppSpacing.lg),
            RoleOptionTile(
              dotColor: AppColors.coral,
              title: 'Jadikan Lokasi Jemput',
              onTap: onPickupTap,
            ),
            const SizedBox(height: AppSpacing.sm),
            RoleOptionTile(
              dotColor: AppColors.purpleDark,
              title: 'Jadikan Tujuan',
              onTap: onDestinationTap,
            ),
          ],
        ),
      ),
    );
  }
}
