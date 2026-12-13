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
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/payment/widgets/payment_widgets.dart';
import 'package:komah_project/features/rating_komplain/models/review.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

class OrderCompletedScreen extends StatelessWidget {
  const OrderCompletedScreen({super.key});

  static const String routeName = '/order-completed';

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().selectedOrder ??
        OrderTrackingDummyData.orders().first;
    final driverName = order.driver?.name ?? OrderTrackingDummyData.defaultDriver.name;
    final payment = context.watch<PaymentProvider>().paymentForOrder(order.id);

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
            if (payment != null) ...[
              Container(
                width: double.infinity,
                padding: AppSpacing.infoBoxPadding,
                decoration: BoxDecoration(
                  color: AppColors.greenSoft,
                  borderRadius: BorderRadius.circular(AppRadius.banner),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle, color: AppColors.greenText),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Pembayaran Lunas (${payment.methodLabel})',
                      style: AppTextStyles.bannerText,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              GradientButton(
                text: 'Beri Rating & Ulasan',
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.reviewForm,
                  arguments: ReviewFormArgs(
                    orderId: order.id,
                    driverName: driverName,
                    orderDateLabel: order.formattedDate,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PaymentOutlineButton(
                text: 'Kembali',
                onPressed: () => Navigator.maybePop(context),
              ),
            ] else
              GradientButton(
                text: 'Bayar Sekarang',
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.paymentMethod,
                  arguments: order,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
