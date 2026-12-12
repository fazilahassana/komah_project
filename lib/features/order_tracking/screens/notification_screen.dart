import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/order_tracking/models/app_notification.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/features/order_tracking/screens/order_completed_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_tracking_screen.dart';
import 'package:komah_project/features/order_tracking/widgets/empty_state.dart';
import 'package:komah_project/features/order_tracking/widgets/notification_item.dart';
import 'package:komah_project/features/order_tracking/widgets/notification_section_label.dart';
import 'package:komah_project/repositories/order_repository.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

/// Layar 15 - Daftar Notifikasi dan State Kosong.
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  static const String routeName = '/notifications';

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.driverHeadingToPickup:
      case NotificationType.driverArrived:
        return Icons.location_on_outlined;
      case NotificationType.tripStarted:
        return Icons.arrow_circle_right_outlined;
      case NotificationType.orderCompleted:
        return Icons.chat_bubble_outline_rounded;
      case NotificationType.orderCreated:
        return Icons.receipt_long_outlined;
    }
  }

    Future<void> _handleItemTap(
      BuildContext context, AppNotification item) async {
    context.read<NotificationProvider>().markAsRead(item.id);

    // Notifikasi Modul Pemesanan -> buka detail pesanan.
    if (item.type == NotificationType.orderCreated) {
      final repo = OrderRepository();
      var matches = repo.orders.where((o) => '${o.id}' == item.orderId);
      if (matches.isEmpty) {
        try {
          await repo.loadOrders();
        } catch (_) {}
        matches = repo.orders.where((o) => '${o.id}' == item.orderId);
      }
      if (!context.mounted) return;
      if (matches.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pesanan tidak ditemukan.')),
        );
        return;
      }
      Navigator.pushNamed(context, AppRoutes.orderDetail,
          arguments: matches.first);
      return;
    }

    context.read<OrderProvider>().selectOrder(item.orderId);
    if (item.type == NotificationType.orderCompleted) {
      Navigator.pushNamed(context, OrderCompletedScreen.routeName);
    } else {
      Navigator.pushNamed(context, OrderTrackingScreen.routeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();

    return KomahScaffold(
      title: 'Notifikasi',
      compactTitle: true,
      onBack: () => Navigator.maybePop(context),
      body: provider.isEmpty
          ? const Padding(
              padding: AppSpacing.screenPadding,
              child: EmptyState(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Belum ada notifikasi',
                subtitle: 'Kabar terbaru pesanan kamu akan muncul di sini.',
              ),
            )
          : ListView(
              padding: AppSpacing.screenPadding,
              children: [
                const NotificationSectionLabel(text: 'Hari ini'),
                for (final item in provider.items)
                  NotificationItem(
                    icon: _iconForType(item.type),
                    title: item.title,
                    body: item.body,
                    timeLabel: item.timeLabel,
                    onTap: () => _handleItemTap(context, item),
                  ),
              ],
            ),
    );
  }
}
