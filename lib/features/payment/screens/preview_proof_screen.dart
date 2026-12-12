import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/payment/widgets/payment_widgets.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:komah_project/services/payment_notification_service.dart';
import 'package:provider/provider.dart';

class PreviewProofScreen extends StatelessWidget {
  const PreviewProofScreen({super.key, required this.order});

  final PaymentOrder order;

  @override
  Widget build(BuildContext context) {
    final proofImage = context.watch<PaymentProvider>().proofImage;
    return KomahScaffold(
      title: 'Preview Bukti',
      subtitle: 'Periksa bukti sebelum dikirim.',
      showBrand: false,
      progressWidget: const PaymentProgress(step: 3),
      onBack: () => Navigator.maybePop(context),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (proofImage == null)
              Container(
                height: 280,
                decoration: BoxDecoration(
                  color: AppColors.creamSoft,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: const Center(child: Text('Belum ada bukti pembayaran.')),
              )
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: FutureBuilder<Uint8List>(
                  future: proofImage.readAsBytes(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Container(
                        height: 300,
                        color: AppColors.creamSoft,
                        alignment: Alignment.center,
                        child: Text(
                          'Gambar bukti tidak dapat ditampilkan: ${snapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const SizedBox(
                        height: 300,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    return Image.memory(
                      snapshot.data!,
                      height: 300,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    );
                  },
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: AppSpacing.infoBoxPadding,
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                borderRadius: BorderRadius.circular(AppRadius.banner),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.greenText),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Bukti pembayaran berhasil diunggah',
                      style: AppTextStyles.bannerText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PaymentOutlineButton(
              text: 'Ganti Bukti',
              icon: Icons.refresh_rounded,
              onPressed: () {
                context.read<PaymentProvider>().clearProofImage();
                Navigator.pushNamed(
                  context,
                  AppRoutes.uploadProof,
                  arguments: order,
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            GradientButton(
              text: 'Konfirmasi Bukti',
              enabled: proofImage != null,
              onTap:
                  proofImage == null
                      ? null
                      : () async {
                        await PaymentNotificationService.instance
                            .requestPermission();
                        if (!context.mounted) return;
                        Navigator.pushNamed(
                          context,
                          AppRoutes.paymentVerification,
                          arguments: order,
                        );
                      },
            ),
          ],
        ),
      ),
    );
  }
}
