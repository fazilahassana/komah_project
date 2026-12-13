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
import 'package:provider/provider.dart';

class PaymentMethodScreen extends StatefulWidget {
  const PaymentMethodScreen({super.key, required this.order});

  final PaymentOrder order;

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PaymentProvider>().beginPayment(
        PaymentData(order: widget.order),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PaymentProvider>();
    final selected = provider.selectedMethod ?? PaymentMethod.qris;

    return KomahScaffold(
      title: 'Metode Pembayaran',
      subtitle: 'Pilih cara bayar yang nyaman.',
      showBrand: false,
      progressWidget: const PaymentProgress(step: 1),
      onBack: () => Navigator.maybePop(context),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PaymentOrderSummary(order: widget.order),
            const SizedBox(height: AppSpacing.lg),
            Text('Pilih metode pembayaran', style: AppTextStyles.fieldLabel),
            const SizedBox(height: AppSpacing.sm),
            _PaymentMethodCard(
              selected: selected == PaymentMethod.qris,
              title: 'QRIS',
              subtitle: 'Bayar via E-Wallet / m-Banking lalu unggah bukti bayar',
              badgeText: 'Non-Tunai',
              icon: Icons.qr_code_2_rounded,
              onTap:
                  () => context.read<PaymentProvider>().selectMethod(
                    PaymentMethod.qris,
                  ),
            ),
            const SizedBox(height: AppSpacing.md),
            _PaymentMethodCard(
              selected: selected == PaymentMethod.cash,
              title: 'Cash / Tunai',
              subtitle: 'Bayar langsung kepada driver dengan hitung kembalian',
              badgeText: 'Tunai',
              icon: Icons.payments_outlined,
              onTap:
                  () => context.read<PaymentProvider>().selectMethod(
                    PaymentMethod.cash,
                  ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const InfoBox(
              text:
                  'Untuk QRIS, siapkan screenshot atau foto bukti pembayaran agar tercatat di riwayat transaksi.',
            ),
            const SizedBox(height: AppSpacing.xl),
            GradientButton(
              text: 'Lanjutkan',
              onTap:
                  () => Navigator.pushNamed(
                    context,
                    selected == PaymentMethod.qris
                        ? AppRoutes.paymentQris
                        : AppRoutes.paymentCash,
                    arguments: widget.order,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentMethodCard extends StatelessWidget {
  const _PaymentMethodCard({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.icon,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final String badgeText;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.purpleSoft : AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: selected ? AppColors.purpleMid : AppColors.border,
              width: selected ? AppSpacing.borderFocus : AppSpacing.borderThin,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: selected ? AppColors.white : AppColors.purpleSoft,
                  borderRadius: BorderRadius.circular(AppRadius.input),
                ),
                child: Icon(icon, color: AppColors.purpleDark),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(title, style: AppTextStyles.fieldLabel),
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.white : AppColors.peach,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            badgeText,
                            style: AppTextStyles.cardSubtitle.copyWith(
                              fontSize: 10.5,
                              color:
                                  selected
                                      ? AppColors.purpleDark
                                      : AppColors.orangeText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(subtitle, style: AppTextStyles.cardSubtitle),
                  ],
                ),
              ),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? AppColors.purpleDark : AppColors.border,
                    width: 2,
                  ),
                ),
                child:
                    selected
                        ? Center(
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: AppColors.purpleDark,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                        : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
