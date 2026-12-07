import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Judul grup kategori titik populer kampus (Fakultas, Perpustakaan, Kantin, Gerbang).
class SpotSectionHeader extends StatelessWidget {
  const SpotSectionHeader({
    super.key,
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.spotHeaderPadding,
      child: Text(title, style: AppTextStyles.spotSectionHeader),
    );
  }
}
