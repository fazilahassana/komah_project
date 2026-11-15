import 'package:flutter/material.dart';

import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/gradient_button.dart';
import '../widgets/info_banner.dart';

// [FR-03] Menerima Order, mengembalikan Order berstatus Dibatalkan.
class OrderCancelPage extends StatefulWidget {
  const OrderCancelPage({super.key, required this.order});

  final Order order;

  @override
  State<OrderCancelPage> createState() => _OrderCancelPageState();
}

class _OrderCancelPageState extends State<OrderCancelPage> {
  // Daftar alasan: ubah di sini jika PRD menentukan lain.
  static const _reasons = [
    'Salah lokasi jemput/tujuan',
    'Berubah pikiran',
    'Driver terlalu lama',
    'Lainnya',
  ];
  static const _other = 'Lainnya';

  final _otherController = TextEditingController();

  // [STATE]
  String? _selected;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  // [VALIDATION] Alasan wajib dipilih; "Lainnya" wajib diisi teksnya.
  String? _validate() {
    if (_selected == null) return 'Pilih alasan pembatalan.';
    if (_selected == _other && _otherController.text.trim().length < 3) {
      return 'Tulis alasan pembatalan (minimal 3 karakter).';
    }
    return null;
  }

  // [INPUT/EVENT] Tombol "Batalkan Pesanan".
  Future<void> _cancel() async {
    FocusScope.of(context).unfocus();
    final error = _validate();
    if (error != null) {
      setState(() => _error = error); // [FEEDBACK] user tetap di halaman
      return;
    }

    setState(() {
      _error = null;
      _saving = true;
    });
    final reason =
        _selected == _other ? _otherController.text.trim() : _selected!;

    try {
      // [ASYNC/AWAIT] Soft delete: status jadi Dibatalkan, data tetap ada.
      final cancelled =
          await OrderRepository().cancelOrder(widget.order.id!, reason);
      if (!mounted) return;
      // [NAVIGATION/RESULT] Kembalikan Order yang sudah dibatalkan.
      Navigator.pop(context, cancelled);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontalPadding,
                    vertical: AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        alignment: Alignment.centerLeft,
                        icon: const Icon(Icons.arrow_back,
                            color: AppColors.textPrimary),
                        onPressed:
                            _saving ? null : () => Navigator.pop(context),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text('Batalkan Pesanan',
                          style: AppTextStyles.screenTitle),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                          '${widget.order.orderNumber ?? ''} · ${widget.order.service}',
                          style: AppTextStyles.screenSubtitle),
                      const SizedBox(height: AppSpacing.xl),
                      Text('Pilih alasan pembatalan',
                          style: AppTextStyles.fieldLabel),
                      const SizedBox(height: AppSpacing.md),
                      for (final r in _reasons) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          // [INPUT/EVENT] Memilih alasan.
                          onTap: _saving
                              ? null
                              : () => setState(() {
                                    _selected = r;
                                    _error = null;
                                  }),
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _selected == r
                                    ? AppColors.primary
                                    : AppColors.cardBorder,
                                width: _selected == r ? 1.5 : 1,
                              ),
                            ),
                            child: Row(children: [
                              Expanded(
                                  child: Text(r,
                                      style: AppTextStyles.fieldLabel)),
                              Icon(
                                _selected == r
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: _selected == r
                                    ? AppColors.primary
                                    : AppColors.cardBorder,
                              ),
                            ]),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (_selected == _other) ...[
                        const SizedBox(height: AppSpacing.sm),
                        CustomTextField(
                          controller: _otherController,
                          enabled: !_saving,
                          hintText: 'Tulis alasanmu',
                          backgroundColor: AppColors.white,
                          borderColor: AppColors.cardBorder,
                          borderWidth: 1,
                          maxLines: 3,
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(_error!, style: AppTextStyles.errorText),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      const InfoBanner(
                        text: 'Pesanan yang dibatalkan tetap tersimpan '
                            'di riwayat pesananmu.',
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontalPadding,
                  AppSpacing.sm,
                  AppSpacing.screenHorizontalPadding,
                  AppSpacing.lg,
                ),
                child: GradientButton(
                  text: 'Batalkan Pesanan',
                  textStyle: AppTextStyles.buttonText,
                  isLoading: _saving,
                  onPressed: _cancel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}