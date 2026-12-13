import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:komah_project/features/campus_spots/models/campus_spot.dart';
import 'package:komah_project/features/campus_spots/models/fare_estimate.dart';
import 'package:komah_project/features/campus_spots/models/spot_role.dart';
import 'package:komah_project/features/campus_spots/providers/campus_spot_provider.dart';
import 'package:komah_project/features/favorite_address/models/favorite_address.dart';
import 'package:komah_project/features/favorite_address/providers/favorite_address_provider.dart';
import 'package:provider/provider.dart';

import '../data/service_catalog.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/komah_header_page.dart';
import '../widgets/komah_inputs.dart';
import '../widgets/location_input.dart';
import '../widgets/primary_button.dart';

class _WeightInputFormatter extends TextInputFormatter {
  static final _pattern = RegExp(r'^\d?([.,]\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    return _pattern.hasMatch(newValue.text) ? newValue : oldValue;
  }
}

class OrderFormPage extends StatefulWidget {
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
  final _formKey = GlobalKey<FormState>();

  final _pickupController = TextEditingController();
  final _destinationController = TextEditingController();
  final _weightController = TextEditingController();
  final _noteController = TextEditingController();

  String? _canteen;
  String? _menu;
  String? _category;
  Uint8List? _photo;
  final _picker = ImagePicker();

  OrderStatus _status = OrderStatus.initial;
  bool get _saving => _status == OrderStatus.loading;
  bool get _showSummary => _status == OrderStatus.error;

  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  late final String _service = widget.initialOrder?.service ?? widget.service;
  bool get _isFood => _service == 'Antar Makanan';
  bool get _isItem => _service == 'Antar Barang';
  bool get _isPerson => !_isFood && !_isItem;

