import 'package:flutter/material.dart';

import '../models/order.dart';
import '../repositories/auth_repository.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/gradient_button.dart';

// [STATE] StatefulWidget: daftar pesanan perlu dimuat ulang
// setiap kali user kembali dari alur pemesanan.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // [NAVIGATION] Buka alur pemesanan. Setelah kembali (back),
  // setState membuat daftar pesanan dibaca ulang dari repository.
  Future<void> _goToSelectService() async {
    await Navigator.pushNamed(context, AppRoutes.selectService);
    if (mounted) setState(() {});
  }

  // [NAVIGATION] Buka detail pesanan. Mengirim: Order + penanda fromHome.
    Future<void> _openOrder(Order order) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.orderDetail,
      arguments: order,
    );
    if (mounted) setState(() {});
  }

  // Keluar: hapus sesi lalu kembali ke Login (fitur milik tim, dipertahankan).
  void _logout() {
    AuthRepository.instance.logout();
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthRepository.instance.currentUser;
    final orders = OrderRepository().orders;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontalPadding,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(onLogout: _logout),
              const SizedBox(height: AppSpacing.xl),
              _Greeting(name: user?.name ?? 'Mahasiswa'),
              const SizedBox(height: AppSpacing.lg),
              const _SearchBar(),
              const SizedBox(height: AppSpacing.lg),

              // [INPUT/EVENT] Tombol utama: memulai alur pemesanan.
              GradientButton(
                text: 'Pesan Sekarang',
                textStyle: AppTextStyles.buttonText,
                icon: Icons.arrow_forward_rounded,
                onPressed: _goToSelectService,
              ),
              const SizedBox(height: AppSpacing.xl),

              const _PromoBanner(),
              const SizedBox(height: AppSpacing.xl),

              const _ServiceShortcuts(),
              const SizedBox(height: AppSpacing.xl),

              _OrderList(orders: orders, onTap: _openOrder),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Header: logo + tombol keluar ──
class _Header extends StatelessWidget {
  const _Header({required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            // Logo dari aset. errorBuilder = cadangan jika file tidak ada.
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/logo_komah.png',
                width: 28,
                height: 28,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'K',
                    style: AppTextStyles.cardTitle
                        .copyWith(color: AppColors.white),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text('KOMAH',
                style: AppTextStyles.screenTitle.copyWith(fontSize: 20)),
          ],
        ),
        IconButton(
          tooltip: 'Keluar',
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded,
              color: AppColors.textPrimary),
        ),
      ],
    );
  }
}

// ── Sapaan: nama diambil dari user yang login ──
class _Greeting extends StatelessWidget {
  const _Greeting({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.softOrange,
          child: Icon(Icons.person, color: AppColors.primary),
        ),
        const SizedBox(width: AppSpacing.md),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hi, $name!',
                style: AppTextStyles.cardTitle.copyWith(fontSize: 18)),
            Text('Mau ke mana hari ini?', style: AppTextStyles.screenSubtitle),
          ],
        ),
      ],
    );
  }
}

// ── Kotak pencarian (hiasan, di luar scope fitur) ──
class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.only(left: AppSpacing.lg, right: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text('Mau pesan apa?', style: AppTextStyles.screenSubtitle),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.textPrimary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_forward_rounded,
                color: AppColors.white, size: 20),
          ),
        ],
      ),
    );
  }
}

// ── Banner promosi ──
class _PromoBanner extends StatelessWidget {
  const _PromoBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Text(
            'Antar-jemput kuliah,\nharganya ramah di kantong\nanak kos.',
            style: AppTextStyles.cardTitle
                .copyWith(color: AppColors.white, height: 1.4),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _BannerChip(icon: Icons.shield_outlined, label: 'Aman'),
              _BannerChip(icon: Icons.bolt, label: 'Cepat'),
              _BannerChip(
                  icon: Icons.location_on_outlined,
                  label: 'Khusus area kampus'),
            ],
          ),
        ],
      ),
    );
  }
}

class _BannerChip extends StatelessWidget {
  const _BannerChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFFFFD27A)),
          const SizedBox(width: 4),
          Text(label,
              style:
                  AppTextStyles.detailLabel.copyWith(color: AppColors.white)),
        ],
      ),
    );
  }
}

// ── Pintasan 3 jenis layanan (informasi saja) ──
class _ServiceShortcuts extends StatelessWidget {
  const _ServiceShortcuts();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: _ServiceCard(
            icon: Icons.two_wheeler,
            color: AppColors.softPurple,
            title: 'Antar-Orang',
            desc: 'Ke kelas, ke kos, ke tempat lain',
          ),
        ),
        SizedBox(width: AppSpacing.md),
        Expanded(
          child: _ServiceCard(
            icon: Icons.ramen_dining,
            color: AppColors.softOrange,
            title: 'Antar Makanan',
            desc: 'Dari kantin, kafe, atau tempat favorit',
          ),
        ),
        SizedBox(width: AppSpacing.md),
        Expanded(
          child: _ServiceCard(
            icon: Icons.inventory_2_outlined,
            color: AppColors.softOrange,
            title: 'Antar Barang',
            desc: 'Dokumen, paket, atau barang lainnya',
          ),
        ),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.desc,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(title,
              textAlign: TextAlign.center,
              style: AppTextStyles.fieldLabel.copyWith(fontSize: 12)),
          const SizedBox(height: 2),
          Text(desc,
              textAlign: TextAlign.center,
              style: AppTextStyles.detailLabel.copyWith(fontSize: 10)),
        ],
      ),
    );
  }
}

// ── Daftar pesanan: dibaca dari OrderRepository, terbaru di atas ──
class _OrderList extends StatelessWidget {
  const _OrderList({required this.orders, required this.onTap});

  final List<Order> orders;
  final ValueChanged<Order> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pesanan Saya',
            style: AppTextStyles.fieldLabel.copyWith(fontSize: 15)),
        const SizedBox(height: AppSpacing.md),

        // [FEEDBACK] Pesan kosong jika belum ada pesanan.
        if (orders.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child:               Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Pesanan Saya',
                      style: AppTextStyles.fieldLabel.copyWith(fontSize: 15)),
                  TextButton(
                    onPressed: () async {
                      await Navigator.pushNamed(context, AppRoutes.orders);
                      if (mounted) setState(() {});
                    },
                    child: const Text('Lihat Semua >'),
                  ),
                ],
              ),
              _OrderList(
                title: 'Pesanan Aktif',
                emptyText: 'Belum ada pesanan aktif.',
                orders: active.take(2).toList(),
                onTap: _openOrder,
              ),
          )
        else
          for (final order in orders) ...[
            _OrderCard(order: order, onTap: () => onTap(order)),
            const SizedBox(height: AppSpacing.md),
          ],
      ],
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // [INPUT/EVENT] Tekan kartu -> lihat detail pesanan ini.
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.softOrange,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.two_wheeler, color: AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.orderNumber ?? '-',
                      style:
                          AppTextStyles.detailValue.copyWith(fontSize: 14)),
                  Text(order.service, style: AppTextStyles.screenSubtitle),
                  Text(order.createdAtLabel,
                      style: AppTextStyles.detailLabel),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.softOrange,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Text(
                'Menunggu',
                style: AppTextStyles.fieldLabel
                    .copyWith(color: AppColors.primary, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}