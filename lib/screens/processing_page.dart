import 'package:flutter/material.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/main.dart';
import 'package:provider/provider.dart';

import '../data/service_catalog.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/info_banner.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/primary_button.dart';

// [STATE] StatefulWidget: tampilan berubah loading -> error.
class ProcessingPage extends StatefulWidget {
  const ProcessingPage({super.key, required this.order});

  // [NAVIGATION] Order diterima dari Konfirmasi.
  final Order order;

  @override
  State<ProcessingPage> createState() => _ProcessingPageState();
}

class _ProcessingPageState extends State<ProcessingPage> {
  final _repository = OrderRepository();

  // [STATE] Dimulai dari loading.
  OrderStatus _status = OrderStatus.loading;
  String _errorMessage = 'Terjadi kendala saat membuat pesanan.';

  @override
  void initState() {
    super.initState();
    _processOrder(); // proses otomatis begitu halaman tampil
  }

  // [ASYNC/AWAIT] Memanggil repository dan menunggu hasilnya.
  Future<void> _processOrder() async {
    setState(() => _status = OrderStatus.loading);
    try {
      final saved = await _repository.createOrder(widget.order);
      if (!mounted) return; // halaman bisa saja sudah ditutup
 
      // [NOTIFICATION] Pesanan berhasil dibuat.
      final notification =
          context.read<NotificationProvider>().addOrderCreated(
                orderId: '${saved.id}',
                orderNumber: saved.orderNumber ?? '-',
                service: saved.service,
              );
      notificationService.showLocalNotificationBanner(
        context: context,
        title: notification.title,
        body: notification.body,
        type: 'orderCreated',
        orderId: notification.orderId,
        openNotificationsOnTap: true,
      );
            
      setState(() => _status = OrderStatus.success);

      // [NAVIGATION] Ganti Memproses dengan Berhasil (tidak bisa back ke loading).
      // Mengirim: Order yang sudah tersimpan (id + nomor pesanan).
      Navigator.pushReplacementNamed(context, AppRoutes.orderSuccess,
          arguments: saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = OrderStatus.error; // [STATE] gagal
        _errorMessage = e is ApiException
            ? e.message
            : 'Terjadi kendala saat membuat pesanan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isError = _status == OrderStatus.error;

    // [FEEDBACK] Saat loading, tombol back ditahan agar proses tidak terputus.
    return PopScope(
      canPop: isError,
      child: KomahHeaderPage(
        title: isError ? 'Pesanan gagal' : 'Memproses pesanan',
        subtitle: isError
            ? 'Belum berhasil, coba lagi ya.'
            : 'Mohon tunggu sebentar, ya.',
        showBack: isError,
        body: Column(
          children: [
            const SizedBox(height: 16),
            Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isError ? AppColors.errorSurface : AppColors.peach,
              ),
              child: Icon(
                isError
                    ? Icons.error_outline
                    : serviceIcon(widget.order.service),
                size: 72,
                color: isError ? AppColors.errorRed : AppColors.orange,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              isError ? 'Pesanan gagal dibuat' : 'Tunggu sebentar, ya',
              style: AppTextStyles.sectionTitle,
            ),
            const SizedBox(height: 6),
            Text(
              isError
                  ? _errorMessage
                  : 'Kami lagi memproses permintaan ${widget.order.service.toLowerCase()} kamu.',
              textAlign: TextAlign.center,
              style: AppTextStyles.screenSubtitle,
            ),
            const SizedBox(height: 24),
            if (!isError)
              const CircularProgressIndicator(color: AppColors.orange),
            if (isError)
              PrimaryButton(
                text: 'Coba Lagi',
                icon: Icons.refresh,
                onPressed: _processOrder,
              ),
            const SizedBox(height: 28),
            const InfoBanner(
              text: 'Jangan keluar dari halaman ini sampai proses selesai.',
            ),
          ],
        ),
      ),
    );
  }
}