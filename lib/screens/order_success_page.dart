import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

// Hanya menampilkan hasil -> StatelessWidget.
class OrderSuccessPage extends StatelessWidget {
  const OrderSuccessPage({super.key, required this.order});

  // [NAVIGATION/RESULT] Order lengkap dengan nomor pesanan dari Processing.
  final Order order;

  // [INPUT/EVENT] Salin nomor pesanan.
  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: order.orderNumber ?? ''));
    if (!context.mounted) return;
    // [FEEDBACK]
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(
        content: Text('Nomor pesanan disalin.'),
        behavior: SnackBarBehavior.floating,
      ));
  }

  // [NAVIGATION] Bersihkan tumpukan alur pesanan, sisakan Beranda.
  void _home(BuildContext context) {
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (r) => false);
  }

  void _orders(BuildContext context) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.orders,
      (r) => r.settings.name == AppRoutes.home || r.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Back sistem diarahkan ke Beranda (bukan ke layar loading).
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _home(context);
      },
      child: Scaffold(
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
                      const Center(child: StepIndicator(currentStep: 4)),
                      const SizedBox(height: AppSpacing.xl),
                      Center(
                        child: Stack(clipBehavior: Clip.none, children: [
                          Container(
                            width: 150,
                            height: 150,
                            decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.softOrange),
                            child: Icon(serviceIcon(order.service),
                                size: 76, color: AppColors.primary),
                          ),
                          Positioned(
                            right: 4,
                            top: 4,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.brandPurple),
                              child: const Icon(Icons.check,
                                  color: AppColors.white, size: 22),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      // [FEEDBACK] Pesan berhasil.
                      Center(
                        child: Text('Pesanan Berhasil Dibuat!',
                            style: AppTextStyles.screenTitle
                                .copyWith(fontSize: 22)),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Center(
                        child: Text(
                          'Pesananmu sudah dibuat dan sedang\nmenunggu driver yang tersedia.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.screenSubtitle,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // [RESULT] Nomor pesanan hasil repository.
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.softPurple,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('NOMOR PESANAN',
                                    style: AppTextStyles.detailLabel),
                                Text(order.orderNumber ?? '-',
                                    style: AppTextStyles.screenTitle
                                        .copyWith(fontSize: 22)),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy_rounded,
                                color: AppColors.brandPurple),
                            onPressed: () => _copy(context),
                          ),
                        ]),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      Text('Detail Pesanan', style: AppTextStyles.cardTitle),
                      OrderDetailLayananRow(order: order),
                      OrderRows(order: order),
                      const SizedBox(height: AppSpacing.md),
                      const InfoBanner(
                        text: 'Driver terdekat di area kampus sedang '
                            'diberitahu tentang pesananmu.',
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
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  GradientButton(
                    text: 'Kembali ke Beranda',
                    textStyle: AppTextStyles.buttonText,
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => _home(context),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: TextButton(
                      style: TextButton.styleFrom(
                          backgroundColor: AppColors.softPurple,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16))),
                      onPressed: () => _orders(context),
                      child: Text('Lihat Pesanan Saya',
                          style: AppTextStyles.fieldLabel
                              .copyWith(color: AppColors.brandPurple)),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris "Layanan" di atas rincian.
class OrderDetailLayananRow extends StatelessWidget {
  const OrderDetailLayananRow({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Row(children: [
        Icon(serviceIcon(order.service), color: AppColors.primary, size: 22),
        const SizedBox(width: AppSpacing.md),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Layanan', style: AppTextStyles.detailLabel),
            Text(order.service, style: AppTextStyles.detailValue),
          ],
        ),
      ]),
    );
  }
}