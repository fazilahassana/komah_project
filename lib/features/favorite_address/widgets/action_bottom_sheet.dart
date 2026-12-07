import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/soft_button.dart';

/// Bottom sheet menu aksi alamat (25e).
class ActionBottomSheet extends StatelessWidget {
  const ActionBottomSheet({
    super.key,
    required this.title,
    required this.onEdit,
    required this.onDelete,
    required this.onCancel,
  });

  final String title;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onCancel;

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
            Text(title, style: AppTextStyles.sheetTitle),
            const SizedBox(height: AppSpacing.md),
            InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(AppRadius.input),
              child: Padding(
                padding: AppSpacing.sheetItemPadding,
                child: Row(
                  children: [
                    const Icon(
                      Icons.edit_outlined,
                      size: AppSizes.iconMd,
                      color: AppColors.textTitle,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text('Ubah Alamat', style: AppTextStyles.sheetAction),
                  ],
                ),
              ),
            ),
            InkWell(
              onTap: onDelete,
              borderRadius: BorderRadius.circular(AppRadius.input),
              child: Padding(
                padding: AppSpacing.sheetItemPadding,
                child: Row(
                  children: [
                    const Icon(
                      Icons.delete_outline_rounded,
                      size: AppSizes.iconMd,
                      color: AppColors.red,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text('Hapus Alamat', style: AppTextStyles.sheetActionDanger),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SoftButton(text: 'Batal', onTap: onCancel),
          ],
        ),
      ),
    );
  }
}
