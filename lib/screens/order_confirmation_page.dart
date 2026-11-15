import 'package:flutter/material.dart';

import '../data/service_catalog.dart';
import '../models/order.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/gradient_button.dart';
import '../widgets/info_banner.dart';
import '../widgets/order_rows.dart';
import '../widgets/step_indicator.dart';

// Hanya menampilkan data yang diterima -> StatelessWidget.
class OrderConfirmationPage extends StatelessWidget {
  const OrderConfirmationPage({super.key, required this.order});

  // [NAVIGATION] Order diterima dari Form lewat arguments.
  final Order order;

  // [INPUT/EVENT] "Ubah": kembali ke Form dengan data terisi.
  void _edit(BuildContext context) {
    Navigator.pushReplacementNamed(context, AppRoutes.orderForm,
        arguments: order);
  }

  // [INPUT/EVENT] "Buat Pesanan": lanjut ke Processing.
  void _create(BuildContext context) {
    // [NAVIGATION] Mengirim: Order. Repository dipanggil di Processing.
    Navigator.pushNamed(context, AppRoutes.processing, arguments: order);
  }

  Widget _costRow(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: bold
                    ? AppTextStyles.cardTitle
                    : AppTextStyles.screenSubtitle),
            Text(value,
                style: bold
                    ? AppTextStyles.cardTitle
                        .copyWith(color: AppColors.primary)
                    : AppTextStyles.detailValue.copyWith(fontSize: 14)),
          ],
        ),
      );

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
                    Row(children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.arrow_back,
                            color: AppColors.textPrimary),
                        onPressed: () => _edit(context),
                      ),
                      const Spacer(),
                      const StepIndicator(currentStep: 2),
                      const Spacer(),
                      const SizedBox(width: 24),
                    ]),
                    const SizedBox(height: AppSpacing.xl),
                    Text('Konfirmasi Pesanan',
                        style: AppTextStyles.screenTitle),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Pastikan detail pesanan sudah benar.',
                        style: AppTextStyles.screenSubtitle),
                    const SizedBox(height: AppSpacing.xl),

                    // ── Ringkasan pesanan ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(children: [
                        Row(children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppColors.softOrange,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(serviceIcon(order.service),
                                color: AppColors.primary, size: 30),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(order.service,
                                    style: AppTextStyles.cardTitle),
                                Text(serviceDescription(order.service),
                                    style: AppTextStyles.detailLabel),
                              ],
                            ),
                          ),
                        ]),
                        const Divider(height: AppSpacing.xl),
                        OrderRows(
                          order: order,
                          dividers: true,
                          onEdit: () => _edit(context),
                        ),
                      ]),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // ── Metode pembayaran (STATIS, modul pembayaran terpisah) ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(children: [
                        const Icon(Icons.account_balance_wallet_outlined,
                            color: AppColors.primary),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Metode Pembayaran',
                                  style: AppTextStyles.detailLabel),
                              Text('KOMahPay (Utama)',
                                  style: AppTextStyles.detailValue),
                            ],
                          ),
                        ),
                        const Icon(Icons.check_circle,
                            color: AppColors.primary),
                      ]),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // ── Rincian biaya (tarif tetap per layanan) ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(children: [
                        _costRow('Ongkos Antar Flat Kampus', rupiah(order.fare)),
                        if (order.isFood)
                          _costRow('Talangan Makanan (Estimasi)',
                              rupiah(order.foodEstimate)),
                        const Divider(),
                        _costRow('Total Pembayaran', rupiah(order.total),
                            bold: true),
                      ]),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    const InfoBanner(
                      text: 'Setelah pesanan dibuat, kamu hanya dapat '
                          'mengubahnya selama driver belum menerima.',
                    ),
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
              child: GradientButton(
                text: 'Buat Pesanan',
                textStyle: AppTextStyles.buttonText,
                icon: Icons.arrow_forward_rounded,
                onPressed: () => _create(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}