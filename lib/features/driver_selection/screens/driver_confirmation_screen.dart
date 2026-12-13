import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/core/widgets/soft_button.dart';
import 'package:komah_project/data/service_catalog.dart' show rupiah;
import 'package:komah_project/features/driver_selection/models/driver_profile.dart';
import 'package:komah_project/features/driver_selection/providers/driver_provider.dart';
import 'package:komah_project/features/driver_selection/screens/driver_success_screen.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_panel.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_route_card.dart';
import 'package:komah_project/features/favorite_address/widgets/step_progress_bar.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/main.dart';
import 'package:komah_project/models/order.dart';
import 'package:komah_project/services/order_notification_service.dart';
import 'package:provider/provider.dart';

/// Layar 14c - Konfirmasi driver (dan state "Memproses...").
class DriverConfirmationScreen extends StatefulWidget {
  const DriverConfirmationScreen({
    super.key,
    required this.order,
    required this.driver,
  });

  final Order order;
  final DriverProfile driver;

  @override
  State<DriverConfirmationScreen> createState() =>
      _DriverConfirmationScreenState();
}

class _DriverConfirmationScreenState extends State<DriverConfirmationScreen> {
  bool _processing = false;

  Future<void> _confirm() async {
    final provider = context.read<DriverProvider>();
    setState(() => _processing = true);
    try {
      // Status pesanan berubah ke "Driver Ditemukan" (FR-04).
      final updated = await provider.assignDriver(widget.order, widget.driver);
      OrderNotificationService.instance.recordExternalOrderUpdate(updated);
      if (!mounted) return;
      final orderKey = '${updated.id ?? updated.orderNumber ?? '#KM-02418'}';
      final orderNumber = updated.orderNumber ?? '#KM-${updated.id ?? 0}';
      final notif = context.read<NotificationProvider>().addDriverFound(
        orderId: orderKey,
        orderNumber: orderNumber,
        driverName: widget.driver.name,
        service: updated.service,
        etaText: widget.driver.etaText,
      );
      notificationService.notifyDriverFoundAutomatically(
        context: context,
        orderId: orderKey,
        orderNumber: orderNumber,
        driverId: widget.driver.id,
        driverName: widget.driver.name,
        service: updated.service,
        etaText: widget.driver.etaText,
        pickup: updated.pickup,
        destination: updated.destination,
        title: notif.title,
        body: notif.body,
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              DriverSuccessScreen(order: updated, driver: widget.driver),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _processing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: AppTextStyles.buttonPrimary,
          ),
          backgroundColor: AppColors.textTitle,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Kembali dua layar: Konfirmasi -> Detail -> daftar driver.
  void _chooseAnother() {
    var popped = 0;
    Navigator.popUntil(context, (_) => popped++ >= 2);
  }

  @override
  Widget build(BuildContext context) {
    final driver = widget.driver;
    final order = widget.order;

    return KomahScaffold(
      title: 'Konfirmasi driver',
      subtitle: 'Cek lagi sebelum kamu berangkat.',
      onBack: _processing ? null : () => Navigator.maybePop(context),
      progressWidget: const StepProgressBar(currentStep: 3, totalSteps: 4),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: AppSpacing.listPadding,
              children: [
                DriverPanel(
                  child: Row(
                    children: [
                      const DriverAvatar(),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(driver.name, style: AppTextStyles.cardTitle),
                            const SizedBox(height: AppSpacing.xxs),
                            DriverRatingLine(driver: driver),
                          ],
                        ),
                      ),
                      DriverStatusChip(driver: driver),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.smd),
                DriverRouteCard(order: order),
                const SizedBox(height: AppSpacing.smd),
                DriverPanel(
                  child: Column(
                    children: [
                      DriverKeyValueRow(
                        label: 'Tipe Layanan',
                        value: order.service,
                      ),
                      DriverKeyValueRow(
                        label: 'Estimasi Waktu',
                        value: driver.etaText,
                      ),
                      if (order.foodEstimate > 0) ...[
                        DriverKeyValueRow(
                          label: 'Ongkos Antar',
                          value: rupiah(order.fare),
                        ),
                        DriverKeyValueRow(
                          label: 'Perkiraan Talangan',
                          value: rupiah(order.foodEstimate),
                        ),
                      ],
                      const Divider(
                        height: AppSpacing.lg,
                        thickness: AppSpacing.borderThin,
                        color: AppColors.border,
                      ),
                      DriverKeyValueRow(
                        label: 'Estimasi Biaya',
                        value: rupiah(order.total),
                        emphasized: true,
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
                  text: _processing ? 'Memproses...' : 'Konfirmasi Driver',
                  trailingIcon: _processing
                      ? null
                      : Icons.arrow_forward_rounded,
                  enabled: !_processing,
                  onTap: _processing ? null : _confirm,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (!_processing)
                  SoftButton(text: 'Pilih Driver Lain', onTap: _chooseAnother),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
