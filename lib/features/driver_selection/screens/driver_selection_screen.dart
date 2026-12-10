import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/driver_selection/providers/driver_provider.dart';
import 'package:komah_project/features/driver_selection/screens/driver_detail_screen.dart';
import 'package:komah_project/features/driver_selection/screens/driver_favorite_screen.dart';
import 'package:komah_project/features/driver_selection/screens/driver_flow.dart';
import 'package:komah_project/features/driver_selection/screens/driver_searching_screen.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_list_card.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_panel.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_route_card.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_state_view.dart';
import 'package:komah_project/features/favorite_address/widgets/step_progress_bar.dart';
import 'package:komah_project/models/order.dart';
import 'package:provider/provider.dart';

/// Layar 14a - Pilih driver (memuat, kosong, gagal).
/// Dibuka lewat `AppRoutes.driverSelection` dengan argument [Order].
/// Saat ditutup, mengembalikan [Order] terbaru (mis. setelah diubah).
class DriverSelectionScreen extends StatefulWidget {
  const DriverSelectionScreen({super.key, required this.order});

  static const String routeName = driverSelectionRoute;

  final Order order;

  @override
  State<DriverSelectionScreen> createState() => _DriverSelectionScreenState();
}

class _DriverSelectionScreenState extends State<DriverSelectionScreen> {
  late Order _order = widget.order;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<DriverProvider>().loadDrivers();
    });
  }

  void _push(Widget screen) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
  }

  // FR-02: hanya bisa selama pesanan belum diterima driver.
  Future<void> _editOrder() async {
    final edited = await DriverFlow.editOrder(context, _order);
    if (!mounted || edited == null) return;
    setState(() => _order = edited);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DriverProvider>();
    final state = provider.state;
    final loaded = state == DriverLoadState.loaded;
    final showBottom = loaded || state == DriverLoadState.loading;

    // Kembalikan Order terbaru ke layar pemanggil saat tombol kembali ditekan.
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.pop(context, _order);
      },
      child: KomahScaffold(
        title: 'Pilih driver',
        subtitle: 'Temukan teman perjalanan yang pas.',
        onBack: () => Navigator.maybePop(context),
        progressWidget: const StepProgressBar(currentStep: 1, totalSteps: 4),
        body: Column(
          children: [
            Expanded(child: _content(provider)),
            if (showBottom)
              Padding(
                padding: AppSpacing.footerPadding,
                child: GradientButton(
                  text: 'Carikan Driver Otomatis',
                  trailingIcon: Icons.search_rounded,
                  enabled: loaded,
                  onTap: loaded
                      ? () => _push(DriverSearchingScreen(order: _order))
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _routeCard() => DriverRouteCard(
    order: _order,
    onChange: _order.canEdit ? _editOrder : null,
  );

  Widget _content(DriverProvider provider) {
    switch (provider.state) {
      case DriverLoadState.error:
        return _withRoute(
          DriverStateMessage(
            icon: Icons.wifi_off_rounded,
            iconColor: AppColors.red,
            iconBackground: AppColors.redSoft,
            title: 'Daftar driver gagal dimuat',
            message: 'Periksa koneksi internet kamu, lalu coba lagi.',
            buttonLabel: 'Coba Lagi',
            onPressed: provider.loadDrivers,
          ),
        );
      case DriverLoadState.empty:
        return _withRoute(
          DriverStateMessage(
            icon: Icons.person_search_rounded,
            title: 'Belum ada driver tersedia',
            message: 'Coba lagi sebentar, atau cari driver otomatis.',
            buttonLabel: 'Cari Lagi',
            onPressed: provider.loadDrivers,
          ),
        );
      case DriverLoadState.loading:
      case DriverLoadState.loaded:
        return ListView(
          padding: AppSpacing.listPadding,
          children: [
            _routeCard(),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Daftar Driver', style: AppTextStyles.cardTitle),
                GestureDetector(
                  onTap: () => _push(DriverFavoriteScreen(order: _order)),
                  behavior: HitTestBehavior.opaque,
                  child: DriverChip(
                    label: '♥ Favorit (${provider.favorites.length})',
                    background: AppColors.redSoft,
                    textStyle: AppTextStyles.chipGreen.copyWith(
                      color: AppColors.red,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.smd),
            if (provider.state == DriverLoadState.loading)
              const DriverSkeletonList()
            else
              for (final driver in provider.drivers)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.smd),
                  child: DriverListCard(
                    driver: driver,
                    isFavorite: provider.isFavorite(driver.id),
                    onDetail: () => _push(
                      DriverDetailScreen(order: _order, driver: driver),
                    ),
                    onToggleFavorite: () => provider.toggleFavorite(driver.id),
                  ),
                ),
          ],
        );
    }
  }

  /// Kartu rute di atas, state (kosong / gagal) di tengah.
  Widget _withRoute(Widget stateView) {
    return Column(
      children: [
        Padding(padding: AppSpacing.listPadding, child: _routeCard()),
        Expanded(child: stateView),
      ],
    );
  }
}
