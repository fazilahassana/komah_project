import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Kotak informasi berlatar ungu muda dengan ikon (i).
class InfoBox extends StatelessWidget {
  const InfoBox({
    super.key,
    required this.text,
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppSpacing.infoBoxPadding,
      decoration: BoxDecoration(
        color: AppColors.purpleSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xxs),
            child: Icon(
              Icons.info_outline_rounded,
              size: AppSizes.iconSm,
              color: AppColors.purpleDark,
            ),
          ),
          const SizedBox(width: AppSpacing.smd),
          Expanded(
            child: Text(text, style: AppTextStyles.infoText),
          ),
        ],
      ),
    );
  }
}
