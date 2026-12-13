import 'package:flutter/material.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:provider/provider.dart';

import '../data/service_catalog.dart';
import '../models/order.dart';
import '../repositories/auth_repository.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/primary_button.dart';
import '../widgets/status_badge.dart';

// [STATE] StatefulWidget: pesanan dimuat dari server setiap kembali ke Beranda.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  // [ASYNC] Ambil pesanan dan status pembayaran dari server, lalu perbarui tampilan.
  Future<void> _load() async {
    setState(() {
      _loading = OrderRepository().orders.isEmpty; // spinner hanya saat kosong
      _error = null;
    });
    try {
      await Future.wait([
        OrderRepository().loadOrders(),
        context.read<PaymentProvider>().loadPayments(),
      ]);
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) setState(() => _loading = false);
  }

  // [NAVIGATION] Buka halaman lain, lalu muat ulang saat kembali.
  Future<void> _go(String route, {Object? args}) async {
    await Navigator.pushNamed(context, route, arguments: args);
    if (mounted) _load();
  }

  // Keluar: hapus sesi lalu kembali ke Login (fitur milik tim, dipertahankan).
  void _logout() {
    context.read<PaymentProvider>().resetSession();
    AuthRepository.instance.logout();
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthRepository.instance.currentUser;
    final orders = OrderRepository().orders;
    final latest = orders.isEmpty ? null : orders.first;
    final paymentHistory = context.watch<PaymentProvider>().paymentHistory;
    final latestPayment = paymentHistory.isEmpty ? null : paymentHistory.first;
    final hasUnread = context.watch<NotificationProvider>().hasUnread;
    
    return KomahHeaderPage(
      title: 'Hi, ${user?.name ?? 'Mahasiswa'}!',
      showBack: false,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: () => _go(AppRoutes.notifications),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_none_rounded,
                    color: AppColors.white),
                if (hasUnread)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                          color: AppColors.orange, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, color: AppColors.white),
          ),
        ],
      ),
      bottomNav: const AppBottomNav(current: 0),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Layanan ──
          Text('Mau ke mana hari ini?', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 14),
          for (final s in const [
            'Antar Orang',
            'Antar Makanan',
            'Antar Barang',
          ]) ...[
            _ServiceTile(
            service: s,
            // [INPUT/EVENT] Langsung buka form pesanan sesuai layanan.
            onTap: () => _go(AppRoutes.orderForm, args: s),
          ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),

          // ── Pesanan Terakhir (data nyata dari server) ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Pesanan Terakhir', style: AppTextStyles.sectionTitle),
              GestureDetector(
                onTap: () => _go(AppRoutes.orders),
                child: Text('Lihat Semua',
                    style: AppTextStyles.fieldLabel
                        .copyWith(color: AppColors.orange)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: AppColors.orange),
              ),
            )
          else if (_error != null)
            // [FEEDBACK] Gagal memuat dari server.
            Column(children: [
              Text(_error!, style: AppTextStyles.errorText),
              TextButton(onPressed: _load, child: const Text('Coba Lagi')),
            ])
          else if (latest == null)
            // [FEEDBACK] Belum ada pesanan.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.bgTint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Text('Belum ada pesanan.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.screenSubtitle),
            )
          else
            _LastOrderCard(
              order: latest,
              onTap: () => _go(AppRoutes.orderDetail, args: latest),
            ),
          const SizedBox(height: 18),

          // ── Riwayat Transaksi (Modul 4: FR-16) ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Riwayat Transaksi', style: AppTextStyles.sectionTitle),
              GestureDetector(
                onTap: () => _go(AppRoutes.paymentHistory),
                child: Text(
                  'Lihat Semua',
                  style: AppTextStyles.fieldLabel.copyWith(
                    color: AppColors.orange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _HomeTransactionCard(
            record: latestPayment,
            totalCount: paymentHistory.length,
            onTap:
                () =>
                    latestPayment != null
                        ? _go(AppRoutes.paymentDetail, args: latestPayment)
                        : _go(AppRoutes.paymentHistory),
          ),
          const SizedBox(height: 16),
          // ── Akses Cepat Modul Lainnya: Titik Populer Kampus, Estimasi Tarif & Alamat Favorit ──
          Text('Akses Cepat Kampus', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickModuleCard(
                  icon: Icons.explore_outlined,
                  title: 'Titik Populer',
                  subtitle: 'Lokasi kampus & peta',
                  onTap: () => _go(AppRoutes.campusSpots),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickModuleCard(
                  icon: Icons.price_change_outlined,
                  title: 'Estimasi Tarif',
                  subtitle: 'Cek biaya perjalanan',
                  onTap: () => _go(AppRoutes.fareEstimate),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickModuleCard(
                  icon: Icons.bookmark_outline_rounded,
                  title: 'Alamat Favorit',
                  subtitle: 'Kelola lokasi tersimpan',
                  onTap: () => _go(AppRoutes.favoriteAddresses),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickModuleCard(
                  icon: Icons.receipt_long_outlined,
                  title: 'Riwayat Transaksi',
                  subtitle: 'Bukti & struk bayar',
                  onTap: () => _go(AppRoutes.paymentHistory),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // ── Akses Modul 5: Pusat Bantuan (Ulasan, Komplain & Keselamatan) ──
          InkWell(
            onTap: () => _go(AppRoutes.helpCenter),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.infoBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.verified_user_outlined,
                      size: 24,
                      color: AppColors.purple,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pusat Bantuan',
                          style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ulasan, komplain, kontak darurat & bagikan perjalanan',
                          style: AppTextStyles.detailLabel,
                        ),
                      ],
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
      ),
      // [INPUT/EVENT] Tombol utama: memulai alur pemesanan.
      bottom: PrimaryButton(
        text: 'Pesan Sekarang',
        onPressed: () => _go(AppRoutes.selectService),
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.service, required this.onTap});
  final String service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.peach,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(serviceIcon(service),
                  size: 24, color: AppColors.purple),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(service,
                      style: AppTextStyles.cardTitle.copyWith(fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(serviceDescription(service),
                      style: AppTextStyles.detailLabel),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LastOrderCard extends StatelessWidget {
  const _LastOrderCard({required this.order, required this.onTap});
  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.peach,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(serviceIcon(order.service),
                      size: 22, color: AppColors.purple),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.orderNumber ?? '-',
                          style: AppTextStyles.detailLabel),
                      Text(order.service,
                          style:
                              AppTextStyles.cardTitle.copyWith(fontSize: 15)),
                    ],
                  ),
                ),
                StatusBadge(progress: order.progress),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${order.pickup}  →  ${order.destination}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.screenSubtitle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(rupiah(order.total),
                    style: AppTextStyles.detailValue
                        .copyWith(color: AppColors.orange)),
              ],
            ),
            const SizedBox(height: 2),
            Text(order.createdAtLabel, style: AppTextStyles.detailLabel),
          ],
        ),
      ),
    );
  }
}

