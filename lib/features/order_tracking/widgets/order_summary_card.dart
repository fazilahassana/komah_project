import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'route_points.dart';

/// Kartu ringkasan pesanan yang dipakai ulang pada layar 16, 17, dan 18.
class OrderSummaryCard extends StatelessWidget {
  const OrderSummaryCard({
    super.key,
    required this.orderId,
    required this.dateLabel,
    required this.serviceType,
    required this.pickup,
    required this.destination,
    this.footer,
  });

  final String orderId;
  final String dateLabel;
  final String serviceType;
  final String pickup;
  final String destination;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.summaryCardPadding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.border,
          width: AppSpacing.borderThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(orderId, style: AppTextStyles.cardTitle),
              ),
              Text(dateLabel, style: AppTextStyles.cardSubtitle),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(serviceType, style: AppTextStyles.serviceType),
          const SizedBox(height: AppSpacing.md),
          RoutePoints(pickup: pickup, destination: destination),
          if (footer != null) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(
              height: AppSpacing.borderThin,
              thickness: AppSpacing.borderThin,
              color: AppColors.border,
            ),
            const SizedBox(height: AppSpacing.md),
            footer!,
          ],
        ],
      ),
    );
  }
}
