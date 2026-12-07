import 'dart:async';

import 'package:flutter/material.dart';
import 'package:komah_project/data/address_repository.dart';
import 'package:komah_project/models/favorite_address.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:komah_project/theme/app_colors.dart';
import 'package:komah_project/theme/app_spacing.dart';
import 'package:komah_project/theme/app_text_styles.dart';
import 'package:komah_project/widgets/address_modals.dart';
import 'package:komah_project/widgets/gradient_button.dart';
import 'package:komah_project/widgets/komah_widgets.dart';
import 'package:komah_project/widgets/state_views.dart';
import 'package:provider/provider.dart';

/// Rute: /alamat (25a, 25e–25g, 25i, 25j)
class AddressListScreen extends StatefulWidget {
  const AddressListScreen({super.key});

  @override
  State<AddressListScreen> createState() => _AddressListScreenState();
}

class _AddressListScreenState extends State<AddressListScreen> {
  FavoriteAddress? _deletedAddress;
  int? _deletedIndex;
  Timer? _bannerTimer;

  @override
  void dispose() {
    _bannerTimer?.cancel();
    super.dispose();
  }

  void _goToAdd() {
    context.read<AddressFormController>().reset();
    Navigator.of(context).pushNamed(AppRoutes.alamatTambah);
  }

  Future<void> _openActionSheet(FavoriteAddress address) async {
    final action = await showAddressActionSheet(context, address);
    if (!mounted || action == null) return;

    if (action == AddressAction.edit) {
      context.read<AddressFormController>().loadForEdit(address);
      Navigator.of(context).pushNamed(AppRoutes.alamatTambah);
      return;
    }

    if (address.isInUse) {
      await showAddressInUseDialog(context);
      return;
    }

    final confirmed = await showDeleteConfirmDialog(context, address);
    if (!mounted || !confirmed) return;

    final result = await Navigator.of(context).pushNamed(
      AppRoutes.alamatMenghapus,
      arguments: address,
    );
    if (!mounted) return;

    if (result is Map && result['address'] is FavoriteAddress && result['index'] is int) {
      _bannerTimer?.cancel();
      setState(() {
        _deletedAddress = result['address'] as FavoriteAddress;
        _deletedIndex = result['index'] as int;
      });
      _bannerTimer = Timer(const Duration(seconds: 6), () {
        if (!mounted) return;
        setState(() {
          _deletedAddress = null;
          _deletedIndex = null;
        });
      });
    }
  }

  Future<void> _undoDelete() async {
    final address = _deletedAddress;
    final index = _deletedIndex;
    if (address == null || index == null) return;
    _bannerTimer?.cancel();
    setState(() {
      _deletedAddress = null;
      _deletedIndex = null;
    });
    await context.read<AddressRepository>().restore(address, index);
  }

  Widget _buildAddButton({required bool useSafeBottom}) {
    final button = GradientButton(
      text: '+ Tambah Alamat',
      icon: Icons.arrow_forward_rounded,
      height: AppSpacing.kmButtonHeight,
      radius: AppSpacing.kmButtonRadius,
      softShadow: true,
      onPressed: _goToAdd,
    );
    if (!useSafeBottom) return button;
    return SafeArea(top: false, child: button);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<AddressRepository>();
    final items = repo.items;

    if (!repo.isLoaded) {
      return const KomahHeaderScaffold(
        title: 'Alamat Favorit',
        subtitle: 'Simpan alamat yang sering kamu tuju agar lebih cepat saat memesan.',
        bottomNavigationBar: BottomNavBar(currentIndex: 3),
        body: LoadingView(message: 'Memuat alamat...'),
      );
    }

    if (items.isEmpty) {
      return KomahHeaderScaffold(
        title: 'Alamat Favorit',
        subtitle: 'Simpan lokasi pilihanmu agar mudah dijangkau.',
        body: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            children: [
              if (_deletedAddress != null) ...[
                _DeletedUndoBanner(onUndo: _undoDelete),
                const SizedBox(height: 12),
              ],
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const PeachPinCircle(size: 112),
                      const SizedBox(height: 24),
                      Text(
                        'Belum ada alamat favorit',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.km(
                          size: 19,
                          weight: FontWeight.w800,
                          color: AppColors.kmInk,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Simpan alamat yang sering kamu tuju agar lebih cepat saat memesan.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.km(
                            size: 13,
                            height: 1.45,
                            color: AppColors.kmGrey,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _buildAddButton(useSafeBottom: true),
            ],
          ),
        ),
      );
    }

    return KomahHeaderScaffold(
      title: 'Alamat Favorit',
      subtitle: 'Simpan alamat yang sering kamu tuju agar lebih cepat saat memesan.',
      bottomNavigationBar: const BottomNavBar(currentIndex: 3),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              children: [
                if (_deletedAddress != null) ...[
                  _DeletedUndoBanner(onUndo: _undoDelete),
                  const SizedBox(height: 14),
                ],
                for (final address in items)
                  AddressCard(
                    address: address,
                    onMorePressed: () => _openActionSheet(address),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_deletedAddress == null) ...[
                  const InfoBox(
                    text: 'Alamat favorit akan tersimpan di akun kamu dan bisa digunakan saat membuat pesanan.',
                  ),
                  const SizedBox(height: 14),
                ],
                _buildAddButton(useSafeBottom: false),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeletedUndoBanner extends StatelessWidget {
  const _DeletedUndoBanner({required this.onUndo});
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.kmSuccessBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_rounded, size: 18, color: AppColors.kmSuccessFg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Alamat berhasil dihapus',
              style: AppTextStyles.km(
                size: 13,
                weight: FontWeight.w500,
                color: AppColors.kmSuccessText,
              ),
            ),
          ),
          TextButton(
            onPressed: onUndo,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Urungkan',
              style: AppTextStyles.km(
                size: 13,
                weight: FontWeight.w700,
                color: AppColors.kmUndoOrange,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
