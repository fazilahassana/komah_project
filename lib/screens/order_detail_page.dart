import 'package:flutter/material.dart';

import '../data/service_catalog.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/gradient_button.dart';
import '../widgets/info_banner.dart';
import '../widgets/order_rows.dart';
import '../widgets/status_badge.dart';

// [STATE] StatefulWidget: pesanan berubah setelah diubah/dibatalkan/dimajukan.
class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.order});

  // [NAVIGATION] Order diterima lewat arguments.
  final Order order;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late Order _order = widget.order;

  void _snack(String m) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(m),
        behavior: SnackBarBehavior.floating,
      ));
  }

  // [INPUT/EVENT] Ubah pesanan (FR-02): kirim Order, terima Order hasil edit.
  Future<void> _edit() async {
    final r = await Navigator.pushNamed<Order>(context, AppRoutes.orderEdit,
        arguments: _order);
    if (!mounted || r == null) return;
    setState(() => _order = r); // [STATE]
    _snack('Pesanan berhasil diubah.');
  }

  // [INPUT/EVENT] Batalkan pesanan (FR-03).
  Future<void> _cancel() async {
    final r = await Navigator.pushNamed<Order>(context, AppRoutes.orderCancel,
        arguments: _order);
    if (!mounted || r == null) return;
    setState(() => _order = r);
    _snack('Pesanan berhasil dibatalkan.');
  }

  // [INPUT/EVENT] Pilih driver: kirim Order, terima Order terbaru.
  Future<void> _pickDriver() async {
    final r = await Navigator.pushNamed<Order>(
        context, AppRoutes.driverSelection,
        arguments: _order);
    if (!mounted || r == null) return;
    setState(() => _order = r);
    if (r.progress == OrderProgress.cancelled) {
      _snack('Pesanan berhasil dibatalkan.');
    }
  }

  // [INPUT/EVENT] Simulasi driver (FR-04): majukan status.
  Future<void> _advance() async {
    try {
      final next = await OrderRepository().advanceStatus(_order.id!);
      if (!mounted) return;
      setState(() => _order = next);
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  String get _statusMessage {
    switch (_order.progress) {
      case OrderProgress.waiting:
        return 'Pesananmu sedang menunggu driver yang tersedia.';
      case OrderProgress.driverFound:
        return 'Driver telah menerima pesananmu.';
      case OrderProgress.driverOnTheWay:
        return 'Driver bergerak ke titik penjemputanmu.';
      case OrderProgress.inProgress:
        return 'Perjalanan sedang berlangsung.';
      case OrderProgress.done:
        return 'Pesanan telah selesai. Terima kasih!';
      case OrderProgress.cancelled:
        return 'Pesanan ini telah dibatalkan.';
    }
  }

  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        margin: const EdgeInsets.only(bottom: AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: child,
      );

  Widget _cost(String l, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l,
                style: bold
                    ? AppTextStyles.cardTitle
                    : AppTextStyles.screenSubtitle),
            Text(v,
                style: bold
                    ? AppTextStyles.cardTitle
                        .copyWith(color: AppColors.primary)
                    : AppTextStyles.detailValue.copyWith(fontSize: 14)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final o = _order;
    final active = o.progress != OrderProgress.done &&
        o.progress != OrderProgress.cancelled;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontalPadding,
                  vertical: AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.arrow_back,
                            color: AppColors.textPrimary),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text('Detail Pesanan', style: AppTextStyles.cardTitle),
                    ]),
                    const SizedBox(height: AppSpacing.lg),

                    // ── Status + nomor ──
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Icon(serviceIcon(o.service),
                                color: AppColors.primary),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(o.orderNumber ?? '-',
                                  style: AppTextStyles.screenTitle
                                      .copyWith(fontSize: 22)),
                            ),
                            StatusBadge(progress: o.progress),
                          ]),
                          const SizedBox(height: 4),
                          Text(o.createdAtLabel,
                              style: AppTextStyles.detailLabel),
                          const SizedBox(height: AppSpacing.sm),
                          Text(_statusMessage,
                              style: AppTextStyles.screenSubtitle),
                        ],
                      ),
                    ),

                    // ── Timeline status (FR-04) ──
                    _card(
                      child: o.progress == OrderProgress.cancelled
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  const Icon(Icons.cancel_outlined,
                                      color: AppColors.error),
                                  const SizedBox(width: AppSpacing.md),
                                  Text('Pesanan dibatalkan',
                                      style: AppTextStyles.fieldLabel
                                          .copyWith(color: AppColors.error)),
                                ]),
                                if (o.cancelReason != null) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Text('Alasan: ${o.cancelReason}',
                                      style: AppTextStyles.screenSubtitle),
                                ],
                              ],
                            )
                          : _Timeline(progress: o.progress),
                    ),

                    // ── Rincian ──
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Rincian Pesanan',
                              style: AppTextStyles.cardTitle),
                          OrderRows(order: o),
                        ],
                      ),
                    ),

                    // ── Pembayaran (tarif tetap, STATIS) ──
                    _card(
                      child: Column(children: [
                        _cost('Ongkos Antar Flat Kampus', rupiah(o.fare)),
                        if (o.isFood)
                          _cost('Talangan Makanan (Estimasi)',
                              rupiah(o.foodEstimate)),
                        const Divider(),
                        _cost('Total Pembayaran', rupiah(o.total),
                            bold: true),
                      ]),
                    ),

                    if (!o.canEdit && active)
                      const InfoBanner(
                        text: 'Pesanan sudah diterima driver, sehingga '
                            'detailnya tidak dapat diubah.',
                      ),

                    // Simulasi driver (alat demo, bukan fitur akhir).
                    if (active)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _advance,
                          icon: const Icon(Icons.fast_forward_rounded),
                          label: const Text('Simulasi: majukan status'),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // ── Tombol aksi, muncul sesuai aturan model ──
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontalPadding,
                AppSpacing.sm,
                AppSpacing.screenHorizontalPadding,
                AppSpacing.lg,
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (o.progress == OrderProgress.waiting) ...[
                  GradientButton(
                    text: 'Pilih Driver',
                    textStyle: AppTextStyles.buttonText,
                    icon: Icons.person_search_rounded,
                    onPressed: _pickDriver,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (o.canEdit || o.canCancel)
                  Row(children: [
                    if (o.canEdit)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _edit,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Ubah Pesanan'),
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(
                                  color: AppColors.primary)),
                        ),
                      ),
                    if (o.canEdit && o.canCancel)
                      const SizedBox(width: AppSpacing.sm),
                    if (o.canCancel)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _cancel,
                          icon: const Icon(Icons.close, size: 18),
                          label: const Text('Batalkan'),
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: AppColors.error)),
                        ),
                      ),
                  ]),
                if (active) ...[
                  const SizedBox(height: AppSpacing.sm),
                  GradientButton(
                    text: 'Hubungi Driver / Chat',
                    textStyle: AppTextStyles.buttonText,
                    // Modul chat dikerjakan terpisah.
                    onPressed: () => _snack('Fitur chat dikerjakan modul lain.'),
                  ),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

// Timeline vertikal lima langkah status.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.progress});
  final OrderProgress progress;

  static const _steps = [
    OrderProgress.waiting,
    OrderProgress.driverFound,
    OrderProgress.driverOnTheWay,
    OrderProgress.inProgress,
    OrderProgress.done,
  ];

  @override
  Widget build(BuildContext context) {
    final current = _steps.indexOf(progress);
    return Column(
      children: [
        for (var i = 0; i < _steps.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 20,
                  child: Column(children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i <= current
                            ? AppColors.primary
                            : AppColors.cardBorder,
                      ),
                    ),
                    if (i < _steps.length - 1)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: i < current
                              ? AppColors.primary
                              : AppColors.cardBorder,
                        ),
                      ),
                  ]),
                ),
                const SizedBox(width: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text(
                    _steps[i].label,
                    style: i == current
                        ? AppTextStyles.detailValue
                        : AppTextStyles.detailLabel.copyWith(
                            fontSize: 14,
                            color: i < current
                                ? AppColors.textPrimary
                                : AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}