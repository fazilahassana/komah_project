import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/core/widgets/soft_button.dart';
import 'package:komah_project/features/driver_selection/models/driver_profile.dart';
import 'package:komah_project/features/driver_selection/providers/driver_provider.dart';
import 'package:komah_project/features/driver_selection/screens/driver_flow.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_panel.dart';
import 'package:komah_project/features/favorite_address/widgets/step_progress_bar.dart';
import 'package:komah_project/features/order_tracking/models/driver.dart';
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/models/order.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

/// Layar 14d - Driver berhasil dipilih.
class DriverSuccessScreen extends StatelessWidget {
  const DriverSuccessScreen({
    super.key,
    required this.order,
    required this.driver,
  });

  static const String routeName = '/driver-found';

  /// Order terbaru dari server (status sudah "Driver Ditemukan").
  final Order order;
  final DriverProfile driver;

  void _openTracking(BuildContext context) {
    try {
      context.read<OrderProvider>().setTrackedOrder(
            id: order.orderNumber ?? '#KMH-${order.id ?? 0}',
            type: order.service,
            date: order.createdAt ?? DateTime.now(),
            pickup: order.pickup,
            destination: order.destination,
            isCompleted: order.progress == OrderProgress.done,
            driver: Driver(
              name: driver.name,
              rating: driver.rating,
              affiliation: driver.campus,
              vehicle: driver.vehicle,
              plate: driver.plate,
            ),
            durationMinutes: driver.etaMax,
            distanceKm: driver.distanceKm,
            totalCost: order.total,
          );
    } catch (_) {
      // Abaikan bila OrderProvider tidak tersedia pada pengujian terisolasi.
    }
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.orderTracking,
      (r) =>
          r.settings.name == AppRoutes.orders ||
          r.settings.name == AppRoutes.home ||
          r.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DriverProvider>();

    return KomahScaffold(
      title: 'Driver terpilih',
      subtitle: 'Yey, teman perjalanan kamu siap!',
      onBack: Navigator.canPop(context) ? () => Navigator.maybePop(context) : null,
      progressWidget: const StepProgressBar(currentStep: 4, totalSteps: 4),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: AppSpacing.listPadding,
              children: [
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: AppColors.greenSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 34,
                      color: AppColors.greenText,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.mlg),
                Text(
                  'Driver Berhasil Dipilih',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.successTitle,
                ),
                const SizedBox(height: AppSpacing.xs6),
                Text(
                  'Driver kamu siap menemani perjalanan. Lanjut ke status pesanan untuk melihat perkembangannya.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.xl),
                DriverPanel(
                  child: Column(
                    children: [
                      DriverKeyValueRow(label: 'Driver', value: driver.name),
                      DriverKeyValueRow(
                        label: 'Tipe Layanan',
                        value: order.service,
                      ),
                      DriverKeyValueRow(
                        label: 'Driver tiba dalam',
                        value: driver.etaText,
                      ),
                      DriverKeyValueRow(
                        label: 'Status Pesanan',
                        value: order.progress.label,
                      ),
                    ],
                  ),
                ),
                if (provider.isFavorite(driver.id)) ...[
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: DriverChip(
                      label: '♥ Tersimpan di Driver Favorit',
                      background: AppColors.redSoft,
                      textStyle: AppTextStyles.chipGreen.copyWith(
                        color: AppColors.red,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: AppSpacing.footerPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GradientButton(
                  text: 'Pantau Pesanan',
                  onTap: () => _openTracking(context),
                ),
                const SizedBox(height: AppSpacing.sm),
                SoftButton(
                  text: 'Detail Status Pesanan',
                  onTap: () => DriverFlow.openOrderDetail(context, order),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
