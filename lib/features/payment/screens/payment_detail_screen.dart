import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/payment/widgets/payment_widgets.dart';
import 'package:provider/provider.dart';

class PaymentDetailScreen extends StatelessWidget {
  const PaymentDetailScreen({super.key, required this.record});

  final PaymentRecord record;

  Future<void> _copyCode(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: record.paymentCode));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Nomor transaksi berhasil disalin.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _archive(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Arsipkan Riwayat Transaksi?'),
        content: Text(
          'Transaksi ${record.paymentCode} akan dinonaktifkan dari daftar riwayat (data tetap tersimpan di server sesuai NFR-05).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Arsipkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await context.read<PaymentProvider>().archivePayment(record.paymentCode);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Riwayat transaksi berhasil diarsipkan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    Navigator.maybePop(context);
  }

  @override
  Widget build(BuildContext context) {
    final trimmedChannel = record.channel.trim();
    final showChannel =
        trimmedChannel.isNotEmpty &&
        trimmedChannel.toLowerCase() != record.methodLabel.toLowerCase() &&
        !(!record.isQris && trimmedChannel.toLowerCase() == 'tunai');

    return KomahScaffold(
      title: 'Detail Transaksi',
      subtitle: 'Struk digital pembayaran KOMah.',
      showBrand: false,
      onBack: () => Navigator.maybePop(context),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: AppSpacing.summaryCardPadding,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      color: AppColors.greenSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: AppColors.greenText,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    record.formattedAmount,
                    style: AppTextStyles.successTitle.copyWith(fontSize: 26),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const PaymentStatusPill(
                    label: 'Pembayaran Lunas',
                    success: true,
                  ),
                  const Divider(height: AppSpacing.xxl),
                  PaymentDetailRow(
                    label: 'No. Transaksi',
                    value: record.paymentCode,
                    trailing: IconButton(
                      onPressed: () => _copyCode(context),
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: AppColors.purpleDark,
                      ),
                      tooltip: 'Salin nomor transaksi',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PaymentDetailRow(label: 'ID Pesanan', value: record.orderId),
                  const SizedBox(height: AppSpacing.md),
                  PaymentDetailRow(label: 'Metode', value: record.methodLabel),
                  if (showChannel) ...[
                    const SizedBox(height: AppSpacing.md),
                    PaymentDetailRow(
                      label: record.isQris ? 'Aplikasi QR' : 'Kanal Tunai',
                      value: trimmedChannel,
                    ),
                  ],
                  if (!record.isQris) ...[
                    const SizedBox(height: AppSpacing.md),
                    PaymentDetailRow(
                      label: 'Uang Dibayar',
                      value: record.formattedPaidAmount,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PaymentDetailRow(
                      label: 'Kembalian',
                      value: record.formattedChangeAmount,
                    ),
                  ],
                  if (record.referenceCode != null &&
                      record.referenceCode!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    PaymentDetailRow(
                      label: 'Referensi QR',
                      value: record.referenceCode!,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  PaymentDetailRow(
                    label: 'Waktu',
                    value: record.formattedDateTime,
                  ),
                ],
              ),
            ),
            if (record.proofBytes != null && record.proofBytes!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              PaymentProofPreviewCard(proofBytes: record.proofBytes!),
            ] else ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.creamSoft,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.image_not_supported_outlined,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        record.hasProof
                            ? 'Bukti pembayaran tercatat di sistem.'
                            : 'Tidak ada lampiran foto bukti pembayaran.',
                        style: AppTextStyles.cardSubtitle,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            GradientButton(
              text: 'Kembali',
              onTap: () => Navigator.maybePop(context),
            ),
            const SizedBox(height: AppSpacing.md),
            PaymentOutlineButton(
              text: 'Arsipkan Riwayat',
              icon: Icons.archive_outlined,
              onPressed: () => _archive(context),
            ),
          ],
        ),
      ),
    );
  }
}
