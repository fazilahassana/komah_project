import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/info_box.dart';

/// Tampilan loading terpusat dengan spinner oranye dan kotak peringatan.
class LoadingState extends StatelessWidget {
  const LoadingState({
    super.key,
    required this.title,
    required this.subtitle,
    required this.infoText,
  });

  final String title;
  final String subtitle;
  final String infoText;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        children: [
          const Spacer(),
          const SizedBox(
            width: AppSizes.spinnerSize,
            height: AppSizes.spinnerSize,
            child: CircularProgressIndicator(
              strokeWidth: AppSpacing.spinnerStroke,
              strokeCap: StrokeCap.round,
              backgroundColor: AppColors.peach,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.coral),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.sectionTitle,
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: AppSpacing.loadingCopyPadding,
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          InfoBox(text: infoText),
          const Spacer(),
        ],
      ),
    );
  }
}
