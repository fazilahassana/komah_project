import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Tampilan kosong dengan lingkaran peach, ikon ungu, judul, dan deskripsi.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon = Icons.location_on_outlined,
    this.title = 'Belum ada alamat favorit',
    this.subtitle =
        'Simpan alamat yang sering kamu tuju agar lebih cepat saat memesan.',
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSizes.pinCircleEmpty,
            height: AppSizes.pinCircleEmpty,
            decoration: const BoxDecoration(
              color: AppColors.peach,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: AppSizes.pinIconEmpty,
              color: AppColors.purpleDark,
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
            padding: AppSpacing.emptyCopyPadding,
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
          ),
        ],
      ),
    );
  }
}
