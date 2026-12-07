import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Kartu ringkasan alamat tersimpan pada layar 25d.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.label,
    required this.fullAddress,
    this.detail,
  });

  final String label;
  final String fullAddress;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final trimmedDetail = detail?.trim() ?? '';
    final displayDetail =
        trimmedDetail.isEmpty ? 'Tidak ada detail tambahan' : trimmedDetail;

    return Container(
      width: double.infinity,
      padding: AppSpacing.summaryCardPadding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.border,
          width: AppSpacing.borderThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SummaryRow(title: 'Label', value: label),
          const SizedBox(height: AppSpacing.md),
          _SummaryRow(title: 'Alamat Lengkap', value: fullAddress),
          const SizedBox(height: AppSpacing.md),
          _SummaryRow(title: 'Detail Lokasi', value: displayDetail),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.summaryLabel),
        const SizedBox(height: AppSpacing.xxs),
        Text(value, style: AppTextStyles.summaryValue),
      ],
    );
  }
}
