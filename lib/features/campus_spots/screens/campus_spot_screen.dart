import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/info_box.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/campus_spots/models/campus_spot.dart';
import 'package:komah_project/features/campus_spots/models/spot_role.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:komah_project/features/campus_spots/widgets/category_chip_row.dart';
import 'package:komah_project/features/campus_spots/widgets/map_gps_actions.dart';
import 'package:komah_project/features/campus_spots/widgets/role_picker_sheet.dart';
import 'package:komah_project/features/campus_spots/widgets/selected_route_banner.dart';
import 'package:komah_project/features/campus_spots/widgets/spot_list_item.dart';
import 'package:komah_project/features/campus_spots/widgets/spot_not_found.dart';
import 'package:komah_project/features/campus_spots/widgets/spot_search_field.dart';
import 'package:komah_project/features/campus_spots/widgets/spot_section_header.dart';
import 'package:komah_project/features/favorite_address/screens/map_picker_screen.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/main.dart';
import 'package:komah_project/utils/location_helper.dart';
import 'package:provider/provider.dart';

class CampusSpotScreen extends StatefulWidget {
  const CampusSpotScreen({super.key});

  static const String routeName = '/campus-spots';

  @override
  State<CampusSpotScreen> createState() => _CampusSpotScreenState();
}

class _CampusSpotScreenState extends State<CampusSpotScreen> {
  static const String _infoCopy =
      'Titik populer memudahkan driver menemukanmu di area kampus.';

  late final TextEditingController _searchController;
  bool _locatingGps = false;

