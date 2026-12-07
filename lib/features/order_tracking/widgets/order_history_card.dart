import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'order_summary_card.dart';
import 'status_chip.dart';

/// Kartu riwayat pesanan dengan chip status, tombol Detail, dan Pesan Lagi (Layar 17).
class OrderHistoryCard extends StatelessWidget {
  const OrderHistoryCard({
    super.key,
    required this.orderId,
    required this.dateLabel,
    required this.serviceType,
    required this.pickup,
    required this.destination,
    required this.isCompleted,
    required this.onDetailTap,
    required this.onReorderTap,
  });

  final String orderId;
  final String dateLabel;
  final String serviceType;
  final String pickup;
  final String destination;
  final bool isCompleted;
  final VoidCallback onDetailTap;
  final VoidCallback onReorderTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: OrderSummaryCard(
        orderId: orderId,
        dateLabel: dateLabel,
        serviceType: serviceType,
        pickup: pickup,
        destination: destination,
        footer: Row(
          children: [
            StatusChip(
              variant: isCompleted
                  ? StatusChipVariant.completed
                  : StatusChipVariant.inProgressHistory,
            ),
            const Spacer(),
            InkWell(
              onTap: onDetailTap,
              borderRadius: BorderRadius.circular(AppRadius.input),
              child: Padding(
                padding: AppSpacing.bannerActionPadding,
                child: Text('Detail', style: AppTextStyles.actionLink),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            InkWell(
              onTap: onReorderTap,
              borderRadius: BorderRadius.circular(AppRadius.input),
              child: Padding(
                padding: AppSpacing.bannerActionPadding,
                child: Text('Pesan Lagi', style: AppTextStyles.actionLink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
