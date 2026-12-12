import 'package:flutter/material.dart';

import '../data/service_catalog.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/info_banner.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/primary_button.dart';

// [STATE] StatefulWidget karena pilihan layanan berubah saat kartu ditekan.
class SelectServicePage extends StatefulWidget {
  // initial: layanan yang sudah terpilih (dari kartu layanan di Beranda).
  const SelectServicePage({super.key, this.initial});

  final String? initial;

  @override
  State<SelectServicePage> createState() => _SelectServicePageState();
}

class _SelectServicePageState extends State<SelectServicePage> {
  static const _services = ['Antar Orang', 'Antar Makanan', 'Antar Barang'];

  // [STATE] Pilihan awal: dari Beranda, atau Antar Orang.
  late String _selected = _services.contains(widget.initial)
      ? widget.initial!
      : 'Antar Orang';

  // [INPUT/EVENT] Tombol "Lanjutkan".
  void _continue() {
    // [NAVIGATION] Mengirim: String nama layanan terpilih.
    Navigator.pushNamed(context, AppRoutes.orderForm, arguments: _selected);
  }

  @override
  Widget build(BuildContext context) {
    return KomahHeaderPage(
      title: 'Mau pesan apa?',
      subtitle: 'Pilih yang kamu butuhkan, ya.',
      step: 1,
      totalSteps: 3,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pilih layanan kamu',
              style: AppTextStyles.sectionTitle.copyWith(fontSize: 16)),
          const SizedBox(height: 14),
          for (final s in _services) ...[
            _ServiceCard(
              service: s,
              selected: _selected == s,
              // [INPUT/EVENT] Memilih kartu -> setState.
              onTap: () => setState(() => _selected = s),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 4),
          const InfoBanner(text: 'Semua layanan menggunakan kendaraan motor'),
        ],
      ),
      bottom: PrimaryButton(text: 'Lanjutkan', onPressed: _continue),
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
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          // [STATE] Border oranye = kartu terpilih.
          border: Border.all(
            color: selected ? AppColors.orange : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.peach,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(serviceIcon(service),
                  size: 24, color: AppColors.purple),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(service,
                      style: AppTextStyles.cardTitle.copyWith(fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(serviceDescription(service),
                      style: AppTextStyles.detailLabel),
                ],
              ),
            ),
            // Radio: lingkaran dengan titik oranye saat dipilih.
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.orange : AppColors.border,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                            color: AppColors.orange, shape: BoxShape.circle),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}