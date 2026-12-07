import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/danger_button.dart';
import 'package:komah_project/core/widgets/soft_button.dart';

/// Dialog konfirmasi hapus alamat (25f).
class ConfirmDeleteDialog extends StatelessWidget {
  const ConfirmDeleteDialog({
    super.key,
    required this.addressName,
    required this.onCancel,
    required this.onConfirm,
  });

  final String addressName;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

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
                color: AppColors.redSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                size: AppSizes.iconXl,
                color: AppColors.red,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Hapus alamat ini?',
              textAlign: TextAlign.center,
              style: AppTextStyles.sectionTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              "Alamat '$addressName' akan dihapus dari alamat favoritmu. Tindakan ini tidak dapat dibatalkan.",
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(child: SoftButton(text: 'Batal', onTap: onCancel)),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: DangerButton(text: 'Hapus', onTap: onConfirm)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
