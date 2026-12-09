import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:komah_project/features/campus_spots/models/campus_spot.dart';
import 'package:komah_project/features/campus_spots/models/spot_role.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:provider/provider.dart';

import '../data/service_catalog.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/gradient_button.dart';
import '../widgets/step_indicator.dart';

class OrderFormPage extends StatefulWidget {
  // service      : layanan terpilih (form baru).
  // initialOrder : terisi dari Ubah (Konfirmasi), Pesan Lagi, atau mode edit.
  // editing      : true = mengubah pesanan yang sudah dibuat (FR-02).
  const OrderFormPage({
    super.key,
    this.service = 'Antar Orang',
    this.initialOrder,
    this.editing = false,
  });

  final String service;
  final Order? initialOrder;
  final bool editing;

  @override
  State<OrderFormPage> createState() => _OrderFormPageState();
}

class _OrderFormPageState extends State<OrderFormPage> {
  // [VALIDATION] Kunci untuk memvalidasi Form.
  final _formKey = GlobalKey<FormState>();

  // [INPUT/EVENT] Controller membaca isi field.
  final _pickupController = TextEditingController();
  final _destinationController = TextEditingController();
  final _noteController = TextEditingController();

  String? _canteen;
  String? _menu;
  String? _category;
  Uint8List? _photo; // foto Antar Barang (opsional)
  final _picker = ImagePicker();

  // [STATE]
  OrderStatus _status = OrderStatus.initial;
  bool _saving = false;

  late final String _service = widget.initialOrder?.service ?? widget.service;
  bool get _isFood => _service == 'Antar Makanan';
  bool get _isItem => _service == 'Antar Barang';

