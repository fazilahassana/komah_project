import 'package:flutter/material.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Navigasi bawah. Beranda & Pesanan berfungsi; Chat & Profil milik modul lain.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.current});
  final int current; // 0 Beranda, 1 Pesanan

  void _tap(BuildContext context, int i) {
    if (i == current) return;
    if (i == 0) {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    } else if (i == 1) {
      Navigator.pushReplacementNamed(context, AppRoutes.orders);
    } else if (i == 3) {
      Navigator.pushNamed(context, AppRoutes.favoriteAddresses);
    } else {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(
          content: Text('Fitur ini dikerjakan modul lain.'),
          behavior: SnackBarBehavior.floating,
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_outlined, 'Beranda'),
      (Icons.receipt_long_outlined, 'Pesanan'),
      (Icons.chat_bubble_outline, 'Chat'),
      (Icons.account_circle_outlined, 'Profil'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < items.length; i++)
                InkWell(
                  onTap: () => _tap(context, i),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(items[i].$1,
                            color: i == current
                                ? AppColors.primary
                                : AppColors.textPrimary),
                        Text(items[i].$2,
                            style: AppTextStyles.detailLabel.copyWith(
                                fontSize: 11,
                                color: i == current
                                    ? AppColors.primary
                                    : AppColors.textPrimary)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}