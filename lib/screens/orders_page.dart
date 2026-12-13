import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:provider/provider.dart';

import '../data/service_catalog.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/order_summary.dart';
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

  // [ASYNC] Ambil pesanan dari server.
  Future<void> _load() async {
    setState(() {
      _loading = OrderRepository().orders.isEmpty;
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
    if (mounted) _load();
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
    if (mounted) _load();
  }

  Future<void> _copy(Order o) async {
    await Clipboard.setData(ClipboardData(text: o.orderNumber ?? ''));
    if (mounted) _snack('Nomor pesanan disalin.');
  }

  @override
  Widget build(BuildContext context) {
    final all = OrderRepository().orders;
    final shown = all.where((o) => _inTab(o, _tab)).toList();

    return KomahHeaderPage(
      title: 'Riwayat pesanan',
      subtitle: 'Pantau perjalanan dan pesanan kampusmu.',
      showBack: false,
      bottomNav: const AppBottomNav(current: 1),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Filter ──
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++) ...[
                  _FilterChip(
                    label: _tabs[i],
                    count: all.where((o) => _inTab(o, i)).length,
                    selected: _tab == i,
                    onTap: () => setState(() => _tab = i),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Daftar ──
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(
                  child: CircularProgressIndicator(color: AppColors.orange)),
            )
          else if (_error != null)
            // [FEEDBACK] Gagal memuat dari server.
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(
                child: Column(children: [
                  Text(_error!, style: AppTextStyles.errorText),
                  TextButton(onPressed: _load, child: const Text('Coba Lagi')),
                ]),
              ),
            )
          else if (shown.isEmpty)
            // [FEEDBACK] Pesan kosong per tab.
            Padding(
              padding: const EdgeInsets.only(top: 40),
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
              const SizedBox(height: 14),
            ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.orange : AppColors.peach,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(children: [
          Text(label,
              style: AppTextStyles.fieldLabel.copyWith(
                  fontSize: 12,
                  color: selected ? AppColors.white : AppColors.navy)),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: selected ? AppColors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count',
                style: AppTextStyles.fieldLabel.copyWith(
                    fontSize: 11,
                    color: selected ? AppColors.orange : AppColors.gray)),
          ),
        ]),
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
    if (order.isItem) return '${order.itemCategory ?? '-'} • ${order.weightLabel}';
    return '${order.passengers} Penumpang • Motor KOMah';
  }

  @override
  Widget build(BuildContext context) {
    final cancelled = order.progress == OrderProgress.cancelled;
    final finished = cancelled || order.progress == OrderProgress.done;
    final payment = context.watch<PaymentProvider>().paymentForOrder(
          order.orderNumber ?? '#${order.id ?? 0}',
        );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Nomor, waktu, status ──
          InkWell(
            onTap: onOpen,
            child: Row(children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.peach,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(serviceIcon(order.service),
                    size: 20, color: AppColors.purple),
              ),
              const SizedBox(width: 12),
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
                            size: 14, color: AppColors.gray),
                      ),
                    ]),
                    Text(_when(order.createdAt),
                        style:
                            AppTextStyles.detailLabel.copyWith(fontSize: 11)),
                  ],
                ),
              ),
              StatusBadge(progress: order.progress),
            ]),
          ),
          const SizedBox(height: 12),

          // ── Layanan + tarif ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.bgTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.service,
                        style: AppTextStyles.cardTitle.copyWith(fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(_subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.detailLabel),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Total',
                      style: AppTextStyles.detailLabel.copyWith(fontSize: 10)),
                  Text(rp(order.total),
                      style: AppTextStyles.cardTitle
                          .copyWith(color: AppColors.orange, fontSize: 17)),
                  if (payment != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Lunas • ${payment.methodLabel}',
                      style: AppTextStyles.detailLabel.copyWith(
                        fontSize: 10,
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ]),
          ),
          const SizedBox(height: 12),

          // ── Lokasi ──
          _Stop(
              color: AppColors.orange,
              label: order.isFood ? 'KANTIN' : 'LOKASI JEMPUT',
              value: order.pickup),
          const SizedBox(height: 8),
          _Stop(
              color: AppColors.purple,
              label: order.isFood ? 'ANTAR KE' : 'TUJUAN',
              value: order.destination),

          if (cancelled && order.cancelReason != null) ...[
            const SizedBox(height: 10),
            Text('Alasan: ${order.cancelReason}',
                style: AppTextStyles.errorText),
          ],
          const SizedBox(height: 14),

          // ── Tombol ──
          // [VALIDATION] Ubah/Batalkan hanya muncul sesuai aturan model.
          if (order.canEdit || order.canCancel) ...[
            Row(children: [
              if (order.canEdit)
                Expanded(
                  child: _SmallButton(
                    label: 'Ubah',
                    icon: Icons.edit_outlined,
                    color: AppColors.purple,
                    background: AppColors.infoBg,
                    onTap: onEdit,
                  ),
                ),
              if (order.canEdit && order.canCancel) const SizedBox(width: 8),
              if (order.canCancel)
                Expanded(
                  child: _SmallButton(
                    label: 'Batalkan',
                    icon: Icons.close,
                    color: AppColors.errorRed,
                    background: AppColors.errorSurface,
                    onTap: onCancel,
                  ),
                ),
            ]),
            const SizedBox(height: 8),
            _DetailButton(onTap: onOpen),
          ] else if (finished)
            Row(children: [
              Expanded(
                child: _SmallButton(
                  label: 'Pesan Lagi',
                  icon: Icons.refresh,
                  color: AppColors.orange,
                  background: AppColors.peach,
                  onTap: onAgain,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _DetailButton(onTap: onOpen)),
            ])
          else
            _DetailButton(onTap: onOpen),
        ],
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({required this.color, required this.label, required this.value});
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Icon(Icons.circle, size: 9, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: AppTextStyles.detailLabel.copyWith(fontSize: 10)),
              Text(value,
                  style: AppTextStyles.fieldLabel.copyWith(fontSize: 14)),
            ],
          ),
        ),
      ],
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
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
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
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
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppColors.buttonGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Detail',
                  style: AppTextStyles.fieldLabel
                      .copyWith(color: AppColors.white, fontSize: 13)),
              const SizedBox(width: 6),
              const Icon(Icons.arrow_forward, size: 16, color: AppColors.white),
            ]),
          ),
        ),
      ),
    );
  }
}