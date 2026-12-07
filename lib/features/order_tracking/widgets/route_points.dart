import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Titik rute Jemput (oranye) dan Tujuan (ungu) yang dipakai di layar 16, 17, 18.
class RoutePoints extends StatelessWidget {
  const RoutePoints({
    super.key,
    required this.pickup,
    required this.destination,
  });

  final String pickup;
  final String destination;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RouteRow(
          dotColor: AppColors.coral,
          label: 'Jemput',
          address: pickup,
          showConnector: true,
        ),
        _RouteRow(
          dotColor: AppColors.purpleDark,
          label: 'Tujuan',
          address: destination,
          showConnector: false,
        ),
      ],
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.dotColor,
    required this.label,
    required this.address,
    required this.showConnector,
  });

  final Color dotColor;
  final String label;
  final String address;
  final bool showConnector;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            const SizedBox(height: AppSpacing.xs),
            Container(
              width: AppSizes.routeDotSize,
              height: AppSizes.routeDotSize,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            if (showConnector)
              Container(
                width: AppSpacing.routeLineWidth,
                height: AppSizes.routeLineHeight,
                margin: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                color: AppColors.border,
              ),
          ],
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: showConnector ? AppSpacing.sm : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.summaryLabel),
                const SizedBox(height: AppSpacing.xxs),
                Text(address, style: AppTextStyles.summaryValue),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
