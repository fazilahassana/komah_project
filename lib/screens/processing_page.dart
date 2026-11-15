import 'package:flutter/material.dart';

import '../data/service_catalog.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/gradient_button.dart';
import '../widgets/info_banner.dart';
import '../widgets/step_indicator.dart';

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

      setState(() => _status = OrderStatus.success);

      // [NAVIGATION] Ganti Processing dengan Berhasil (tidak bisa back ke loading).
      // Mengirim: Order yang sudah tersimpan (id + nomor pesanan).
      Navigator.pushReplacementNamed(context, AppRoutes.orderSuccess,
          arguments: saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = OrderStatus.error); // [STATE] gagal
    }
  }

  @override
  Widget build(BuildContext context) {
    final isError = _status == OrderStatus.error;
    final name = widget.order.service.replaceFirst('Antar ', '').toLowerCase();

    // [FEEDBACK] Back ditahan saat loading.
    return PopScope(
      canPop: isError,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontalPadding,
              vertical: AppSpacing.lg,
            ),
            child: Column(children: [
              const StepIndicator(currentStep: 3),
              const Spacer(),
              Container(
                width: 220,
                height: 220,
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: AppColors.softOrange),
                child: Icon(
                  isError
                      ? Icons.error_outline
                      : serviceIcon(widget.order.service),
                  size: 90,
                  color: isError ? AppColors.error : AppColors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                isError ? 'Pesanan gagal dibuat' : 'Memproses pesanan...',
                style: AppTextStyles.screenTitle.copyWith(fontSize: 22),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                isError
                    ? 'Terjadi kendala saat membuat pesanan.\nSilakan coba lagi.'
                    : 'Mohon tunggu sebentar,\npesanan antar $name kamu sedang dibuat.',
                textAlign: TextAlign.center,
                style: AppTextStyles.screenSubtitle,
              ),
              const SizedBox(height: AppSpacing.xl),
              if (_status == OrderStatus.loading)
                const CircularProgressIndicator(color: AppColors.primary),
              if (isError)
                GradientButton(
                  text: 'Coba Lagi',
                  textStyle: AppTextStyles.buttonText,
                  onPressed: _processOrder,
                ),
              const Spacer(),
              const InfoBanner(
                text: 'Jangan keluar dari halaman ini sampai proses selesai.',
              ),
            ]),
          ),
        ),
      ),
    );
  }
}