  @override
  void initState() {
    super.initState();
    final initialQuery = context.read<CampusSpotProvider>().query;
    _searchController = TextEditingController(text: initialQuery);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CampusSpotProvider>().loadSpots();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _iconForCategory(SpotCategory category) {
    switch (category) {
      case SpotCategory.fakultas:
        return Icons.account_balance_outlined;
      case SpotCategory.perpustakaan:
        return Icons.menu_book_outlined;
      case SpotCategory.kantin:
        return Icons.restaurant_outlined;
      case SpotCategory.gerbang:
        return Icons.location_on_outlined;
    }
  }

  void _handleClear(CampusSpotProvider provider) {
    _searchController.clear();
    provider.clearQuery();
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

  Future<SpotRole?> _askRole(BuildContext context, String locationName) {
    return showModalBottomSheet<SpotRole>(
      context: context,
      backgroundColor: AppColors.white,
      barrierColor: AppColors.sheetScrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheetTop)),
      ),
      builder: (sheetCtx) => RolePickerSheet(
        spotName: locationName,
        onPickupTap: () => Navigator.pop(sheetCtx, SpotRole.pickup),
        onDestinationTap: () => Navigator.pop(sheetCtx, SpotRole.destination),
      ),
    );
  }

  void _notifyIfFareChanged(BuildContext context, CampusSpotProvider provider) {
    final change = provider.consumeEstimateChange();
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

  Future<void> _openRolePicker(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final provider = context.read<CampusSpotProvider>();
    final selected = provider.selectedSpot;
    if (selected == null) return;

    final role = await _askRole(context, selected.name);
    if (!context.mounted || role == null) return;
    final result = provider.confirmRole(role);
    _notifyIfFareChanged(context, provider);
    Navigator.pop(context, result);
  }

  Future<void> _pickViaGps(BuildContext context) async {
    if (_locatingGps) return;
    FocusScope.of(context).unfocus();
    setState(() => _locatingGps = true);

    final res = await LocationHelper.getCurrentPosition();
    if (!context.mounted) return;
    if (res.status != LocationStatus.ok || res.position == null) {
      setState(() => _locatingGps = false);
      switch (res.status) {
        case LocationStatus.serviceDisabled:
          _showSnack(context, 'GPS belum aktif. Aktifkan lokasi terlebih dahulu.');
        case LocationStatus.denied:
        case LocationStatus.deniedForever:
          _showSnack(context, 'Izin lokasi diperlukan untuk memakai GPS.');
        case LocationStatus.error:
        case LocationStatus.ok:
          _showSnack(context, 'Gagal mendeteksi lokasi GPS saat ini.');
      }
      return;
    }

    final pos = res.position!;
    final rev = await LocationHelper.reverse(pos);
    if (!context.mounted) return;
    setState(() => _locatingGps = false);

    final role = await _askRole(context, rev.address);
    if (!context.mounted || role == null) return;
    final provider = context.read<CampusSpotProvider>();
    final result = provider.confirmCustomLocation(
          name: rev.address,
          role: role,
          source: 'gps',
          latitude: pos.latitude,
          longitude: pos.longitude,
          subtitle: res.isApproximate
              ? 'Lokasi jaringan saat ini'
              : 'Lokasi GPS saat ini',
        );
    _notifyIfFareChanged(context, provider);
    Navigator.pop(context, result);
  }

  Future<void> _pickViaMap(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await Navigator.pushNamed(context, MapPickerScreen.routeName);
    if (!context.mounted || picked is! Map) return;

    final rawAddress = picked['address'];
    if (rawAddress is! String || rawAddress.trim().isEmpty) return;

    final address = rawAddress.trim();
    final lat = (picked['latitude'] as num?)?.toDouble();
    final lng = (picked['longitude'] as num?)?.toDouble();
    final source = picked['source'] == 'gps' ? 'gps' : 'map_pin';

    final role = await _askRole(context, address);
    if (!context.mounted || role == null) return;
    final provider = context.read<CampusSpotProvider>();
    final result = provider.confirmCustomLocation(
          name: address,
          role: role,
          source: source,
          latitude: lat,
          longitude: lng,
          subtitle: source == 'gps' ? 'Lokasi GPS dari Peta' : 'Pin pada Peta',
        );
    _notifyIfFareChanged(context, provider);
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CampusSpotProvider>();
    final grouped = provider.groupedSpots;
    final categoryLabels = [
      'Semua',
      for (final category in SpotCategory.values) category.label,
    ];
    final activeCategoryIndex = provider.activeCategory == null
        ? 0
        : SpotCategory.values.indexOf(provider.activeCategory!) + 1;

    return KomahScaffold(
      title: 'Titik Populer Kampus',
      subtitle: 'Pilih lokasi jemput atau tujuan dengan cepat',
      showBrand: false,
      onBack: () => Navigator.maybePop(context),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: AppSpacing.listPadding,
            child: Column(
              children: [
                SpotSearchField(
                  controller: _searchController,
                  showClear: provider.hasQuery,
                  onChanged: provider.setQuery,
                  onClear: () => _handleClear(provider),
                ),
                const SizedBox(height: AppSpacing.md),
                CategoryChipRow(
                  labels: categoryLabels,
                  activeIndex: activeCategoryIndex,
                  onSelect: (index) {
                    final category =
                        index == 0 ? null : SpotCategory.values[index - 1];
                    provider.setCategory(category);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                MapGpsActions(
                  isLocatingGps: _locatingGps,
                  onUseGps: () => _pickViaGps(context),
                  onPickOnMap: () => _pickViaMap(context),
                ),
                if (provider.fareAlertMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  InfoBox(text: provider.fareAlertMessage!),
                ],
                if (provider.pickupSpot != null || provider.destinationSpot != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  SelectedRouteBanner(
                    pickupLabel: provider.pickupSpot?.name,
                    destinationLabel: provider.destinationSpot?.name,
                    distanceLabel: provider.currentEstimate?.formattedDistance,
                    durationLabel: provider.currentEstimate?.formattedDuration,
                    fareLabel: provider.currentEstimate?.formattedFare,
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: provider.isNotFound
                ? const Padding(
                    padding: AppSpacing.footerPadding,
                    child: Column(
                      children: [
                        Expanded(child: SpotNotFound()),
                        InfoBox(text: _infoCopy),
                      ],
                    ),
                  )
                : ListView(
                    padding: AppSpacing.footerPadding,
                    children: [
                      for (final entry in grouped.entries) ...[
                        SpotSectionHeader(title: entry.key.label),
                        for (final spot in entry.value)
                          SpotListItem(
                            icon: _iconForCategory(spot.category),
                            name: spot.name,
                            subtitle: spot.subtitle,
                            distanceLabel: spot.formattedDistance,
                            isSelected: provider.selectedSpot?.id == spot.id,
                            onTap: () => provider.selectSpot(spot),
                          ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      const InfoBox(text: _infoCopy),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ),
          ),
          Padding(
            padding: AppSpacing.footerPadding,
            child: GradientButton(
              text: 'Pilih Lokasi Ini',
              enabled: provider.canConfirm,
              onTap: () => _openRolePicker(context),
            ),
          ),
        ],
      ),
    );
  }
}
