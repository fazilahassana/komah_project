import 'package:flutter/material.dart';

import '../models/order.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/gradient_button.dart';
import '../widgets/info_banner.dart';
import '../widgets/order_detail_row.dart';

// [STATE] StatefulWidget: data pesanan bisa berubah setelah diubah (FR-02).
class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.order});

  // [NAVIGATION] Order diterima dari Beranda lewat arguments.
  final Order order;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  // [STATE] Salinan pesanan yang ditampilkan; diperbarui setelah diubah.
  late Order _order = widget.order;

  // [INPUT/EVENT] Tombol "Ubah Pesanan".
  Future<void> _edit() async {
    // [NAVIGATION] Mengirim: Order. Menerima: Order hasil edit (atau null
    // jika user kembali tanpa menyimpan).
    final result = await Navigator.pushNamed<Order>(
      context,
      AppRoutes.orderEdit,
      arguments: _order,
    );
    if (!mounted || result == null) return;

    // [STATE] Tampilkan data terbaru.
    setState(() => _order = result);

    // [FEEDBACK] Konfirmasi perubahan tersimpan.
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Pesanan berhasil diubah.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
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
                    IconButton(
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      icon: const Icon(Icons.arrow_back,
                          color: AppColors.textPrimary),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Detail Pesanan', style: AppTextStyles.screenTitle),
                    const SizedBox(height: AppSpacing.xl),

                    // ── Nomor pesanan + status ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.softPurple,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Nomor Pesanan',
                                    style: AppTextStyles.detailLabel),
                                const SizedBox(height: 2),
                                Text(
                                  _order.orderNumber ?? '-',
                                  style: AppTextStyles.screenTitle
                                      .copyWith(fontSize: 22),
                                ),
                                Text(_order.createdAtLabel,
                                    style: AppTextStyles.detailLabel),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.softOrange,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              _order.progress.label,
                              style: AppTextStyles.fieldLabel.copyWith(
                                  color: AppColors.primary, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    Text('Rincian', style: AppTextStyles.cardTitle),
                    OrderDetailRow(
                      icon: Icons.two_wheeler,
                      label: 'Layanan',
                      value: _order.service,
                    ),
                    OrderDetailRow(
                      icon: Icons.location_on,
                      label: 'Lokasi Jemput',
                      value: _order.pickup,
                    ),
                    OrderDetailRow(
                      icon: Icons.location_on,
                      label: 'Tujuan',
                      value: _order.destination,
                    ),
                    OrderDetailRow(
                      icon: Icons.person_outline,
                      iconColor: AppColors.textSecondary,
                      label: 'Jumlah Penumpang',
                      value: '${_order.passengers} orang',
                    ),
                    OrderDetailRow(
                      icon: Icons.description_outlined,
                      iconColor: AppColors.textSecondary,
                      label: 'Catatan',
                      value: _order.note.isEmpty ? '-' : _order.note,
                    ),

                    // [VALIDATION] Aturan FR-02: hanya bisa diubah saat
                    // masih menunggu driver.
                    if (!_order.canEdit) ...[
                      const SizedBox(height: AppSpacing.lg),
                      const InfoBanner(
                        text: 'Pesanan sudah diterima driver atau selesai, '
                            'sehingga detailnya tidak dapat diubah.',
                      ),
                    ],
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontalPadding,
                AppSpacing.sm,
                AppSpacing.screenHorizontalPadding,
                AppSpacing.lg,
              ),
              child: _order.canEdit
                  ? GradientButton(
                      text: 'Ubah Pesanan',
                      textStyle: AppTextStyles.buttonText,
                      icon: Icons.edit_outlined,
                      onPressed: _edit,
                    )
                  : GradientButton(
                      text: 'Kembali',
                      textStyle: AppTextStyles.buttonText,
                      onPressed: () => Navigator.pop(context),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}