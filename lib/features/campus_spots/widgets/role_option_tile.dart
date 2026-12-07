import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Baris pilihan peran lokasi (Jemput / Tujuan) dengan titik warna di kiri (09c).
class RoleOptionTile extends StatelessWidget {
  const RoleOptionTile({
    super.key,
    required this.dotColor,
    required this.title,
    required this.onTap,
  });

  final Color dotColor;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.roleTileBg,
      borderRadius: BorderRadius.circular(AppRadius.roleTile),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.roleTile),
        child: Padding(
          padding: AppSpacing.roleOptionPadding,
          child: Row(
            children: [
              Container(
                width: AppSizes.routeDotSize,
                height: AppSizes.routeDotSize,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(title, style: AppTextStyles.roleOptionTitle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
