import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/soft_button.dart';

/// Dialog informasi saat alamat sedang dipakai pesanan berjalan (25g).
class AddressInUseDialog extends StatelessWidget {
  const AddressInUseDialog({
    super.key,
    required this.onDismiss,
  });

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      insetPadding: AppSpacing.dialogInsetPadding,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
      ),
      child: Padding(
        padding: AppSpacing.dialogInnerPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppSizes.dialogIconCircle,
              height: AppSizes.dialogIconCircle,
              decoration: const BoxDecoration(
                color: AppColors.purpleSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: AppSizes.iconXl,
                color: AppColors.purpleDark,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Alamat Sedang Digunakan',
              textAlign: TextAlign.center,
              style: AppTextStyles.sectionTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Alamat ini sedang dipakai pada pesanan yang berjalan, jadi belum bisa dihapus.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            SoftButton(text: 'Mengerti', onTap: onDismiss),
          ],
        ),
      ),
    );
  }
}
