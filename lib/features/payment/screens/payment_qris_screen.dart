import 'package:flutter/foundation.dart';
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
import 'package:url_launcher/url_launcher.dart';

class PaymentQrisScreen extends StatefulWidget {
  const PaymentQrisScreen({super.key, required this.order});

  final PaymentOrder order;

  @override
  State<PaymentQrisScreen> createState() => _PaymentQrisScreenState();
}

class _PaymentQrisScreenState extends State<PaymentQrisScreen> {
  QrChannelCategory _category = QrChannelCategory.ewallet;
  QrPaymentApp _selectedApp = QrPaymentApp.eWallets.first;
  bool _launchedExternalApp = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PaymentProvider>().selectQrChannel(_selectedApp.name);
    });
  }

  void _selectCategory(QrChannelCategory category) {
    if (_category == category) return;
    final defaultApp =
        category == QrChannelCategory.ewallet
            ? QrPaymentApp.eWallets.first
            : QrPaymentApp.banks.first;
    setState(() {
      _category = category;
      _selectedApp = defaultApp;
      _launchedExternalApp = false;
    });
    context.read<PaymentProvider>().selectQrChannel(defaultApp.name);
  }

  void _selectApp(QrPaymentApp app) {
    setState(() {
      _selectedApp = app;
      _launchedExternalApp = false;
    });
    context.read<PaymentProvider>().selectQrChannel(app.name);
  }

  Future<void> _openSelectedApp() async {
    final app = _selectedApp;
    context.read<PaymentProvider>().selectQrChannel(app.name);
    setState(() => _launchedExternalApp = true);

    var launched = false;
    if (!kIsWeb) {
      try {
        final appUri = Uri.parse(app.appScheme);
        launched = await launchUrl(
          appUri,
          mode: LaunchMode.externalApplication,
        ).timeout(const Duration(seconds: 3));
      } catch (_) {
        launched = false;
      }
    }

    if (!launched) {
      try {
        final webUri = Uri.parse(app.fallbackWebUrl);
        launched = await launchUrl(
          webUri,
          mode: LaunchMode.externalApplication,
        ).timeout(const Duration(seconds: 3));
      } catch (_) {
        launched = false;
      }
    }

    if (!mounted) return;

    if (launched) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Membuka ${app.name}. Setelah selesai bayar, tekan Konfirmasi Pembayaran.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    await _showAppRedirectDialog(app);
  }

  Future<void> _showAppRedirectDialog(QrPaymentApp app) async {
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Arahkan ke ${app.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tagihan sebesar ${widget.order.formattedTotalCost} siap dibayar menggunakan QR ${app.name}.',
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Jika aplikasi ${app.name} belum terpasang di perangkat ini, kamu bisa membuka halaman web resmi atau langsung konfirmasi setelah bayar di HP lain.',
              style: AppTextStyles.cardSubtitle,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogCtx);
              try {
                await launchUrl(
                  Uri.parse(app.fallbackWebUrl),
                  mode: LaunchMode.externalApplication,
                );
              } catch (_) {}
            },
            child: Text('Buka Web ${app.name}'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              _confirmQrisPayment();
            },
            child: const Text('Sudah Bayar, Konfirmasi'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmQrisPayment() async {
    context.read<PaymentProvider>().selectQrChannel(
      _selectedApp.name,
      referenceCode:
          'QR-${_selectedApp.id.toUpperCase()}-${widget.order.id.replaceAll('#', '')}',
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
    final apps =
        _category == QrChannelCategory.ewallet
            ? QrPaymentApp.eWallets
            : QrPaymentApp.banks;

    return KomahScaffold(
      title: 'Pembayaran QRIS',
      subtitle: 'Pilih E-Wallet atau Bank untuk diarahkan ke aplikasi pembayaran.',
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

            // ── Pilih E-Wallet atau Mobile Banking ──
            Text('Pilih sumber QR pembayaran', style: AppTextStyles.fieldLabel),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _CategoryTab(
                    label: 'E-Wallet',
                    icon: Icons.account_balance_wallet_outlined,
                    selected: _category == QrChannelCategory.ewallet,
                    onTap: () => _selectCategory(QrChannelCategory.ewallet),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _CategoryTab(
                    label: 'Bank (m-Banking)',
                    icon: Icons.account_balance_outlined,
                    selected: _category == QrChannelCategory.bank,
                    onTap: () => _selectCategory(QrChannelCategory.bank),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final app in apps)
                  ChoiceChip(
                    label: Text(app.name),
                    selected: _selectedApp.id == app.id,
                    onSelected: (_) => _selectApp(app),
                    selectedColor: AppColors.purpleSoft,
                    backgroundColor: AppColors.white,
                    side: BorderSide(
                      color:
                          _selectedApp.id == app.id
                              ? AppColors.purpleMid
                              : AppColors.border,
                    ),
                    labelStyle: AppTextStyles.fieldLabel.copyWith(
                      fontSize: 13,
                      color:
                          _selectedApp.id == app.id
                              ? AppColors.purpleDark
                              : AppColors.textTitle,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            InfoBox(text: _selectedApp.subtitle),
            const SizedBox(height: AppSpacing.xl),

            GradientButton(
              text: 'Buka ${_selectedApp.name} & Bayar',
              onTap: _openSelectedApp,
            ),
            const SizedBox(height: AppSpacing.sm),
            PaymentOutlineButton(
              text:
                  _launchedExternalApp
                      ? 'Konfirmasi Pembayaran (${_selectedApp.name})'
                      : 'Sudah Bayar via ${_selectedApp.name}',
              icon: Icons.check_circle_outline_rounded,
              onPressed: _confirmQrisPayment,
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTab extends StatelessWidget {
  const _CategoryTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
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
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: selected ? AppColors.purpleMid : AppColors.border,
              width: selected ? AppSpacing.borderFocus : AppSpacing.borderThin,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? AppColors.purpleDark : AppColors.textMuted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.fieldLabel.copyWith(
                    fontSize: 13,
                    color:
                        selected ? AppColors.purpleDark : AppColors.textTitle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
