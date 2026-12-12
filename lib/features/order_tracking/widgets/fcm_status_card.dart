import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Kartu status izin notifikasi & Firebase Installation ID bergaya UI KOMAH (Layer A).
class FcmStatusCard extends StatelessWidget {
  const FcmStatusCard({
    super.key,
    required this.statusLabel,
    required this.isAuthorized,
    this.installationId,
    this.onCopyId,
    this.onTestFareNotification,
  });

  final String statusLabel;
  final bool isAuthorized;
  final String? installationId;
  final VoidCallback? onCopyId;
  final VoidCallback? onTestFareNotification;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.summaryCardPadding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.border,
          width: AppSpacing.borderThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: AppSizes.pinCircleSm,
                height: AppSizes.pinCircleSm,
                decoration: const BoxDecoration(
                  color: AppColors.peach,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active_outlined,
                  color: AppColors.purpleDark,
                  size: AppSizes.iconMd,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Status Perangkat FCM', style: AppTextStyles.cardTitle),
                    Text(statusLabel, style: AppTextStyles.cardSubtitle),
                  ],
                ),
              ),
              Container(
                padding: AppSpacing.chipPadding,
                decoration: BoxDecoration(
                  color: isAuthorized ? AppColors.greenSoft : AppColors.purpleSoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  isAuthorized ? 'Aktif' : 'Menunggu',
                  style: isAuthorized
                      ? AppTextStyles.chipGreen
                      : AppTextStyles.chipPeach,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (installationId == null || installationId!.isEmpty)
            Row(
              children: [
                const Icon(
                  Icons.hourglass_top_rounded,
                  size: AppSizes.iconSm,
                  color: AppColors.coral,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Mendaftarkan perangkat ke FCM...',
                    style: AppTextStyles.cardSubtitle,
                  ),
                ),
              ],
            )
          else ...[
            Text('Firebase Installation ID', style: AppTextStyles.summaryLabel),
            const SizedBox(height: AppSpacing.xs),
            SelectableText(
              installationId!,
              style: AppTextStyles.notificationTime,
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: onCopyId,
              icon: const Icon(Icons.copy_rounded, size: AppSizes.iconSm),
              label: Text('Salin Installation ID', style: AppTextStyles.fieldLabel),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.purpleDark,
                side: const BorderSide(
                  color: AppColors.border,
                  width: AppSpacing.borderThin,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ],
          if (onTestFareNotification != null) ...[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: onTestFareNotification,
              icon: const Icon(Icons.price_change_outlined, size: AppSizes.iconSm),
              label: Text('Simulasi Tarif Berubah', style: AppTextStyles.fieldLabel),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.purpleDark,
                side: const BorderSide(
                  color: AppColors.border,
                  width: AppSpacing.borderThin,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
