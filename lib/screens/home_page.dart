import 'package:flutter/material.dart';
import 'package:komah_project/features/campus_spots/models/campus_spot.dart';
import 'package:komah_project/features/campus_spots/models/spot_role.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:provider/provider.dart';

import '../data/service_catalog.dart';
import '../repositories/auth_repository.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/gradient_button.dart';
import '../widgets/info_banner.dart';
import '../widgets/status_badge.dart';

// [STATE] StatefulWidget: kartu pesanan dibaca ulang setiap kembali ke Beranda.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // [NAVIGATION] Buka halaman lain, lalu muat ulang saat kembali.
    bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // [ASYNC] Ambil pesanan dari server, lalu perbarui tampilan.
  Future<void> _load() async {
    setState(() {
      _loading = OrderRepository().orders.isEmpty; // spinner hanya saat kosong
      _error = null;
    });
    try {
      await OrderRepository().loadOrders();
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) setState(() => _loading = false);
  }
  Future<void> _go(String route, {Object? args}) async {
    await Navigator.pushNamed(context, route, arguments: args);
        if (mounted) _load();
  }

  Future<void> _openCampusSpots() async {
    context.read<CampusSpotProvider>().resetBrowsingState();
    final result = await Navigator.pushNamed(context, AppRoutes.campusSpots);
    if (!mounted || result is! LocationSelectionResult) return;
    final msg = result.role == SpotRole.pickup
        ? 'Lokasi jemput diatur ke ${result.spot.name}'
        : 'Tujuan diatur ke ${result.spot.name}';
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
      ));
  }

  void _logout() {
    AuthRepository.instance.logout();
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthRepository.instance.currentUser;
    final orders = OrderRepository().orders;
    final latest = orders.isEmpty ? null : orders.first;

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const AppBottomNav(current: 0),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontalPadding,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/images/logo_komah.png',
                        width: 32,
                        height: 32,
                        errorBuilder: (_, __, ___) => Container(
                          width: 32,
                          height: 32,
                          color: AppColors.primary,
                          alignment: Alignment.center,
                          child: Text('K',
                              style: AppTextStyles.cardTitle
                                  .copyWith(color: AppColors.white)),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text('KOMAH',
                        style:
                            AppTextStyles.screenTitle.copyWith(fontSize: 20)),
                  ]),
                  Row(children: [
                    IconButton(
                      tooltip: 'Notifikasi',
                      onPressed: () => _go(AppRoutes.notifications),
                      icon: const Icon(Icons.notifications_none_rounded,
                          color: AppColors.textPrimary),
                    ),
                    IconButton(
                      tooltip: 'Keluar',
                      onPressed: _logout,
                      icon: const Icon(Icons.logout_rounded,
                          color: AppColors.textPrimary),
                    ),
                  ]),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Sapaan (nama dari akun yang login) ──
              Row(children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.softOrange,
                  child: Icon(Icons.person, color: AppColors.primary),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hi, ${user?.name ?? 'Mahasiswa'}!',
                          style: AppTextStyles.cardTitle
                              .copyWith(fontSize: 18)),
                      Text('Mau ke fakultas mana hari ini?',
                          style: AppTextStyles.screenSubtitle),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: AppSpacing.lg),

              // ── Saldo (STATIS: modul pembayaran dikerjakan terpisah) ──
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(children: [
                  const Icon(Icons.account_balance_wallet_outlined,
                      color: AppColors.brandPurple),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SALDO KOMAHPAY',
                            style: AppTextStyles.detailLabel),
                        Text('Rp 38.500',
                            style: AppTextStyles.screenTitle
                                .copyWith(fontSize: 20)),
                      ],
                    ),
                  ),
                  Text('Top Up',
                      style: AppTextStyles.fieldLabel
                          .copyWith(color: AppColors.primary)),
                ]),
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Search (membuka Titik Populer Kampus) ──
              InkWell(
                borderRadius: BorderRadius.circular(26),
                onTap: _openCampusSpots,
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.only(left: AppSpacing.lg, right: 6),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(children: [
                    const Icon(Icons.search, color: AppColors.textSecondary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text('Mau pesan apa? Ketik tujuan',
                          style: AppTextStyles.screenSubtitle),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                          color: AppColors.brandPurple, shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_forward_rounded,
                          color: AppColors.white, size: 20),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Banner + tombol Pesan Sekarang ──
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2E1F66), Color(0xFF4A2A6B), Color(0xFFB5654F)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Khusus Mahasiswa',
                        style: AppTextStyles.detailLabel
                            .copyWith(color: AppColors.white)),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Antar-jemput kuliah,\nharganya ramah di\nkantong anak kos.',
                      style: AppTextStyles.screenTitle
                          .copyWith(color: AppColors.white, fontSize: 22),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    // [INPUT/EVENT] Memulai alur pemesanan.
                    GradientButton(
                      text: 'Pesan Sekarang',
                      textStyle: AppTextStyles.buttonText,
                      icon: Icons.arrow_forward_rounded,
                      onPressed: () => _go(AppRoutes.selectService),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // ── Layanan Kampus: langsung membuka form layanan itu ──
              Text('Layanan Kampus', style: AppTextStyles.cardTitle),
              const SizedBox(height: AppSpacing.md),
              Row(children: [
                for (final s in const [
                  'Antar Orang',
                  'Antar Makanan',
                  'Antar Barang'
                ]) ...[
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _go(AppRoutes.orderForm, args: s),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md, horizontal: 4),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.softOrange,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(serviceIcon(s),
                                color: AppColors.primary),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(s,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.fieldLabel
                                  .copyWith(fontSize: 12)),
                        ]),
                      ),
                    ),
                  ),
                  if (s != 'Antar Barang') const SizedBox(width: AppSpacing.md),
                ],
              ]),
              const SizedBox(height: AppSpacing.xl),

              // ── Pintasan Fitur Lainnya (Alamat Favorit, Titik Populer, Lacak) ──
              Text('Fitur Lainnya', style: AppTextStyles.cardTitle),
              const SizedBox(height: AppSpacing.md),
              Row(children: [
                for (final item in [
                  (
                    'Alamat Favorit',
                    Icons.location_on_outlined,
                    () => _go(AppRoutes.favoriteAddresses),
                  ),
                  (
                    'Titik Populer',
                    Icons.explore_outlined,
                    _openCampusSpots,
                  ),
                  (
                    'Lacak Pesanan',
                    Icons.route_rounded,
                    () => _go(AppRoutes.orderHistory),
                  ),
                ]) ...[
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: item.$3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md, horizontal: 4),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.softPurple,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(item.$2, color: AppColors.brandPurple),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(item.$1,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.fieldLabel
                                  .copyWith(fontSize: 12)),
                        ]),
                      ),
                    ),
                  ),
                  if (item.$1 != 'Lacak Pesanan')
                    const SizedBox(width: AppSpacing.md),
                ],
              ]),
              const SizedBox(height: AppSpacing.xl),

              // ── Pesanan Terakhir (data nyata dari repository) ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Pesanan Terakhir', style: AppTextStyles.cardTitle),
                  GestureDetector(
                    onTap: () => _go(AppRoutes.orders),
                    child: Text('Lihat Semua >',
                        style: AppTextStyles.fieldLabel
                            .copyWith(color: AppColors.primary)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              // [FEEDBACK] Pesan kosong jika belum ada pesanan.
                            if (_loading)
                const Center(
                    child: Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: CircularProgressIndicator(color: AppColors.primary),
                ))
              else if (_error != null)
                Column(children: [
                  Text(_error!, style: AppTextStyles.errorText),
                  TextButton(onPressed: _load, child: const Text('Coba Lagi')),
                ])
              else if (latest == null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Text('Belum ada pesanan.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.screenSubtitle),
                )
              else
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _go(AppRoutes.orderDetail, args: latest),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(serviceIcon(latest.service),
                              color: AppColors.primary),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(latest.orderNumber ?? '-',
                                    style: AppTextStyles.detailLabel),
                                Text(latest.service,
                                    style: AppTextStyles.cardTitle),
                                Text(latest.createdAtLabel,
                                    style: AppTextStyles.detailLabel),
                              ],
                            ),
                          ),
                          StatusBadge(progress: latest.progress),
                        ]),
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(children: [
                            Expanded(
                              child: Text(
                                  '${latest.pickup}  →  ${latest.destination}',
                                  style: AppTextStyles.fieldLabel
                                      .copyWith(fontSize: 12)),
                            ),
                            Text(rupiah(latest.total),
                                style: AppTextStyles.detailValue
                                    .copyWith(fontSize: 13)),
                          ]),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),

              const InfoBanner(
                text: 'Jam sibuk pergantian kelas! Driver tersebar di '
                    'koridor fakultas untuk penjemputan tanpa antre.',
              ),
              const SizedBox(height: AppSpacing.xl),

              // ── Kantin Favorit (STATIS, hiasan) ──
              Text('Kantin Favorit Kampus', style: AppTextStyles.cardTitle),
              const SizedBox(height: AppSpacing.md),
              Row(children: [
                for (final k in const [
                  ('Ayam Geprek Bu Sri', 'Rp 12.000'),
                  ('Kopi Toga & Roti', 'Rp 10.000'),
                ]) ...[
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.restaurant,
                              color: AppColors.primary),
                          const SizedBox(height: AppSpacing.sm),
                          Text(k.$1,
                              style: AppTextStyles.fieldLabel
                                  .copyWith(fontSize: 12)),
                          Text(k.$2,
                              style: AppTextStyles.detailValue
                                  .copyWith(fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                  if (k.$1 == 'Ayam Geprek Bu Sri')
                    const SizedBox(width: AppSpacing.md),
                ],
              ]),
            ],
          ),
        ),
      ),
    );
  }
}