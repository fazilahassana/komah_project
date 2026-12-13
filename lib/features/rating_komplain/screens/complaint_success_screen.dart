import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/komah_header_page.dart';
import '../../../widgets/primary_button.dart';
import '../widgets/m5_widgets.dart';
import 'complaint_list_screen.dart';
import 'help_center_screen.dart';

/// Layar M5.14 — Konfirmasi "Komplain berhasil diajukan" setelah komplain tersimpan di MySQL.
class ComplaintSuccessScreen extends StatelessWidget {
  const ComplaintSuccessScreen({
    super.key,
    this.complaintNumber = '#KP-00521',
  });

  static const String routeName = '/komplain-terkirim';

  final String complaintNumber;

  @override
  Widget build(BuildContext context) {
    return KomahHeaderPage(
      title: 'Komplain Terkirim',
      subtitle: 'Pengajuan komplain',
      trailing: const M5BrandTrailing(),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            text: 'Lihat Daftar Komplain',
            onPressed: () {
              Navigator.pushReplacementNamed(
                context,
                ComplaintListScreen.routeName,
              );
            },
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: TextButton(
              onPressed: () {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  HelpCenterScreen.routeName,
                  (route) => route.isFirst,
                );
              },
              child: Text(
                'Kembali ke Menu',
                style: AppTextStyles.fieldLabel.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
            ),
          ),
        ],
      ),
      body: M5StateMessageCard(
        icon: Icons.check_rounded,
        title: 'Komplain berhasil diajukan',
        subtitle:
            'Komplain $complaintNumber sudah kami terima. Pantau perkembangannya dari daftar komplain.',
      ),
    );
  }
}
