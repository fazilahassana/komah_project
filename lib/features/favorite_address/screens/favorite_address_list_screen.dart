import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/info_box.dart';
import 'package:komah_project/core/widgets/komah_bottom_nav.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/campus_spots/models/campus_spot.dart';
import 'package:komah_project/features/campus_spots/models/spot_role.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:komah_project/features/campus_spots/screens/campus_spot_screen.dart';
import 'package:komah_project/features/favorite_address/models/favorite_address.dart';
import 'package:komah_project/features/favorite_address/providers/favorite_address_provider.dart';
import 'package:komah_project/features/favorite_address/screens/address_form_screen.dart';
import 'package:komah_project/features/favorite_address/screens/deleting_address_screen.dart';
import 'package:komah_project/features/favorite_address/widgets/action_bottom_sheet.dart';
import 'package:komah_project/features/favorite_address/widgets/address_card.dart';
import 'package:komah_project/features/favorite_address/widgets/address_in_use_dialog.dart';
import 'package:komah_project/features/favorite_address/widgets/confirm_delete_dialog.dart';
import 'package:komah_project/features/favorite_address/widgets/empty_state.dart';
import 'package:komah_project/features/favorite_address/widgets/success_banner.dart';
import 'package:komah_project/features/order_tracking/screens/notification_screen.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

class FavoriteAddressListScreen extends StatefulWidget {
  const FavoriteAddressListScreen({super.key});

  static const String routeName = '/favorite-addresses';

  @override
  State<FavoriteAddressListScreen> createState() => _FavoriteAddressListScreenState();
}

