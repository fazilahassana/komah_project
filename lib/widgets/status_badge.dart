import 'package:flutter/material.dart';
import '../models/order.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Label status pesanan: oranye (aktif), hijau (selesai), merah (batal).
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.progress});
  final OrderProgress progress;

  @override
  Widget build(BuildContext context) {
    Color fg = AppColors.primary;
    Color bg = AppColors.softOrange;
    if (progress == OrderProgress.cancelled) {
      fg = AppColors.error;
      bg = AppColors.error.withValues(alpha: 0.1);
    } else if (progress == OrderProgress.done) {
      fg = const Color(0xFF1E8E4E);
      bg = const Color(0xFFE6F6EC);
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