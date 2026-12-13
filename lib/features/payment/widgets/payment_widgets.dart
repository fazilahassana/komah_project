import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/features/order_tracking/widgets/order_summary_card.dart';
import 'package:komah_project/features/favorite_address/widgets/step_progress_bar.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';

class PaymentProgress extends StatelessWidget {
  const PaymentProgress({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) =>
      StepProgressBar(currentStep: step, totalSteps: 4);
}

class PaymentOrderSummary extends StatelessWidget {
  const PaymentOrderSummary({super.key, required this.order});

  final PaymentOrder order;

  @override
  Widget build(BuildContext context) {
    return OrderSummaryCard(
      orderId: order.id,
      dateLabel: order.formattedDate,
      serviceType: order.type,
      pickup: order.pickup,
      destination: order.destination,
      footer: Row(
        children: [
          Text('Total pembayaran', style: AppTextStyles.totalLabel),
          const Spacer(),
          Text(order.formattedTotalCost, style: AppTextStyles.totalValue),
        ],
      ),
    );
  }
}

class PaymentOutlineButton extends StatelessWidget {
  const PaymentOutlineButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
  });

  final String text;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonHeight,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: icon == null ? const SizedBox.shrink() : Icon(icon),
        label: Text(text),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.purpleDark,
          side: const BorderSide(color: AppColors.purpleDark),
          shape: const StadiumBorder(),
          textStyle: AppTextStyles.outlinedButton,
        ),
      ),
    );
  }
}

class PaymentStatusPill extends StatelessWidget {
  const PaymentStatusPill({
    super.key,
    required this.label,
    this.success = false,
  });

  final String label;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final color = success ? AppColors.greenText : AppColors.orangeText;
    final background = success ? AppColors.greenSoft : AppColors.peach;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(label, style: AppTextStyles.chipGreen.copyWith(color: color)),
    );
  }
}

/// Baris label-nilai rata kiri-kanan rapi untuk struk dan detail transaksi.
class PaymentDetailRow extends StatelessWidget {
  const PaymentDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.trailing,
  });

  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: AppTextStyles.summaryLabel.copyWith(fontSize: 12.5),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.summaryValue,
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.xs),
          trailing!,
        ],
      ],
    );
  }
}

/// Kartu unggah bukti pembayaran (FR-14) melalui kamera atau galeri.
class PaymentProofPickerCard extends StatefulWidget {
  const PaymentProofPickerCard({
    super.key,
    required this.proofBytes,
    required this.onPicked,
    required this.onCleared,
    this.isRequired = true,
    this.title = 'Bukti Pembayaran',
    this.helperText =
        'Ambil foto struk atau unggah screenshot berhasil bayar.',
  });

  final Uint8List? proofBytes;
  final void Function(XFile file, Uint8List bytes) onPicked;
  final VoidCallback onCleared;
  final bool isRequired;
  final String title;
  final String helperText;

  @override
  State<PaymentProofPickerCard> createState() => _PaymentProofPickerCardState();
}

class _PaymentProofPickerCardState extends State<PaymentProofPickerCard> {
  static const int _maxBytes = 5 * 1024 * 1024;
  final ImagePicker _picker = ImagePicker();
  bool _picking = false;

  Future<void> _pick(ImageSource source) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.lengthInBytes > _maxBytes) {
        _showMessage('Ukuran foto bukti bayar maksimal 5 MB.');
        return;
      }
      widget.onPicked(file, bytes);
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        source == ImageSource.camera
            ? 'Kamera tidak tersedia. Coba pilih screenshot dari Galeri.'
            : 'Tidak dapat membuka galeri gambar.',
      );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = widget.proofBytes != null && widget.proofBytes!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: hasImage ? AppColors.purpleMid : AppColors.border,
          width: hasImage ? AppSpacing.borderFocus : AppSpacing.borderThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(widget.title, style: AppTextStyles.fieldLabel),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color:
                      hasImage
                          ? AppColors.greenSoft
                          : (widget.isRequired
                              ? AppColors.peach
                              : AppColors.purpleSoft),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  hasImage
                      ? 'Bukti Terlampir'
                      : (widget.isRequired ? 'Wajib' : 'Opsional'),
                  style: AppTextStyles.chipGreen.copyWith(
                    fontSize: 11,
                    color:
                        hasImage
                            ? AppColors.greenText
                            : (widget.isRequired
                                ? AppColors.orangeText
                                : AppColors.purpleDark),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(widget.helperText, style: AppTextStyles.cardSubtitle),
          const SizedBox(height: AppSpacing.md),
          if (hasImage) ...[
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.input),
                  child: Image.memory(
                    widget.proofBytes!,
                    height: 170,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder:
                        (_, _, _) => Container(
                          height: 120,
                          color: AppColors.purpleSoft,
                          alignment: Alignment.center,
                          child: Text(
                            'Pratinjau foto tersimpan',
                            style: AppTextStyles.cardSubtitle,
                          ),
                        ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.black54,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: _picking ? null : widget.onCleared,
                      customBorder: const CircleBorder(),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.lg,
              ),
              decoration: BoxDecoration(
                color: AppColors.creamSoft,
                borderRadius: BorderRadius.circular(AppRadius.input),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 32,
                    color: AppColors.purpleMid,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Belum ada foto bukti pembayaran',
                    style: AppTextStyles.cardSubtitle,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _picking ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Kamera'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.purpleDark,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.input),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _picking ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Galeri'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.purpleDark,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.input),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu pratinjau bukti foto pembayaran pada E-Receipt & Detail Transaksi.
class PaymentProofPreviewCard extends StatelessWidget {
  const PaymentProofPreviewCard({
    super.key,
    required this.proofBytes,
    this.title = 'Foto Bukti Pembayaran',
  });

  final Uint8List proofBytes;
  final String title;

  void _openFullPreview(BuildContext context) {
    showDialog<void>(
      context: context,
      builder:
          (dialogCtx) => Dialog(
            insetPadding: const EdgeInsets.all(16),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppBar(
                  title: Text(title, style: AppTextStyles.cardTitle),
                  automaticallyImplyLeading: false,
                  backgroundColor: AppColors.white,
                  elevation: 0,
                  actions: [
                    IconButton(
                      onPressed: () => Navigator.pop(dialogCtx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Flexible(
                  child: InteractiveViewer(
                    child: Image.memory(proofBytes, fit: BoxFit.contain),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_outlined,
                size: 18,
                color: AppColors.greenText,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(title, style: AppTextStyles.fieldLabel)),
              TextButton.icon(
                onPressed: () => _openFullPreview(context),
                icon: const Icon(Icons.zoom_in_rounded, size: 16),
                label: const Text('Perbesar'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          GestureDetector(
            onTap: () => _openFullPreview(context),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.input),
              child: Image.memory(
                proofBytes,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
