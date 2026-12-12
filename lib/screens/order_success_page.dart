import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/order.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/info_banner.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/order_summary.dart';
import '../widgets/primary_button.dart';

class OrderSuccessPage extends StatelessWidget {
  const OrderSuccessPage({super.key, required this.order});

  final Order order;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: order.orderNumber ?? ''));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(
        content: Text('Nomor pesanan disalin.'),
        behavior: SnackBarBehavior.floating,
      ));
  }

  void _home(BuildContext context) {
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (r) => false);
  }

  void _orders(BuildContext context) {
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.orders,
      (r) => r.settings.name == AppRoutes.home || r.isFirst,
    );
  }

  void _pickDriver(BuildContext context) {
    Navigator.pushNamed<Order>(
      context,
      AppRoutes.driverSelection,
      arguments: order,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _home(context);
      },
      child: KomahHeaderPage(
        title: 'Pesanan berhasil dibuat!',
        subtitle: 'Pesananmu sudah dibuat dan menunggu driver.',
        showBack: false,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.infoBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                        color: AppColors.success, shape: BoxShape.circle),
                    child: const Icon(Icons.check, color: AppColors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Nomor pesanan',
                            style: AppTextStyles.detailLabel),
                        Text(order.orderNumber ?? '-',
                            style: AppTextStyles.screenTitle
                                .copyWith(fontSize: 22)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salin',
                    icon: const Icon(Icons.copy_rounded,
                        color: AppColors.purple),
                    onPressed: () => _copy(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            RouteCard(order: order, dateLabel: 'Hari ini'),
            const SizedBox(height: 8),
            SummaryRow(label: 'Layanan', value: order.service),
            SummaryRow(label: 'Detail', value: orderDetailText(order)),
            OrderPhoto(order: order),
            SummaryRow(
                label: 'Catatan',
                value: order.note.isEmpty ? '-' : order.note),
            SummaryRow(label: 'Total', value: rp(order.total)),
            const SizedBox(height: 12),
            const InfoBanner(
              text: 'Driver terdekat di area kampus sedang diberi tahu '
                  'tentang pesananmu.',
            ),
          ],
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryButton(
              text: 'Pilih Driver',
              icon: Icons.person_search_rounded,
              onPressed: () => _pickDriver(context),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.purple,
                        side: const BorderSide(color: AppColors.purple),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24)),
                      ),
                      onPressed: () => _orders(context),
                      child: const Text('Pesanan Saya'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.infoBg,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24)),
                      ),
                      onPressed: () => _home(context),
                      child: Text('Beranda',
                          style: AppTextStyles.fieldLabel
                              .copyWith(color: AppColors.purple)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}