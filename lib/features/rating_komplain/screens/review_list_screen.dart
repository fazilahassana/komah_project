import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/komah_header_page.dart';
import '../../../widgets/primary_button.dart';
import '../../../widgets/state_views.dart';
import '../models/review.dart';
import '../providers/review_provider.dart';
import '../widgets/m5_widgets.dart';
import 'review_form_screen.dart';

/// Layar M5.06, M5.08, & M5.09 — Daftar Ulasan Saya, konfirmasi hapus, dan state kosong.
class ReviewListScreen extends StatefulWidget {
  const ReviewListScreen({super.key});

  static const String routeName = '/ulasan-saya';

  @override
  State<ReviewListScreen> createState() => _ReviewListScreenState();
}

class _ReviewListScreenState extends State<ReviewListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReviewProvider>().loadReviews();
    });
  }

  Future<void> _openCreateReview() async {
    final completed = context.read<ReviewProvider>().latestCompletedOrder;
    await Navigator.pushNamed(
      context,
      ReviewFormScreen.routeName,
      arguments: ReviewFormArgs(
        orderId: completed?.id,
        driverName: completed?.driverName,
        orderDateLabel: completed?.formattedDateLabel,
      ),
    );
    if (!mounted) return;
    context.read<ReviewProvider>().loadReviews();
  }

  Future<void> _openEditReview(ReviewItem review) async {
    final updated = await Navigator.pushNamed(
      context,
      ReviewFormScreen.routeName,
      arguments: ReviewFormArgs(existingReview: review),
    );
    if (!mounted || updated != true) return;
    showM5Toast(context, 'Perubahan ulasan berhasil disimpan.');
  }

  Future<void> _confirmAndDelete(ReviewItem review) async {
    final confirmed = await showM5ConfirmDeleteSheet(
      context,
      title: 'Hapus ulasan ini?',
      description:
          'Ulasan untuk ${review.driverName} akan dihapus. Tindakan ini tidak bisa dibatalkan.',
    );
    if (!confirmed || !mounted) return;

    final error = await context.read<ReviewProvider>().deleteReview(review.id);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }
    showM5Toast(context, 'Ulasan berhasil dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReviewProvider>();

    return KomahHeaderPage(
      title: 'Ulasan Saya',
      subtitle: 'Lihat dan kelola ulasan perjalananmu',
      trailing: const M5BrandTrailing(),
      bottom: PrimaryButton(
        text: 'Beri Rating & Ulasan',
        onPressed: _openCreateReview,
      ),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(ReviewProvider provider) {
    if (provider.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(message: 'Memuat riwayat ulasan...'),
      );
    }

    if (provider.errorMessage != null) {
      return ErrorView(
        message: provider.errorMessage!,
        onRetry: provider.loadReviews,
      );
    }

    if (provider.isEmpty) {
      return const M5StateMessageCard(
        icon: Icons.star_border_rounded,
        title: 'Belum ada ulasan',
        subtitle: 'Ulasan perjalanan yang kamu kirim akan tampil di sini.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Riwayat ulasan', style: AppTextStyles.cardTitle),
            ),
            Text(
              '${provider.reviews.length} ulasan',
              style: AppTextStyles.detailLabel,
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final review in provider.reviews) ...[
          _ReviewCard(
            review: review,
            onEdit: () => _openEditReview(review),
            onDelete: () => _confirmAndDelete(review),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.review,
    required this.onEdit,
    required this.onDelete,
  });

  final ReviewItem review;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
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
              M5DriverAvatar(size: 48, driverName: review.driverName),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.driverName, style: AppTextStyles.cardTitle),
                    Text(
                      '${review.orderId}  ·  ${review.orderDateLabel}',
                      style: AppTextStyles.detailLabel,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(
              5,
              (index) => Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(
                  index < review.rating
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  size: 18,
                  color: index < review.rating
                      ? AppColors.orange
                      : AppColors.border,
                ),
              ),
            ),
          ),
          if (review.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                for (final tag in review.tags)
                  Text(
                    tag,
                    style: AppTextStyles.detailLabel.copyWith(
                      color: AppColors.purple,
                    ),
                  ),
              ],
            ),
          ],
          if (review.comment.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              review.comment,
              style: AppTextStyles.fieldLabel.copyWith(
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextButton(
                    onPressed: onEdit,
                    child: Text(
                      'Ubah',
                      style: AppTextStyles.fieldLabel.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextButton(
                    onPressed: onDelete,
                    child: Text(
                      'Hapus',
                      style: AppTextStyles.fieldLabel.copyWith(
                        fontWeight: FontWeight.w700,
                        color: M5Colors.deleteTextRed,
                      ),
                    ),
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
