import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

class FareChangeHighlightCard extends StatelessWidget {
  const FareChangeHighlightCard({
    super.key,
    required this.oldFareLabel,
    required this.newFareLabel,
    required this.differenceLabel,
  });

  final String oldFareLabel;
  final String newFareLabel;
  final String differenceLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.summaryCardPadding,
      decoration: BoxDecoration(
        color: AppColors.creamSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.border,
          width: AppSpacing.borderThin,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: AppSizes.pinCircleSm,
            height: AppSizes.pinCircleSm,
            decoration: const BoxDecoration(
              color: AppColors.peach,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.price_change_outlined,
              color: AppColors.purpleDark,
              size: AppSizes.iconMd,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Perubahan Estimasi Tarif', style: AppTextStyles.summaryLabel),
                const SizedBox(height: AppSpacing.xxs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      oldFareLabel,
                      style: AppTextStyles.cardSubtitle.copyWith(
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: AppSizes.iconXs,
                      color: AppColors.textMuted,
                    ),
                    Text(newFareLabel, style: AppTextStyles.orderIdHighlight),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: AppSpacing.bannerActionPadding,
            decoration: BoxDecoration(
              color: AppColors.peach,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(differenceLabel, style: AppTextStyles.chipPeach),
          ),
        ],
      ),
    );
  }
}

class FareRouteCard extends StatelessWidget {
  const FareRouteCard({
    super.key,
    required this.pickupLabel,
    required this.destinationLabel,
    this.onChangeLocation,
  });

  final String pickupLabel;
  final String destinationLabel;
  final VoidCallback? onChangeLocation;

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
              Text('Rute Perjalanan', style: AppTextStyles.cardTitle),
              const Spacer(),
              if (onChangeLocation != null)
                InkWell(
                  onTap: onChangeLocation,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Padding(
                    padding: AppSpacing.bannerActionPadding,
                    child: Text('Ubah Lokasi', style: AppTextStyles.bannerUndo),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _FareRouteRow(
            dotColor: AppColors.coral,
            label: 'Jemput',
            value: pickupLabel,
          ),
          const SizedBox(height: AppSpacing.md),
          _FareRouteRow(
            dotColor: AppColors.purpleDark,
            label: 'Tujuan',
            value: destinationLabel,
          ),
        ],
      ),
    );
  }
}

class _FareRouteRow extends StatelessWidget {
  const _FareRouteRow({
    required this.dotColor,
    required this.label,
    required this.value,
  });

  final Color dotColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs6),
          child: Container(
            width: AppSizes.routeDotSize,
            height: AppSizes.routeDotSize,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.summaryLabel),
              const SizedBox(height: AppSpacing.xxs),
              Text(value, style: AppTextStyles.summaryValue),
            ],
          ),
        ),
      ],
    );
  }
}

class FareBreakdownCard extends StatelessWidget {
  const FareBreakdownCard({
    super.key,
    required this.distanceLabel,
    required this.durationLabel,
    required this.serviceLabel,
    required this.baseFareLabel,
    required this.distanceFeeLabel,
    required this.totalFareLabel,
  });

  final String distanceLabel;
  final String durationLabel;
  final String serviceLabel;
  final String baseFareLabel;
  final String distanceFeeLabel;
  final String totalFareLabel;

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
          Container(
            width: double.infinity,
            padding: AppSpacing.statsPadding,
            decoration: BoxDecoration(
              color: AppColors.creamSoft,
              borderRadius: BorderRadius.circular(AppRadius.input),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _StatColumn(label: 'Jarak', value: distanceLabel),
                ),
                Expanded(
                  child: _StatColumn(label: 'Estimasi', value: durationLabel),
                ),
                Expanded(
                  child: _StatColumn(label: 'Layanan', value: serviceLabel),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Rincian Estimasi Tarif', style: AppTextStyles.cardTitle),
          const SizedBox(height: AppSpacing.md),
          _BreakdownRow(label: 'Tarif Dasar ($serviceLabel)', value: baseFareLabel),
          const SizedBox(height: AppSpacing.sm),
          _BreakdownRow(label: 'Biaya Jarak ($distanceLabel)', value: distanceFeeLabel),
          const Divider(height: AppSpacing.xxl, color: AppColors.border),
          Row(
            children: [
              Text('Total Estimasi', style: AppTextStyles.totalLabel),
              const Spacer(),
              Text(totalFareLabel, style: AppTextStyles.totalValue),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label, style: AppTextStyles.statLabel),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          value,
          maxLines: AppSizes.singleLine,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.statValue,
        ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppTextStyles.bodyMuted)),
        Text(value, style: AppTextStyles.summaryValue),
      ],
    );
  }
}
