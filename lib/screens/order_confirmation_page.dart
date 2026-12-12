import 'package:flutter/material.dart';

import '../models/order.dart';
import '../routes/app_routes.dart';
import '../widgets/info_banner.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/order_summary.dart';
import '../widgets/primary_button.dart';

// Hanya menampilkan data yang diterima -> StatelessWidget.
class OrderConfirmationPage extends StatelessWidget {
  const OrderConfirmationPage({super.key, required this.order});

  // [NAVIGATION] Order diterima dari halaman Detail Pesanan.
  final Order order;

  // [INPUT/EVENT] "Ubah" detail/catatan: kembali ke form, isian tetap.
  void _editDetail(BuildContext context) => Navigator.pop(context);

  // [INPUT/EVENT] "Ubah" layanan: mulai lagi dari Pilih Layanan.
  void _editService(BuildContext context) {
    Navigator.pushReplacementNamed(context, AppRoutes.selectService,
        arguments: order.service);
  }

  // [INPUT/EVENT] "Buat Pesanan": lanjut ke Memproses.
  void _create(BuildContext context) {
    // [NAVIGATION] Mengirim: Order. Repository dipanggil di Memproses.
    Navigator.pushNamed(context, AppRoutes.processing, arguments: order);
  }

  @override
  Widget build(BuildContext context) {
    return KomahHeaderPage(
      title: 'Konfirmasi pesanan',
      subtitle: 'Pastikan semuanya sudah pas, ya.',
      step: 3,
      totalSteps: 3,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RouteCard(order: order, dateLabel: 'Hari ini'),
          const SizedBox(height: 12),
          // [FEEDBACK] Data ditampilkan ulang agar bisa diperiksa.
          SummaryRow(
            label: 'Layanan',
            value: order.service,
            onEdit: () => _editService(context),
          ),
          SummaryRow(
            label: 'Detail',
            value: orderDetailText(order),
            onEdit: () => _editDetail(context),
          ),
          OrderPhoto(order: order),
          SummaryRow(
            label: 'Catatan',
            value: order.note.isEmpty ? '-' : order.note,
            onEdit: () => _editDetail(context),
          ),
          const SizedBox(height: 12),
          CostBreakdown(order: order),
          const SizedBox(height: 16),
          const InfoBanner(
            text: 'Setelah pesanan dibuat, detailnya hanya bisa diubah '
                'selama driver belum menerima.',
          ),
        ],
      ),
      bottom: PrimaryButton(
        text: 'Buat Pesanan',
        onPressed: () => _create(context),
      ),
    );
  }
}