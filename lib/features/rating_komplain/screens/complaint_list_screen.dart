import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/komah_header_page.dart';
import '../../../widgets/primary_button.dart';
import '../../../widgets/state_views.dart';
import '../models/complaint.dart';
import '../providers/complaint_provider.dart';
import '../widgets/m5_widgets.dart';
import 'complaint_detail_screen.dart';
import 'complaint_form_screen.dart';

/// Layar M5.10 — Daftar Riwayat Komplain beserta badge status (Diajukan, Diproses, Selesai).
class ComplaintListScreen extends StatefulWidget {
  const ComplaintListScreen({super.key});

  static const String routeName = '/komplain';

  @override
  State<ComplaintListScreen> createState() => _ComplaintListScreenState();
}

class _ComplaintListScreenState extends State<ComplaintListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ComplaintProvider>().loadComplaints();
    });
  }

  Future<void> _openCreateComplaint() async {
    final ref = context.read<ComplaintProvider>().referenceOrder;
    await Navigator.pushNamed(
      context,
      ComplaintFormScreen.routeName,
      arguments: ComplaintFormArgs(
        orderId: ref?.id,
        driverName: ref?.driverName,
        routeLabel: ref?.routeLabel,
        dateLabel: ref?.formattedDateLabel,
      ),
    );
    if (!mounted) return;
    context.read<ComplaintProvider>().loadComplaints();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ComplaintProvider>();

    return KomahHeaderPage(
      title: 'Komplain',
      subtitle: 'Pantau komplain perjalananmu',
      trailing: const M5BrandTrailing(),
      bottom: PrimaryButton(
        text: 'Ajukan Komplain',
        onPressed: _openCreateComplaint,
      ),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(ComplaintProvider provider) {
    if (provider.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(message: 'Memuat riwayat komplain...'),
      );
    }

    if (provider.errorMessage != null) {
      return ErrorView(
        message: provider.errorMessage!,
        onRetry: provider.loadComplaints,
      );
    }

    if (provider.isEmpty) {
      return const M5StateMessageCard(
        icon: Icons.announcement_outlined,
        title: 'Belum ada komplain',
        subtitle:
            'Laporan kendala perjalanan yang kamu ajukan akan tampil di sini.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Riwayat komplain', style: AppTextStyles.cardTitle),
            ),
            Text(
              '${provider.complaints.length} komplain',
              style: AppTextStyles.detailLabel,
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final item in provider.complaints) ...[
          _ComplaintCard(
            item: item,
            onTap: () => Navigator.pushNamed(
              context,
              ComplaintDetailScreen.routeName,
              arguments: item,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  const _ComplaintCard({
    required this.item,
    required this.onTap,
  });

  final ComplaintItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.complaintNumber,
                      style: AppTextStyles.fieldLabel.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  M5StatusPill(label: item.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(item.category, style: AppTextStyles.cardTitle),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(item.dateLabel, style: AppTextStyles.detailLabel),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.purple,
                    size: 20,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
