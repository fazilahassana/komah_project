import 'package:flutter/material.dart';

import '../data/service_catalog.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/gradient_button.dart';
import '../widgets/info_banner.dart';

// [STATE] StatefulWidget karena pilihan layanan berubah saat kartu ditekan.
class SelectServicePage extends StatefulWidget {
  const SelectServicePage({super.key});

  @override
  State<SelectServicePage> createState() => _SelectServicePageState();
}

class _SelectServicePageState extends State<SelectServicePage> {
  static const _services = ['Antar Orang', 'Antar Makanan', 'Antar Barang'];

  // [STATE] Pilihan awal: Antar Orang.
  String _selected = 'Antar Orang';

  // [INPUT/EVENT] Tombol "Lanjutkan".
  void _continue() {
    // [NAVIGATION] Mengirim: String nama layanan terpilih.
    Navigator.pushNamed(context, AppRoutes.orderForm, arguments: _selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontalPadding,
                  vertical: AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      icon: const Icon(Icons.arrow_back,
                          color: AppColors.textPrimary),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Mau pesan apa?', style: AppTextStyles.screenTitle),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Pilih jenis layanan sesuai kebutuhan kamu.',
                        style: AppTextStyles.screenSubtitle),
                    const SizedBox(height: AppSpacing.xl),
                    for (final s in _services) ...[
                      _ServiceCard(
                        service: s,
                        selected: _selected == s,
                        // [INPUT/EVENT] Memilih kartu -> setState.
                        onTap: () => setState(() => _selected = s),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    const InfoBanner(
                      text: 'Semua layanan menggunakan kendaraan motor '
                          'untuk mobilitas di kampus.',
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontalPadding,
                AppSpacing.sm,
                AppSpacing.screenHorizontalPadding,
                AppSpacing.lg,
              ),
              child: GradientButton(
                text: 'Lanjutkan',
                textStyle: AppTextStyles.buttonText,
                icon: Icons.arrow_forward_rounded,
                onPressed: _continue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.selected,
    required this.onTap,
  });

  final String service;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          // [STATE] Border oranye = kartu terpilih.
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.cardBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.softOrange,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(serviceIcon(service),
                size: 36, color: AppColors.primary),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(service, style: AppTextStyles.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(serviceDescription(service),
                    style: AppTextStyles.detailLabel
                        .copyWith(fontSize: 12, height: 1.5)),
              ],
            ),
          ),
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? AppColors.primary : Colors.transparent,
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.cardBorder,
                width: 2,
              ),
            ),
            child: selected
                ? const Icon(Icons.check, size: 16, color: AppColors.white)
                : null,
          ),
        ]),
      ),
    );
  }
}