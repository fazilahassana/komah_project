import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/komah_header_page.dart';
import '../../../widgets/komah_inputs.dart';
import '../../../widgets/primary_button.dart';
import '../../../widgets/state_views.dart';
import '../models/m5_order_info.dart';
import '../models/review.dart';
import '../providers/review_provider.dart';
import '../widgets/m5_widgets.dart';
import 'review_thank_you_screen.dart';

/// Layar M5.02, M5.03, M5.04, & M5.07 — Form Beri Rating & Ulasan serta Ubah Ulasan.
/// Hanya pesanan yang sudah Selesai dan belum diulas yang dapat dipilih untuk diberi rating.
class ReviewFormScreen extends StatefulWidget {
  const ReviewFormScreen({
    super.key,
    this.args,
  });

  static const String routeName = '/beri-ulasan';

  final ReviewFormArgs? args;

  bool get isEditing => args?.existingReview != null;

  @override
  State<ReviewFormScreen> createState() => _ReviewFormScreenState();
}

class _ReviewFormScreenState extends State<ReviewFormScreen> {
  late final TextEditingController _commentController;
  final Set<String> _selectedTags = {};
  int _rating = 0;
  bool _showRatingError = false;
  bool _loadingOrders = false;
  String? _serverError;

  List<M5OrderInfo> _eligibleCompletedOrders = [];
  M5OrderInfo? _selectedOrder;

  String _driverName = 'Budi';
  String? _orderId;
  String? _orderDateLabel;

