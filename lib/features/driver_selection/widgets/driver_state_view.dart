import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/danger_button.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/soft_button.dart';

/// Tampilan tengah layar: ikon + judul + deskripsi + (opsional) tombol.
/// Dipakai untuk state kosong, gagal, dan tidak ada driver.
class DriverStateMessage extends StatelessWidget {
  const DriverStateMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.iconColor = AppColors.purpleDark,
    this.iconBackground = AppColors.purpleSoft,
    this.buttonLabel,
    this.onPressed,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String message;
  final String? buttonLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: iconBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: AppSizes.iconXl + 6),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.cardTitle,
            ),
            const SizedBox(height: AppSpacing.xs6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            if (buttonLabel != null) ...[
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: 200,
                child: GradientButton(
                  text: buttonLabel!,
                  trailingIcon: null,
                  onTap: onPressed,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kerangka loading (tanpa package tambahan).
class DriverSkeletonList extends StatelessWidget {
  const DriverSkeletonList({super.key, this.count = 2});

  final int count;

  Widget _bar(double width, double height) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppColors.purpleSoft,
      borderRadius: BorderRadius.circular(AppRadius.input / 2),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        count,
        (_) => Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: AppSpacing.smd),
          padding: AppSpacing.driverCardPadding,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: AppColors.border,
              width: AppSpacing.borderThin,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: AppSizes.driverAvatarSize,
                height: AppSizes.driverAvatarSize,
                decoration: const BoxDecoration(
                  color: AppColors.purpleSoft,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _bar(120, 12),
                  const SizedBox(height: AppSpacing.sm),
                  _bar(80, 10),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog konfirmasi dari bawah (contoh: "Hapus Budi dari favorit?").
Future<bool?> showDriverConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Batal',
}) {
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.white,
    barrierColor: AppColors.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheetTop),
      ),
    ),
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: AppSpacing.sheetPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.sheetTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            DangerButton(
              text: confirmLabel,
              onTap: () => Navigator.pop(sheetCtx, true),
            ),
            const SizedBox(height: AppSpacing.sm),
            SoftButton(
              text: cancelLabel,
              onTap: () => Navigator.pop(sheetCtx, false),
            ),
          ],
        ),
      ),
    ),
  );
}
