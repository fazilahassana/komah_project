import 'package:flutter/material.dart';

import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

// Layar tunggal: daftar pesanan (Aktif / Riwayat) + aksi Ubah & Batalkan.
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final _repo = OrderRepository();

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ));
  }

  // [INPUT/EVENT] Tombol Ubah -> halaman Ubah, menerima Order hasil edit.
  Future<void> _edit(Order o) async {
    final result = await Navigator.pushNamed<Order>(
        context, AppRoutes.orderEdit, arguments: o);
    if (!mounted) return;
    if (result != null) _snack('Pesanan berhasil diubah.');
    setState(() {}); // [STATE] baca ulang daftar
  }

  // [INPUT/EVENT] Tombol Batalkan -> halaman Batalkan, menerima Order batal.
  Future<void> _cancel(Order o) async {
    final result = await Navigator.pushNamed<Order>(
        context, AppRoutes.orderCancel, arguments: o);
    if (!mounted) return;
    if (result != null) _snack('Pesanan berhasil dibatalkan.');
    setState(() {}); // pesanan pindah dari tab Aktif ke Riwayat
  }

  Future<void> _open(Order o) async {
    await Navigator.pushNamed(context, AppRoutes.orderDetail, arguments: o);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final active = _repo.activeOrders;
    final history = _repo.historyOrders;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          title: Text('Pesanan Saya', style: AppTextStyles.cardTitle),
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Aktif (${active.length})'),
              Tab(text: 'Riwayat (${history.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OrderListView(
              orders: active,
              emptyText: 'Belum ada pesanan aktif.',
              onOpen: _open,
              onEdit: _edit,
              onCancel: _cancel,
            ),
            _OrderListView(
              orders: history,
              emptyText: 'Belum ada riwayat pesanan.',
              onOpen: _open,
              onEdit: _edit,
              onCancel: _cancel,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderListView extends StatelessWidget {
  const _OrderListView({
    required this.orders,
    required this.emptyText,
    required this.onOpen,
    required this.onEdit,
    required this.onCancel,
  });

  final List<Order> orders;
  final String emptyText;
  final ValueChanged<Order> onOpen;
  final ValueChanged<Order> onEdit;
  final ValueChanged<Order> onCancel;

  @override
  Widget build(BuildContext context) {
    // [FEEDBACK] Pesan kosong.
    if (orders.isEmpty) {
      return Center(child: Text(emptyText, style: AppTextStyles.screenSubtitle));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.screenHorizontalPadding),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, i) => _OrderTile(
        order: orders[i],
        onOpen: () => onOpen(orders[i]),
        onEdit: () => onEdit(orders[i]),
        onCancel: () => onCancel(orders[i]),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({
    required this.order,
    required this.onOpen,
    required this.onEdit,
    required this.onCancel,
  });

  final Order order;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final cancelled = order.progress == OrderProgress.cancelled;

    return GestureDetector(
      onTap: onOpen,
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
            Row(
              children: [
                Expanded(
                  child: Text(order.orderNumber ?? '-',
                      style: AppTextStyles.detailValue),
                ),
                Text(
                  order.progress.label,
                  style: AppTextStyles.fieldLabel.copyWith(
                    fontSize: 12,
                    color: cancelled ? AppColors.error : AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text('${order.service} · ${order.createdAtLabel}',
                style: AppTextStyles.detailLabel),
            const SizedBox(height: AppSpacing.sm),
            Text('${order.pickup}  →  ${order.destination}',
                style: AppTextStyles.screenSubtitle),
            if (cancelled && order.cancelReason != null) ...[
              const SizedBox(height: 4),
              Text('Alasan: ${order.cancelReason}',
                  style: AppTextStyles.errorText),
            ],

            // [VALIDATION] Tombol muncul sesuai aturan di model Order.
            if (order.canEdit || order.canCancel) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  if (order.canEdit)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Ubah'),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary)),
                      ),
                    ),
                  if (order.canEdit && order.canCancel)
                    const SizedBox(width: AppSpacing.md),
                  if (order.canCancel)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onCancel,
                        icon: const Icon(Icons.cancel_outlined, size: 18),
                        label: const Text('Batalkan'),
                        style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error)),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}