  @override
  void initState() {
    super.initState();
    final existing = widget.args?.existingReview;
    if (existing != null) {
      _rating = existing.rating;
      _selectedTags.addAll(existing.tags);
      _commentController = TextEditingController(text: existing.comment);
      _driverName = existing.driverName;
      _orderId = existing.orderId;
      _orderDateLabel = existing.orderDateLabel;
    } else {
      _commentController = TextEditingController();
      _driverName = widget.args?.driverName ?? 'Budi';
      _orderId = widget.args?.orderId;
      _orderDateLabel = widget.args?.orderDateLabel;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadCompletedDriverOrders();
      });
    }
  }

  Future<void> _loadCompletedDriverOrders() async {
    setState(() => _loadingOrders = true);
    final provider = context.read<ReviewProvider>();
    final allCompleted = await provider.fetchCompletedOrders();
    if (!mounted) return;

    final unreviewed = allCompleted.where((o) => !o.hasReview).toList();
    final requestedId = widget.args?.orderId?.trim();

    M5OrderInfo? initialPick;
    if (requestedId != null && requestedId.isNotEmpty) {
      for (final o in unreviewed) {
        if (o.id == requestedId) {
          initialPick = o;
          break;
        }
      }
      // Bila dibuka langsung dari halaman Pembayaran Selesai untuk pesanan yang belum tercatat di daftar
      initialPick ??= M5OrderInfo(
        id: requestedId,
        type: 'Antar orang',
        dateRaw: widget.args?.orderDateLabel ?? '',
        dateLabelOverride: widget.args?.orderDateLabel,
        pickup: 'Kampus UNAND',
        destination: 'Tujuan Kampus',
        status: 'completed',
        driverName: widget.args?.driverName ?? 'Budi',
        driverVehicle: 'Motor KOMAh',
        driverPlate: '-',
      );
      if (!unreviewed.any((o) => o.id == initialPick!.id)) {
        unreviewed.insert(0, initialPick);
      }
    } else if (unreviewed.isNotEmpty) {
      initialPick = unreviewed.first;
    }

    setState(() {
      _eligibleCompletedOrders = unreviewed;
      _selectedOrder = initialPick;
      if (initialPick != null) {
        _driverName = initialPick.driverName;
        _orderId = initialPick.id;
        _orderDateLabel = initialPick.formattedDateLabel;
      }
      _loadingOrders = false;
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  Future<void> _pickCompletedOrder() async {
    if (_eligibleCompletedOrders.length <= 1) return;
    final picked = await showModalBottomSheet<M5OrderInfo>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Pilih pesanan selesai & driver',
                  style: AppTextStyles.cardTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  'Hanya menampilkan pesanan selesai yang belum kamu beri ulasan.',
                  style: AppTextStyles.detailLabel,
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _eligibleCompletedOrders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final item = _eligibleCompletedOrders[index];
                      final isSelected = item.id == _selectedOrder?.id;
                      return InkWell(
                        onTap: () => Navigator.pop(sheetCtx, item),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.infoBg : AppColors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.purple
                                  : AppColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              M5DriverAvatar(
                                size: 42,
                                driverName: item.driverName,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.driverName}  ·  ${item.id}',
                                      style: AppTextStyles.fieldLabel.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      item.routeLabel,
                                      style: AppTextStyles.detailLabel,
                                    ),
                                    Text(
                                      '${item.driverVehicle} · ${item.formattedDateLabel}',
                                      style: AppTextStyles.detailLabel,
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.purple,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (picked == null || !mounted) return;
    setState(() {
      _selectedOrder = picked;
      _driverName = picked.driverName;
      _orderId = picked.id;
      _orderDateLabel = picked.formattedDateLabel;
    });
  }

  Future<void> _submit() async {
    setState(() => _serverError = null);

    if (_rating < 1 || _rating > 5) {
      setState(() => _showRatingError = true);
      return;
    }

    final orderedTags = ReviewProvider.quickTagOptions
        .where(_selectedTags.contains)
        .toList();
    final provider = context.read<ReviewProvider>();

    if (widget.isEditing) {
      final error = await provider.updateReview(
        id: widget.args!.existingReview!.id,
        rating: _rating,
        tags: orderedTags,
        comment: _commentController.text,
      );
      if (!mounted) return;
      if (error != null) {
        setState(() => _serverError = error);
        return;
      }
      Navigator.pop(context, true);
      return;
    }

    final result = await provider.addReview(
      orderId: _orderId,
      driverName: _driverName,
      orderDateLabel: _orderDateLabel,
      rating: _rating,
      tags: orderedTags,
      comment: _commentController.text,
    );
    if (!mounted) return;
    if (result.error != null) {
      setState(() => _serverError = result.error);
      return;
    }

    Navigator.pushReplacementNamed(
      context,
      ReviewThankYouScreen.routeName,
      arguments: result.item?.driverName ?? _driverName,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = context.watch<ReviewProvider>().isSubmitting;
    const tags = ReviewProvider.quickTagOptions;
    final noCompletedToReview =
        !widget.isEditing && !_loadingOrders && _eligibleCompletedOrders.isEmpty;

    return KomahHeaderPage(
      title: widget.isEditing ? 'Ubah Ulasan' : 'Beri Rating & Ulasan',
      subtitle: widget.isEditing
          ? 'Perbarui penilaian dan ceritamu'
          : 'Ceritakan pengalaman perjalananmu',
      trailing: const M5BrandTrailing(),
      bottom: noCompletedToReview
          ? PrimaryButton(
              text: 'Kembali',
              icon: null,
              onPressed: () => Navigator.pop(context),
            )
          : PrimaryButton(
              text: widget.isEditing ? 'Simpan Perubahan' : 'Kirim Ulasan',
              isLoading: isSubmitting,
              enabled: !_loadingOrders,
              onPressed: _submit,
            ),
      body: _loadingOrders
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: LoadingView(message: 'Memuat pesanan selesai & driver...'),
            )
          : noCompletedToReview
              ? const M5StateMessageCard(
                  icon: Icons.assignment_turned_in_outlined,
                  title: 'Belum ada pesanan selesai',
                  subtitle:
                      'Semua pesananmu yang berstatus Selesai sudah kamu ulas, atau perjalanan barumu masih berlangsung.',
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!widget.isEditing && _selectedOrder != null) ...[
                      M5OrderSummaryCard(
                        orderId: _selectedOrder!.id,
                        dateLabel: _selectedOrder!.formattedDateLabel,
                        routeLabel: _selectedOrder!.routeLabel,
                        driverName: _selectedOrder!.driverName,
                        vehicleInfo: _selectedOrder!.driverVehicle,
                        onTapChange: _eligibleCompletedOrders.length > 1
                            ? _pickCompletedOrder
                            : null,
                      ),
                      const SizedBox(height: 16),
                    ],
                    Center(
                      child: Column(
                        children: [
                          M5DriverAvatar(size: 64, driverName: _driverName),
                          const SizedBox(height: 8),
                          Text(_driverName, style: AppTextStyles.cardTitle),
                          const SizedBox(height: 6),
                          Text(
                            'Bagaimana perjalananmu?',
                            style: AppTextStyles.screenSubtitle.copyWith(
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (index) {
                              final starValue = index + 1;
                              final selected = starValue <= _rating;
                              return InkWell(
                                borderRadius: BorderRadius.circular(24),
                                onTap: () {
                                  setState(() {
                                    _rating = starValue;
                                    _showRatingError = false;
                                  });
                                },
                                child: SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: Icon(
                                    selected
                                        ? Icons.star_rounded
                                        : Icons.star_border_rounded,
                                    size: 40,
                                    color: selected
                                        ? AppColors.orange
                                        : AppColors.border,
                                  ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _showRatingError
                                ? 'Pilih rating terlebih dahulu'
                                : 'Ketuk bintang untuk memberi penilaian',
                            style: _showRatingError
                                ? AppTextStyles.errorText.copyWith(
                                    fontSize: 11,
                                    color: M5Colors.deleteTextRed,
                                  )
                                : AppTextStyles.detailLabel,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: M5SelectableChip(
                            label: tags[0],
                            selected: _selectedTags.contains(tags[0]),
                            onTap: () => _toggleTag(tags[0]),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: M5SelectableChip(
                            label: tags[1],
                            selected: _selectedTags.contains(tags[1]),
                            onTap: () => _toggleTag(tags[1]),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: M5SelectableChip(
                            label: tags[2],
                            selected: _selectedTags.contains(tags[2]),
                            onTap: () => _toggleTag(tags[2]),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: M5SelectableChip(
                            label: tags[3],
                            selected: _selectedTags.contains(tags[3]),
                            onTap: () => _toggleTag(tags[3]),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const FieldLabel('Tulis ulasan (opsional)'),
                    KomahTextField(
                      controller: _commentController,
                      hint: 'Bagikan pengalamanmu di sini...',
                      maxLines: 4,
                      maxLength: 500,
                    ),
                    if (_serverError != null) ...[
                      const SizedBox(height: 8),
                      Text(_serverError!, style: AppTextStyles.errorText),
                    ],
                  ],
                ),
    );
  }
}
