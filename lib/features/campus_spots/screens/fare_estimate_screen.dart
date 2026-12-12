import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/info_box.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/campus_spots/models/fare_estimate.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:komah_project/features/campus_spots/widgets/category_chip_row.dart';
import 'package:komah_project/features/campus_spots/widgets/fare_breakdown_card.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/main.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

class FareEstimateScreen extends StatelessWidget {
  const FareEstimateScreen({
    super.key,
    this.initialNotice,
  });

  static const String routeName = '/fare-estimate';

  static const List<String> _services = [
    'Antar Orang',
    'Antar Makanan',
    'Antar Barang',
  ];

  final FareEstimateNotice? initialNotice;

  void _onSelectService(BuildContext context, int index) {
    final chosen = _services[index];
    final spotProvider = context.read<CampusSpotProvider>();
    final change = spotProvider.changeServiceForEstimate(chosen);
    if (change == null) return;

    try {
      final created = context.read<NotificationProvider>().addFareEstimateChanged(
            pickup: change.current.pickupName,
            destination: change.current.destinationName,
            oldFare: change.previousFare,
            newFare: change.current.estimatedFare,
            distanceKm: change.current.distanceKm,
            service: change.current.service,
          );
      notificationService.showLocalNotificationBanner(
        context: context,
        title: created.title,
        body: created.body,
        type: 'fareEstimateChanged',
        payload: {
          'type': 'fareEstimateChanged',
          'pickup': change.current.pickupName,
          'destination': change.current.destinationName,
          'service': change.current.service,
          'distanceKm': '${change.current.distanceKm}',
          'oldFare': '${change.previousFare}',
          'newFare': '${change.current.estimatedFare}',
        },
      );
    } catch (_) {
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CampusSpotProvider>();
    final estimate = provider.currentEstimate;
    final notice = initialNotice ?? provider.activeFareNotice;

    final pickupLabel = estimate?.pickupName ??
        notice?.pickup ??
        provider.pickupSpot?.name ??
        'Fakultas Teknologi Informasi';
    final destinationLabel = estimate?.destinationName ??
        notice?.destination ??
        provider.destinationSpot?.name ??
        'Perpustakaan Pusat';
    final serviceLabel = estimate?.service ?? notice?.service ?? provider.activeService;
    final distanceKm = estimate?.distanceKm ?? notice?.distanceKm ?? 1.2;
    final durationMinutes = estimate?.durationMinutes ?? notice?.durationMinutes ?? 5;
    final totalFare = estimate?.estimatedFare ?? notice?.newFare ?? 8000;
    final resolved = FareEstimateNotice(
      pickup: pickupLabel,
      destination: destinationLabel,
      service: serviceLabel,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      oldFare: notice?.oldFare,
      newFare: totalFare,
    );

    final activeIndex = _services.indexOf(serviceLabel);

    return KomahScaffold(
      title: 'Estimasi Tarif',
      subtitle: 'Perkiraan jarak dan biaya sebelum pesan.',
      onBack: () => Navigator.maybePop(context),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                if (resolved.oldFare != null) ...[
                  FareChangeHighlightCard(
                    oldFareLabel: resolved.formattedOldFare,
                    newFareLabel: resolved.formattedNewFare,
                    differenceLabel: resolved.formattedDifference,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                CategoryChipRow(
                  labels: _services,
                  activeIndex: activeIndex < 0 ? 0 : activeIndex,
                  onSelect: (index) => _onSelectService(context, index),
                ),
                const SizedBox(height: AppSpacing.lg),
                FareRouteCard(
                  pickupLabel: resolved.pickup,
                  destinationLabel: resolved.destination,
                  onChangeLocation: () =>
                      Navigator.pushNamed(context, AppRoutes.campusSpots),
                ),
                const SizedBox(height: AppSpacing.lg),
                FareBreakdownCard(
                  distanceLabel: resolved.formattedDistance,
                  durationLabel: resolved.formattedDuration,
                  serviceLabel: resolved.service,
                  baseFareLabel: resolved.formattedBaseFare,
                  distanceFeeLabel: resolved.formattedDistanceFee,
                  totalFareLabel: resolved.formattedNewFare,
                ),
                const SizedBox(height: AppSpacing.lg),
                const InfoBox(
                  text:
                      'Estimasi tarif dihitung dari jarak rute dan jenis layanan. Tarif menyesuaikan otomatis saat lokasi jemput atau tujuan diubah.',
                ),
              ],
            ),
          ),
          Padding(
            padding: AppSpacing.footerPadding,
            child: GradientButton(
              text: 'Lanjut Buat Pesanan',
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.orderForm,
                arguments: resolved.service,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
