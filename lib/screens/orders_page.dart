import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/service_catalog.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/status_badge.dart';

// "Hari ini, 09.20 WIB" / "Kemarin, ..." / "5 Okt 2026, ..."
String _when(DateTime? d) {
  if (d == null) return '-';
  final now = DateTime.now();
  final diff = DateTime(now.year, now.month, now.day)
      .difference(DateTime(d.year, d.month, d.day))
      .inDays;
  final time =
      '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')} WIB';
  if (diff == 0) return 'Hari ini, $time';
  if (diff == 1) return 'Kemarin, $time';
  const m = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  return '${d.day} ${m[d.month - 1]} ${d.year}, $time';
}

// [STATE] Filter tab mengubah daftar yang tampil.
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  static const _tabs = ['Semua', 'Dalam Proses', 'Selesai', 'Dibatalkan'];
  int _tab = 0;

    bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = OrderRepository().orders.isEmpty;
      _error = null;
    });
    try {
      await OrderRepository().loadOrders();
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) setState(() => _loading = false);
  }

  bool _inTab(Order o, int tab) {
    switch (tab) {
      case 1:
        return o.progress != OrderProgress.done &&
            o.progress != OrderProgress.cancelled;
      case 2:
        return o.progress == OrderProgress.done;
      case 3:
        return o.progress == OrderProgress.cancelled;
      default:
        return true;
    }
  }

  void _snack(String m) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(m),
        behavior: SnackBarBehavior.floating,
      ));
  }

  Future<void> _open(Order o) async {
    await Navigator.pushNamed(context, AppRoutes.orderDetail, arguments: o);
    _load();
  }

  // [INPUT/EVENT] Ubah: kirim Order, terima Order hasil edit.
  Future<void> _edit(Order o) async {
    final r = await Navigator.pushNamed<Order>(context, AppRoutes.orderEdit,
        arguments: o);
    if (!mounted) return;
    if (r != null) _snack('Pesanan berhasil diubah.');
    _load();
  }

  // [INPUT/EVENT] Batalkan: kirim Order, terima Order berstatus Dibatalkan.
  Future<void> _cancel(Order o) async {
    final r = await Navigator.pushNamed<Order>(context, AppRoutes.orderCancel,
        arguments: o);
    if (!mounted) return;
    if (r != null) _snack('Pesanan berhasil dibatalkan.');
    _load();
  }

  // Pesan Lagi: form baru terisi data pesanan lama.
  Future<void> _again(Order o) async {
    await Navigator.pushNamed(context, AppRoutes.orderForm, arguments: o);
    if (mounted) setState(() {});
  }

  Future<void> _copy(Order o) async {
    await Clipboard.setData(ClipboardData(text: o.orderNumber ?? ''));
    if (mounted) _snack('Nomor pesanan disalin.');
  }

  @override
  Widget build(BuildContext context) {
    final all = OrderRepository().orders;
    final shown = all.where((o) => _inTab(o, _tab)).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      bottomNavigationBar: const AppBottomNav(current: 1),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Judul ──
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontalPadding, AppSpacing.lg,
                  AppSpacing.screenHorizontalPadding, AppSpacing.md),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Riwayat Pesanan',
                          style: AppTextStyles.screenTitle),
                      const SizedBox(height: 2),
                      Text('Pantau perjalanan dan pesanan kampusmu',
                          style: AppTextStyles.screenSubtitle),
                    ],
                  ),
                ),
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                      color: AppColors.softPurple, shape: BoxShape.circle),
                  child: const Icon(Icons.help_outline,
                      size: 20, color: AppColors.brandPurple),
                ),
              ]),
            ),

            // ── Filter ──
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontalPadding),
                itemCount: _tabs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final count = all.where((o) => _inTab(o, i)).length;
                  final on = _tab == i;
                  return InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() => _tab = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: on ? AppColors.primary : const Color(0xFFEFEFF3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(children: [
                        Text(_tabs[i],
                            style: AppTextStyles.fieldLabel.copyWith(
                                fontSize: 12,
                                color: on
                                    ? AppColors.white
                                    : AppColors.textPrimary)),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: on ? AppColors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('$count',
                              style: AppTextStyles.fieldLabel.copyWith(
                                  fontSize: 11,
                                  color: on
                                      ? AppColors.primary
                                      : AppColors.textSecondary)),
                        ),
                      ]),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // ── Daftar ──
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontalPadding),
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.softPurple,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(children: [
                      const Icon(Icons.two_wheeler,
                          color: AppColors.brandPurple),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Driver Khusus Mahasiswa UNAND',
                                style: AppTextStyles.fieldLabel
                                    .copyWith(fontSize: 12)),
                            Text(
                                'Jemput tepat waktu di spot resmi fakultas & gerbang kampus.',
                                style: AppTextStyles.detailLabel),
                          ],
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // [FEEDBACK] Pesan kosong per tab.
                                    if (_loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primary)),
                    )
                  else if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 60),
                      child: Center(
                        child: Column(children: [
                          Text(_error!, style: AppTextStyles.errorText),
                          TextButton(
                              onPressed: _load,
                              child: const Text('Coba Lagi')),
                        ]),
                      ),
                    )
                  else if (shown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 60),
                      child: Center(
                        child: Text('Belum ada pesanan di sini.',
                            style: AppTextStyles.screenSubtitle),
                      ),
                    )
                  else
                    for (final o in shown) ...[
                      _OrderCard(
                        order: o,
                        onOpen: () => _open(o),
                        onEdit: () => _edit(o),
                        onCancel: () => _cancel(o),
                        onAgain: () => _again(o),
                        onCopy: () => _copy(o),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.onOpen,
    required this.onEdit,
    required this.onCancel,
    required this.onAgain,
    required this.onCopy,
  });

  final Order order;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onCancel;
  final VoidCallback onAgain;
  final VoidCallback onCopy;

  String get _subtitle {
    if (order.isFood) return order.menu ?? '-';
    if (order.isItem) return order.itemCategory ?? '-';
    return '${order.passengers} Penumpang • Motor KOMah';
  }

  String get _priceLabel {
    if (order.isFood) return 'Total Bayar';
    if (order.isItem) return 'Total Biaya';
    return 'Tarif Kampus';
  }

  @override
  Widget build(BuildContext context) {
    final cancelled = order.progress == OrderProgress.cancelled;
    final finished = cancelled || order.progress == OrderProgress.done;
    final live = order.progress == OrderProgress.waiting ||
        order.progress == OrderProgress.driverFound ||
        order.progress == OrderProgress.driverOnTheWay;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Garis aksen oranye di atas kartu.
            Container(
              height: 5,
              decoration: BoxDecoration(
                  gradient: finished ? null : AppColors.primaryGradient,
                  color: finished ? AppColors.cardBorder : null),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Nomor, waktu, status ──
                  Row(children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.softOrange,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(serviceIcon(order.service),
                          size: 20, color: AppColors.primary),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Flexible(
                              child: Text(order.orderNumber ?? '-',
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.cardTitle
                                      .copyWith(fontSize: 15)),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: onCopy,
                              child: const Icon(Icons.copy_rounded,
                                  size: 14, color: AppColors.textSecondary),
                            ),
                          ]),
                          Text(_when(order.createdAt),
                              style: AppTextStyles.detailLabel
                                  .copyWith(fontSize: 11)),
                        ],
                      ),
                    ),
                    StatusBadge(progress: order.progress),
                  ]),
                  const SizedBox(height: AppSpacing.md),

                  // ── Kotak layanan + harga ──
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF6EF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: order.photo != null
                            ? Image.memory(order.photo!,
                                width: 52, height: 52, fit: BoxFit.cover)
                            : Container(
                                width: 52,
                                height: 52,
                                color: AppColors.white,
                                child: Icon(serviceIcon(order.service),
                                    color: AppColors.primary),
                              ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(order.service,
                                style: AppTextStyles.cardTitle),
                            Text(_subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.detailLabel),
                            if (live)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Row(children: [
                                  const Icon(Icons.schedule,
                                      size: 12, color: AppColors.primary),
                                  const SizedBox(width: 4),
                                  Text('Estimasi tiba: ~5 menit',
                                      style: AppTextStyles.detailLabel
                                          .copyWith(
                                              fontSize: 11,
                                              color: AppColors.primary)),
                                ]),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(_priceLabel,
                              style: AppTextStyles.detailLabel
                                  .copyWith(fontSize: 10)),
                          Text(rupiah(order.total),
                              style: AppTextStyles.screenTitle.copyWith(
                                  fontSize: 17, color: AppColors.primary)),
                        ],
                      ),
                    ]),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // ── Lokasi (timeline) ──
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: 22,
                          child: Column(children: [
                            Icon(
                                order.isFood
                                    ? Icons.storefront_outlined
                                    : Icons.location_on,
                                size: 18,
                                color: AppColors.primary),
                            Expanded(
                              child: Container(
                                  width: 2, color: AppColors.cardBorder),
                            ),
                            const Icon(Icons.flag,
                                size: 18, color: AppColors.brandPurple),
                          ]),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(order.isFood ? 'KANTIN' : 'LOKASI JEMPUT',
                                  style: AppTextStyles.detailLabel
                                      .copyWith(fontSize: 10)),
                              Text(order.pickup,
                                  style: AppTextStyles.fieldLabel),
                              const SizedBox(height: AppSpacing.sm),
                              Text(order.isFood ? 'ANTAR KE' : 'TUJUAN',
                                  style: AppTextStyles.detailLabel
                                      .copyWith(fontSize: 10)),
                              Text(order.destination,
                                  style: AppTextStyles.fieldLabel),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (cancelled && order.cancelReason != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text('Alasan: ${order.cancelReason}',
                        style: AppTextStyles.errorText),
                  ],
                  const SizedBox(height: AppSpacing.md),

                  // ── Tombol ──
                  // [VALIDATION] Ubah/Batalkan hanya muncul sesuai aturan model.
                  if (order.canEdit || order.canCancel) ...[
                    Row(children: [
                      if (order.canEdit)
                        Expanded(
                          child: _SoftButton(
                            label: 'Ubah',
                            icon: Icons.edit_outlined,
                            color: AppColors.brandPurple,
                            background: AppColors.softPurple,
                            onTap: onEdit,
                          ),
                        ),
                      if (order.canEdit && order.canCancel)
                        const SizedBox(width: AppSpacing.sm),
                      if (order.canCancel)
                        Expanded(
                          child: _SoftButton(
                            label: 'Batalkan',
                            icon: Icons.close,
                            color: AppColors.error,
                            background:
                                AppColors.error.withValues(alpha: 0.08),
                            onTap: onCancel,
                          ),
                        ),
                    ]),
                    const SizedBox(height: AppSpacing.sm),
                    _DetailButton(onTap: onOpen),
                  ] else
                    Row(children: [
                      Expanded(
                        child: _SoftButton(
                          label: 'Pesan Lagi',
                          icon: Icons.refresh,
                          color: AppColors.primary,
                          background: AppColors.softOrange,
                          onTap: onAgain,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: _DetailButton(onTap: onOpen)),
                    ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoftButton extends StatelessWidget {
  const _SoftButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Text(label,
                    maxLines: 1,
                    style: AppTextStyles.fieldLabel
                        .copyWith(color: color, fontSize: 13)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailButton extends StatelessWidget {
  const _DetailButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Detail',
                  style: AppTextStyles.fieldLabel
                      .copyWith(color: AppColors.white, fontSize: 13)),
              const SizedBox(width: 6),
              const Icon(Icons.arrow_forward,
                  size: 16, color: AppColors.white),
            ]),
          ),
        ),
      ),
    );
  }
}