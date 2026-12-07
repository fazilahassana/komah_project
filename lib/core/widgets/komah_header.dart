import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'komah_bottom_nav.dart';

/// Header ungu bergradasi dengan tombol kembali, teks KOMah atau progress langkah.
class KomahHeader extends StatelessWidget {
  const KomahHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.compactTitle = false,
    this.showBrand = true,
    this.onBack,
    this.onNotificationTap,
    this.onCampusSpotsTap,
    this.progressWidget,
  });

  final String title;
  final String? subtitle;
  final bool compactTitle;
  final bool showBrand;
  final VoidCallback? onBack;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onCampusSpotsTap;
  final Widget? progressWidget;

  @override
  Widget build(BuildContext context) {
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: compactTitle && !hasSubtitle
            ? AppSpacing.headerCompactPadding
            : AppSpacing.headerPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: onBack,
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.white,
                    size: AppSizes.iconLg,
                  ),
                ),
                if (progressWidget != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: progressWidget!),
                ] else ...[
                  const Spacer(),
                  if (onCampusSpotsTap != null)
                    IconButton(
                      onPressed: onCampusSpotsTap,
                      icon: const Icon(
                        Icons.explore_outlined,
                        color: AppColors.white,
                        size: AppSizes.iconLg,
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Titik Populer Kampus',
                    ),
                  if (onNotificationTap != null)
                    IconButton(
                      onPressed: onNotificationTap,
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.white,
                        size: AppSizes.iconLg,
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Notifikasi',
                    ),
                  if (showBrand) Text('KOMah', style: AppTextStyles.brand),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: AppSpacing.headerTitlePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: compactTitle
                        ? AppTextStyles.headerTitleCompact
                        : AppTextStyles.headerTitle,
                  ),
                  if (hasSubtitle) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(subtitle!, style: AppTextStyles.headerSubtitle),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kerangka layar utama dengan header ungu berdekorasi dan sheet putih melengkung.
class KomahScaffold extends StatelessWidget {
  const KomahScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.compactTitle = false,
    this.showBrand = true,
    required this.body,
    this.onBack,
    this.onNotificationTap,
    this.onCampusSpotsTap,
    this.progressWidget,
    this.bottomNavigationBar,
    this.showHomeIndicator = true,
    this.resizeToAvoidBottomInset = true,
  });

  final String title;
  final String? subtitle;
  final bool compactTitle;
  final bool showBrand;
  final Widget body;
  final VoidCallback? onBack;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onCampusSpotsTap;
  final Widget? progressWidget;
  final Widget? bottomNavigationBar;
  final bool showHomeIndicator;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.white,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        bottomNavigationBar:
            bottomNavigationBar ?? (showHomeIndicator ? const KomahHomeIndicator() : null),
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
          child: Stack(
            children: [
              // Bentuk lengkung dekoratif transparan di sisi kanan header.
              Positioned(
                top: AppSizes.headerCircleTopOffset,
                right: AppSizes.headerCircleRightOffset,
                child: IgnorePointer(
                  child: Container(
                    width: AppSizes.headerCircleTop,
                    height: AppSizes.headerCircleTop,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.headerCircleLight,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: AppSizes.headerCircleBottomTop,
                right: AppSizes.headerCircleBottomRight,
                child: IgnorePointer(
                  child: Container(
                    width: AppSizes.headerCircleBottom,
                    height: AppSizes.headerCircleBottom,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.headerCircleSubtle,
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KomahHeader(
                    title: title,
                    subtitle: subtitle,
                    compactTitle: compactTitle,
                    showBrand: showBrand,
                    onBack: onBack,
                    onNotificationTap: onNotificationTap,
                    onCampusSpotsTap: onCampusSpotsTap,
                    progressWidget: progressWidget,
                  ),
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(AppRadius.contentTop),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppRadius.contentTop),
                        ),
                        child: body,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
