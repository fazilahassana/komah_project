import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';

/// Garis indikator home ungu di bagian paling bawah layar.
class KomahHomeIndicator extends StatelessWidget {
  const KomahHomeIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: AppSpacing.homeIndicatorPadding,
        child: Center(
          heightFactor: 1.0,
          child: Container(
            width: AppSizes.homeIndicatorWidth,
            height: AppSizes.homeIndicatorHeight,
            decoration: BoxDecoration(
              color: AppColors.purpleDark,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ),
      ),
    );
  }
}

/// Navigasi bawah 4 tab KOMAH (Beranda, Pesanan, Chat, Profil).
class KomahBottomNav extends StatelessWidget {
  const KomahBottomNav({
    super.key,
    this.currentIndex = 3,
    this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int>? onTap;

  static const _tabs = [
    (Icons.home_outlined, 'Beranda'),
    (Icons.assignment_outlined, 'Pesanan'),
    (Icons.chat_bubble_outline_rounded, 'Chat'),
    (Icons.person_outline_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(color: AppColors.border, width: AppSpacing.borderThin),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: AppSizes.bottomNavHeight,
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: onTap == null ? null : () => onTap!(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _tabs[i].$1,
                            size: AppSizes.iconLg,
                            color: i == currentIndex ? AppColors.purpleDark : AppColors.textMuted,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _tabs[i].$2,
                            style: i == currentIndex
                                ? AppTextStyles.navLabelActive
                                : AppTextStyles.navLabelInactive,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Container(
                            width: AppSizes.navDotSize,
                            height: AppSizes.navDotSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == currentIndex ? AppColors.coral : AppColors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const KomahHomeIndicator(),
        ],
      ),
    );
  }
}
