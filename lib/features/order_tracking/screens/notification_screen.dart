import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/campus_spots/models/fare_estimate.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:komah_project/features/order_tracking/models/app_notification.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/features/order_tracking/screens/order_completed_screen.dart';
import 'package:komah_project/features/order_tracking/screens/order_tracking_screen.dart';
import 'package:komah_project/features/order_tracking/widgets/empty_state.dart';
import 'package:komah_project/features/order_tracking/widgets/fcm_status_card.dart';
import 'package:komah_project/features/order_tracking/widgets/notification_item.dart';
import 'package:komah_project/features/order_tracking/widgets/notification_section_label.dart';
import 'package:komah_project/main.dart';
import 'package:komah_project/repositories/order_repository.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({
    super.key,
    this.installationIdListenable,
    this.authorizationStatusListenable,
  });

  static const String routeName = '/notifications';

  final ValueListenable<String?>? installationIdListenable;
  final ValueListenable<AuthorizationStatus?>? authorizationStatusListenable;

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final provider = context.read<NotificationProvider>();
      provider.markAllAsRead();
      await provider.loadNotifications();
      if (mounted) {
        provider.markAllAsRead();
      }
    });
  }

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.driverFound:
        return Icons.two_wheeler_rounded;
      case NotificationType.driverHeadingToPickup:
      case NotificationType.driverArrived:
        return Icons.location_on_outlined;
      case NotificationType.tripStarted:
        return Icons.arrow_circle_right_outlined;
      case NotificationType.orderCompleted:
        return Icons.chat_bubble_outline_rounded;
      case NotificationType.orderCreated:
        return Icons.receipt_long_outlined;
      case NotificationType.fareEstimateChanged:
        return Icons.price_change_outlined;
      case NotificationType.paymentStatus:
        return Icons.payments_outlined;
    }
  }

  String _authStatusText(AuthorizationStatus? status) {
    switch (status) {
      case AuthorizationStatus.authorized:
        return 'Izin notifikasi: diizinkan';
      case AuthorizationStatus.denied:
        return 'Izin notifikasi: ditolak';
      case AuthorizationStatus.deniedPermanently:
        return 'Izin notifikasi: ditolak permanen';
      case AuthorizationStatus.provisional:
        return 'Izin notifikasi: sementara';
      case AuthorizationStatus.notDetermined:
      case null:
        return 'Izin notifikasi: belum diketahui';
    }
  }

  void _copyInstallationId(BuildContext context, String id) {
    unawaited(
      Clipboard.setData(ClipboardData(text: id)).catchError((_) {}),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Installation ID berhasil disalin',
            style: AppTextStyles.buttonPrimary,
          ),
          backgroundColor: AppColors.textTitle,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _handleItemTap(
    BuildContext context,
    AppNotification item,
  ) async {
    context.read<NotificationProvider>().markAsRead(item.id);

    if (item.type == NotificationType.fareEstimateChanged) {
      final parsed = FareEstimateNotice.parseFromBody(item.body);
      final spotProvider = context.read<CampusSpotProvider>();
      if (parsed != null) {
        spotProvider.setFareNotice(parsed);
        Navigator.pushNamed(context, AppRoutes.fareEstimate, arguments: parsed);
      } else {
        spotProvider.applyNotificationPayload({'body': item.body});
        Navigator.pushNamed(context, AppRoutes.fareEstimate);
      }
      return;
    }

    if (item.type == NotificationType.paymentStatus) {
      final lowerTitle = item.title.toLowerCase();
      final lowerBody = item.body.toLowerCase();
      String targetRoute = AppRoutes.paymentSuccess;
      if (lowerTitle.contains('menunggu pembayaran') ||
          lowerTitle.contains('tertunda') ||
          lowerBody.contains('selesaikan pembayaran') ||
          lowerBody.contains('coba lagi')) {
        targetRoute = AppRoutes.paymentMethod;
      } else if (lowerTitle.contains('sedang diverifikasi')) {
        targetRoute = AppRoutes.paymentVerification;
      }
      Navigator.pushNamed(
        context,
        targetRoute,
        arguments: <String, dynamic>{
          'orderId': item.orderId,
          'title': item.title,
          'body': item.body,
        },
      );
      return;
    }

    if (item.type == NotificationType.driverFound) {
      Navigator.pushNamed(
        context,
        AppRoutes.driverFound,
        arguments: <String, dynamic>{'orderId': item.orderId},
      );
      return;
    }

    if (item.type == NotificationType.orderCreated) {
      final repo = OrderRepository();
      final target = item.orderId.trim().toLowerCase();
      bool matchesOrder(dynamic o) =>
          '${o.id}' == item.orderId.trim() ||
          ((o.orderNumber as String?) ?? '').trim().toLowerCase() == target;

      var matches = repo.orders.where(matchesOrder);
      if (matches.isEmpty) {
        try {
          await repo.loadOrders();
        } catch (_) {}
        matches = repo.orders.where(matchesOrder);
      }
      if (!context.mounted) return;
      if (matches.isEmpty) {
        if (repo.orders.isNotEmpty && target.isEmpty) {
          Navigator.pushNamed(
            context,
            AppRoutes.orderDetail,
            arguments: repo.orders.first,
          );
          return;
        }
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

  Widget _buildFcmSection(BuildContext context) {
    final authListenable =
        widget.authorizationStatusListenable ?? notificationService.authorizationStatus;
    final fidListenable =
        widget.installationIdListenable ?? notificationService.installationId;

    return ValueListenableBuilder<AuthorizationStatus?>(
      valueListenable: authListenable,
      builder: (context, authStatus, _) {
        return ValueListenableBuilder<String?>(
          valueListenable: fidListenable,
          builder: (context, fid, _) {
            return FcmStatusCard(
              statusLabel: _authStatusText(authStatus),
              isAuthorized: authStatus == AuthorizationStatus.authorized ||
                  authStatus == AuthorizationStatus.provisional,
              installationId: fid,
              onCopyId: fid == null ? null : () => _copyInstallationId(context, fid),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();

    return KomahScaffold(
      title: 'Notifikasi',
      compactTitle: true,
      onBack: () => Navigator.maybePop(context),
      body: provider.isEmpty
          ? Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  const Expanded(
                    child: EmptyState(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Belum ada notifikasi',
                      subtitle: 'Kabar terbaru pesanan kamu akan muncul di sini.',
                    ),
                  ),
                  _buildFcmSection(context),
                ],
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
                const SizedBox(height: AppSpacing.lg),
                _buildFcmSection(context),
              ],
            ),
    );
  }
}
