import 'package:flutter/material.dart';

import '../data/service_catalog.dart';
import '../models/order.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Format rupiah tanpa spasi, sesuai desain: Rp8.000 / -Rp2.000.
String rp(int v) => rupiah(v).replaceAll('Rp ', 'Rp');

/// Teks "Detail" per layanan.
String orderDetailText(Order o) {
  if (o.isFood) {
    return '${o.menu ?? '-'}\nEstimasi ${rp(o.foodEstimate)}';
  }
  if (o.isItem) {
    return '${o.itemCategory ?? '-'}\nBerat ${o.weightLabel}';
  }
  return '${o.passengers} penumpang';
}

/// Kartu "Rute perjalanan": layanan, titik jemput/kantin, dan tujuan.
class RouteCard extends StatelessWidget {
  const RouteCard({super.key, required this.order, this.dateLabel});

  final Order order;
  final String? dateLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Rute perjalanan',
                    style: AppTextStyles.cardTitle.copyWith(fontSize: 15)),
              ),
              if (dateLabel != null)
                Text(dateLabel!, style: AppTextStyles.detailLabel),
            ],
          ),
          const SizedBox(height: 6),
          Text(order.service,
              style: AppTextStyles.fieldLabel
                  .copyWith(color: AppColors.purple, fontSize: 13)),
          const SizedBox(height: 14),
          _Stop(
            color: AppColors.orange,
            label: order.isFood ? 'Kantin' : 'Jemput',
            value: order.pickup,
          ),
          const SizedBox(height: 12),
          _Stop(
            color: AppColors.purple,
            label: order.isFood ? 'Antar ke' : 'Tujuan',
            value: order.destination,
          ),
        ],
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({required this.color, required this.label, required this.value});
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Icon(Icons.circle, size: 10, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.detailLabel),
              Text(value,
                  style: AppTextStyles.fieldLabel.copyWith(fontSize: 15)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Satu baris ringkasan: label kecil, nilai, dan tautan "Ubah" opsional.
class SummaryRow extends StatelessWidget {
  const SummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.onEdit,
  });

  final String label;
  final String value;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.detailLabel),
                const SizedBox(height: 2),
                Text(value,
                    style: AppTextStyles.fieldLabel.copyWith(fontSize: 15)),
              ],
            ),
          ),
          if (onEdit != null)
            InkWell(
              onTap: onEdit,
              child: Padding(
                padding: const EdgeInsets.only(left: 12, top: 4),
                child: Text('Ubah',
                    style: AppTextStyles.cardTitle.copyWith(fontSize: 14)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Foto barang (jika ada).
class OrderPhoto extends StatelessWidget {
  const OrderPhoto({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final p = order.photo;
    if (p == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(p,
            height: 150, width: double.infinity, fit: BoxFit.cover),
      ),
    );
  }
}

/// Rincian tarif: ongkos, biaya, diskon, dan total (oranye).
class CostBreakdown extends StatelessWidget {
  const CostBreakdown({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Rincian tarif',
                    style: AppTextStyles.cardTitle.copyWith(fontSize: 15)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.peach,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(order.service,
                    style: AppTextStyles.detailLabel
                        .copyWith(color: AppColors.navy, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final l in order.costLines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l.label, style: AppTextStyles.screenSubtitle),
                  Text(rp(l.amount),
                      style: AppTextStyles.fieldLabel
                          .copyWith(fontWeight: FontWeight.w400)),
                ],
              ),
            ),
          const Divider(height: 18, color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total',
                  style: AppTextStyles.cardTitle
                      .copyWith(color: AppColors.orange)),
              Text(rp(order.total),
                  style: AppTextStyles.cardTitle
                      .copyWith(color: AppColors.orange)),
            ],
          ),
        ],
      ),
    );
  }
}