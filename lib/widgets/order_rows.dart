import 'package:flutter/material.dart';
import '../data/service_catalog.dart';
import '../models/order.dart';
import '../theme/app_colors.dart';
import 'order_detail_row.dart';

/// Baris rincian pesanan, isinya menyesuaikan layanan.
/// [onEdit] diisi -> tombol "Ubah" tampil di baris yang bisa diubah.
class OrderRows extends StatelessWidget {
  const OrderRows({
    super.key,
    required this.order,
    this.onEdit,
    this.dividers = false,
  });

  final Order order;
  final VoidCallback? onEdit;
  final bool dividers;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];

    void add(IconData icon, String label, String value,
        {bool editable = false, Color color = AppColors.primary}) {
      if (dividers && rows.isNotEmpty) rows.add(const Divider(height: 1));
      rows.add(OrderDetailRow(
        icon: icon,
        iconColor: color,
        label: label,
        value: value,
        onEdit: editable ? onEdit : null,
      ));
    }

    final note = order.note.isEmpty ? '-' : order.note;

    if (order.isFood) {
      add(Icons.storefront_outlined, 'Kantin / Warung', order.canteen ?? '-',
          editable: true);
      add(Icons.location_on, 'Lokasi Pengantaran', order.destination,
          editable: true);
      add(Icons.restaurant_menu, 'Menu Pesanan',
          '${order.menu ?? '-'}\nEstimasi ${rupiah(order.foodEstimate)}',
          editable: true, color: AppColors.textSecondary);
    } else {
      add(Icons.location_on, 'Lokasi Jemput', order.pickup, editable: true);
      add(Icons.flag_outlined, 'Tujuan', order.destination, editable: true);
      if (order.isItem) {
        add(Icons.inventory_2_outlined, 'Jenis Barang',
            order.itemCategory ?? '-',
            editable: true, color: AppColors.textSecondary);
      } else {
        add(Icons.person_outline, 'Jumlah Penumpang',
            '${order.passengers} orang',
            color: AppColors.textSecondary);
      }
    }
    add(Icons.description_outlined, 'Catatan', note,
        editable: true, color: AppColors.textSecondary);

    if (order.photo != null) {
      rows.add(Padding(
        padding: const EdgeInsets.only(top: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.memory(order.photo!,
              height: 160, width: double.infinity, fit: BoxFit.cover),
        ),
      ));
    }
    
    return Column(children: rows);
  }
}