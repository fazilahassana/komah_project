import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/order_tracking/providers/order_provider.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/payment/widgets/payment_widgets.dart';
import 'package:komah_project/features/rating_komplain/models/review.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

class PaymentSuccessScreen extends StatelessWidget {
  const PaymentSuccessScreen({super.key, required this.order});

  final PaymentOrder order;

  @override
  Widget build(BuildContext context) {
    final paymentProvider = context.watch<PaymentProvider>();
    final record = paymentProvider.paymentForOrder(order.id);
    final recordedMethod = record?.method;
    final rawMethod = order.paymentMethod ?? recordedMethod;
    final String methodLabel;
    if (record != null) {
      methodLabel = record.fullMethodLabel;
    } else if (rawMethod != null && rawMethod.trim().isNotEmpty) {
      methodLabel = rawMethod.trim().toLowerCase() == 'cash' ? 'Cash' : 'QRIS';
    } else {
      final method = paymentProvider.selectedMethod ?? PaymentMethod.qris;
      methodLabel =
          method == PaymentMethod.cash
              ? 'Cash'
              : 'QRIS • ${paymentProvider.selectedChannel}';
    }
    return KomahScaffold(
      title: 'Pembayaran Berhasil',
      subtitle: 'Terima kasih sudah bersama KOMah.',
      showBrand: false,
      progressWidget: const PaymentProgress(step: 4),
      onBack: () => Navigator.maybePop(context),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.xl),
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: AppColors.greenSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: AppColors.greenText,
                size: 48,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Pembayaran Berhasil', style: AppTextStyles.successTitle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pembayaran pesananmu telah berhasil dikonfirmasi.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xl),
            Container(
              width: double.infinity,
              padding: AppSpacing.summaryCardPadding,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _DetailRow(label: 'Layanan', value: order.type),
                  const SizedBox(height: AppSpacing.md),
                  _DetailRow(
                    label: 'Metode',
                    value: methodLabel,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _DetailRow(label: 'Total', value: order.formattedTotalCost),
                  if (record != null && !record.isQris && record.changeAmount > 0) ...[
                    const SizedBox(height: AppSpacing.md),
                    _DetailRow(
                      label: 'Kembalian',
                      value: record.formattedChangeAmount,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  const PaymentStatusPill(
                    label: 'Pembayaran Lunas',
                    success: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            GradientButton(
              text: 'Beri Rating',
              onTap: () {
                final tracked = context.read<OrderProvider>().selectedOrder;
                Navigator.pushNamed(
                  context,
                  AppRoutes.reviewForm,
                  arguments: ReviewFormArgs(
                    orderId: order.id,
                    driverName: order.driverName ?? tracked?.driver?.name,
                    orderDateLabel: order.formattedDate,
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            PaymentOutlineButton(
              text: 'Lihat Riwayat Transaksi',
              icon: Icons.receipt_long_outlined,
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.paymentHistory,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PaymentOutlineButton(
              text: 'Kembali ke Beranda',
              icon: Icons.home_outlined,
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.home,
                (route) => false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: AppTextStyles.summaryLabel),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTextStyles.summaryValue,
          ),
        ),
      ],
    );
  }
}