class _QuickModuleCard extends StatelessWidget {
  const _QuickModuleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.peach,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: AppColors.purple),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardTitle.copyWith(fontSize: 13.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.detailLabel.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeTransactionCard extends StatelessWidget {
  const _HomeTransactionCard({
    required this.record,
    required this.totalCount,
    required this.onTap,
  });

  final PaymentRecord? record;
  final int totalCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final item = record;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child:
            item == null
                ? Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.infoBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.receipt_long_outlined,
                        color: AppColors.purple,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lihat Riwayat Transaksi',
                            style: AppTextStyles.cardTitle.copyWith(
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Cek struk pembayaran, status lunas, dan bukti foto.',
                            style: AppTextStyles.detailLabel,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.purple,
                    ),
                  ],
                )
                : Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color:
                            item.isQris
                                ? AppColors.infoBg
                                : AppColors.successSurface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        item.isQris
                            ? Icons.qr_code_2_rounded
                            : Icons.payments_outlined,
                        color:
                            item.isQris
                                ? AppColors.purple
                                : AppColors.success,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.orderId} • ${item.fullMethodLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.cardTitle.copyWith(
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.paymentCode} • ${item.formattedDateTime}'
                            '${totalCount > 1 ? ' ($totalCount transaksi)' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.detailLabel,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          item.formattedAmount,
                          style: AppTextStyles.detailValue.copyWith(
                            color: AppColors.orange,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.successSurface,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            item.hasProof ? 'Lunas • Bukti' : 'Lunas',
                            style: AppTextStyles.detailLabel.copyWith(
                              fontSize: 10.5,
                              color: AppColors.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
      ),
    );
  }
}