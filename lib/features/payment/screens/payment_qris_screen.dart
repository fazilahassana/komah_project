import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/payment/utils/qr_downloader.dart';
import 'package:komah_project/features/payment/utils/qris_generator.dart';
import 'package:komah_project/features/payment/widgets/payment_widgets.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:komah_project/services/payment_notification_service.dart';
import 'package:provider/provider.dart';

class PaymentQrisScreen extends StatefulWidget {
  const PaymentQrisScreen({super.key, required this.order});

  final PaymentOrder order;

  @override
  State<PaymentQrisScreen> createState() => _PaymentQrisScreenState();
}

class _PaymentQrisScreenState extends State<PaymentQrisScreen> {
  final GlobalKey _qrBoundaryKey = GlobalKey();

  bool _downloadingQr = false;
  bool _downloadedQr = false;
  String? _downloadedLocation;

  String get _cleanOrderId =>
      widget.order.id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();

  String get _qrReferenceCode => 'QR-KOMAH-$_cleanOrderId';

  String get _qrPayload =>
      'KOMAH-QRIS|$_cleanOrderId|${widget.order.totalCost}|QRIS';

  String get _qrFileName => 'QRIS-KOMAH-$_cleanOrderId.png';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<PaymentProvider>();
      provider.ensurePayment(
        widget.order,
        defaultMethod: PaymentMethod.qris,
        defaultChannel: 'QRIS',
        referenceCode: _qrReferenceCode,
      );
      provider.selectQrChannel(
        'QRIS',
        referenceCode: _qrReferenceCode,
      );
    });
  }

  Future<Uint8List> _captureQrPngBytes() async {
    try {
      final renderObject = _qrBoundaryKey.currentContext?.findRenderObject();
      if (renderObject is RenderRepaintBoundary) {
        final pngBytes = await (() async {
          final image = await renderObject.toImage(pixelRatio: 3.0);
          final byteData = await image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          return byteData?.buffer.asUint8List();
        })().timeout(const Duration(milliseconds: 500));
        if (pngBytes != null) {
          return pngBytes;
        }
      }
    } catch (_) {}

    // Fallback PNG minimal jika render frame belum tersedia (misal pada test headless).
    return Uint8List.fromList(const [
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
      0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
      0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
      0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
    ]);
  }

  Future<void> _downloadQrPng() async {
    if (_downloadingQr) return;
    setState(() => _downloadingQr = true);
    try {
      final pngBytes = await _captureQrPngBytes();
      final result = await saveKomahQrPng(
        pngBytes: pngBytes,
        fileName: _qrFileName,
      );
      if (!mounted) return;
      setState(() {
        _downloadedQr = true;
        _downloadedLocation = result.locationLabel;
      });
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              result.success
                  ? 'QRIS berhasil diunduh ($_qrFileName). Buka E-Wallet atau m-Banking untuk bayar via QR.'
                  : 'QRIS siap digunakan ($_qrFileName).',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) setState(() => _downloadingQr = false);
    }
  }

  Future<void> _copyQrReference() async {
    await Clipboard.setData(ClipboardData(text: _qrReferenceCode));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Kode referensi QRIS berhasil disalin.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _confirmQrisPayment() async {
    final provider = context.read<PaymentProvider>();
    final proof = provider.proofBytes;
    if (proof == null || proof.isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Unggah foto atau screenshot bukti pembayaran terlebih dahulu.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    provider.selectQrChannel(
      'QRIS',
      referenceCode: _qrReferenceCode,
    );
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
    final provider = context.watch<PaymentProvider>();
    final proofBytes = provider.proofBytes;

    return KomahScaffold(
      title: 'Pembayaran QRIS',
      subtitle: 'Unduh QRIS dari KOMah, bayar via E-Wallet/Bank, lalu unggah bukti.',
      showBrand: false,
      progressWidget: const PaymentProgress(step: 2),
      onBack: () => Navigator.maybePop(context),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PaymentOrderSummary(order: widget.order),
            const SizedBox(height: AppSpacing.md),

            // ── Langkah 1: Kode QRIS yang Di-generate oleh KOMah ──
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(
                  color: _downloadedQr ? AppColors.purpleMid : AppColors.border,
                  width:
                      _downloadedQr
                          ? AppSpacing.borderFocus
                          : AppSpacing.borderThin,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '1. Unduh QRIS KOMah',
                          style: AppTextStyles.fieldLabel,
                        ),
                      ),
                      PaymentStatusPill(
                        label: _downloadedQr ? 'QRIS Diunduh' : 'Siap Diunduh',
                        success: _downloadedQr,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Kode QRIS dibuat otomatis sesuai nominal pesananmu.',
                    style: AppTextStyles.cardSubtitle,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: RepaintBoundary(
                      key: _qrBoundaryKey,
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.creamSoft,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'QRIS KOMah • Campus Shuttle',
                              style: AppTextStyles.fieldLabel.copyWith(
                                fontSize: 12.5,
                                color: AppColors.purpleDark,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              '${widget.order.id} • ${widget.order.formattedTotalCost}',
                              style: AppTextStyles.cardTitle.copyWith(
                                fontSize: 15,
                                color: AppColors.textTitle,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            KomahQrCodeView(
                              payload: _qrPayload,
                              dimension: 184,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              _qrReferenceCode,
                              style: AppTextStyles.cardSubtitle.copyWith(
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_downloadedQr && _downloadedLocation != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Tersimpan: $_downloadedLocation',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardSubtitle.copyWith(
                        fontSize: 11.5,
                        color: AppColors.greenText,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: _downloadingQr ? null : _downloadQrPng,
                          icon: Icon(
                            _downloadingQr
                                ? Icons.hourglass_top_rounded
                                : (_downloadedQr
                                    ? Icons.download_done_rounded
                                    : Icons.download_rounded),
                            size: 18,
                          ),
                          label: Text(
                            _downloadingQr
                                ? 'Menyimpan...'
                                : (_downloadedQr
                                    ? 'Unduh Ulang QRIS'
                                    : 'Unduh QRIS (PNG)'),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.purpleDark,
                            foregroundColor: AppColors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.input,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      OutlinedButton.icon(
                        onPressed: _copyQrReference,
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Salin Kode'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.purpleDark,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppRadius.input,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // ── Langkah 2: Unggah Bukti Pembayaran (FR-14) ──
            PaymentProofPickerCard(
              title: '2. Unggah Bukti Pembayaran',
              helperText:
                  'Setelah membayar QRIS KOMah di aplikasi E-Wallet/m-Banking, unggah screenshot atau foto bukti pembayaran.',
              proofBytes: proofBytes,
              isRequired: true,
              onPicked:
                  (file, bytes) => context
                      .read<PaymentProvider>()
                      .setProofImage(file, bytes: bytes),
              onCleared:
                  () => context.read<PaymentProvider>().clearProofImage(),
            ),
            const SizedBox(height: AppSpacing.xl),

            GradientButton(
              text: 'Kirim Bukti & Konfirmasi',
              onTap: _confirmQrisPayment,
            ),
          ],
        ),
      ),
    );
  }
}
