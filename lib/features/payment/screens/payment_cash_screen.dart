import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/gradient_button.dart';
import 'package:komah_project/core/widgets/info_box.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/payment/widgets/payment_widgets.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:komah_project/services/payment_notification_service.dart';
import 'package:provider/provider.dart';

class PaymentCashScreen extends StatefulWidget {
  const PaymentCashScreen({super.key, required this.order});

  final PaymentOrder order;

  @override
  State<PaymentCashScreen> createState() => _PaymentCashScreenState();
}

class _PaymentCashScreenState extends State<PaymentCashScreen> {
  late int _paidAmount = widget.order.totalCost;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PaymentProvider>().ensurePayment(
        widget.order,
        defaultMethod: PaymentMethod.cash,
        defaultChannel: 'Tunai',
      );
    });
  }

  List<int> get _cashOptions {
    final total = widget.order.totalCost;
    final presets = <int>{total, 10000, 20000, 50000, 100000};
    final valid = presets.where((a) => a >= total).toList()..sort();
    return valid;
  }

  int get _changeAmount => (_paidAmount - widget.order.totalCost).clamp(0, 9999999);

  @override
  Widget build(BuildContext context) {
    final options = _cashOptions;
    final proofBytes = context.watch<PaymentProvider>().proofBytes;

    return KomahScaffold(
      title: 'Pembayaran Cash',
      subtitle: 'Bayar langsung kepada driver.',
      showBrand: false,
      progressWidget: const PaymentProgress(step: 2),
      onBack: () => Navigator.maybePop(context),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PaymentOrderSummary(order: widget.order),
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.greenSoft,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: const Icon(
                  Icons.payments_outlined,
                  color: AppColors.greenText,
                  size: 34,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Total yang harus dibayar',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              widget.order.formattedTotalCost,
              textAlign: TextAlign.center,
              style: AppTextStyles.successTitle.copyWith(fontSize: 26),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Nominal uang yang diberikan', style: AppTextStyles.fieldLabel),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final nominal in options)
                  ChoiceChip(
                    label: Text(
                      nominal == widget.order.totalCost
                          ? 'Uang Pas (${formatRupiahCompact(nominal)})'
                          : formatRupiahCompact(nominal),
                    ),
                    selected: _paidAmount == nominal,
                    onSelected: (_) => setState(() => _paidAmount = nominal),
                    selectedColor: AppColors.purpleSoft,
                    backgroundColor: AppColors.white,
                    side: BorderSide(
                      color:
                          _paidAmount == nominal
                              ? AppColors.purpleMid
                              : AppColors.border,
                    ),
                    labelStyle: AppTextStyles.fieldLabel.copyWith(
                      fontSize: 13,
                      color:
                          _paidAmount == nominal
                              ? AppColors.purpleDark
                              : AppColors.textTitle,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: AppSpacing.summaryCardPadding,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text('Uang Dibayar', style: AppTextStyles.summaryLabel),
                      const Spacer(),
                      Text(
                        formatRupiahCompact(_paidAmount),
                        style: AppTextStyles.summaryValue,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Text('Kembalian', style: AppTextStyles.summaryLabel),
                      const Spacer(),
                      Text(
                        formatRupiahCompact(_changeAmount),
                        style: AppTextStyles.totalValue.copyWith(
                          fontSize: 16,
                          color: AppColors.greenText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PaymentProofPickerCard(
              title: 'Foto Bukti / Nota Tunai',
              helperText:
                  'Opsional: unggah foto struk atau serah terima tunai jika diperlukan.',
              proofBytes: proofBytes,
              isRequired: false,
              onPicked:
                  (file, bytes) => context
                      .read<PaymentProvider>()
                      .setProofImage(file, bytes: bytes),
              onCleared:
                  () => context.read<PaymentProvider>().clearProofImage(),
            ),
            const SizedBox(height: AppSpacing.md),
            const InfoBox(
              text:
                  'Serahkan uang tunai langsung kepada driver, lalu konfirmasi pembayaran.',
            ),
            const SizedBox(height: AppSpacing.xl),
            GradientButton(
              text: 'Konfirmasi Pembayaran',
              onTap: () async {
                context.read<PaymentProvider>().setCashDetails(
                  paidAmount: _paidAmount,
                );
                await PaymentNotificationService.instance.requestPermission();
                if (!context.mounted) return;
                Navigator.pushNamed(
                  context,
                  AppRoutes.paymentVerification,
                  arguments: widget.order,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