class _FavoriteAddressListScreenState extends State<FavoriteAddressListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<FavoriteAddressProvider>().loadAddresses();
      }
    });
  }

  void _openAddForm(BuildContext context) {
    context.read<FavoriteAddressProvider>().prepareAdd();
    Navigator.pushNamed(context, AddressFormScreen.routeName);
  }

  Future<void> _openCampusSpots(BuildContext context) async {
    context.read<CampusSpotProvider>().resetBrowsingState();
    final result = await Navigator.pushNamed(context, CampusSpotScreen.routeName);
    if (!context.mounted || result is! LocationSelectionResult) return;
    final message = result.role == SpotRole.pickup
        ? 'Lokasi jemput diatur ke ${result.spot.name}'
        : 'Tujuan diatur ke ${result.spot.name}';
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

  String _campusSelectionSummary(CampusSpotProvider campusProvider) {
    final parts = <String>[];
    if (campusProvider.pickupSpot != null) {
      parts.add('Jemput: ${campusProvider.pickupSpot!.name}');
    }
    if (campusProvider.destinationSpot != null) {
      parts.add('Tujuan: ${campusProvider.destinationSpot!.name}');
    }
    return 'Titik kampus terpilih — ${parts.join(' | ')}';
  }

  Future<void> _openActionMenu(BuildContext context, FavoriteAddress address) async {
    final provider = context.read<FavoriteAddressProvider>();
    final navigator = Navigator.of(context);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      barrierColor: AppColors.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheetTop)),
      ),
      builder: (sheetCtx) => ActionBottomSheet(
        title: '${address.label} - ${address.fullAddress}',
        onCancel: () => Navigator.pop(sheetCtx),
        onEdit: () {
          Navigator.pop(sheetCtx);
          provider.prepareEdit(address);
          navigator.pushNamed(AddressFormScreen.routeName);
        },
        onDelete: () async {
          Navigator.pop(sheetCtx);
          await _confirmAndDelete(context, address);
        },
      ),
    );
  }

  Future<void> _confirmAndDelete(BuildContext context, FavoriteAddress address) async {
    final provider = context.read<FavoriteAddressProvider>();
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.scrim,
      builder: (dialogCtx) => ConfirmDeleteDialog(
        addressName: address.fullAddress,
        onCancel: () => Navigator.pop(dialogCtx, false),
        onConfirm: () => Navigator.pop(dialogCtx, true),
      ),
    );
    if (confirmed != true || !context.mounted) return;

    if (!provider.canDelete(address)) {
      await showDialog<void>(
        context: context,
        barrierColor: AppColors.scrim,
        builder: (inUseCtx) => AddressInUseDialog(
          onDismiss: () => Navigator.pop(inUseCtx),
        ),
      );
      return;
    }

    await navigator.pushNamed(
      DeletingAddressScreen.routeName,
      arguments: address,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FavoriteAddressProvider>();
    final campusProvider = context.watch<CampusSpotProvider>();
    final hasCampusSelection =
        campusProvider.pickupSpot != null || campusProvider.destinationSpot != null;

    if (provider.isEmpty) {
      return _EmptyAddressView(
        showBanner: provider.showDeletedBanner,
        onUndo: provider.undoDelete,
        onAddTap: () => _openAddForm(context),
        onCampusSpotsTap: () => _openCampusSpots(context),
      );
    }

    return KomahScaffold(
      title: 'Alamat Favorit',
      subtitle: 'Simpan alamat yang sering kamu tuju agar lebih cepat saat memesan.',
      onBack: () => Navigator.maybePop(context),
      onCampusSpotsTap: () => _openCampusSpots(context),
      onNotificationTap: () => Navigator.pushNamed(context, NotificationScreen.routeName),
      bottomNavigationBar: KomahBottomNav(
        onTap: (index) {
          if (index == 0) {
            Navigator.pushNamedAndRemoveUntil(
              context,
              AppRoutes.home,
              (route) => false,
            );
          } else if (index == 1) {
            Navigator.pushReplacementNamed(context, AppRoutes.orders);
          } else if (index == 3) {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, AppRoutes.profile);
            }
          } else if (index == 2) {
            ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    'Fitur ini dikerjakan modul lain.',
                    style: AppTextStyles.buttonPrimary,
                  ),
                  backgroundColor: AppColors.textTitle,
                  behavior: SnackBarBehavior.floating,
                ),
              );
          }
        },
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: AppSpacing.listPadding,
              children: [
                if (hasCampusSelection) ...[
                  InfoBox(text: _campusSelectionSummary(campusProvider)),
                  const SizedBox(height: AppSpacing.mlg),
                ],
                if (provider.showDeletedBanner) ...[
                  SuccessBanner(onUndo: provider.undoDelete),
                  const SizedBox(height: AppSpacing.mlg),
                ],
                for (final item in provider.addresses)
                  AddressCard(
                    label: item.label,
                    fullAddress: item.fullAddress,
                    onMoreTap: () => _openActionMenu(context, item),
                  ),
              ],
            ),
          ),
          Padding(
            padding: AppSpacing.footerPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!provider.showDeletedBanner) ...[
                  const InfoBox(
                    text:
                        'Alamat favorit akan tersimpan di akun kamu dan bisa digunakan saat membuat pesanan.',
                  ),
                  const SizedBox(height: AppSpacing.mlg),
                ],
                GradientButton(
                  text: '+ Tambah Alamat',
                  onTap: () => _openAddForm(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyAddressView extends StatelessWidget {
  const _EmptyAddressView({
    required this.showBanner,
    required this.onUndo,
    required this.onAddTap,
    required this.onCampusSpotsTap,
  });

  final bool showBanner;
  final VoidCallback onUndo;
  final VoidCallback onAddTap;
  final VoidCallback onCampusSpotsTap;

  @override
  Widget build(BuildContext context) {
    return KomahScaffold(
      title: 'Alamat Favorit',
      subtitle: 'Simpan lokasi pilihanmu agar mudah dijangkau.',
      onBack: () => Navigator.maybePop(context),
      onCampusSpotsTap: onCampusSpotsTap,
      onNotificationTap: () => Navigator.pushNamed(context, NotificationScreen.routeName),
      body: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          children: [
            if (showBanner) ...[
              SuccessBanner(onUndo: onUndo),
              const SizedBox(height: AppSpacing.md),
            ],
            const Expanded(child: EmptyState()),
            GradientButton(
              text: '+ Tambah Alamat',
              onTap: onAddTap,
            ),
          ],
        ),
      ),
    );
  }
}
