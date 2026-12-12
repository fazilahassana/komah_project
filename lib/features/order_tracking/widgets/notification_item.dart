import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Item notifikasi tanpa border kartu dengan lingkaran ikon peach di kiri (Layar 15).
class NotificationItem extends StatelessWidget {
  const NotificationItem({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.onTap,
    this.badgeLabel,
  });

  final IconData icon;
  final String title;
  final String body;
  final String timeLabel;
  final VoidCallback onTap;
  final String? badgeLabel;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Padding(
        padding: AppSpacing.notificationItemPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: AppSizes.pinCircleSm,
              height: AppSizes.pinCircleSm,
              decoration: const BoxDecoration(
                color: AppColors.peach,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: AppColors.purpleDark,
                size: AppSizes.iconMd,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.cardTitle),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(body, style: AppTextStyles.cardSubtitle),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(timeLabel, style: AppTextStyles.notificationTime),
                      if (badgeLabel != null && badgeLabel!.isNotEmpty)
                        Container(
                          padding: AppSpacing.bannerActionPadding,
                          decoration: BoxDecoration(
                            color: AppColors.peach,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(badgeLabel!, style: AppTextStyles.chipPeach),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
