import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/order_tracking/providers/notification_provider.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/payment/widgets/payment_widgets.dart';
import 'package:komah_project/main.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

class PaymentVerificationScreen extends StatefulWidget {
  const PaymentVerificationScreen({super.key, required this.order});

  final PaymentOrder order;

  @override
  State<PaymentVerificationScreen> createState() =>
      _PaymentVerificationScreenState();
}

class _PaymentVerificationScreenState extends State<PaymentVerificationScreen> {
  bool _checking = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _verifyPayment());
  }

  Future<void> _verifyPayment() async {
    if (_checking) return;
    final provider = context.read<PaymentProvider>();
    NotificationProvider? notifProvider;
    try {
      notifProvider = context.read<NotificationProvider>();
    } catch (_) {}

    final method = provider.selectedMethod ?? PaymentMethod.qris;
    final methodKey = method == PaymentMethod.cash ? 'cash' : 'qris';
    final methodLabel =
        method == PaymentMethod.cash
            ? 'Cash'
            : 'QRIS (${provider.selectedChannel})';

    setState(() {
      _checking = true;
      _errorMessage = null;
    });
    try {
      final saved = await provider.verifyAndRecordPayment();

      final notif = notifProvider?.addPaymentStatus(
        orderId: widget.order.id,
        formattedAmount: widget.order.formattedTotalCost,
        methodLabel: methodLabel,
        status: 'verified',
      );
      if (mounted) {
        await notificationService.notifyPaymentStatusAutomatically(
          context: context,
          orderId: widget.order.id,
          method: methodKey,
          amount: widget.order.totalCost,
          formattedAmount: widget.order.formattedTotalCost,
          status: 'verified',
          paymentCode: saved.paymentCode,
          service: widget.order.type,
          pickup: widget.order.pickup,
          destination: widget.order.destination,
          driverName: widget.order.driverName,
          title: notif?.title,
          body: notif?.body,
          enableRemoteFcmTrigger: provider.enableApi,
        );
      }
      _openSuccess();
    } on Object catch (error) {
      if (!mounted) return;
      final notif = notifProvider?.addPaymentStatus(
        orderId: widget.order.id,
        formattedAmount: widget.order.formattedTotalCost,
        methodLabel: methodLabel,
        status: 'failed',
      );
      await notificationService.notifyPaymentStatusAutomatically(
        context: context,
        orderId: widget.order.id,
        method: methodKey,
        amount: widget.order.totalCost,
        formattedAmount: widget.order.formattedTotalCost,
        status: 'failed',
        service: widget.order.type,
        pickup: widget.order.pickup,
        destination: widget.order.destination,
        driverName: widget.order.driverName,
        title: notif?.title,
        body: notif?.body,
        enableRemoteFcmTrigger: provider.enableApi,
      );
      if (!mounted) return;
      setState(
        () => _errorMessage = error.toString().replaceFirst('Bad state: ', ''),
      );
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _openSuccess() {
    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      AppRoutes.paymentSuccess,
      arguments: widget.order,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PaymentProvider>();
    final isQris =
        (provider.selectedMethod ?? PaymentMethod.qris) == PaymentMethod.qris;
    final channel = provider.selectedChannel;
    return KomahScaffold(
      title: 'Verifikasi Pembayaran',
      subtitle:
          isQris
              ? 'Pembayaran QRIS ($channel) sedang diverifikasi.'
              : 'Konfirmasi pembayaran tunai sedang diproses.',
      showBrand: false,
      progressWidget: const PaymentProgress(step: 3),
      onBack: () => Navigator.maybePop(context),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.xxl),
            if (_checking) ...[
              const SizedBox(
                width: AppSizes.spinnerSize,
                height: AppSizes.spinnerSize,
                child: CircularProgressIndicator(
                  color: AppColors.coral,
                  backgroundColor: AppColors.peach,
                  strokeWidth: 4,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Text(
              _errorMessage == null
                  ? 'Menunggu verifikasi...'
                  : 'Verifikasi tertunda',
              style: AppTextStyles.cardTitle,
            ),
            const SizedBox(height: AppSpacing.sm),
            const PaymentStatusPill(label: 'Menunggu Verifikasi'),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _errorMessage ??
                  (isQris
                      ? 'Memverifikasi pembayaran QRIS via $channel bersama driver.'
                      : 'Kamu akan diarahkan setelah konfirmasi pembayaran.'),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: _checking ? null : _verifyPayment,
                child: const Text('Coba lagi'),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            PaymentOrderSummary(order: widget.order),
          ],
        ),
      ),
    );
  }
}
