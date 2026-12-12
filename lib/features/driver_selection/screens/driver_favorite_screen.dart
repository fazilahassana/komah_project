import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/driver_selection/models/driver_profile.dart';
import 'package:komah_project/features/driver_selection/providers/driver_provider.dart';
import 'package:komah_project/features/driver_selection/screens/driver_detail_screen.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_list_card.dart';
import 'package:komah_project/features/driver_selection/widgets/driver_state_view.dart';
import 'package:komah_project/models/order.dart';
import 'package:provider/provider.dart';

/// Layar 15 - Driver Favorit
/// (15b konfirmasi hapus, 15c favorit kosong, 15d berhasil ditambahkan).
class DriverFavoriteScreen extends StatelessWidget {
  const DriverFavoriteScreen({super.key, required this.order});

  final Order order;

  void _openDetail(BuildContext context, DriverProfile driver) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => DriverDetailScreen(order: order, driver: driver),
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    DriverProfile driver,
  ) async {
    final provider = context.read<DriverProvider>();
    final ok = await showDriverConfirmSheet(
      context,
      title: 'Hapus ${driver.name} dari favorit?',
      message: 'Kamu bisa menambahkannya lagi kapan saja.',
      confirmLabel: 'Ya, Hapus',
    );
    if (ok == true) provider.removeFavorite(driver.id);
  }

  void _add(BuildContext context, DriverProfile driver) {
    context.read<DriverProvider>().addFavorite(driver.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.greenSoft,
          elevation: 0,
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: AppSizes.iconSm,
                color: AppColors.greenText,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '${driver.name} ditambahkan ke favorit',
                  style: AppTextStyles.chipGreen,
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DriverProvider>();
    final favorites = provider.favorites;
    final suggestions = provider.suggestions;
    final isEmpty = favorites.isEmpty;

    return KomahScaffold(
      title: 'Driver Favorit',
      subtitle: 'Kelola driver andalan kamu di kampus.',
      onBack: () => Navigator.maybePop(context),
      body: Column(
        children: [
          Expanded(
            child: isEmpty
                ? const DriverStateMessage(
                    icon: Icons.favorite_border_rounded,
                    iconColor: AppColors.red,
                    iconBackground: AppColors.redSoft,
                    title: 'Belum ada driver favorit',
                    message: 'Tambahkan driver andalanmu dari daftar driver.',
                  )
                : ListView(
                    padding: AppSpacing.listPadding,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Tersimpan (${favorites.length})',
                            style: AppTextStyles.cardTitle,
                          ),
                          Text(
                            'Siap dipesan kapan saja',
                            style: AppTextStyles.cardSubtitle,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.smd),
                      for (final driver in favorites)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.smd,
                          ),
                          child: FavoriteDriverCard(
                            driver: driver,
                            onRemove: () => _confirmRemove(context, driver),
                            onChoose: () => _openDetail(context, driver),
                          ),
                        ),
                      if (suggestions.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.smd),
                        Text(
                          'Tambah Driver Favorit',
                          style: AppTextStyles.cardTitle,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Driver yang pernah mengantarmu disarankan di sini.',
                          style: AppTextStyles.cardSubtitle,
                        ),
                        const SizedBox(height: AppSpacing.smd),
                        for (final driver in suggestions)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: SuggestionDriverCard(
                              driver: driver,
                              onAdd: () => _add(context, driver),
                            ),
                          ),
                      ],
                    ],
                  ),
          ),
          if (isEmpty)
            Padding(
              padding: AppSpacing.footerPadding,
              child: GradientButton(
                text: 'Lihat Daftar Driver',
                trailingIcon: null,
                onTap: () => Navigator.maybePop(context),
              ),
            ),
        ],
      ),
    );
  }
}
