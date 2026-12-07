import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/info_box.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/campus_spots/models/campus_spot.dart';
import 'package:komah_project/features/campus_spots/models/spot_role.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:komah_project/features/campus_spots/widgets/category_chip_row.dart';
import 'package:komah_project/features/campus_spots/widgets/role_picker_sheet.dart';
import 'package:komah_project/features/campus_spots/widgets/spot_list_item.dart';
import 'package:komah_project/features/campus_spots/widgets/spot_not_found.dart';
import 'package:komah_project/features/campus_spots/widgets/spot_search_field.dart';
import 'package:komah_project/features/campus_spots/widgets/spot_section_header.dart';
import 'package:provider/provider.dart';

/// Layar 09b (semua state: default, hasil cari, tidak ditemukan, terpilih) & 09c.
class CampusSpotScreen extends StatefulWidget {
  const CampusSpotScreen({super.key});

  static const String routeName = '/campus-spots';

  @override
  State<CampusSpotScreen> createState() => _CampusSpotScreenState();
}

class _CampusSpotScreenState extends State<CampusSpotScreen> {
  static const String _infoCopy =
      'Titik populer memudahkan driver menemukanmu di area kampus.';

  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final initialQuery = context.read<CampusSpotProvider>().query;
    _searchController = TextEditingController(text: initialQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _iconForCategory(SpotCategory category) {
    switch (category) {
      case SpotCategory.fakultas:
        return Icons.account_balance_outlined;
      case SpotCategory.perpustakaan:
        return Icons.menu_book_outlined;
      case SpotCategory.kantin:
        return Icons.restaurant_outlined;
      case SpotCategory.gerbang:
        return Icons.location_on_outlined;
    }
  }

  void _handleClear(CampusSpotProvider provider) {
    _searchController.clear();
    provider.clearQuery();
  }

  Future<void> _openRolePicker(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final provider = context.read<CampusSpotProvider>();
    final selected = provider.selectedSpot;
    if (selected == null) return;

    final role = await showModalBottomSheet<SpotRole>(
      context: context,
      backgroundColor: AppColors.white,
      barrierColor: AppColors.sheetScrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheetTop)),
      ),
      builder: (sheetCtx) => RolePickerSheet(
        spotName: selected.name,
        onPickupTap: () => Navigator.pop(sheetCtx, SpotRole.pickup),
        onDestinationTap: () => Navigator.pop(sheetCtx, SpotRole.destination),
      ),
    );

    if (!context.mounted || role == null) return;
    final result = provider.confirmRole(role);
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CampusSpotProvider>();
    final grouped = provider.groupedSpots;
    final categoryLabels = [
      'Semua',
      for (final category in SpotCategory.values) category.label,
    ];
    final activeCategoryIndex = provider.activeCategory == null
        ? 0
        : SpotCategory.values.indexOf(provider.activeCategory!) + 1;

    return KomahScaffold(
      title: 'Titik Populer Kampus',
      subtitle: 'Pilih lokasi jemput atau tujuan dengan cepat',
      showBrand: false,
      onBack: () => Navigator.maybePop(context),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: AppSpacing.listPadding,
            child: Column(
              children: [
                SpotSearchField(
                  controller: _searchController,
                  showClear: provider.hasQuery,
                  onChanged: provider.setQuery,
                  onClear: () => _handleClear(provider),
                ),
                const SizedBox(height: AppSpacing.md),
                CategoryChipRow(
                  labels: categoryLabels,
                  activeIndex: activeCategoryIndex,
                  onSelect: (index) {
                    final category =
                        index == 0 ? null : SpotCategory.values[index - 1];
                    provider.setCategory(category);
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: provider.isNotFound
                ? const Padding(
                    padding: AppSpacing.footerPadding,
                    child: Column(
                      children: [
                        Expanded(child: SpotNotFound()),
                        InfoBox(text: _infoCopy),
                      ],
                    ),
                  )
                : ListView(
                    padding: AppSpacing.footerPadding,
                    children: [
                      for (final entry in grouped.entries) ...[
                        SpotSectionHeader(title: entry.key.label),
                        for (final spot in entry.value)
                          SpotListItem(
                            icon: _iconForCategory(spot.category),
                            name: spot.name,
                            subtitle: spot.subtitle,
                            distanceLabel: spot.formattedDistance,
                            isSelected: provider.selectedSpot?.id == spot.id,
                            onTap: () => provider.selectSpot(spot),
                          ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      const InfoBox(text: _infoCopy),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ),
          ),
          Padding(
            padding: AppSpacing.footerPadding,
            child: GradientButton(
              text: 'Pilih Lokasi Ini',
              enabled: provider.canConfirm,
              onTap: () => _openRolePicker(context),
            ),
          ),
        ],
      ),
    );
  }
}
