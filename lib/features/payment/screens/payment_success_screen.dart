import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/payment/widgets/payment_widgets.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

class PaymentSuccessScreen extends StatelessWidget {
  const PaymentSuccessScreen({super.key, required this.order});

  final PaymentOrder order;

  @override
  Widget build(BuildContext context) {
    final method =
        context.watch<PaymentProvider>().selectedMethod ?? PaymentMethod.qris;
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
              'Pembayaranmu dikonfirmasi dalam simulasi demo.',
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
                    value: method == PaymentMethod.qris ? 'QRIS' : 'Cash',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _DetailRow(label: 'Total', value: order.formattedTotalCost),
                  const SizedBox(height: AppSpacing.lg),
                  const PaymentStatusPill(
                    label: 'Selesai (Demo)',
                    success: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            GradientButton(
              text: 'Beri Rating',
              onTap: () => _showRatingDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRatingDialog(BuildContext context) async {
    var rating = 5;
    await showDialog<void>(
      context: context,
      builder:
          (dialogContext) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  title: const Text('Beri rating'),
                  content: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      5,
                      (index) => IconButton(
                        onPressed:
                            () => setDialogState(() => rating = index + 1),
                        icon: Icon(
                          index < rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: AppColors.amber,
                        ),
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Nanti'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          AppRoutes.home,
                          (route) => false,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Terima kasih atas rating $rating bintang!',
                            ),
                          ),
                        );
                      },
                      child: const Text('Kirim'),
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
