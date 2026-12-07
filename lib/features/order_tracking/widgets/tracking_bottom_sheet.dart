import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';

/// Bottom sheet dapat digeser pada layar Pelacakan Pesanan (Layar 16).
class TrackingBottomSheet extends StatelessWidget {
  const TrackingBottomSheet({
    super.key,
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: AppSpacing.sheetInitial,
      minChildSize: AppSpacing.sheetMin,
      maxChildSize: AppSpacing.sheetMax,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.contentTop),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.floatingShadow,
                blurRadius: AppSpacing.shadowBlur,
                offset: Offset(0, -AppSpacing.xs),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: ListView(
              controller: scrollController,
              padding: AppSpacing.trackingSheetPadding,
              children: [
                Center(
                  child: Container(
                    width: AppSizes.dragHandleWidth,
                    height: AppSizes.dragHandleHeight,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ...children,
              ],
            ),
          ),
        );
      },
    );
  }
}
