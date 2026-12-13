import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/komah_header_page.dart';
import '../../../widgets/state_views.dart';
import '../models/complaint.dart';
import '../providers/complaint_provider.dart';
import '../widgets/m5_widgets.dart';

/// Layar M5.15, M5.16, & M5.17 — Detail Komplain beserta Timeline Status 3 tahap.
/// Mendukung:
/// 1. Pembukaan langsung dari daftar komplain (`initialComplaint`) maupun dari tap notifikasi FCM (`complaintCodeOrId`, sesuai Bab IV Modul Praktikum 03).
/// 2. Tombol simulasi tim KOMAh untuk memajukan status komplain `Diajukan` -> `Diproses` -> `Selesai` langsung di aplikasi/APK.
class ComplaintDetailScreen extends StatefulWidget {
  const ComplaintDetailScreen({
    super.key,
    this.initialComplaint,
    this.complaintCodeOrId,
  });

  static const String routeName = '/detail-komplain';

  final ComplaintItem? initialComplaint;
  final String? complaintCodeOrId;

  @override
  State<ComplaintDetailScreen> createState() => _ComplaintDetailScreenState();
}

class _ComplaintDetailScreenState extends State<ComplaintDetailScreen> {
  ComplaintItem? _fetchedItem;
  bool _loadingById = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialComplaint == null &&
        widget.complaintCodeOrId != null &&
        widget.complaintCodeOrId!.trim().isNotEmpty) {
      _loadFromPayloadId(widget.complaintCodeOrId!.trim());
    }
  }

  Future<void> _loadFromPayloadId(String codeOrId) async {
    setState(() => _loadingById = true);
    final provider = context.read<ComplaintProvider>();
    if (provider.complaints.isEmpty) {
      await provider.loadComplaints();
    }
    final found = await provider.fetchByCodeOrId(codeOrId);
    if (!mounted) return;
    setState(() {
      _fetchedItem = found;
      _loadingById = false;
    });
  }

  Future<void> _advanceStatus(ComplaintItem current) async {
    final error =
        await context.read<ComplaintProvider>().advanceComplaintStatus(current.id);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }
    final refreshed = context.read<ComplaintProvider>().findById(current.id);
    if (refreshed != null) {
      setState(() => _fetchedItem = refreshed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ComplaintProvider>();
    final base = widget.initialComplaint ?? _fetchedItem;
    final item = base != null ? (provider.findById(base.id) ?? base) : null;

    return KomahHeaderPage(
      title: 'Detail Komplain',
      subtitle: 'Lacak perkembangan komplainmu',
      trailing: const M5BrandTrailing(),
      body: _loadingById
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: LoadingView(message: 'Memuat detail komplain...'),
            )
          : item == null
              ? M5StateMessageCard(
                  icon: Icons.search_off_rounded,
                  title: 'Komplain tidak ditemukan',
                  subtitle:
                      'Komplain "${widget.complaintCodeOrId ?? '-'}" tidak ada pada data aplikasi.',
                )
              : _buildDetailBody(item, provider.isSubmitting),
    );
  }

  Widget _buildDetailBody(ComplaintItem item, bool isSubmitting) {
    final nextStatusLabel = item.status == 'Diajukan'
        ? 'Simulasi Tim KOMAh: Proses Komplain'
        : 'Simulasi Tim KOMAh: Selesaikan Komplain';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Kartu 1: Ringkasan Komplain ──
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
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
              const SizedBox(height: 6),
              Text(
                '${item.orderId}  ·  Driver: ${item.driverName}',
                style: AppTextStyles.detailLabel,
              ),
              const SizedBox(height: 4),
              Text(item.routeLabel, style: AppTextStyles.detailLabel),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 12),
              Text(
                'Deskripsi',
                style: AppTextStyles.fieldLabel.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 6),
              Text(
                item.description,
                style: AppTextStyles.fieldLabel.copyWith(
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── Kartu 2: Timeline Status (Diajukan -> Diproses -> Selesai) ──
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Timeline status', style: AppTextStyles.cardTitle),
              const SizedBox(height: 14),
              _TimelineStep(
                title: 'Diajukan',
                isCompleted: true,
                isHighlighted: item.status == 'Diajukan',
                timeLabel: item.submittedAtLabel,
                description: 'Komplain diterima oleh tim KOMAh.',
                showConnector: true,
              ),
              _TimelineStep(
                title: 'Diproses',
                isCompleted: item.isProcessedOrDone,
                isHighlighted: item.status == 'Diproses',
                timeLabel: item.isProcessedOrDone
                    ? (item.processedAtLabel ?? item.submittedAtLabel)
                    : null,
                description: item.isProcessedOrDone
                    ? 'Tim KOMAh sedang memeriksa laporanmu.'
                    : 'Menunggu tahap sebelumnya',
                showConnector: true,
              ),
              _TimelineStep(
                title: 'Selesai',
                isCompleted: item.isDone,
                isHighlighted: item.status == 'Selesai',
                timeLabel: item.isDone
                    ? (item.resolvedAtLabel ?? item.processedAtLabel)
                    : null,
                description: item.isDone
                    ? 'Laporan telah ditinjau dan ditutup.'
                    : 'Menunggu tahap sebelumnya',
                showConnector: false,
              ),
            ],
          ),
        ),

        // ── Simulasi Tindak Lanjut Tim KOMAh (mengikuti pola OrderDetailPage Modul 1) ──
        if (!item.isDone) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: isSubmitting ? null : () => _advanceStatus(item),
              icon: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.fast_forward_rounded, size: 18),
              label: Text(nextStatusLabel),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.purple,
                side: const BorderSide(color: AppColors.purple),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    required this.isCompleted,
    required this.isHighlighted,
    required this.description,
    required this.showConnector,
    this.timeLabel,
  });

  final String title;
  final bool isCompleted;
  final bool isHighlighted;
  final String? timeLabel;
  final String description;
  final bool showConnector;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                if (isCompleted)
                  Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: AppColors.successSurface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Color(0xFF1A6348),
                    ),
                  )
                else
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.border,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                if (showConnector)
                  Expanded(
                    child: Container(
                      width: 2,
                      constraints: const BoxConstraints(minHeight: 32),
                      color: AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showConnector ? 14 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.fieldLabel.copyWith(
                      fontSize: 13,
                      color: isHighlighted ? AppColors.purple : AppColors.navy,
                    ),
                  ),
                  if (timeLabel != null) ...[
                    const SizedBox(height: 2),
                    Text(timeLabel!, style: AppTextStyles.detailLabel),
                  ],
                  const SizedBox(height: 2),
                  Text(description, style: AppTextStyles.detailLabel),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
