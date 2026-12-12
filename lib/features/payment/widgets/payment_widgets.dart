import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/features/order_tracking/widgets/order_summary_card.dart';
import 'package:komah_project/features/favorite_address/widgets/step_progress_bar.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';

class PaymentProgress extends StatelessWidget {
  const PaymentProgress({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) =>
      StepProgressBar(currentStep: step, totalSteps: 4);
}

class PaymentOrderSummary extends StatelessWidget {
  const PaymentOrderSummary({super.key, required this.order});

  final PaymentOrder order;

  @override
  Widget build(BuildContext context) {
    return OrderSummaryCard(
      orderId: order.id,
      dateLabel: order.formattedDate,
      serviceType: order.type,
      pickup: order.pickup,
      destination: order.destination,
      footer: Row(
        children: [
          Text('Total pembayaran', style: AppTextStyles.totalLabel),
          const Spacer(),
          Text(order.formattedTotalCost, style: AppTextStyles.totalValue),
        ],
      ),
    );
  }
}

class PaymentOutlineButton extends StatelessWidget {
  const PaymentOutlineButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
  });

  final String text;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonHeight,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: icon == null ? const SizedBox.shrink() : Icon(icon),
        label: Text(text),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.purpleDark,
          side: const BorderSide(color: AppColors.purpleDark),
          shape: const StadiumBorder(),
          textStyle: AppTextStyles.outlinedButton,
        ),
      ),
    );
  }
}

class PaymentStatusPill extends StatelessWidget {
  const PaymentStatusPill({
    super.key,
    required this.label,
    this.success = false,
  });

  final String label;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final color = success ? AppColors.greenText : AppColors.orangeText;
    final background = success ? AppColors.greenSoft : AppColors.peach;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(label, style: AppTextStyles.chipGreen.copyWith(color: color)),
    );
  }
}
