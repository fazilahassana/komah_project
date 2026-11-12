import 'package:flutter/material.dart';

import '../models/order.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/gradient_button.dart';
import '../widgets/step_indicator.dart';

class OrderFormPage extends StatefulWidget {
  // service     : layanan terpilih dari halaman Pilih Layanan.
  // initialOrder: terisi saat user menekan "Ubah" dari halaman Konfirmasi.
  const OrderFormPage({
    super.key,
    this.service = 'Antar Orang',
    this.initialOrder,
  });

  final String service;
  final Order? initialOrder;

  @override
  State<OrderFormPage> createState() => _OrderFormPageState();
}

class _OrderFormPageState extends State<OrderFormPage> {
  // [VALIDATION] Kunci untuk mengakses dan memvalidasi Form.
  final _formKey = GlobalKey<FormState>();

  // [INPUT/EVENT] Controller membaca isi tiap field.
  final _pickupController = TextEditingController();
  final _destinationController = TextEditingController();
  final _noteController = TextEditingController();

  // [STATE] initial = belum lengkap, filled = jemput & tujuan terisi.
  OrderStatus _status = OrderStatus.initial;

  @override
  void initState() {
    super.initState();

    // Isi awal jika form dibuka kembali dari halaman Konfirmasi.
    final o = widget.initialOrder;
    if (o != null) {
      _pickupController.text = o.pickup;
      _destinationController.text = o.destination;
      _noteController.text = o.note;
    }

    // [STATE] Pantau perubahan input untuk memperbarui status form.
    _pickupController.addListener(_updateStatus);
    _destinationController.addListener(_updateStatus);
    _updateStatus();
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _updateStatus() {
    final ready = _pickupController.text.trim().isNotEmpty &&
        _destinationController.text.trim().isNotEmpty;
    final next = ready ? OrderStatus.filled : OrderStatus.initial;
    if (next != _status) {
      setState(() => _status = next);
    }
  }

  // [VALIDATION] Lokasi jemput wajib diisi.
  String? _validatePickup(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Lokasi jemput wajib diisi.';
    }
    return null;
  }

  // [VALIDATION] Tujuan wajib diisi dan tidak boleh sama dengan jemput.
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

  // [INPUT/EVENT] Tombol "Lanjutkan".
  void _submit() {
    FocusScope.of(context).unfocus();

    // [VALIDATION] Jika tidak valid, error tampil di bawah field
    // dan user tetap di halaman form.
    if (!_formKey.currentState!.validate()) return;

    final order = Order(
      service: widget.service,
      pickup: _pickupController.text.trim(),
      destination: _destinationController.text.trim(),
      note: _noteController.text.trim(),
    );

    // [NAVIGATION] Kirim Order ke halaman Konfirmasi lewat arguments.
    // Mengirim: Order(service, pickup, destination, passengers, note)
    Navigator.pushNamed(context, AppRoutes.orderConfirmation,
        arguments: order);
  }

  @override
  Widget build(BuildContext context) {
    final filled = _status == OrderStatus.filled;

    return Scaffold(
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
                      // ── Back + stepper (langkah 1) ──
                      Row(
                        children: [
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(Icons.arrow_back,
                                color: AppColors.textPrimary),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const Spacer(),
                          const StepIndicator(currentStep: 1),
                          const Spacer(),
                          const SizedBox(width: 24),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // ── Header layanan ──
                      Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppColors.softOrange,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.two_wheeler,
                                color: AppColors.primary, size: 30),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(widget.service,
                                  style: AppTextStyles.screenTitle
                                      .copyWith(fontSize: 20)),
                              Text('Isi detail pesanan kamu.',
                                  style: AppTextStyles.screenSubtitle),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // ── Lokasi Jemput (wajib) ──
                      Text('Lokasi Jemput', style: AppTextStyles.fieldLabel),
                      const SizedBox(height: AppSpacing.sm),
                      CustomTextField(
                        controller: _pickupController,
                        hintText: 'Contoh: Kos FTI',
                        prefixIcon: Icons.location_on,
                        backgroundColor: AppColors.white,
                        borderColor: AppColors.cardBorder,
                        borderWidth: 1,
                        textInputAction: TextInputAction.next,
                        validator: _validatePickup,
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // ── Tujuan (wajib) ──
                      Text('Tujuan', style: AppTextStyles.fieldLabel),
                      const SizedBox(height: AppSpacing.sm),
                      CustomTextField(
                        controller: _destinationController,
                        hintText: 'Contoh: Gedung E UNAND',
                        prefixIcon: Icons.location_on,
                        backgroundColor: AppColors.white,
                        borderColor: AppColors.cardBorder,
                        borderWidth: 1,
                        textInputAction: TextInputAction.next,
                        validator: _validateDestination,
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // ── Jumlah Penumpang (tetap, read-only) ──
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
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('1 orang',
                                    style: AppTextStyles.detailValue
                                        .copyWith(fontSize: 14)),
                                Text('Layanan ini khusus 1 penumpang.',
                                    style: AppTextStyles.detailLabel),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // ── Catatan (opsional, tanpa validator) ──
                      Text('Catatan (opsional)',
                          style: AppTextStyles.fieldLabel),
                      const SizedBox(height: AppSpacing.sm),
                      CustomTextField(
                        controller: _noteController,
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

            // ── Status form + tombol Lanjutkan (tetap di bawah) ──
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontalPadding,
                AppSpacing.sm,
                AppSpacing.screenHorizontalPadding,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // [STATE] [FEEDBACK] Teks berubah mengikuti _status.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        filled ? Icons.check_circle : Icons.info_outline,
                        size: 16,
                        color: filled
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        filled
                            ? 'Data sudah lengkap, siap dilanjutkan.'
                            : 'Lengkapi lokasi jemput dan tujuan.',
                        style: AppTextStyles.detailLabel,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  // Redup saat belum lengkap, tapi tetap bisa ditekan
                  // supaya pesan validasi bisa muncul.
                  Opacity(
                    opacity: filled ? 1.0 : 0.6,
                    child: GradientButton(
                      text: 'Lanjutkan',
                      textStyle: AppTextStyles.buttonText,
                      icon: Icons.arrow_forward_rounded,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}