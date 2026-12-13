import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/komah_bottom_nav.dart';
import 'package:komah_project/features/order_tracking/models/order.dart';
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/features/order_tracking/screens/driver_chat_screen.dart';
import 'package:komah_project/features/order_tracking/widgets/driver_card.dart';
import 'package:komah_project/features/order_tracking/widgets/order_summary_card.dart';
import 'package:komah_project/features/order_tracking/widgets/outlined_action_button.dart';
import 'package:komah_project/features/order_tracking/widgets/route_map_painter.dart';
import 'package:komah_project/features/order_tracking/widgets/status_chip.dart';
import 'package:komah_project/features/order_tracking/widgets/tracking_bottom_sheet.dart';
import 'package:komah_project/features/rating_komplain/models/m5_order_info.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key});

  static const String routeName = '/order-tracking';

  void _showFeedback(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: AppTextStyles.buttonPrimary),
          backgroundColor: AppColors.textTitle,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _handleCopy(BuildContext context, String orderId) {
    final provider = context.read<OrderProvider>();
    provider.copyOrderId(orderId);
    if (provider.copiedFeedbackPending) {
      provider.clearCopiedFeedback();
      _showFeedback(context, 'ID pesanan disalin');
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().selectedOrder ??
        OrderTrackingDummyData.orders().first;
    final driver = order.driver ?? OrderTrackingDummyData.defaultDriver;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.mapBackground,
        bottomNavigationBar: const KomahHomeIndicator(),
        body: Stack(
          children: [
            const RouteMapCanvas(),
            SafeArea(
              bottom: false,
              child: _FloatingTrackingBar(
                onBack: () => Navigator.maybePop(context),
              ),
            ),
            TrackingBottomSheet(
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: StatusChip(variant: StatusChipVariant.driverOnTheWay),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Tiba dalam 3–5 menit', style: AppTextStyles.etaTitle),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Text(order.id, style: AppTextStyles.orderIdHighlight),
                    IconButton(
                      onPressed: () => _handleCopy(context, order.id),
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: AppSizes.iconSm,
                        color: AppColors.purpleDark,
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Salin ID pesanan',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                DriverCard(
                  name: driver.name,
                  rating: driver.rating,
                  affiliation: driver.affiliation,
                  vehicle: driver.vehicle,
                  plate: driver.plate,
                ),
                const SizedBox(height: AppSpacing.lg),
                OutlinedActionButton(
                  text: 'Hubungi / Chat',
                  icon: Icons.chat_bubble_outline_rounded,
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.driverChat,
                    arguments: DriverChatArgs(
                      orderId: order.id,
                      driverName: driver.name,
                      driverVehicle: driver.vehicle,
                      driverPlate: driver.plate,
                      driverAffiliation: driver.affiliation,
                      pickup: order.pickup,
                      destination: order.destination,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedActionButton(
                  text: 'Bagikan Perjalanan',
                  icon: Icons.share_outlined,
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.shareTrip,
                    arguments: M5OrderInfo(
                      id: order.id,
                      type: order.type,
                      dateRaw: order.formattedDate,
                      pickup: order.pickup,
                      destination: order.destination,
                      status: 'inProgress',
                      driverName: driver.name,
                      driverVehicle: driver.vehicle,
                      driverPlate: driver.plate,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                OrderSummaryCard(
                  orderId: order.id,
                  dateLabel: order.formattedDate,
                  serviceType: 'Antar Orang',
                  pickup: order.pickup,
                  destination: order.destination,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingTrackingBar extends StatelessWidget {
  const _FloatingTrackingBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: AppSpacing.floatingBarMargin,
      padding: AppSpacing.floatingBarPadding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.floatingBar),
        boxShadow: const [
          BoxShadow(
            color: AppColors.floatingShadow,
            blurRadius: AppSpacing.floatingShadowBlur,
            offset: Offset(0, AppSpacing.floatingShadowOffsetY),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.textTitle,
              size: AppSizes.iconLg,
            ),
            tooltip: 'Kembali',
          ),
          const SizedBox(width: AppSpacing.xs),
          Text('Pelacakan Pesanan', style: AppTextStyles.floatingBarTitle),
        ],
      ),
    );
  }
}
