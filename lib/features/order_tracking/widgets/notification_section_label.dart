import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Label pemisah grup waktu notifikasi, mis. "Hari ini" (Layar 15).
class NotificationSectionLabel extends StatelessWidget {
  const NotificationSectionLabel({
    super.key,
    this.text = 'Hari ini',
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(text, style: AppTextStyles.sectionLabel),
    );
  }
}
