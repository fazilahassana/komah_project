import 'package:flutter/material.dart';

import '../models/order.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Chip status pesanan. Warna selalu disertai label teks.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.progress});
  final OrderProgress progress;

  @override
  Widget build(BuildContext context) {
    Color fg = AppColors.orange;
    Color bg = AppColors.peach;
    switch (progress) {
      case OrderProgress.waiting:
        break;
      case OrderProgress.driverFound:
      case OrderProgress.driverOnTheWay:
      case OrderProgress.inProgress:
        fg = AppColors.purple;
        bg = AppColors.infoBg;
        break;
      case OrderProgress.done:
        fg = AppColors.success;
        bg = AppColors.successSurface;
        break;
      case OrderProgress.cancelled:
        fg = AppColors.errorRed;
        bg = AppColors.errorSurface;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Text(progress.label,
          style: AppTextStyles.fieldLabel.copyWith(color: fg, fontSize: 11)),
    );
  }
}