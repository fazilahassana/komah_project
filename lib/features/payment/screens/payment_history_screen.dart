import 'package:flutter/material.dart';
import 'package:komah_project/core/theme/app_colors.dart';
import 'package:komah_project/core/theme/app_spacing.dart';
import 'package:komah_project/core/theme/app_text_styles.dart';
import 'package:komah_project/core/widgets/komah_header.dart';
import 'package:komah_project/features/order_tracking/widgets/empty_state.dart';
import 'package:komah_project/features/order_tracking/widgets/filter_tabs.dart';
import 'package:komah_project/features/payment/models/payment_data.dart';
import 'package:komah_project/features/payment/providers/payment_provider.dart';
import 'package:komah_project/features/payment/widgets/payment_widgets.dart';
import 'package:komah_project/routes/app_routes.dart';
import 'package:provider/provider.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  static const List<String> _filters = ['Semua', 'QRIS', 'Cash'];
  int _activeFilter = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PaymentProvider>().loadPayments();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PaymentProvider>();
    final all = provider.paymentHistory;
    final filtered =
        _activeFilter == 0
            ? all
            : _activeFilter == 1
            ? all.where((p) => p.isQris).toList()
            : all.where((p) => !p.isQris).toList();

    final totalSpent = filtered.fold<int>(0, (sum, item) => sum + item.amount);

    return KomahScaffold(
      title: 'Riwayat Transaksi',
      subtitle: 'Catatan pembayaran pesanan KOMah kamu.',
      showBrand: false,
      onBack: () => Navigator.maybePop(context),
      body: Column(
        children: [
          Padding(
            padding: AppSpacing.screenPadding,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    gradient: AppColors.headerGradient,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Transaksi (${filtered.length})',
                              style: AppTextStyles.headerSubtitle.copyWith(
                                color: AppColors.white.withValues(alpha: 0.9),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              formatRupiahCompact(totalSpent),
                              style: AppTextStyles.headerTitle.copyWith(
                                fontSize: 26,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.receipt_long_rounded,
                        color: AppColors.white,
                        size: 36,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilterTabs(
                  labels: _filters,
                  activeIndex: _activeFilter,
                  onSelect: (index) => setState(() => _activeFilter = index),
                ),
              ],
            ),
          ),
          Expanded(
            child:
                provider.isLoading && all.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : filtered.isEmpty
                    ? const Padding(
                      padding: AppSpacing.screenPadding,
                      child: EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Belum ada transaksi',
                        subtitle:
                            'Riwayat pembayaran QRIS dan Cash kamu akan tersimpan di sini.',
                      ),
                    )
                    : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.xl,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder:
                          (_, _) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return _PaymentHistoryTile(
                          record: item,
                          onTap:
                              () => Navigator.pushNamed(
                                context,
                                AppRoutes.paymentDetail,
                                arguments: item,
                              ),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}

class _PaymentHistoryTile extends StatelessWidget {
  const _PaymentHistoryTile({required this.record, required this.onTap});

  final PaymentRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color:
                      record.isQris
                          ? AppColors.purpleSoft
                          : AppColors.greenSoft,
                  borderRadius: BorderRadius.circular(AppRadius.input),
                ),
                child: Icon(
                  record.isQris
                      ? Icons.qr_code_2_rounded
                      : Icons.payments_outlined,
                  color:
                      record.isQris
                          ? AppColors.purpleDark
                          : AppColors.greenText,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${record.orderId} • ${record.fullMethodLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.fieldLabel,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${record.paymentCode} • ${record.formattedDateTime}',
                      style: AppTextStyles.cardSubtitle,
                    ),
                    if (record.hasProof) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          const Icon(
                            Icons.image_outlined,
                            size: 13,
                            color: AppColors.purpleDark,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Bukti foto terlampir',
                            style: AppTextStyles.cardSubtitle.copyWith(
                              fontSize: 11,
                              color: AppColors.purpleDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    record.formattedAmount,
                    style: AppTextStyles.cardTitle.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  const PaymentStatusPill(label: 'Lunas', success: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
