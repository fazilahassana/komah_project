import 'package:flutter/material.dart';

import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/gradient_button.dart';

// [FR-02] Halaman ubah pesanan. Menerima Order, mengembalikan Order hasil edit.
class OrderEditPage extends StatefulWidget {
  const OrderEditPage({super.key, required this.order});

  // [NAVIGATION] Order diterima dari halaman Detail lewat arguments.
  final Order order;

  @override
  State<OrderEditPage> createState() => _OrderEditPageState();
}

class _OrderEditPageState extends State<OrderEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _pickupController;
  late final TextEditingController _destinationController;
  late final TextEditingController _noteController;

  // [STATE] true saat permintaan simpan sedang diproses.
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Field langsung terisi data pesanan yang akan diubah.
    _pickupController = TextEditingController(text: widget.order.pickup);
    _destinationController =
        TextEditingController(text: widget.order.destination);
    _noteController = TextEditingController(text: widget.order.note);
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // [VALIDATION] Aturan sama dengan form pembuatan pesanan.
  String? _validatePickup(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Lokasi jemput wajib diisi.';
    }
    return null;
  }

  String? _validateDestination(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Tujuan wajib diisi.';
    }
    if (value.trim().toLowerCase() ==
        _pickupController.text.trim().toLowerCase()) {
      return 'Tujuan tidak boleh sama dengan lokasi jemput.';
    }
    return null;
  }

  // [INPUT/EVENT] Tombol "Simpan Perubahan".
  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true); // [STATE] loading

    try {
      // [ASYNC/AWAIT] Repository menolak jika pesanan sudah diterima driver.
      final updated = await OrderRepository().updateOrder(
        widget.order.id!,
        pickup: _pickupController.text.trim(),
        destination: _destinationController.text.trim(),
        note: _noteController.text.trim(),
      );
      if (!mounted) return;

      // [NAVIGATION/RESULT] Kembalikan Order hasil edit ke halaman Detail.
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);

      // [FEEDBACK] Pesan gagal, user tetap di halaman ini.
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving, // tahan tombol back saat menyimpan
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
                  child: Form(
                    key: _formKey,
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
                        Text('Ubah Pesanan', style: AppTextStyles.screenTitle),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${widget.order.orderNumber ?? ''} · ${widget.order.service}',
                          style: AppTextStyles.screenSubtitle,
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        Text('Lokasi Jemput', style: AppTextStyles.fieldLabel),
                        const SizedBox(height: AppSpacing.sm),
                        CustomTextField(
                          controller: _pickupController,
                          enabled: !_saving,
                          hintText: 'Contoh: Kos FTI',
                          prefixIcon: Icons.location_on,
                          backgroundColor: AppColors.white,
                          borderColor: AppColors.cardBorder,
                          borderWidth: 1,
                          textInputAction: TextInputAction.next,
                          validator: _validatePickup,
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        Text('Tujuan', style: AppTextStyles.fieldLabel),
                        const SizedBox(height: AppSpacing.sm),
                        CustomTextField(
                          controller: _destinationController,
                          enabled: !_saving,
                          hintText: 'Contoh: Gedung E UNAND',
                          prefixIcon: Icons.location_on,
                          backgroundColor: AppColors.white,
                          borderColor: AppColors.cardBorder,
                          borderWidth: 1,
                          textInputAction: TextInputAction.next,
                          validator: _validateDestination,
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Penumpang tetap 1 orang, tidak bisa diubah.
                        Text('Jumlah Penumpang',
                            style: AppTextStyles.fieldLabel),
                        const SizedBox(height: AppSpacing.sm),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: AppColors.softPurple,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.inputRadius),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.person_outline,
                                  color: AppColors.textSecondary),
                              const SizedBox(width: AppSpacing.md),
                              Text('1 orang',
                                  style: AppTextStyles.detailValue
                                      .copyWith(fontSize: 14)),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        Text('Catatan (opsional)',
                            style: AppTextStyles.fieldLabel),
                        const SizedBox(height: AppSpacing.sm),
                        CustomTextField(
                          controller: _noteController,
                          enabled: !_saving,
                          hintText: 'Contoh: Jemput di depan gerbang',
                          backgroundColor: AppColors.white,
                          borderColor: AppColors.cardBorder,
                          borderWidth: 1,
                          maxLines: 4,
                        ),
                      ],
                    ),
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
                  text: 'Simpan Perubahan',
                  textStyle: AppTextStyles.buttonText,
                  isLoading: _saving,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}