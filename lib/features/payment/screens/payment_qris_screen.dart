import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/widgets/payment_widgets.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:komah_project/services/payment_notification_service.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class PaymentQrisScreen extends StatefulWidget {
  const PaymentQrisScreen({super.key, required this.order});

  final PaymentOrder order;

  @override
  State<PaymentQrisScreen> createState() => _PaymentQrisScreenState();
}

class _PaymentQrisScreenState extends State<PaymentQrisScreen> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );
  String? _scannedValue;
  String? _scanError;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_scannedValue != null) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value == null || value.isEmpty) continue;
      setState(() {
        _scannedValue = value;
        _scanError = null;
      });
      _scannerController.stop();
      return;
    }
  }

  Future<void> _confirmQrisPayment() async {
    await PaymentNotificationService.instance.requestPermission();
    if (!mounted) return;
    Navigator.pushNamed(
      context,
      AppRoutes.paymentVerification,
      arguments: widget.order,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scanComplete = _scannedValue != null;
    return KomahScaffold(
      title: 'Pembayaran QRIS',
      subtitle: 'Scan QRIS milik driver untuk melanjutkan.',
      showBrand: false,
      progressWidget: const PaymentProgress(step: 2),
      onBack: () => Navigator.maybePop(context),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PaymentOrderSummary(order: widget.order),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.creamSoft,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 300,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      child:
                          scanComplete
                              ? Container(
                                color: AppColors.purpleSoft,
                                alignment: Alignment.center,
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.qr_code_2_rounded,
                                      color: AppColors.greenText,
                                      size: 64,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Text(
                                      'QR driver berhasil dipindai',
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.cardTitle,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      _scannedValue!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.cardSubtitle,
                                    ),
                                  ],
                                ),
                              )
                              : Stack(
                                fit: StackFit.expand,
                                children: [
                                  MobileScanner(
                                    controller: _scannerController,
                                    onDetect: _onDetect,
                                    onDetectError: (error, stackTrace) {
                                      if (!mounted) return;
                                      setState(() {
                                        _scanError =
                                            'Kamera tidak dapat digunakan. Izinkan akses kamera atau scan QR driver dengan aplikasi pembayaran.';
                                      });
                                    },
                                  ),
                                  Center(
                                    child: IgnorePointer(
                                      child: Container(
                                        width: 220,
                                        height: 220,
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: AppColors.white,
                                            width: 3,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.card,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: AppSpacing.md,
                                    right: AppSpacing.md,
                                    bottom: AppSpacing.md,
                                    child: Text(
                                      'Arahkan kamera ke QRIS milik driver',
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.buttonPrimary,
                                    ),
                                  ),
                                  if (_scanError != null)
                                    ColoredBox(
                                      color: AppColors.textTitle.withValues(
                                        alpha: 0.88,
                                      ),
                                      child: Center(
                                        child: Padding(
                                          padding: const EdgeInsets.all(
                                            AppSpacing.lg,
                                          ),
                                          child: Text(
                                            _scanError!,
                                            textAlign: TextAlign.center,
                                            style: AppTextStyles.buttonPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('Total pembayaran', style: AppTextStyles.summaryLabel),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    widget.order.formattedTotalCost,
                    style: AppTextStyles.totalValue.copyWith(fontSize: 20),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Arahkan kamera ke QRIS milik driver, lalu selesaikan pembayaran langsung di depan driver.',
              textAlign: TextAlign.center,
              style: AppTextStyles.cardSubtitle,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (scanComplete) ...[
              GradientButton(
                text: 'Konfirmasi Pembayaran',
                onTap: _confirmQrisPayment,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () async {
                  setState(() {
                    _scannedValue = null;
                    _scanError = null;
                  });
                  await _scannerController.start();
                },
                child: const Text('Scan ulang'),
              ),
            ] else ...[
              OutlinedButton.icon(
                onPressed: () async {
                  await _scannerController.toggleTorch();
                },
                icon: const Icon(Icons.flashlight_on_rounded),
                label: const Text('Nyalakan / matikan flash'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () async {
                  setState(() => _scanError = null);
                  await _scannerController.start();
                },
                child: const Text('Scan ulang'),
              ),
              const SizedBox(height: AppSpacing.xs),
              PaymentOutlineButton(
                text: 'Sudah Scan & Bayar ke Driver',
                icon: Icons.check_circle_outline_rounded,
                onPressed: _confirmQrisPayment,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