  static const int _passengers = 1;
  int? _lastEstimatedFare;
  Timer? _fareNotifyTimer;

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
      if (o.isItem && o.weightKg != null) {
        _weightController.text = o.weightKg!
            .toString()
            .replaceAll(RegExp(r'\.0$'), '')
            .replaceAll('.', ',');
      }
    } else {
      try {
        final spotProvider = context.read<CampusSpotProvider>();
        spotProvider.setActiveService(_service);
        if (!_isFood) {
          if (spotProvider.pickupSpot != null) {
            _pickupController.text = spotProvider.pickupSpot!.name;
          } else if (spotProvider.activeFareNotice != null) {
            _pickupController.text = spotProvider.activeFareNotice!.pickup;
          }
        }
        if (spotProvider.destinationSpot != null) {
          _destinationController.text = spotProvider.destinationSpot!.name;
        } else if (spotProvider.activeFareNotice != null) {
          _destinationController.text =
              spotProvider.activeFareNotice!.destination;
        }
      } catch (_) {
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        try {
          context.read<FavoriteAddressProvider>().loadAddresses();
        } catch (_) {}
      });
    }
    _lastEstimatedFare = _computeRouteEstimate()?.estimatedFare;
    _pickupController.addListener(_onRouteFieldChanged);
    _destinationController.addListener(_onRouteFieldChanged);
  }

  @override
  void dispose() {
    _fareNotifyTimer?.cancel();
    _pickupController.removeListener(_onRouteFieldChanged);
    _destinationController.removeListener(_onRouteFieldChanged);
    _pickupController.dispose();
    _destinationController.dispose();
    _weightController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  static const int _minLocationChars = 3;
  static const int _maxLocationChars = 100;
  static const int _maxPhotoBytes = 5 * 1024 * 1024;

  String _clean(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');

  String? _validateLocation(String? v, String label) {
    final text = _clean(v ?? '');
    if (text.isEmpty) return '$label wajib diisi.';
    if (text.length < _minLocationChars) {
      return '$label minimal $_minLocationChars karakter.';
    }
    if (text.length > _maxLocationChars) {
      return '$label maksimal $_maxLocationChars karakter.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(text)) {
      return '$label harus berisi nama lokasi yang valid.';
    }
    return null;
  }

  String? _validatePickup(String? v) => _validateLocation(v, 'Lokasi jemput');

  String? _validateDestination(String? v) {
    final error =
        _validateLocation(v, _isFood ? 'Lokasi pengantaran' : 'Tujuan');
    if (error != null) return error;
    if (!_isFood &&
        _clean(v!).toLowerCase() ==
            _clean(_pickupController.text).toLowerCase()) {
      return 'Tujuan tidak boleh sama dengan lokasi jemput.';
    }
    return null;
  }

  String? _validateCanteen(String? v) =>
      v == null ? 'Pilih kantin atau warung dulu, ya.' : null;

  String? _validateMenu(String? v) =>
      v == null ? 'Pilih makanan yang mau kamu pesan, ya.' : null;

  String? _validateCategory(String? v) =>
      v == null ? 'Pilih kategori barang dulu, ya.' : null;

  double? _parseWeight(String? v) =>
      double.tryParse((v ?? '').trim().replaceAll(',', '.'));

  String? _validateWeight(String? v) {
    if (v == null || v.trim().isEmpty) return 'Berat wajib diisi.';
    final w = _parseWeight(v);
    if (w == null) return 'Masukkan berat dalam angka, ya.';
    if (w < 0.1) return 'Berat minimal 0,1 kg.';
    if (w > ServiceCatalog.maxWeightKg) return 'Berat maksimal 5 kg, ya.';
    return null;
  }

  String? _validateNote(String? v) {
    final max = _isPerson ? 100 : 500;
    if ((v ?? '').trim().length > max) {
      return 'Catatan maksimal $max karakter.';
    }
    return null;
  }

  void _snack(String m) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(m),
        behavior: SnackBarBehavior.floating,
      ));
  }

  FareEstimate? _computeRouteEstimate() {
    final pickupName = _isFood ? (_canteen ?? '') : _pickupController.text;
    final destName = _destinationController.text;
    CampusSpot? pickupSpot;
    CampusSpot? destSpot;
    try {
      final spotProvider = context.read<CampusSpotProvider>();
      pickupSpot = _isFood ? null : spotProvider.pickupSpot;
      destSpot = spotProvider.destinationSpot;
    } catch (_) {}
    return FareEstimator.estimateFromRoute(
      pickupName: pickupName,
      destinationName: destName,
      pickupSpot: pickupSpot,
      destinationSpot: destSpot,
      service: _service,
    );
  }

  void _onRouteFieldChanged() {
    final next = _computeRouteEstimate();
    if (next != null) {
      final prev = _lastEstimatedFare;
      if (prev != null && prev != next.estimatedFare) {
        _lastEstimatedFare = next.estimatedFare;
        _fareNotifyTimer?.cancel();
        _fareNotifyTimer = Timer(const Duration(milliseconds: 900), () {
          if (!mounted) return;
          try {
            context.read<CampusSpotProvider>().notifyFareChangeToBackend(
                  pickup: next.pickupName,
                  destination: next.destinationName,
                  oldFare: prev,
                  newFare: next.estimatedFare,
                  distanceKm: next.distanceKm,
                  service: next.service,
                );
          } catch (_) {
          }
        });
      } else {
        _lastEstimatedFare = next.estimatedFare;
      }
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _openFareEstimateScreen(FareEstimate estimate) {
    final notice = FareEstimateNotice(
      pickup: estimate.pickupName,
      destination: estimate.destinationName,
      service: estimate.service,
      distanceKm: estimate.distanceKm,
      durationMinutes: estimate.durationMinutes,
      newFare: estimate.estimatedFare,
    );
    try {
      context.read<CampusSpotProvider>().setFareNotice(notice);
    } catch (_) {}
    Navigator.pushNamed(context, AppRoutes.fareEstimate, arguments: notice);
  }

  Widget _fareEstimateCard() {
    final estimate = _computeRouteEstimate();
    if (estimate == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _saving ? null : () => _openFareEstimateScreen(estimate),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.softPurple,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.route_outlined, size: 20, color: AppColors.purple),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estimasi Jarak & Tarif',
                      style: AppTextStyles.detailLabel.copyWith(fontSize: 11.5),
                    ),
                    Text(
                      '${estimate.formattedDistance} • ${estimate.formattedDuration}',
                      style: AppTextStyles.fieldLabel.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              Text(
                estimate.formattedFare,
                style: AppTextStyles.cardTitle.copyWith(
                  color: AppColors.purple,
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: AppColors.purple),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openCampusSpots() async {
    FocusScope.of(context).unfocus();
    try {
      context.read<CampusSpotProvider>()
        ..setActiveService(_service)
        ..resetBrowsingState();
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
    setState(() {});
  }

  Widget _campusSpotIconButton() => IconButton(
        tooltip: 'Pilih dari Titik Populer / GPS / Maps',
        onPressed: _saving ? null : _openCampusSpots,
        icon: const Icon(Icons.explore_outlined, color: AppColors.purple),
      );

  Future<void> _openFavoriteAddressPicker({required bool asPickup}) async {
    FocusScope.of(context).unfocus();
    FavoriteAddressProvider? favProvider;
    try {
      favProvider = context.read<FavoriteAddressProvider>();
    } catch (_) {
      return;
    }
    if (favProvider.addresses.isEmpty) {
      await Navigator.pushNamed(context, AppRoutes.favoriteAddresses);
      return;
    }
    final chosen = await showModalBottomSheet<FavoriteAddress>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                asPickup
                    ? 'Pilih Alamat Favorit (Jemput)'
                    : 'Pilih Alamat Favorit (Tujuan)',
                style: AppTextStyles.sectionTitle,
              ),
              const SizedBox(height: 12),
              for (final item in favProvider!.addresses)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.bookmark_outline_rounded,
                    color: AppColors.purple,
                  ),
                  title: Text(item.label, style: AppTextStyles.cardTitle),
                  subtitle: Text(
                    item.fullAddress,
                    style: AppTextStyles.detailLabel,
                  ),
                  onTap: () => Navigator.pop(sheetCtx, item),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || chosen == null) return;
    if (asPickup && !_isFood) {
      _pickupController.text = chosen.fullAddress;
      _snack('Lokasi jemput diisi: ${chosen.fullAddress}');
    } else {
      _destinationController.text = chosen.fullAddress;
      _snack(
        '${_isFood ? 'Lokasi pengantaran' : 'Tujuan'} diisi: ${chosen.fullAddress}',
      );
    }
    setState(() {});
  }

  Widget _favoriteAddressShortcut() => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            if (!_isFood) ...[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      _saving ? null : () => _openFavoriteAddressPicker(asPickup: true),
                  icon: const Icon(Icons.bookmark_outline_rounded, size: 16),
                  label: const Text('Favorit Jemput'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.purple,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    _saving ? null : () => _openFavoriteAddressPicker(asPickup: false),
                icon: const Icon(Icons.bookmark_outline_rounded, size: 16),
                label: Text(_isFood ? 'Pilih Alamat Favorit' : 'Favorit Tujuan'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.purple,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _campusSpotShortcut() => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _saving ? null : _openCampusSpots,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.softPurple,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.explore_outlined,
                  size: 18, color: AppColors.purple),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pilih dari Titik Populer, GPS, atau Peta',
                  style: AppTextStyles.fieldLabel.copyWith(
                    color: AppColors.purple,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 18, color: AppColors.purple),
            ],
          ),
        ),
      );

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
          source: source, maxWidth: 1280, imageQuality: 80);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.lengthInBytes > _maxPhotoBytes) {
        _snack('Ukuran foto maksimal 5 MB, ya.');
        return;
      }
      setState(() => _photo = bytes);
    } catch (_) {
      if (!mounted) return;
      _snack('Tidak dapat membuka kamera. Coba pilih dari galeri.');
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      setState(() {
        _status = OrderStatus.error;
        _autovalidate = AutovalidateMode.onUserInteraction;
      });
      return;
    }
    setState(() => _status = OrderStatus.filled);

    final pickup = _isFood ? _canteen! : _clean(_pickupController.text);
    final destination = _clean(_destinationController.text);
    final note = _noteController.text.trim();
    final price = ServiceCatalog.menuByName(_menu)?.price ?? 0;
    final weight = _isItem ? _parseWeight(_weightController.text) : null;

    if (widget.editing) {
      await _saveEdit(pickup, destination, note, price, _passengers, weight);
      return;
    }

    final order = Order(
      service: _service,
      pickup: pickup,
      destination: destination,
      passengers: _passengers,
      note: note,
      canteen: _isFood ? _canteen : null,
      menu: _isFood ? _menu : null,
      foodEstimate: _isFood ? price : 0,
      itemCategory: _isItem ? _category : null,
      weightKg: weight,
      photo: _isItem ? _photo : null,
    );

    Navigator.pushNamed(context, AppRoutes.orderConfirmation,
        arguments: order);
  }

  Future<void> _saveEdit(String pickup, String destination, String note,
      int price, int passengers, double? weight) async {
    setState(() => _status = OrderStatus.loading);
    try {
      final edited = widget.initialOrder!.copyWith(
        pickup: pickup,
        destination: destination,
        note: note,
        passengers: passengers,
        canteen: _isFood ? _canteen : null,
        menu: _isFood ? _menu : null,
        foodEstimate: _isFood ? price : null,
        itemCategory: _isItem ? _category : null,
        weightKg: weight,
        photo: _isItem ? _photo : null,
      );
      final updated = await OrderRepository().updateOrder(edited);
      if (!mounted) return;
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = OrderStatus.initial);
      _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Widget _photoSection() {
    final outline = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      foregroundColor: AppColors.orange,
      side: const BorderSide(color: AppColors.orange),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('Foto Barang (opsional)'),
        if (_photo != null) ...[
          Stack(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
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
          const SizedBox(height: 10),
        ],
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _saving ? null : () => _pickPhoto(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined, size: 18),
              label: const Text('Kamera'),
              style: outline,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _saving ? null : () => _pickPhoto(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: const Text('Galeri'),
              style: outline,
            ),
          ),
        ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hint = _isFood
        ? 'Pilih kantin dan makanan yang kamu mau.'
        : _isItem
            ? 'Maksimal 5 kg. Hindari barang berbahaya, ya.'
            : 'Motor hanya untuk 1 penumpang, ya.';

    return PopScope(
      canPop: !_saving,
      child: KomahHeaderPage(
        title: widget.editing ? 'Ubah pesanan' : 'Detail pesanan',
        subtitle: widget.editing
            ? (widget.initialOrder?.orderNumber ?? '')
            : 'Lengkapi kebutuhan kamu, ya.',
        step: widget.editing ? null : 2,
        totalSteps: 3,
        onBack: _saving ? () {} : null,
        body: Form(
          key: _formKey,
          autovalidateMode: _autovalidate,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_service, style: AppTextStyles.sectionTitle),
              const SizedBox(height: 8),
              Text(hint, style: AppTextStyles.detailLabel),
              const SizedBox(height: 20),

              if (_isFood) ...[
                const FieldLabel('Pilih Kantin/Warung', required: true),
                KomahDropdown(
                  value: _canteen,
                  items: [for (final c in ServiceCatalog.canteens) c.name],
                  validator: _validateCanteen,
                  enabled: !_saving,
                  onChanged: (v) {
                    setState(() => _canteen = v);
                  },
                ),
                const SizedBox(height: 18),
                const FieldLabel('Lokasi Pengantaran', required: true),
                LocationInput(
                  controller: _destinationController,
                  hint: 'Contoh: Gedung E UNAND',
                  isPickup: false,
                  validator: _validateDestination,
                  enabled: !_saving,
                  suffixIcon: _campusSpotIconButton(),
                ),
                const SizedBox(height: 10),
                _campusSpotShortcut(),
                _favoriteAddressShortcut(),
                _fareEstimateCard(),
                const SizedBox(height: 18),
                const FieldLabel('Daftar Makanan', required: true),
                KomahDropdown(
                  value: _menu,
                  items: [for (final m in ServiceCatalog.menus) m.name],
                  validator: _validateMenu,
                  enabled: !_saving,
                  onChanged: (v) => setState(() => _menu = v),
                ),
                if (_menu != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Perkiraan ${rupiah(ServiceCatalog.menuByName(_menu)?.price ?? 0)} (bayar riil via struk)',
                      style: AppTextStyles.detailLabel
                          .copyWith(color: AppColors.orange),
                    ),
                  ),
              ] else ...[
                const FieldLabel('Lokasi Jemput', required: true),
                LocationInput(
                  controller: _pickupController,
                  hint: 'Contoh: Kos Yaya, Limau Manis',
                  isPickup: true,
                  validator: _validatePickup,
                  enabled: !_saving,
                  suffixIcon: _campusSpotIconButton(),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Tujuan', required: true),
                LocationInput(
                  controller: _destinationController,
                  hint: 'Contoh: Perpustakaan Pusat UNAND',
                  isPickup: false,
                  validator: _validateDestination,
                  enabled: !_saving,
                  suffixIcon: _campusSpotIconButton(),
                ),
                const SizedBox(height: 10),
                _campusSpotShortcut(),
                _favoriteAddressShortcut(),
                _fareEstimateCard(),

                if (_isItem) ...[
                  const SizedBox(height: 18),
                  const FieldLabel('Jenis/Kategori Barang', required: true),
                  KomahDropdown(
                    value: _category,
                    items: [
                      for (final c in ServiceCatalog.categories) c.name
                    ],
                    validator: _validateCategory,
                    enabled: !_saving,
                    onChanged: (v) => setState(() => _category = v),
                  ),
                  const SizedBox(height: 18),
                  const FieldLabel('Berat (maks. 5 kg)', required: true),
                  KomahTextField(
                    controller: _weightController,
                    hint: 'Masukkan berat (maks. 5 kg)',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [_WeightInputFormatter()],
                    validator: _validateWeight,
                    enabled: !_saving,
                  ),
                  const SizedBox(height: 18),
                  _photoSection(),
                ],
              ],

              const SizedBox(height: 18),
              FieldLabel(_isFood ? 'Catatan untuk Driver' : 'Catatan (opsional)'),
              KomahTextField(
                controller: _noteController,
                hint: 'Tulis catatan kamu di sini...',
                maxLines: 4,
                maxLength: _isPerson ? 100 : 500,
                validator: _validateNote,
                enabled: !_saving,
              ),
            ],
          ),
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FormErrorSummary(visible: _showSummary),
            PrimaryButton(
              text: widget.editing ? 'Simpan Perubahan' : 'Lanjutkan',
              icon: widget.editing ? null : Icons.arrow_forward_rounded,
              isLoading: _saving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}