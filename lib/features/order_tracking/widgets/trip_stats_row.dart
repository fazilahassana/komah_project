import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Baris statistik perjalanan (Waktu, Jarak, Driver) pada layar Pesanan Selesai (Layar 18).
class TripStatsRow extends StatelessWidget {
  const TripStatsRow({
    super.key,
    required this.duration,
    required this.distance,
    required this.driverName,
  });

  final String duration;
  final String distance;
  final String driverName;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.statsPadding,
      decoration: BoxDecoration(
        color: AppColors.creamSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Expanded(child: _StatColumn(label: 'Waktu', value: duration)),
          Expanded(child: _StatColumn(label: 'Jarak', value: distance)),
          Expanded(child: _StatColumn(label: 'Driver', value: driverName)),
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
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTextStyles.statLabel),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          value,
          style: AppTextStyles.statValue,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
