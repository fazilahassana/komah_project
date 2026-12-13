import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/komah_header_page.dart';
import '../../../widgets/primary_button.dart';
import '../widgets/m5_widgets.dart';
import 'help_center_screen.dart';
import 'review_list_screen.dart';

/// Layar M5.05 — Layar konfirmasi "Terima kasih!" setelah ulasan berhasil dikirim.
class ReviewThankYouScreen extends StatelessWidget {
  const ReviewThankYouScreen({
    super.key,
    this.driverName = 'Budi',
  });

  static const String routeName = '/ulasan-terkirim';

  final String driverName;

  @override
  Widget build(BuildContext context) {
    return KomahHeaderPage(
      title: 'Ulasan Terkirim',
      subtitle: 'Rating & ulasan',
      trailing: const M5BrandTrailing(),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            text: 'Lihat Ulasan Saya',
            onPressed: () {
              Navigator.pushReplacementNamed(
                context,
                ReviewListScreen.routeName,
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
        title: 'Terima kasih!',
        subtitle:
            'Ulasanmu untuk $driverName sudah terkirim. Masukanmu membantu meningkatkan layanan KOMAh.',
      ),
    );
  }
}