  @override
  void initState() {
    super.initState();
    final o = widget.initialOrder;
    if (o != null) {
      _pickupController.text = o.isFood ? '' : o.pickup;
      _destinationController.text = o.destination;
      _noteController.text = o.note;
      _canteen = o.canteen;
      _menu = o.menu;
      _category = o.itemCategory;
      _photo = o.photo;
    } else {
      try {
        final spotProvider = context.read<CampusSpotProvider>();
        if (!_isFood && spotProvider.pickupSpot != null) {
          _pickupController.text = spotProvider.pickupSpot!.name;
        }
        if (spotProvider.destinationSpot != null) {
          _destinationController.text = spotProvider.destinationSpot!.name;
        }
      } catch (_) {
        // Aman jika OrderFormPage dirender terpisah tanpa MultiProvider.
      }
    }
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

  // [STATE] filled = semua field wajib untuk layanan ini sudah terisi.
  void _updateStatus() {
    final dest = _destinationController.text.trim().isNotEmpty;
    final pick = _pickupController.text.trim().isNotEmpty;
    final bool ready;
    if (_isFood) {
      ready = dest && _canteen != null && _menu != null;
    } else if (_isItem) {
      ready = dest && pick && _category != null;
    } else {
      ready = dest && pick;
    }
    final next = ready ? OrderStatus.filled : OrderStatus.initial;
    if (next != _status) setState(() => _status = next);
  }

  // ── [VALIDATION] ──
  String? _validatePickup(String? v) {
    if (v == null || v.trim().isEmpty) return 'Lokasi jemput wajib diisi.';
    return null;
  }

  String? _validateDestination(String? v) {
    if (v == null || v.trim().isEmpty) {
      return _isFood ? 'Lokasi pengantaran wajib diisi.' : 'Tujuan wajib diisi.';
    }
    if (!_isFood &&
        v.trim().toLowerCase() ==
            _pickupController.text.trim().toLowerCase()) {
      return 'Tujuan tidak boleh sama dengan lokasi jemput.';
    }
    return null;
  }

  String? _validateCanteen(String? v) => v == null ? 'Pilih kantin.' : null;
  String? _validateMenu(String? v) => v == null ? 'Pilih menu.' : null;
  String? _validateCategory(String? v) =>
      v == null ? 'Pilih jenis barang.' : null;

  void _snack(String m) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(m),
        behavior: SnackBarBehavior.floating,
      ));
  }

  Future<void> _openCampusSpots() async {
    FocusScope.of(context).unfocus();
    try {
      context.read<CampusSpotProvider>().resetBrowsingState();
    } catch (_) {}

    final result = await Navigator.pushNamed(context, AppRoutes.campusSpots);
    if (!mounted || result is! LocationSelectionResult) return;

    if (result.role == SpotRole.pickup && !_isFood) {
      _pickupController.text = result.spot.name;
      _snack('Lokasi jemput diisi: ${result.spot.name}');
    } else {
      _destinationController.text = result.spot.name;
      _snack(
        '${_isFood ? 'Lokasi pengantaran' : 'Tujuan'} diisi: ${result.spot.name}',
      );
    }
    _updateStatus();
  }

  // [INPUT/EVENT] Ambil foto dari kamera atau galeri.
  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
          source: source, maxWidth: 1280, imageQuality: 80);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _photo = bytes); // [STATE]
    } catch (_) {
      if (!mounted) return;
      // [FEEDBACK] Kamera tidak tersedia (mis. di browser).
      _snack('Tidak dapat membuka kamera. Coba pilih dari galeri.');
    }
  }

  // [INPUT/EVENT] Tombol "Lanjutkan" / "Simpan Perubahan".
  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    // [VALIDATION] Jika tidak valid, error tampil dan user tetap di form.
    if (!_formKey.currentState!.validate()) return;

    final pickup = _isFood ? _canteen! : _pickupController.text.trim();
    final destination = _destinationController.text.trim();
    final note = _noteController.text.trim();
    final price = ServiceCatalog.menuByName(_menu)?.price ?? 0;

    if (widget.editing) {
      await _saveEdit(pickup, destination, note, price);
      return;
    }

    final order = Order(
      service: _service,
      pickup: pickup,
      destination: destination,
      note: note,
      canteen: _isFood ? _canteen : null,
      menu: _isFood ? _menu : null,
      foodEstimate: _isFood ? price : 0,
      itemCategory: _isItem ? _category : null,
      photo: _isItem ? _photo : null,
    );

    // [NAVIGATION] Mengirim: Order ke halaman Konfirmasi.
    Navigator.pushNamed(context, AppRoutes.orderConfirmation,
        arguments: order);
  }

  // [FR-02] Simpan perubahan, lalu kembalikan Order hasil edit.
  Future<void> _saveEdit(
      String pickup, String destination, String note, int price) async {
    setState(() => _saving = true);
    try {
      final edited = widget.initialOrder!.copyWith(
        pickup: pickup,
        destination: destination,
        note: note,
        canteen: _isFood ? _canteen : null,
        menu: _isFood ? _menu : null,
        foodEstimate: _isFood ? price : null,
        itemCategory: _isItem ? _category : null,
        photo: _isItem ? _photo : null,
      );
      final updated = await OrderRepository().updateOrder(edited);
      if (!mounted) return;
      // [NAVIGATION/RESULT] Kembalikan Order hasil edit.
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // ── Komponen tampilan ──
  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Text(text, style: AppTextStyles.fieldLabel),
      );

  Widget _textField(
    TextEditingController c, {
    required String hint,
    IconData? icon,
    Widget? suffixIcon,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) =>
      CustomTextField(
        controller: c,
        enabled: !_saving,
        hintText: hint,
        prefixIcon: icon,
        suffixIcon: suffixIcon,
        backgroundColor: AppColors.white,
        borderColor: AppColors.cardBorder,
        borderWidth: 1,
        maxLines: maxLines,
        validator: validator,
      );

  Widget _campusSpotIconButton() => IconButton(
        tooltip: 'Pilih dari Titik Populer / GPS / Maps',
        onPressed: _saving ? null : _openCampusSpots,
        icon: const Icon(Icons.explore_outlined, color: AppColors.brandPurple),
      );

  Widget _campusSpotShortcut() => InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
        onTap: _saving ? null : _openCampusSpots,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: AppColors.softPurple,
            borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
          ),
          child: Row(
            children: [
              const Icon(Icons.explore_outlined,
                  size: 18, color: AppColors.brandPurple),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Pilih dari Titik Populer, GPS, atau Peta',
                  style: AppTextStyles.fieldLabel.copyWith(
                    color: AppColors.brandPurple,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: AppColors.brandPurple),
            ],
          ),
        ),
      );

  Widget _dropdown({
    required String? value,
    required String hint,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required String? Function(String?) validator,
    IconData? icon,
  }) =>
      DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        validator: validator,
        hint: Text(hint, style: AppTextStyles.screenSubtitle),
        items: [
          for (final i in items)
            DropdownMenuItem(
                value: i, child: Text(i, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: _saving ? null : onChanged,
        decoration: InputDecoration(
          filled: true,
          fillColor: AppColors.white,
          prefixIcon:
              icon == null ? null : Icon(icon, color: AppColors.primary),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
            borderSide: const BorderSide(color: AppColors.cardBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
            borderSide: const BorderSide(color: AppColors.cardBorder),
          ),
        ),
      );

  // Bagian foto: hanya untuk Antar Barang.
  Widget _photoSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Foto Barang (opsional)'),
          if (_photo != null) ...[
            Stack(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(_photo!,
                    height: 170, width: double.infinity, fit: BoxFit.cover),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: InkWell(
                  onTap: _saving ? null : () => setState(() => _photo = null),
                  child: const CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.black54,
                    child: Icon(Icons.close, size: 16, color: Colors.white),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: AppSpacing.sm),
          ],
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    _saving ? null : () => _pickPhoto(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Kamera'),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary)),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    _saving ? null : () => _pickPhoto(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Galeri'),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary)),
              ),
            ),
          ]),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final filled = _status == OrderStatus.filled;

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
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(Icons.arrow_back,
                                color: AppColors.textPrimary),
                            onPressed:
                                _saving ? null : () => Navigator.pop(context),
                          ),
                          const Spacer(),
                          if (!widget.editing)
                            const StepIndicator(currentStep: 1),
                          const Spacer(),
                          const SizedBox(width: 24),
                        ]),
                        const SizedBox(height: AppSpacing.xl),

                        // ── Header layanan ──
                        Row(children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppColors.softOrange,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(serviceIcon(_service),
                                color: AppColors.primary, size: 30),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    widget.editing
                                        ? 'Ubah $_service'
                                        : _service,
                                    style: AppTextStyles.screenTitle
                                        .copyWith(fontSize: 20)),
                                Text(
                                    widget.editing
                                        ? (widget.initialOrder?.orderNumber ??
                                            '')
                                        : 'Isi detail pesanan kamu.',
                                    style: AppTextStyles.screenSubtitle),
                              ],
                            ),
                          ),
                        ]),
                        const SizedBox(height: AppSpacing.xl),

                        // ── Field sesuai layanan ──
                        if (_isFood) ...[
                          _label('Pilih Kantin / Warung'),
                          _dropdown(
                            value: _canteen,
                            hint: 'Pilih kantin',
                            icon: Icons.storefront_outlined,
                            items: [
                              for (final c in ServiceCatalog.canteens) c.name
                            ],
                            validator: _validateCanteen,
                            onChanged: (v) {
                              setState(() => _canteen = v);
                              _updateStatus();
                            },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _label('Lokasi Pengantaran'),
                          _textField(_destinationController,
                              hint: 'Contoh: Gedung E UNAND',
                              icon: Icons.location_on,
                              suffixIcon: _campusSpotIconButton(),
                              validator: _validateDestination),
                          const SizedBox(height: AppSpacing.sm),
                          _campusSpotShortcut(),
                          const SizedBox(height: AppSpacing.lg),
                          _label('Daftar Makanan / Minuman'),
                          _dropdown(
                            value: _menu,
                            hint: 'Pilih menu',
                            icon: Icons.restaurant_menu,
                            items: [
                              for (final m in ServiceCatalog.menus) m.name
                            ],
                            validator: _validateMenu,
                            onChanged: (v) {
                              setState(() => _menu = v);
                              _updateStatus();
                            },
                          ),
                          if (_menu != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'Perkiraan ${rupiah(ServiceCatalog.menuByName(_menu)?.price ?? 0)} (bayar riil via struk)',
                                style: AppTextStyles.detailLabel
                                    .copyWith(color: AppColors.primary),
                              ),
                            ),
                        ] else ...[
                          _label('Lokasi Jemput'),
                          _textField(_pickupController,
                              hint: 'Contoh: FTI',
                              icon: Icons.location_on,
                              suffixIcon: _campusSpotIconButton(),
                              validator: _validatePickup),
                          const SizedBox(height: AppSpacing.lg),
                          _label(_isItem ? 'Tujuan Pengantaran' : 'Tujuan'),
                          _textField(_destinationController,
                              hint: 'Contoh: Gedung E UNAND',
                              icon: Icons.flag_outlined,
                              suffixIcon: _campusSpotIconButton(),
                              validator: _validateDestination),
                          const SizedBox(height: AppSpacing.sm),
                          _campusSpotShortcut(),
                          const SizedBox(height: AppSpacing.lg),
                          if (_isItem) ...[
                            _label('Jenis / Kategori Barang'),
                            _dropdown(
                              value: _category,
                              hint: 'Pilih jenis barang',
                              icon: Icons.inventory_2_outlined,
                              items: [
                                for (final c in ServiceCatalog.categories)
                                  c.name
                              ],
                              validator: _validateCategory,
                              onChanged: (v) {
                                setState(() => _category = v);
                                _updateStatus();
                              },
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            _photoSection(),
                          ] else ...[
                            _label('Jumlah Penumpang'),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              decoration: BoxDecoration(
                                color: AppColors.softPurple,
                                borderRadius: BorderRadius.circular(
                                    AppSpacing.inputRadius),
                              ),
                              child: Row(children: [
                                const Icon(Icons.person_outline,
                                    color: AppColors.textSecondary),
                                const SizedBox(width: AppSpacing.md),
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text('1 orang',
                                        style: AppTextStyles.detailValue
                                            .copyWith(fontSize: 14)),
                                    Text('Layanan ini khusus 1 penumpang.',
                                        style: AppTextStyles.detailLabel),
                                  ],
                                ),
                              ]),
                            ),
                          ],
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        _label('Catatan (opsional)'),
                        _textField(_noteController,
                            hint: 'Contoh: Jemput di depan gerbang',
                            maxLines: 4),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Status form + tombol ──
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontalPadding,
                  AppSpacing.sm,
                  AppSpacing.screenHorizontalPadding,
                  AppSpacing.lg,
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  // [STATE][FEEDBACK] Teks mengikuti _status.
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(filled ? Icons.check_circle : Icons.info_outline,
                        size: 16,
                        color: filled
                            ? AppColors.primary
                            : AppColors.textSecondary),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      filled
                          ? 'Data sudah lengkap, siap dilanjutkan.'
                          : 'Lengkapi data pesanan.',
                      style: AppTextStyles.detailLabel,
                    ),
                  ]),
                  const SizedBox(height: AppSpacing.sm),
                  Opacity(
                    opacity: filled ? 1.0 : 0.6,
                    child: GradientButton(
                      text: widget.editing ? 'Simpan Perubahan' : 'Lanjutkan',
                      textStyle: AppTextStyles.buttonText,
                      icon: widget.editing ? null : Icons.arrow_forward_rounded,
                      isLoading: _saving,
                      onPressed: _submit,
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}