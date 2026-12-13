import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/core/widgets/soft_button.dart';
import 'package:komah_project/features/driver_selection/providers/driver_provider.dart';
import 'package:komah_project/features/driver_selection/screens/driver_detail_screen.dart';
import 'package:komah_project/features/driver_selection/screens/driver_flow.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_route_card.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_state_view.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/main.dart';
import 'package:komah_project/models/order.dart';
import 'package:provider/provider.dart';

enum _SearchState { searching, notFound, error }

/// Layar 13 - Cari driver otomatis (dan 13b - tidak ada driver).
class DriverSearchingScreen extends StatefulWidget {
  const DriverSearchingScreen({super.key, required this.order});

  final Order order;

  @override
  State<DriverSearchingScreen> createState() => _DriverSearchingScreenState();
}

class _DriverSearchingScreenState extends State<DriverSearchingScreen> {
  _SearchState _state = _SearchState.searching;

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    setState(() => _state = _SearchState.searching);
    final provider = context.read<DriverProvider>();
    try {
      final driver = await provider.findNearestDriver();
      if (!mounted) return; // layar sudah ditutup saat mencari

      if (driver == null) {
        setState(() => _state = _SearchState.notFound);
        return;
      }
      final orderKey =
          '${widget.order.id ?? widget.order.orderNumber ?? '#KM-02418'}';
      final orderNumber =
          widget.order.orderNumber ?? '#KM-${widget.order.id ?? 0}';
      try {
        final notif = context.read<NotificationProvider>().addDriverFound(
          orderId: orderKey,
          orderNumber: orderNumber,
          driverName: driver.name,
          service: widget.order.service,
          etaText: driver.etaText,
        );
        notificationService.notifyDriverFoundAutomatically(
          context: context,
          orderId: orderKey,
          orderNumber: orderNumber,
          driverId: driver.id,
          driverName: driver.name,
          service: widget.order.service,
          etaText: driver.etaText,
          pickup: widget.order.pickup,
          destination: widget.order.destination,
          title: notif.title,
          body: notif.body,
        );
      } catch (_) {
        notificationService.notifyDriverFoundAutomatically(
          context: context,
          orderId: orderKey,
          orderNumber: orderNumber,
          driverId: driver.id,
          driverName: driver.name,
          service: widget.order.service,
          etaText: driver.etaText,
          pickup: widget.order.pickup,
          destination: widget.order.destination,
        );
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              DriverDetailScreen(order: widget.order, driver: driver),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _state = _SearchState.error);
    }
  }

  // FR-03: "Batalkan pesanan" membuka alur pembatalan Modul 1.
  void _onBottomTap(bool searching) {
    if (searching && widget.order.canCancel) {
      DriverFlow.cancelOrder(context, widget.order);
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final searching = _state == _SearchState.searching;

    return KomahScaffold(
      title: 'Cari driver',
      subtitle: 'Teman perjalanan kamu sedang dicari.',
      onBack: () => Navigator.maybePop(context),
      body: Column(
        children: [
          Expanded(child: searching ? _searchingBody() : _failedBody()),
          Padding(
            padding: AppSpacing.footerPadding,
            child: SoftButton(
              text: searching ? 'Batalkan pesanan' : 'Kembali ke Daftar Driver',
              onTap: () => _onBottomTap(searching),
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchingBody() {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: AppSpacing.emptyCopyPadding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: AppSizes.spinnerSize,
                    height: AppSizes.spinnerSize,
                    child: CircularProgressIndicator(
                      strokeWidth: AppSpacing.spinnerStroke,
                      color: AppColors.coral,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Mencari driver...', style: AppTextStyles.cardTitle),
                  const SizedBox(height: AppSpacing.xs6),
                  Text(
                    'Mohon tunggu sebentar, kami sedang mencarikan driver terdekat.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: AppSpacing.screenPadding,
          child: DriverRouteCard(order: widget.order),
        ),
      ],
    );
  }

  Widget _failedBody() {
    final isError = _state == _SearchState.error;
    return DriverStateMessage(
      icon: isError ? Icons.wifi_off_rounded : Icons.person_search_rounded,
      iconColor: isError ? AppColors.red : AppColors.purpleDark,
      iconBackground: isError ? AppColors.redSoft : AppColors.purpleSoft,
      title: isError ? 'Pencarian gagal' : 'Belum ada driver tersedia',
      message: isError
          ? 'Periksa koneksi internet kamu, lalu coba lagi.'
          : 'Coba lagi sebentar, atau pilih dari daftar driver.',
      buttonLabel: 'Cari Lagi',
      onPressed: _search,
    );
  }
}
