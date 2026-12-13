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
      Navigator.pushReplacementNamed(context, AppRoutes.profile);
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
      (Icons.assignment_outlined, 'Pesanan'),
      (Icons.chat_bubble_outline, 'Chat'),
      (Icons.person_outline, 'Profil'),
    ];
    return Material(
      color: AppColors.white,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => _tap(context, i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(items[i].$1,
                                size: 24,
                                color: i == current
                                    ? AppColors.orange
                                    : AppColors.gray),
                            const SizedBox(height: 2),
                            Text(items[i].$2,
                                style: AppTextStyles.detailLabel.copyWith(
                                    fontSize: 11,
                                    color: i == current
                                        ? AppColors.orange
                                        : AppColors.gray)),
                            const SizedBox(height: 3),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == current
                                    ? AppColors.orange
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}