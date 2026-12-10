import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/driver_selection/models/driver_profile.dart';
import 'package:komah_project/features/driver_selection/providers/driver_provider.dart';
import 'package:komah_project/features/driver_selection/screens/driver_confirmation_screen.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_panel.dart';
import 'package:komah_project/features/favorite_address/widgets/step_progress_bar.dart';
import 'package:komah_project/models/order.dart';
import 'package:provider/provider.dart';

/// Layar 14b - Detail driver (termasuk driver yang sedang mengantar).
class DriverDetailScreen extends StatelessWidget {
  const DriverDetailScreen({
    super.key,
    required this.order,
    required this.driver,
  });

  final Order order;
  final DriverProfile driver;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DriverProvider>();
    final isFavorite = provider.isFavorite(driver.id);

    return KomahScaffold(
      title: 'Detail driver',
      subtitle: 'Kenalan dulu dengan driver kamu.',
      onBack: () => Navigator.maybePop(context),
      progressWidget: const StepProgressBar(currentStep: 2, totalSteps: 4),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: AppSpacing.listPadding,
              children: [
                // Foto + chip favorit
                Stack(
                  children: [
                    Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.purpleSoft,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 64,
                        color: AppColors.purpleDark,
                      ),
                    ),
                    Positioned(
                      top: AppSpacing.smd,
                      right: AppSpacing.smd,
                      child: GestureDetector(
                        onTap: () => provider.toggleFavorite(driver.id),
                        child: Container(
                          padding: AppSpacing.chipPadding,
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isFavorite
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: AppSizes.iconXs,
                                color: AppColors.red,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                isFavorite ? 'Favorit' : 'Simpan',
                                style: AppTextStyles.chipGreen.copyWith(
                                  color: AppColors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.mlg),

                // Nama + status
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        driver.name,
                        style: AppTextStyles.sectionTitle,
                      ),
                    ),
                    DriverStatusChip(driver: driver),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                DriverRatingLine(driver: driver),
                const SizedBox(height: AppSpacing.md),

                // Grid info 2 x 2
                Row(
                  children: [
                    Expanded(
                      child: DriverInfoTile(
                        label: 'Motor',
                        value: driver.vehicle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: DriverInfoTile(
                        label: 'Nomor Polisi',
                        value: driver.plate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: DriverInfoTile(
                        label: 'Pengalaman',
                        value: driver.experienceText,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: DriverInfoTile(
                        label: 'Jarak',
                        value: driver.distanceText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // Ulasan
                DriverPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kata teman kampus',
                        style: AppTextStyles.fieldLabel,
                      ),
                      const SizedBox(height: AppSpacing.xs6),
                      Text(
                        '"${driver.review}"',
                        style: AppTextStyles.bodyMuted.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: AppSpacing.footerPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GradientButton(
                  text: 'Pilih Driver Ini',
                  enabled: driver.isAvailable,
                  onTap: driver.isAvailable
                      ? () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => DriverConfirmationScreen(
                              order: order,
                              driver: driver,
                            ),
                          ),
                        )
                      : null,
                ),
                if (!driver.isAvailable)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      'Driver sedang mengantar pesanan lain.',
                      style: AppTextStyles.cardSubtitle,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
