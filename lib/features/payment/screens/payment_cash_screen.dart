import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/info_box.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/widgets/payment_widgets.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:komah_project/services/payment_notification_service.dart';

class PaymentCashScreen extends StatelessWidget {
  const PaymentCashScreen({super.key, required this.order});

  final PaymentOrder order;

  @override
  Widget build(BuildContext context) {
    return KomahScaffold(
      title: 'Pembayaran Cash',
      subtitle: 'Bayar langsung kepada driver.',
      showBrand: false,
      progressWidget: const PaymentProgress(step: 2),
      onBack: () => Navigator.maybePop(context),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          children: [
            PaymentOrderSummary(order: order),
            const SizedBox(height: AppSpacing.xxxl),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: const Icon(
                Icons.payments_outlined,
                color: AppColors.greenText,
                size: 34,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Siapkan uang tunai sebesar',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              order.formattedTotalCost,
              style: AppTextStyles.successTitle.copyWith(fontSize: 26),
            ),
            const SizedBox(height: AppSpacing.xl),
            const InfoBox(
              text:
                  'Serahkan uang langsung kepada driver, lalu konfirmasi pembayaran.',
            ),
            const SizedBox(height: AppSpacing.xl),
            GradientButton(
              text: 'Konfirmasi Pembayaran',
              onTap: () async {
                await PaymentNotificationService.instance.requestPermission();
                if (!context.mounted) return;
                Navigator.pushNamed(
                  context,
                  AppRoutes.paymentVerification,
                  arguments: order,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
