import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Banner hijau sukses penghapusan dengan tombol Urungkan (25i).
class SuccessBanner extends StatelessWidget {
  const SuccessBanner({
    super.key,
    this.message = 'Alamat berhasil dihapus',
    this.actionLabel = 'Urungkan',
    required this.onUndo,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.bannerPadding,
      decoration: BoxDecoration(
        color: AppColors.greenSoft,
        borderRadius: BorderRadius.circular(AppRadius.banner),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_rounded,
            size: AppSizes.iconSm,
            color: AppColors.green,
          ),
          const SizedBox(width: AppSpacing.smd),
          Expanded(
            child: Text(message, style: AppTextStyles.bannerText),
          ),
          TextButton(
            onPressed: onUndo,
            style: TextButton.styleFrom(
              padding: AppSpacing.bannerActionPadding,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(actionLabel, style: AppTextStyles.bannerUndo),
          ),
        ],
      ),
    );
  }
}
