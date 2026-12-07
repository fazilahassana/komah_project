import 'dart:async';

import 'package:flutter/material.dart';
import 'package:komah_project/data/address_repository.dart';
import 'package:komah_project/models/favorite_address.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:komah_project/theme/app_colors.dart';
import 'package:komah_project/theme/app_spacing.dart';
import 'package:komah_project/theme/app_text_styles.dart';
import 'package:komah_project/widgets/gradient_button.dart';
import 'package:komah_project/widgets/komah_widgets.dart';
import 'package:provider/provider.dart';

/// Rute: /alamat/menyimpan (25c)
class SavingScreen extends StatefulWidget {
  const SavingScreen({super.key});

  @override
  State<SavingScreen> createState() => _SavingScreenState();
}

class _SavingScreenState extends State<SavingScreen> {
  bool _started = false; // mencegah penyimpanan dipanggil dua kali

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  /// Penyimpanan asynchronous: jeda 2 detik, simpan/perbarui, lalu pindah layar.
  Future<void> _run() async {
    if (_started || !mounted) return;
    _started = true;
    final form = context.read<AddressFormController>();
    final repo = context.read<AddressRepository>();
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final isEditing = form.isEditing;
    form.setLoading();
    try {
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      final address = form.buildAddress();
      if (isEditing) {
        await repo.update(address);
      } else {
        await repo.add(address);
      }
      if (!mounted) return;
      form.setSuccess();
      nav.pushReplacementNamed(AppRoutes.alamatBerhasil, arguments: address);
    } catch (_) {
      if (!mounted) return;
      form.setError('Gagal menyimpan alamat. Silakan coba lagi.');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Gagal menyimpan alamat. Silakan coba lagi.',
              style: AppTextStyles.km(size: 13, color: Colors.white)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade600,
        ));
      nav.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: KomahHeaderScaffold(
        title: 'Menyimpan Alamat',
        subtitle: 'Sebentar, permintaanmu sedang diproses.',
        onBack: () {},
        body: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            children: [
              const Spacer(),
              const KomahLoadingRing(size: 52),
              const SizedBox(height: 22),
              Text(
                'Menyimpan alamat...',
                textAlign: TextAlign.center,
                style: AppTextStyles.km(
                  size: 19,
                  weight: FontWeight.w800,
                  color: AppColors.kmInk,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Alamat favoritmu sedang disimpan.',
                textAlign: TextAlign.center,
                style: AppTextStyles.km(
                  size: 13,
                  color: AppColors.kmGrey,
                ),
              ),
              const SizedBox(height: 28),
              const InfoBox(
                text: 'Jangan keluar dari halaman ini sampai proses selesai.',
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rute: /alamat/menghapus (25h)
class DeletingScreen extends StatefulWidget {
  const DeletingScreen({super.key});

  @override
  State<DeletingScreen> createState() => _DeletingScreenState();
}

class _DeletingScreenState extends State<DeletingScreen> {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    if (_started || !mounted) return;
    _started = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    final nav = Navigator.of(context);
    if (args is! FavoriteAddress) {
      nav.pop();
      return;
    }

    final repo = context.read<AddressRepository>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (!mounted) return;
      final deleted = await repo.deleteById(args.id);
      if (!mounted) return;
      if (deleted == null) {
        nav.pop();
        return;
      }
      nav.pop({'address': deleted.item, 'index': deleted.index});
    } catch (_) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text('Gagal menghapus alamat. Silakan coba lagi.',
              style: AppTextStyles.km(size: 13, color: Colors.white)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade600,
        ));
      nav.pop(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: KomahHeaderScaffold(
        title: 'Menghapus Alamat',
        subtitle: 'Sebentar, permintaanmu sedang diproses.',
        onBack: () {},
        body: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            children: [
              const Spacer(),
              const KomahLoadingRing(size: 52),
              const SizedBox(height: 22),
              Text(
                'Menghapus alamat...',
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
                  'Mohon tunggu sebentar, alamat favorit kamu sedang dihapus.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.km(
                    size: 13,
                    height: 1.4,
                    color: AppColors.kmGrey,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const InfoBox(
                text: 'Jangan keluar dari halaman ini sampai proses selesai.',
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kembali ke daftar alamat tanpa meninggalkan layar loading di stack.
void _popToList(NavigatorState nav) {
  var found = false;
  nav.popUntil((r) {
    if (r.settings.name == AppRoutes.alamat) {
      found = true;
      return true;
    }
    return r.isFirst;
  });
  if (!found) nav.pushNamed(AppRoutes.alamat);
}

/// Rute: /alamat/berhasil (25d)
class SaveSuccessScreen extends StatelessWidget {
  const SaveSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final repo = context.read<AddressRepository>();
    // Argumen aman: jika tidak valid, pakai alamat terakhir dari repository.
    final FavoriteAddress? address =
        args is FavoriteAddress ? args : (repo.items.isNotEmpty ? repo.items.last : null);
    final nav = Navigator.of(context);
    final detailText = (address == null || address.detail.trim().isEmpty)
        ? 'Tidak ada detail tambahan'
        : address.detail;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _popToList(nav);
      },
      child: KomahHeaderScaffold(
        title: 'Alamat Tersimpan',
        subtitle: 'Siap dipakai untuk perjalanan berikutnya.',
        currentStep: 2,
        totalSteps: 2,
        onBack: () => _popToList(nav),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
            child: Column(
              children: [
                const PeachPinCircle(size: 96, showCheckBadge: true),
                const SizedBox(height: 20),
                Text(
                  'Alamat Berhasil\nDisimpan!',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.km(
                    size: 21,
                    weight: FontWeight.w800,
                    height: 1.25,
                    color: AppColors.kmInk,
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.kmBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SummaryField(
                        label: 'Label',
                        value: address?.label ?? '-',
                      ),
                      const SizedBox(height: 12),
                      _SummaryField(
                        label: 'Alamat Lengkap',
                        value: address?.fullAddress ?? '-',
                      ),
                      const SizedBox(height: 12),
                      _SummaryField(
                        label: 'Detail Lokasi',
                        value: detailText,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                GradientButton(
                  text: 'Kembali ke Alamat Favorit',
                  icon: Icons.arrow_forward_rounded,
                  height: AppSpacing.kmButtonHeight,
                  radius: AppSpacing.kmButtonRadius,
                  softShadow: true,
                  onPressed: () => _popToList(nav),
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: () {
                    context.read<AddressFormController>().reset();
                    _popToList(nav);
                    nav.pushNamed(AppRoutes.alamatTambah);
                  },
                  child: Text(
                    'Tambah Alamat Lain',
                    style: AppTextStyles.km(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: AppColors.kmInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryField extends StatelessWidget {
  const _SummaryField({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.km(
            size: 11,
            color: AppColors.kmGrey,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTextStyles.km(
            size: 13.5,
            weight: FontWeight.w600,
            color: AppColors.kmInk,
          ),
        ),
      ],
    );
  }
}
