import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Varian chip status pesanan & driver.
enum StatusChipVariant {
  driverOnTheWay,
  inProgress,
  inProgressHistory,
  completed,
}

/// Chip status berbentuk pill pada layar 16 dan 17.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.variant,
  });

  final StatusChipVariant variant;

  String get _label {
    switch (variant) {
      case StatusChipVariant.driverOnTheWay:
        return 'Driver menuju lokasi';
      case StatusChipVariant.inProgress:
        return 'Dalam perjalanan';
      case StatusChipVariant.inProgressHistory:
        return 'Dalam Proses';
      case StatusChipVariant.completed:
        return 'Selesai';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCompleted = variant == StatusChipVariant.completed;
    return Container(
      padding: AppSpacing.chipPadding,
      decoration: BoxDecoration(
        color: isCompleted ? AppColors.greenSoft : AppColors.peach,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        _label,
        style: isCompleted ? AppTextStyles.chipGreen : AppTextStyles.chipPeach,
      ),
    );
  }
}
