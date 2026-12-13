import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/komah_header_page.dart';
import '../widgets/m5_widgets.dart';
import 'complaint_list_screen.dart';
import 'emergency_contact_list_screen.dart';
import 'review_list_screen.dart';
import 'share_trip_screen.dart';

/// Layar M5.01 — Menu utama Pusat Bantuan (100% sesuai desain Figma, berisi 4 kartu layanan).
class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  static const String routeName = '/pusat-bantuan';

  @override
  Widget build(BuildContext context) {
    return KomahHeaderPage(
      title: 'Pusat Bantuan',
      subtitle: 'Layanan perjalanan mahasiswa',
      showBack: Navigator.canPop(context),
      trailing: const M5BrandTrailing(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pilih Layanan',
            style: AppTextStyles.cardTitle,
          ),
          const SizedBox(height: 16),
          M5MenuCard(
            title: 'Ulasan Saya',
            subtitle: 'Lihat dan kelola ulasanmu',
            icon: Icons.star_border_rounded,
            iconBackground: AppColors.peach,
            iconColor: M5Colors.reviewIconBrown,
            onTap: () => Navigator.pushNamed(
              context,
              ReviewListScreen.routeName,
            ),
          ),
          const SizedBox(height: 16),
          M5MenuCard(
            title: 'Komplain',
            subtitle: 'Ajukan dan pantau komplain',
            icon: Icons.announcement_outlined,
            onTap: () => Navigator.pushNamed(
              context,
              ComplaintListScreen.routeName,
            ),
          ),
          const SizedBox(height: 16),
          M5MenuCard(
            title: 'Kontak Darurat',
            subtitle: 'Kelola kontak tepercaya',
            icon: Icons.verified_user_outlined,
            onTap: () => Navigator.pushNamed(
              context,
              EmergencyContactListScreen.routeName,
            ),
          ),
          const SizedBox(height: 16),
          M5MenuCard(
            title: 'Bagikan Perjalanan',
            subtitle: 'Kirim info perjalanan aktif',
            icon: Icons.share_outlined,
            onTap: () => Navigator.pushNamed(
              context,
              ShareTripScreen.routeName,
            ),
          ),
        ],
      ),
    );
  }
}
