import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/komah_bottom_nav.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/campus_spots/models/campus_spot.dart';
import 'package:komah_project/features/campus_spots/models/spot_role.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:komah_project/features/campus_spots/screens/campus_spot_screen.dart';
import 'package:komah_project/features/favorite_address/screens/favorite_address_list_screen.dart';
import 'package:komah_project/features/order_tracking/models/order.dart';
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/features/order_tracking/screens/notification_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_completed_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_tracking_screen.dart';
import 'package:komah_project/features/order_tracking/widgets/empty_state.dart';
import 'package:komah_project/features/order_tracking/widgets/filter_tabs.dart';
import 'package:komah_project/features/order_tracking/widgets/order_history_card.dart';
import 'package:provider/provider.dart';

/// Layar 17 - Riwayat Pesanan dengan FilterTabs dan State Kosong.
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  static const String routeName = '/order-history';

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  static const List<String> _filterLabels = ['Semua', 'Dalam Proses', 'Selesai'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OrderProvider>().loadOrders();
      }
    });
  }

  void _showSnack(BuildContext context, String message) {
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

  void _openDetail(BuildContext context, Order order) {
    context.read<OrderProvider>().selectOrder(order.id);
    if (order.status == OrderStatus.completed) {
      Navigator.pushNamed(context, OrderCompletedScreen.routeName);
    } else {
      Navigator.pushNamed(context, OrderTrackingScreen.routeName);
    }
  }

  Future<void> _handleBottomNavTap(BuildContext context, int index) async {
    if (index == 1) return;
    if (index == 0) {
      context.read<CampusSpotProvider>().resetBrowsingState();
      final result = await Navigator.pushNamed(context, CampusSpotScreen.routeName);
      if (!context.mounted || result is! LocationSelectionResult) return;
      final message = result.role == SpotRole.pickup
          ? 'Lokasi jemput diatur ke ${result.spot.name}'
          : 'Tujuan diatur ke ${result.spot.name}';
      _showSnack(context, message);
      return;
    }
    if (index == 3) {
      Navigator.popUntil(
        context,
        (route) =>
            route.settings.name == FavoriteAddressListScreen.routeName ||
            route.isFirst,
      );
      return;
    }
    _showSnack(context, 'Halaman belum tersedia');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    final orders = provider.filteredOrders;

    return KomahScaffold(
      title: 'Riwayat Pesanan',
      compactTitle: true,
      onBack: () => Navigator.maybePop(context),
      onNotificationTap: () => Navigator.pushNamed(context, NotificationScreen.routeName),
      bottomNavigationBar: KomahBottomNav(
        currentIndex: 1,
        onTap: (index) => _handleBottomNavTap(context, index),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: AppSpacing.listPadding,
            child: FilterTabs(
              labels: _filterLabels,
              activeIndex: provider.activeFilter.index,
              onSelect: (index) => provider.setFilter(OrderFilter.values[index]),
            ),
          ),
          Expanded(
            child: provider.isEmpty
                ? const Padding(
                    padding: AppSpacing.screenPadding,
                    child: EmptyState(
                      icon: Icons.location_on_outlined,
                      title: 'Belum ada pesanan',
                      subtitle:
                          'Perjalanan kamu akan tersimpan di sini. Yuk, mulai perjalanan pertamamu!',
                    ),
                  )
                : ListView(
                    padding: AppSpacing.footerPadding,
                    children: [
                      for (final order in orders)
                        OrderHistoryCard(
                          orderId: order.id,
                          dateLabel: order.formattedDate,
                          serviceType: order.type,
                          pickup: order.pickup,
                          destination: order.destination,
                          isCompleted: order.status == OrderStatus.completed,
                          onDetailTap: () => _openDetail(context, order),
                          onReorderTap: () =>
                              _showSnack(context, 'Fitur pesan lagi akan tersedia'),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
