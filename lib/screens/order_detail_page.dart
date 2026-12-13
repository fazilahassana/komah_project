import 'package:flutter/material.dart';
import 'package:komah_project/features/driver_selection/providers/driver_provider.dart';
import 'package:komah_project/features/order_tracking/models/driver.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/features/order_tracking/screens/driver_chat_screen.dart';
import 'package:komah_project/main.dart';
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/rating_komplain/models/complaint.dart';
import 'package:komah_project/features/rating_komplain/models/m5_order_info.dart';
import 'package:komah_project/features/rating_komplain/models/review.dart';
import 'package:provider/provider.dart';

import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../services/order_notification_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/info_banner.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/order_summary.dart';
import '../widgets/primary_button.dart';
import '../widgets/status_badge.dart';

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.order});

  final Order order;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late Order _order = widget.order;

  @override
  void initState() {
    super.initState();
    OrderNotificationService.instance.latestUpdatedOrder
        .addListener(_onRemoteOrderUpdated);
  }

  @override
  void dispose() {
    OrderNotificationService.instance.latestUpdatedOrder
        .removeListener(_onRemoteOrderUpdated);
    super.dispose();
  }

  void _onRemoteOrderUpdated() {
    final updated = OrderNotificationService.instance.latestUpdatedOrder.value;
    if (!mounted || updated == null || updated.id != _order.id) return;
    if (updated.progress != _order.progress) {
      setState(() => _order = updated);
    }
  }

  void _snack(String m) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(m),
        behavior: SnackBarBehavior.floating,
      ));
  }

  Future<void> _edit() async {
    final r = await Navigator.pushNamed<Order>(context, AppRoutes.orderEdit,
        arguments: _order);
    if (!mounted || r == null) return;
    setState(() => _order = r);
    _snack('Pesanan berhasil diubah.');
  }

  Future<void> _cancel() async {
    final r = await Navigator.pushNamed<Order>(context, AppRoutes.orderCancel,
        arguments: _order);
    if (!mounted || r == null) return;
    setState(() => _order = r);
    _snack('Pesanan berhasil dibatalkan.');
  }

  Future<void> _pickDriver() async {
    final r = await Navigator.pushNamed<Order>(
      context,
      AppRoutes.driverSelection,
      arguments: _order,
    );
    if (!mounted || r == null) return;
    setState(() => _order = r);
    if (r.progress == OrderProgress.cancelled) {
      _snack('Pesanan berhasil dibatalkan.');
    }
  }

  Future<void> _advance() async {
    try {
      final prevProgress = _order.progress;
      final next = await OrderRepository().advanceStatus(_order.id!);
      if (!mounted) return;
      setState(() => _order = next);
      // [NOTIFICATION] Driver ditemukan (Modul 3).
      if (next.progress == OrderProgress.driverFound) {
        OrderNotificationService.instance.recordExternalOrderUpdate(next);
        final assigned = context.read<DriverProvider>().assignedDriverFor(next.id) ??
            DriverProvider.defaultDriver;
        final orderKey = '${next.id ?? next.orderNumber ?? '#KM-02418'}';
        final orderNumber = next.orderNumber ?? '-';
        final notification =
            context.read<NotificationProvider>().addDriverFound(
                  orderId: orderKey,
                  orderNumber: orderNumber,
                  driverName: assigned.name,
                  service: next.service,
                  etaText: assigned.etaText,
                );
        notificationService.notifyDriverFoundAutomatically(
          context: context,
          orderId: orderKey,
          orderNumber: orderNumber,
          driverId: assigned.id,
          driverName: assigned.name,
          service: next.service,
          etaText: assigned.etaText,
          pickup: next.pickup,
          destination: next.destination,
          title: notification.title,
          body: notification.body,
        );
      } else if (next.progress != prevProgress) {
        // [NOTIFICATION] Perubahan status pesanan Modul 1 (Popup Sistem Android + Suara & FCM).
        await OrderNotificationService.instance.notifyOrderStatusChanged(next);
      }
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _openDriverChat() {
    final assigned = context.read<DriverProvider>().assignedDriverFor(_order.id) ??
        DriverProvider.defaultDriver;
    Navigator.pushNamed(
      context,
      AppRoutes.driverChat,
      arguments: DriverChatArgs(
        orderId: _order.orderNumber ?? '#KM-${_order.id ?? 0}',
        driverName: assigned.name,
        driverVehicle: assigned.vehicle,
        driverPlate: assigned.plate,
        driverAffiliation: assigned.campus,
        pickup: _order.pickup,
        destination: _order.destination,
      ),
    );
  }

  Future<void> _openPayment(Order o) async {
    final assigned = context.read<DriverProvider>().assignedDriverFor(o.id);
    final paymentOrder = PaymentOrder(
      id: o.orderNumber ?? '#${o.id ?? 0}',
      type: o.service,
      date: o.createdAt ?? DateTime.now(),
      pickup: o.pickup,
      destination: o.destination,
      totalCost: o.total,
      driverName: assigned?.name,
    );
    await Navigator.pushNamed(
      context,
      AppRoutes.paymentMethod,
      arguments: paymentOrder,
    );
    if (mounted) {
      context.read<PaymentProvider>().loadPayments();
    }
  }

  void _openTracking({required bool completed}) {
    Driver? trackedDriver;
    var durationMinutes = 12;
    var distanceKm = 2.4;
    try {
      final profile =
          context.read<DriverProvider>().assignedDriverFor(_order.id);
      if (profile != null) {
        trackedDriver = Driver(
          name: profile.name,
          rating: profile.rating,
          affiliation: profile.campus,
          vehicle: profile.vehicle,
          plate: profile.plate,
        );
        durationMinutes = profile.etaMax;
        distanceKm = profile.distanceKm;
      }
    } catch (_) {}

    try {
      context.read<OrderProvider>().setTrackedOrder(
            id: _order.orderNumber ?? '#KMH-${_order.id ?? 0}',
            type: _order.service,
            date: _order.createdAt ?? DateTime.now(),
            pickup: _order.pickup,
            destination: _order.destination,
            isCompleted: completed,
            driver: trackedDriver,
            durationMinutes: durationMinutes,
            distanceKm: distanceKm,
            totalCost: _order.total,
          );
    } catch (_) {}

    Navigator.pushNamed(
      context,
      completed ? AppRoutes.orderCompleted : AppRoutes.orderTracking,
    );
  }

  String get _statusMessage {
    switch (_order.progress) {
      case OrderProgress.waiting:
        return 'Pesananmu sedang menunggu driver yang tersedia.';
      case OrderProgress.driverFound:
        return 'Driver telah menerima pesananmu.';
      case OrderProgress.driverOnTheWay:
        return 'Driver bergerak ke titik penjemputanmu.';
      case OrderProgress.inProgress:
        return 'Perjalanan sedang berlangsung.';
      case OrderProgress.done:
        return 'Pesanan telah selesai. Terima kasih!';
      case OrderProgress.cancelled:
        return 'Pesanan ini telah dibatalkan.';
    }
  }

  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final o = _order;
    final active = o.progress != OrderProgress.done &&
        o.progress != OrderProgress.cancelled;
    final paymentProvider = context.watch<PaymentProvider>();
    final orderKey = o.orderNumber ?? '#${o.id ?? 0}';
    final paymentRecord = paymentProvider.paymentForOrder(orderKey);
    final isPaid = paymentRecord != null;

    return KomahHeaderPage(
      title: 'Detail pesanan',
      subtitle: o.orderNumber ?? '',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  StatusBadge(progress: o.progress),
                  const Spacer(),
                  Text(o.createdAtLabel, style: AppTextStyles.detailLabel),
                ]),
                const SizedBox(height: 10),
                Text(_statusMessage, style: AppTextStyles.screenSubtitle),
              ],
            ),
          ),
          const SizedBox(height: 14),

          _card(
            child: o.progress == OrderProgress.cancelled
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.cancel_outlined,
                            color: AppColors.errorRed),
                        const SizedBox(width: 10),
                        Text('Pesanan dibatalkan',
                            style: AppTextStyles.fieldLabel
                                .copyWith(color: AppColors.errorRed)),
                      ]),
                      if (o.cancelReason != null) ...[
                        const SizedBox(height: 8),
                        Text('Alasan: ${o.cancelReason}',
                            style: AppTextStyles.screenSubtitle),
                      ],
                    ],
                  )
                : _Timeline(progress: o.progress),
          ),
          if (active)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _advance,
                icon: const Icon(Icons.fast_forward_rounded, size: 18),
                label: const Text('Simulasi: majukan status'),
              ),
            ),
          const SizedBox(height: 6),

          RouteCard(order: o),
          const SizedBox(height: 8),
          SummaryRow(label: 'Layanan', value: o.service),
          SummaryRow(label: 'Detail', value: orderDetailText(o)),
          OrderPhoto(order: o),
          SummaryRow(
              label: 'Catatan', value: o.note.isEmpty ? '-' : o.note),
          const SizedBox(height: 10),
          CostBreakdown(order: o),

          if (isPaid) ...[
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.paymentDetail,
                arguments: paymentRecord,
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.infoBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified_rounded, color: AppColors.success),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pembayaran Lunas (${paymentRecord.fullMethodLabel}) • ${paymentRecord.paymentCode}',
                        style: AppTextStyles.fieldLabel.copyWith(
                          color: AppColors.navy,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.purple,
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (!o.canEdit && active) ...[
            const SizedBox(height: 14),
            const InfoBanner(
              text: 'Pesanan sudah diterima driver, sehingga detailnya '
                  'tidak dapat diubah.',
            ),
          ],
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (o.progress == OrderProgress.waiting) ...[
            PrimaryButton(
              text: 'Pilih Driver',
              icon: Icons.person_search_rounded,
              onPressed: _pickDriver,
            ),
            const SizedBox(height: 10),
          ],
          if (o.canEdit || o.canCancel)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                if (o.canEdit)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _edit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Ubah'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: AppColors.purple,
                        side: const BorderSide(color: AppColors.purple),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24)),
                      ),
                    ),
                  ),
                if (o.canEdit && o.canCancel) const SizedBox(width: 10),
                if (o.canCancel)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _cancel,
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Batalkan'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: AppColors.errorRed,
                        side: const BorderSide(color: AppColors.errorRed),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24)),
                      ),
                    ),
                  ),
              ]),
            ),
          if (active && o.progress != OrderProgress.waiting) ...[
            PrimaryButton(
              text: 'Pantau Pesanan',
              icon: Icons.location_on_outlined,
              onPressed: () => _openTracking(completed: false),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                final assigned =
                    context.read<DriverProvider>().assignedDriverFor(o.id);
                Navigator.pushNamed(
                  context,
                  AppRoutes.shareTrip,
                  arguments: M5OrderInfo(
                    id: o.orderNumber ?? '#KM-02418',
                    type: o.service,
                    dateRaw: o.createdAtLabel,
                    pickup: o.pickup,
                    destination: o.destination,
                    status: 'inProgress',
                    driverName: assigned?.name ?? 'Budi',
                    driverVehicle: assigned?.vehicle ?? 'Honda BeAT',
                    driverPlate: assigned?.plate ?? 'BA 2418 XX',
                  ),
                );
              },
              icon: const Icon(Icons.share_outlined, size: 18),
              label: const Text('Bagikan Perjalanan'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                foregroundColor: AppColors.purple,
                side: const BorderSide(color: AppColors.purple),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _openDriverChat,
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: const Text('Hubungi Driver / Chat'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                foregroundColor: AppColors.purple,
                side: const BorderSide(color: AppColors.purple),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ] else if (active)
            OutlinedButton.icon(
              onPressed: _openDriverChat,
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: const Text('Hubungi Driver / Chat'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                foregroundColor: AppColors.purple,
                side: const BorderSide(color: AppColors.purple),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            )
          else if (o.progress == OrderProgress.done) ...[
            if (!isPaid) ...[
              PrimaryButton(
                text: 'Bayar Sekarang',
                icon: Icons.payments_outlined,
                onPressed: () => _openPayment(o),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  final assigned =
                      context.read<DriverProvider>().assignedDriverFor(o.id);
                  Navigator.pushNamed(
                    context,
                    AppRoutes.reviewForm,
                    arguments: ReviewFormArgs(
                      orderId: o.orderNumber,
                      driverName: assigned?.name,
                      orderDateLabel: o.createdAtLabel,
                    ),
                  );
                },
                icon: const Icon(Icons.star_border_rounded, size: 18),
                label: const Text('Beri Rating & Ulasan'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  foregroundColor: AppColors.purple,
                  side: const BorderSide(color: AppColors.purple),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ] else
              PrimaryButton(
                text: 'Beri Rating & Ulasan',
                icon: Icons.star_border_rounded,
                onPressed: () {
                  final assigned =
                      context.read<DriverProvider>().assignedDriverFor(o.id);
                  Navigator.pushNamed(
                    context,
                    AppRoutes.reviewForm,
                    arguments: ReviewFormArgs(
                      orderId: o.orderNumber,
                      driverName: assigned?.name,
                      orderDateLabel: o.createdAtLabel,
                    ),
                  );
                },
              ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _openTracking(completed: true),
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: const Text('Ringkasan Pesanan Selesai'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                foregroundColor: AppColors.purple,
                side: const BorderSide(color: AppColors.purple),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                final assigned =
                    context.read<DriverProvider>().assignedDriverFor(o.id);
                Navigator.pushNamed(
                  context,
                  AppRoutes.complaintForm,
                  arguments: ComplaintFormArgs(
                    orderId: o.orderNumber,
                    driverName: assigned?.name,
                    routeLabel: '${o.pickup} → ${o.destination}',
                    dateLabel: o.createdAtLabel,
                  ),
                );
              },
              icon: const Icon(Icons.announcement_outlined, size: 18),
              label: const Text('Ajukan Komplain'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                foregroundColor: AppColors.purple,
                side: const BorderSide(color: AppColors.purple),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                foregroundColor: AppColors.purple,
                side: const BorderSide(color: AppColors.purple),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: const Text('Kembali'),
            ),
          ] else
            PrimaryButton(
              text: 'Kembali',
              icon: null,
              onPressed: () => Navigator.pop(context),
            ),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.progress});
  final OrderProgress progress;

  static const _steps = [
    OrderProgress.waiting,
    OrderProgress.driverFound,
    OrderProgress.driverOnTheWay,
    OrderProgress.inProgress,
    OrderProgress.done,
  ];

  @override
  Widget build(BuildContext context) {
    final current = _steps.indexOf(progress);
    return Column(
      children: [
        for (var i = 0; i < _steps.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 20,
                  child: Column(children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i <= current
                            ? AppColors.orange
                            : AppColors.border,
                      ),
                    ),
                    if (i < _steps.length - 1)
                      Expanded(
                        child: Container(
                          width: 2,
                          color:
                              i < current ? AppColors.orange : AppColors.border,
                        ),
                      ),
                  ]),
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    _steps[i].label,
                    style: i == current
                        ? AppTextStyles.detailValue
                        : AppTextStyles.detailLabel.copyWith(
                            fontSize: 14,
                            color: i < current
                                ? AppColors.navy
                                : AppColors.gray),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}