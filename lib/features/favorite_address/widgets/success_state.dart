import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Ilustrasi sukses penyimpanan alamat dengan lingkaran peach, pin, dan badge centang.
class SuccessState extends StatelessWidget {
  const SuccessState({
    super.key,
    this.title = 'Alamat Berhasil\nDisimpan!',
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: AppSizes.pinCircleLg,
          height: AppSizes.pinCircleLg,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: AppSizes.pinCircleLg,
                height: AppSizes.pinCircleLg,
                decoration: const BoxDecoration(
                  color: AppColors.peach,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  size: AppSizes.pinIconLg,
                  color: AppColors.purpleDark,
                ),
              ),
              Positioned(
                right: AppSpacing.xxs,
                bottom: AppSpacing.xxs,
                child: Container(
                  width: AppSizes.checkBadge,
                  height: AppSizes.checkBadge,
                  decoration: BoxDecoration(
                    color: AppColors.greenSoft,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.white,
                      width: AppSpacing.borderBadge,
                    ),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: AppSizes.checkBadgeIcon,
                    color: AppColors.green,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.successTitle,
        ),
      ],
    );
  }
}
