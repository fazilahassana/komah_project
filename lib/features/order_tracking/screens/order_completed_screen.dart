import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/order_tracking/models/order.dart';
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/features/order_tracking/widgets/completed_illustration.dart';
import 'package:komah_project/features/order_tracking/widgets/order_summary_card.dart';
import 'package:komah_project/features/order_tracking/widgets/trip_stats_row.dart';
import 'package:provider/provider.dart';

/// Layar 18 - Pesanan Selesai dengan ringkasan perjalanan dan tombol Bayar Sekarang.
class OrderCompletedScreen extends StatelessWidget {
  const OrderCompletedScreen({super.key});

  static const String routeName = '/order-completed';

  void _showPaymentPlaceholder(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Fitur pembayaran belum tersedia',
            style: AppTextStyles.buttonPrimary,
          ),
          backgroundColor: AppColors.textTitle,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().selectedOrder ??
        OrderTrackingDummyData.orders().first;
    final driverName = order.driver?.name ?? OrderTrackingDummyData.defaultDriver.name;

    return KomahScaffold(
      title: 'Pesanan Selesai',
      compactTitle: true,
      onBack: () => Navigator.maybePop(context),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          children: [
            const CompletedIllustration(),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Pesanan Selesai!',
              textAlign: TextAlign.center,
              style: AppTextStyles.successTitle,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Terima kasih sudah jalan bareng KOMah.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            OrderSummaryCard(
              orderId: order.id,
              dateLabel: order.formattedDate,
              serviceType: order.type,
              pickup: order.pickup,
              destination: order.destination,
            ),
            const SizedBox(height: AppSpacing.md),
            TripStatsRow(
              duration: order.formattedDuration,
              distance: order.formattedDistance,
              driverName: driverName,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Text('Total biaya', style: AppTextStyles.totalLabel),
                const Spacer(),
                Text(order.formattedTotalCost, style: AppTextStyles.totalValue),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            GradientButton(
              text: 'Bayar Sekarang',
              onTap: () => _showPaymentPlaceholder(context),
            ),
          ],
        ),
      ),
    );
  }
}
